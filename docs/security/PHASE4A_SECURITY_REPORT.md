# Phase 4, slice A (encounters and clinical records) security report

Scope: starting a consultation from a confirmed appointment; writing signed, immutable clinical records; amending; completing;
reading by the responsible professional and by the patient (or guardian); audited reads. Threat model:
[PHASE4A_THREAT_MODEL.md](PHASE4A_THREAT_MODEL.md). Standard: HCP-ARCH-003 section 31. The API is in
[openapi-v1.yaml](../api/openapi-v1.yaml) (62 paths, checked against the code by `OpenApiDocumentTest` and validated with an
OpenAPI 3.1 validator); changes are listed in [CHANGELOG.md](../api/CHANGELOG.md). This is the first phase that stores
health information.

## Status per control

| Control | Status | Evidence |
|---|---|---|
| Only the assigned, current professional starts; others get 403 or 404; asking again returns the same encounter (E2) | Verified and passing | `EncounterStartIT.theAssignedProviderStarts_…`, `…onlyTheAssignedProviderStarts` |
| Only a confirmed or checked-in appointment, from 15 minutes before the start to 4 hours after the end (E7) | Verified and passing | `EncounterStartIT.onlyAConfirmedAppointmentInTheWindow` (pending, early, late, cancelled, just over, checked in) |
| Racing starts give one encounter (E8) | Verified and passing | `EncounterStartIT.racingStartsGiveOneEncounter` (6 parallel); unique index and `ON CONFLICT DO NOTHING` |
| Another professional cannot read, write, complete (E1) | Verified and passing | `EncounterSecurityIT.anotherProfessionalCannotReadOrWrite` |
| A patient reads only their own; a stranger and a missing id are indistinguishable (E3) | Verified and passing | `EncounterSecurityIT.aPatientSeesOnlyTheirOwn_…`, `…aStrangerAndAMissingEncounterAreIndistinguishable` |
| No staff role reaches clinical content: facility owner, administrator, staff, and every platform role (E4) | Verified and passing | `EncounterSecurityIT.noStaffRoleReachesClinicalContent` (10 callers, 6 routes each) |
| A suspended professional loses access at once; the patient keeps theirs (E5) | Verified and passing | `EncounterSecurityIT.aSuspendedProfessionalLosesAccess` |
| A guardian loses access when their authority over the dependant ends (E6) | Verified and passing | `EncounterSecurityIT.aGuardianLosesAccessWhenTheAuthorityEnds` |
| A signed record cannot be edited or deleted, even by the database owner (E9) | Verified and passing | `ClinicalRecordIT.aSignedRecordCannotBeChanged_…` (trigger); the module role also has no update or delete right |
| A correction amends and keeps the original; amending a record of another encounter is refused by the service and by the database (E10) | Verified and passing | `ClinicalRecordIT.aCorrectionAmendsAndKeepsTheOriginal` |
| Text is encrypted at rest, bound to its record, and never in the audit (E11) | Verified and passing | `ClinicalRecordIT.theBodyIsEncryptedAtRest_…`, `…aCiphertextCopiedToAnotherRecordIsNotReadable` (fails closed) |
| Markup, control characters and oversized text refused; clinical signs and line breaks accepted (E12) | Verified and passing | `ClinicalRecordIT.hostileTextIsRefused_…`, `…lengthsAndTypesAreBounded`, `…anEncounterHoldsAtMostOneHundredRecords` |
| Completion rules: not empty, not twice, then amend-only (E13) | Verified and passing | `ClinicalRecordIT.completionRules` |
| Every read writes an audit entry, and refused reads leave none for the caller (E14) | Verified and passing | `EncounterSecurityIT.everyReadIsAudited_andNoContentIsInTheAudit` |
| A read fails if its audit entry cannot be written (E14) | Implemented, not tested | `EncounterService` writes the entry before returning content; no test breaks the audit store |
| A retry does not write twice; the key is required; another request with the same key is 422 (E15) | Verified and passing | `ClinicalRecordIT.aRetryDoesNotWriteTwice_…` |
| Unknown fields refused: nobody sends an author, time, patient or professional (E15) | Verified and passing | `ClinicalRecordIT.unknownFieldsAreRefused_…` |
| Reading limits: 60 a minute on records and the lists, with `Retry-After` (E16) | Verified and passing | `EncounterLimitsIT` |
| Injection in ids, filters and text; no echo; table intact (E17) | Verified and passing | `EncounterSecurityIT.hostileInput_…`, `ClinicalRecordIT.hostileTextIsRefused_…` |
| Responses not cached, `nosniff`; no names or internal ids | Verified and passing | `EncounterSecurityIT.theResponsesAreNotCached_…`, `…responsesCarryNoInternalIdsOrNames` |
| All 7 routes refuse an anonymous caller and are documented | Verified and passing | `EncounterSecurityIT.everyRoute_…`, `EndpointHardeningIT` (reads the new routes from the OpenAPI file), `OpenApiDocumentTest` |
| The encounters role cannot read or write other modules' tables, and cannot delete encounters (E18) | Verified and passing | `DatabaseRoleIsolationTest` (13), `ArchitectureTest` (13) |
| Rights table: no new permission needed (`ENCOUNTER_DOCUMENT`, `PATIENT_RECORD_READ_ASSIGNED`, `PATIENT_RECORD_READ_OWN` already existed) | Verified and passing | `AccessMatrixTest` |
| Alerts on unusual read volumes or repeated refused reads | Not implemented | needs the monitoring stack |
| Retention, deletion, export, break-glass and referral access | Not implemented | undefined in the specification; see risks |

