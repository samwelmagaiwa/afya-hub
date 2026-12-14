# Phase 4, slice B (nursing procedures) security report

Scope: the controlled catalogue of nursing procedures (draft, second-reviewer approval, immutable once published, retirement,
public read of published content); signed procedure records inside a nursing consultation; completing a consultation now
completes its appointment. Threat model: [PHASE4B_THREAT_MODEL.md](PHASE4B_THREAT_MODEL.md). Standard: HCP-ARCH-003 section 31.
The API is in [openapi-v1.yaml](../api/openapi-v1.yaml) (69 paths, 83 operations, checked against the code by
`OpenApiDocumentTest` and validated with an OpenAPI 3.1 validator); changes are listed in [CHANGELOG.md](../api/CHANGELOG.md).

## Status per control

| Control | Status | Evidence |
|---|---|---|
| Only clinical reviewers write drafts, read drafts, approve or retire; administrators, officers, compliance, professionals, patients and strangers get 403; anonymous gets 401 (P1) | Verified and passing | `ProcedureCatalogueIT.onlyClinicalReviewersAuthorOrApprove` (6 callers, 6 routes each) |
| The author cannot approve their own draft; only the author changes a draft (P2) | Verified and passing | `ProcedureCatalogueIT.theAuthorCannotApproveTheirOwnDraft`; table constraint `procedure_two_person_ck` |
| A published definition and its items cannot be changed, extended, deleted or moved back to draft, even by the database owner (P3) | Verified and passing | `ProcedureCatalogueIT.aPublishedDefinitionCannotBeChanged` (triggers `guard_definition`, `guard_items`) |
| Hostile, malformed, oversized or unknown content refused; patient-supplied medicine needs a prescription; a half-written draft cannot be published (P4) | Verified and passing | `ProcedureCatalogueIT.aDefinitionMustBeCompleteAndPlain` |
| Racing approvals leave exactly one published version, one audit entry (P5) | Verified and passing | `ProcedureCatalogueIT.racingApprovalsLeaveOnePublishedVersion` (4 parallel); row lock and partial unique index |
| The public sees published content only, no author, approver, status or id; retired and draft are 404 (P6) | Verified and passing | `ProcedureCatalogueIT.thePublicSeesPublishedContentOnly` |
| A new version retires the old one; records keep the version they were made under (P7) | Verified and passing | `NursingRecordIT.aNewVersionRetiresTheOldOne_andOldRecordsKeepTheirVersion` |
| Only the responsible, current nurse or midwife records; other professionals, staff, officers, reviewers, patients and a suspended nurse are refused (R1) | Verified and passing | `NursingRecordIT.onlyTheResponsibleNurseRecords` |
| The encounter and the definition must fit: in progress, nursing, published, profession authorised, mode offered (R2) | Verified and passing | `NursingRecordIT.theEncounterAndTheDefinitionMustFit` |
| `PERFORMED` needs every applicable check; the table also refuses a performed row with a failed check (R3) | Verified and passing | `NursingRecordIT.performedNeedsEveryApplicableCheck`, `…decliningAndEscalatingNeedAReason` |
| Declining or escalating needs a reason (R4) | Verified and passing | `NursingRecordIT.decliningAndEscalatingNeedAReason` |
| A record is signed, immutable, encrypted and bound to its row (R5) | Verified and passing | `NursingRecordIT.aRecordIsSignedAndEncrypted` (append-only trigger; copied ciphertext not readable) |
| A retry returns the same record; the same key with another request is 422; a second performed is 409; the key is required (R6) | Verified and passing | `NursingRecordIT.aRetryAndADuplicateAreRefused` |
| Reads follow the encounter (provider, patient); everyone else 404; reads audited (R7) | Verified and passing | `NursingRecordIT.readsFollowTheEncounter_andAreAudited` |
| A read fails if its audit entry cannot be written (R7) | Implemented, not tested | the service writes the entry before returning content; no test breaks the audit store |
| Hostile text, injection in code and id, wrong types, spoofed ids and unknown fields refused (R8) | Verified and passing | `NursingRecordIT.hostileInputIsRefused` |
| Completing an encounter completes the appointment; a cancelled one stays cancelled; only the appointment's own professional can complete it; repeats change nothing (O1) | Verified and passing | `EncounterOutcomeIT` (3) |
| Every new route refuses an anonymous caller and is documented (O2) | Verified and passing | `NursingRecordIT.everyRouteRefusesAnonymousCallers`, `EndpointHardeningIT`, `OpenApiDocumentTest` |
| The nursing role cannot read or write other modules' tables; no update or delete right on records (O3) | Verified and passing | `DatabaseRoleIsolationTest`, `ArchitectureTest` |
| Catalogue reads 60 a minute, writes 30 a minute, with `Retry-After` (O4) | Verified and passing | `NursingLimitsIT` |
| Rights table: two new permissions held by the clinical reviewer role only; the document is regenerated from the code | Verified and passing | `AccessMatrixTest`, `AccessMatrixDocumentTest` |
| Clinical content of any definition is correct | Not covered | the platform checks completeness and two-person approval; correctness is clinical governance's job |

