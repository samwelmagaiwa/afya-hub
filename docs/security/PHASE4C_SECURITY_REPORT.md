# Phase 4, slice C (prescriptions) security report

Scope: issuing signed, immutable prescriptions in a consultation; expiry; cancellation and atomic replacement; reading by the
prescriber and by the patient (or guardian); audited reads. Threat model: [PHASE4C_THREAT_MODEL.md](PHASE4C_THREAT_MODEL.md).
Standard: HCP-ARCH-003 section 31. The API is in [openapi-v1.yaml](../api/openapi-v1.yaml) (73 paths, 88 operations, checked
against the code by `OpenApiDocumentTest` and validated with an OpenAPI 3.1 validator); changes are listed in
[CHANGELOG.md](../api/CHANGELOG.md). Prescriptions live in the `clinical` schema with their own database role.

## Status per control

| Control | Status | Evidence |
|---|---|---|
| Only a verified, current prescribing profession writes or cancels: nurse, pharmacist, patient, officer, reviewer, staff, owner and strangers get 403 (X1) | Verified and passing | `PrescriptionSecurityIT.onlyAPrescribingProfessionWrites` (8 callers) |
| Another doctor cannot write, cancel or read (X2) | Verified and passing | `PrescriptionSecurityIT.anotherDoctorCannotWriteOrCancel` |
| A suspended doctor loses access at once; the patient keeps theirs (X3) | Verified and passing | `PrescriptionSecurityIT.aSuspendedDoctorLosesAccess` |
| The consultation must fit: exists, responsible, in progress, a consultation family (X4) | Verified and passing | `PrescriptionIT.theConsultationMustFit` |
| Hostile or malformed items, missing attestation, spoofed ids, unknown fields refused; SQL text stays text (X5) | Verified and passing | `PrescriptionIT.hostileAndMalformedItemsAreRefused` (about 25 cases) |
| A prescription is signed, immutable and encrypted; the table refuses a validity over 90 days; copied ciphertext is unreadable (X6) | Verified and passing | `PrescriptionIT.aPrescriptionIsSignedAndEncrypted` |
| A retry returns the same prescription; same key with another request 422; the key is required (X7) | Verified and passing | `PrescriptionIT.aRetryDoesNotIssueTwice` |
| Cancellation: only the prescriber, only while active, once, no `REPLACED` from the client (X8) | Verified and passing | `PrescriptionIT.cancellationRules`, `…racingCancellationsGiveOne` (4 parallel) |
| Replacement is atomic, once, same consultation only (X9) | Verified and passing | `PrescriptionIT.aReplacementCancelsTheOldOne` (including 3 parallel replacements) |
| Expiry is derived: default 30 days, 1 to 90 allowed, expired never shown as active (X10) | Verified and passing | `PrescriptionIT.anExpiredPrescriptionIsShownAsExpired` |
| Reads follow the care relationship; strangers, pharmacist, staff, other patients and doctors get 404; reads audited; nothing of the content in the audit (X11) | Verified and passing | `PrescriptionSecurityIT.readsFollowTheCareRelationship_andAreAudited` |
| A read fails if its audit entry cannot be written (X11) | Implemented, not tested | the service writes the entry before returning content; no test breaks the audit store |
| The patient list is isolated; a guardian loses a dependant's prescriptions when the authority ends (X12) | Verified and passing | `PrescriptionSecurityIT.thePatientListIsIsolated` |
| Every route refuses an anonymous caller and is documented (X13) | Verified and passing | `PrescriptionSecurityIT.everyRouteRefusesAnonymousCallers`, `EndpointHardeningIT`, `OpenApiDocumentTest` |
| Read limits 60 a minute with `Retry-After`; write limit 30 a minute (X14) | Verified and passing | `PrescriptionLimitsIT` (reads); the write limit shares the existing `/api/v1/encounters` rule and a new `/api/v1/prescriptions` rule, not exercised separately |
| The clinical role cannot reach other modules' tables and has no update or delete right on prescriptions (X15) | Verified and passing | `DatabaseRoleIsolationTest`, `ArchitectureTest` |
| A dentist can prescribe | Implemented, not tested | the rights table gives `PRESCRIBE` to dentists; the tests use a doctor |
| Controlled medicines are not prescribed | Implemented as an attestation only | the platform cannot recognise one in free text; see risks |
| Rights table: no new permission needed | Verified and passing | `AccessMatrixTest`, `AccessMatrixDocumentTest` |

## Review against HCP-ARCH-003 section 31.4

| Item | Result |
|---|---|
| Authentication on every endpoint | All 5 routes require a signed-in caller. |
| Authorization at the object | The prescriber is a verified, current professional with `PRESCRIBE` who is the encounter's responsible professional; reading goes through the encounters module's single care-relationship decision. Nothing comes from the request body. |
| IDOR | A stranger, another doctor, a pharmacist and every staff role get 404 on a prescription and on a consultation's list. Tested for each. |
| Input validation | Closed sets for the route, bounds on every number and text, `PlainText.checkClinical` on all text, one medicine once, unknown fields refused. |
| Injection | All SQL is bound parameters; the SQL-text test passes and the table stays intact. |
| Data exposure | Allow-list view: no patient, professional or facility id, no name of the patient (a public reference only); the stored ciphertext is never returned. |
| Secrets and keys | None in code or tests. New configuration in `application.yml` and `.env.example` (`MODULE_DB_PASSWORD_CLINICAL`). |
| Concurrency and integrity | Primary key on cancellations, unique index on replacement, composite foreign key keeps a replacement in one consultation, append-only triggers, validity check constraint. |
| Audit | Issue, cancel, every read and every list are audited; item text never is. |
| Logging | No clinical text or identifier in log lines. |
| Rate limiting | Writes 30 a minute; reads 60 a minute. |
| Error handling | Uniform problem details; no value echoed. |

## Known risks and assumptions to decide

1. Controlled medicines. Free-text names cannot be checked. The prescriber's attestation is the only control. A medicine
   catalogue with a controlled flag must come before real use.
2. No allergy, interaction or dose-range checks exist; the platform records what the prescriber writes and does not judge it.
3. A forged prescriber is only as hard as professional verification. A stolen prescriber session can issue prescriptions
   until it ends; rate limits and the audit trail are the only brakes. Strong sign-in for prescribers (a second factor at
   issue time) is a candidate control for clinical governance.
4. A prescription cannot yet be checked outside the app (no verification code or QR), and a pharmacist has no route. Both
   arrive with Phase 6.
5. The maximum validity (90 days) and the default (30) are proposals for clinical governance.
6. A database administrator can still insert rows; the trigger stops change and delete. Keep administrator access rare and logged.
7. Row-level security is still not evaluated for the clinical schema (see the Phase 4A report, risk 9).
8. Retention, export and correction follow the same open decision as clinical records.

## Not in this slice

Dispensing and pharmacy orders, the pharmacist's lookup, verification codes, a medicine catalogue, repeats and refills,
laboratory and imaging orders, attachments, break-glass access.