## Review against HCP-ARCH-003 section 31.4

| Item | Result |
|---|---|
| Authentication on every endpoint | All 7 routes require a signed-in caller. |
| Authorization at the object | A professional reaches an encounter only as its responsible professional, verified and current now, with the profession's right; a patient only through their own booking (and a dependant's while authority is in force). Both are checked from the database on every request; nothing comes from the request body. |
| IDOR | A stranger, another professional and every staff role get 404 on an encounter and its records. Tested for each. |
| Input validation | Type by pattern and by value, text through `PlainText.checkClinical`, length bounds, UUID ids, unknown fields refused. |
| Injection | All SQL is parameterised; the text is bound and encrypted; the hostile-text test passes and the table stays intact. |
| Data exposure | Allow-list DTOs; patient by public reference; no name, contact or internal id; the stored ciphertext is never returned. |
| Secrets and keys | None in code or tests; text encrypted with the existing field key and a per-record context. New configuration in `application.yml` and `.env.example` (`MODULE_DB_PASSWORD_ENCOUNTERS`). |
| Concurrency and integrity | Row lock on the encounter for writing and completing; unique index per appointment; composite foreign key keeps amendments inside one encounter; append-only trigger. |
| Audit | Starts, record writes, completions, every read and every list are audited; content never is. Reads fail closed (implemented, not tested). |
| Logging | No clinical text, name or identifier in log lines; the service logs nothing on the happy path. |
| Rate limiting | Strict write limit 30 a minute; reads of encounters and both lists 60 a minute. |
| Error handling | Uniform problem details; no value echoed. |
| Data retention | Nothing is deleted yet (no approved schedule); the module role has no delete right on encounters or records. |

## Known risks and assumptions to decide

1. Insider misuse. The responsible professional can read their own patients' records for any reason. The controls are the
   care-relationship rule and the audit of every read; no alerting reads that trail yet.
2. A database administrator can still insert rows (the trigger stops change and delete, not insert), so the author of a
   record is only as trustworthy as database access control. Keep administrator access rare and logged.
3. No break-glass or referral access: another clinician cannot see a record, even in an emergency or after a referral.
   That is a clinical-safety gap to settle with clinical governance before pilot use.
4. Completing an encounter does not update the appointment. The provider records the outcome separately; the two can
   disagree. Needs an event between two modules; planned with the nursing slice.
5. Retention, deletion, export and data-subject correction are undefined. A mistaken record can be amended, not removed.
6. The clinical text rule refuses `<` followed by a letter, `/`, `!` or `?` (for example `a<b`). A clinician must reword it.
   Clients must still render the text as text.
7. A professional must be listed as discoverable to be treated as current. A verified professional who is hidden from
   discovery cannot document; no such case exists in the tests.
8. Reads of lists are audited even when they return nothing, which will make the audit trail large.
9. Section 31.6 asks for PostgreSQL row-level security to be evaluated as an extra patient-isolation boundary. It was not
   evaluated for the encounters schema; isolation rests on the application checks and the module's database role. Evaluate
   it before the first pilot with real patient data.

## Not in this slice

Nursing procedure definitions and completion notes, prescriptions, laboratory and imaging orders, attachments, care
episodes, patient-entered data, home-visit "arrived" and "in progress" steps, telehealth sessions.