## Review against HCP-ARCH-003 section 31.4

| Item | Result |
|---|---|
| Authentication on every endpoint | All 9 routes require a signed-in caller; the six admin routes also require a clinical reviewer with a second factor. |
| Authorization at the object | The responsible professional is decided in one place (the encounters module) and reached through a port; the nursing module adds the profession, the definition and the checks. Nothing comes from the request body. |
| IDOR | A stranger, another nurse and every staff role get 404 or 403 on an encounter's procedures. Tested for each. |
| Input validation | Patterns for codes and outcomes, bounds on every text, `PlainText.checkClinical` on all text, closed sets for professions, modes, kinds and who supplies an item, unknown fields refused. |
| Injection | All SQL is bound parameters; the hostile-code test passes and the tables stay intact. |
| Data exposure | The public view carries no author, approver, status or id; record views carry no patient or professional id. |
| Secrets and keys | None in code or tests. New configuration in `application.yml` and `.env.example` (`MODULE_DB_PASSWORD_NURSING`). |
| Concurrency and integrity | Row lock for approval; partial unique indexes for one published and one draft version per code and for one performed record per procedure; append-only trigger; the definition guard trigger. |
| Audit | Draft, change, publication, retirement, every record and every read are audited; note text never is. |
| Logging | No clinical text or identifier in log lines. |
| Rate limiting | Catalogue and admin reads 60 a minute; writes 30 a minute. |
| Error handling | Uniform problem details; no value echoed. |
| Two-person control | Author and approver differ, in the service and in a table constraint. |

## Known risks and assumptions to decide

1. A single reviewer account used twice, or two colluding reviewers, can publish wrong content. The platform cannot judge
   clinical correctness. Clinical governance must name at least two reviewers and sign off each definition.
2. The checks on a procedure are the nurse's own statement; the platform cannot see the room. Records are signed and kept so
   a false statement can be traced.
3. A procedure recorded at the instant its consultation is completed can land just after completion. The two steps are in
   different modules and transactions. The record is still signed and tied to the encounter; nothing is lost or exposed.
4. The catalogue is not yet linked to a bookable slot, so a patient does not see at booking time which items the nurse
   or patient must supply. Planned with prices in Phase 5.
5. The review list leaves out each definition's items (read one definition for them).
6. Row-level security is still not evaluated for the nursing schema (see the Phase 4A report, risk 9).
7. Retention, export and correction of procedure records follow the same open decision as clinical records.

## Not in this slice

Linking slots and bookings to a procedure, prices and totals, stock of consumables, service areas, doctor-only procedures,
physiotherapy, prescriptions, laboratory and imaging orders, "arrived" and "in progress" home-visit steps.
