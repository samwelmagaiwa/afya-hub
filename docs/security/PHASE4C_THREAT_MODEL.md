# Phase 4, slice C: threat model (prescriptions)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Builds on [PHASE4A_THREAT_MODEL.md](PHASE4A_THREAT_MODEL.md)
and [PHASE4B_THREAT_MODEL.md](PHASE4B_THREAT_MODEL.md), whose decisions still apply. Sources: clinical specification sections 5
to 7 (prescription-only medicine needs a valid prescription and pharmacist review; no autonomous prescribing; no automatic
substitution), architecture section 31 (threat model names "prescription fraud: prescriber verification, signed and traceable
prescription, expiry and status, pharmacist review"), PRD section 10 and Phase 6.

## 1. Scope

A doctor or dentist, verified and current, who is responsible for a consultation in progress, issues a signed prescription of
one to ten items. The prescription expires, can be cancelled (only by its prescriber), and can be replaced by a new one that
cancels the old in the same step. The prescriber and the patient (a guardian for a dependant) read it. The data model leaves
room for Phase 6 dispensing, which adds its own tables and rules.

Out of scope: dispensing and pharmacy orders, a pharmacist's lookup route (the right `PRESCRIPTION_READ_FOR_DISPENSING`
exists but this slice adds no route for it, so a pharmacist has no access yet), a verification code or QR, a medicine
catalogue with codes, allergy and interaction checks (no allergy data exists yet), controlled medicines, repeat and refill
rules, payments, break-glass and referral access.

## 2. Assets and data

| Data | Sensitivity | Where |
|---|---|---|
| The items (medicines, doses, durations) | Highest: reveals conditions | `clinical.prescriptions.items_enc`, encrypted with a per-row context |
| Who prescribed, to whom, when, for how long | High | `clinical.prescriptions` plain columns (ids, name of the prescriber, times) |
| Cancellation and its reason code | Evidence | `clinical.prescription_cancellations` |

## 3. Entry points

`POST /api/v1/encounters/{id}/prescriptions` (prescriber), `GET /api/v1/encounters/{id}/prescriptions`,
`GET /api/v1/prescriptions/{id}`, `POST /api/v1/prescriptions/{id}/cancellation` (prescriber),
`GET /api/v1/patients/me/prescriptions`. Internally the clinical module asks the encounters module, through the existing
`EncounterDirectory` port, whether the caller has a care relationship with the encounter.

## 4. Decisions

- **D1 Who may write.** Only a verified, current professional whose profession holds `PRESCRIBE` (doctor, dentist), who is
  the encounter's responsible professional, for a consultation (not nursing) that is in progress. A nurse, midwife,
  pharmacist, laboratory staff, every staff role and every platform role is refused.
- **D2 The platform never prescribes.** Every prescription is a signed statement of a named prescriber; there is no default,
  suggestion or substitution. Items are free text for now (no catalogue exists); the text rules are those of clinical text.
- **D3 No controlled medicines.** The platform cannot recognise one from free text, so the prescriber must state
  `confirmsNoControlledMedicine: true`; without it the request is refused. This is an attestation, not a technical control
  (see risks).
- **D4 Bounded, plain, safe items.** One to ten items; no medicine named twice in one prescription (compared ignoring case and
  spaces, to catch a double entry); `route` from a closed set; durations 1 to 90 days; quantity 1 to 1000 with a unit;
  every text through `PlainText.checkClinical` with a length bound. At most 20 prescriptions per encounter.
- **D5 Expiry.** Valid for 1 to 90 days (default 30) from issue; the maximum is a proposal for clinical governance. Status is
  derived, never stored: `CANCELLED` if a cancellation exists, `EXPIRED` once the expiry has passed, else `ACTIVE`. Nothing needs
  a clock-driven job, and nothing can be updated.
- **D6 Signed and immutable.** The prescriber, their name, the profession and the time are the server's, never the client's.
  The row is append-only (trigger refuses update and delete for every role; the module role has no such right). The items are
  encrypted, bound to the row id, and never appear in the audit or the logs.
- **D7 Cancellation is its own append-only fact.** Only the prescriber who wrote it, and only while it is `ACTIVE`; one per
  prescription (primary key). The reason is a code (`ENTERED_IN_ERROR`, `CLINICAL_CHANGE`, `PATIENT_REQUEST`; `REPLACED` is
  set by the server), no free text. The patient cannot cancel.
- **D8 Replacement is atomic.** `replacesPrescriptionId` names an active prescription of the same encounter and prescriber;
  the old one is cancelled with `REPLACED` in the same transaction as the new one is issued. Two racing replacements: one wins,
  the other is refused (the cancellation's primary key).
- **D9 Idempotency.** `Idempotency-Key` is required for issuing; the same key and request returns the same prescription, the
  same key with another request is 422.
- **D10 Reads follow the care relationship**, decided once in the encounters module: the responsible professional and the
  patient (guardian while their authority is in force). Everyone else, a pharmacist included for now, gets 404. Every read is
  audited before content is returned and fails if the audit cannot be written. The patient's own list also keeps only
  prescriptions for themselves or for dependants they still represent.
- **D11 Limits.** Issuing falls under the encounters write limit (30 a minute); cancelling under a new limit on
  `/api/v1/prescriptions` (30); reads of prescriptions 60 a minute.
- **D12 Module and role.** The prescriptions live in the `clinical` schema and module, with their own database role, as the
  architecture's clinical domain describes. The role has no access to any other module's tables.

## 5. Abuse scenarios and tests

| # | Scenario | Control | Test |
|---|---|---|---|
| X1 | A nurse, midwife, pharmacist, staff or platform role writes a prescription | D1 | `PrescriptionSecurityIT.onlyAPrescribingProfessionWrites` |
| X2 | A doctor who is not responsible for the consultation writes or cancels | D1, D7 | `PrescriptionSecurityIT.anotherDoctorCannotWriteOrCancel` |
| X3 | A suspended doctor writes or cancels | D1 | `PrescriptionSecurityIT.aSuspendedDoctorLosesAccess` |
| X4 | A prescription in a completed, nursing or unknown consultation | D1 | `PrescriptionIT.theConsultationMustFit` |
| X5 | Hostile, oversized, duplicated or unbounded items; missing attestation; spoofed ids; unknown fields | D3, D4 | `PrescriptionIT.hostileAndMalformedItemsAreRefused` |
| X6 | A prescription is edited or deleted; plain-text items; ciphertext copied to another row | D6 | `PrescriptionIT.aPrescriptionIsSignedAndEncrypted` |
| X7 | A retry writes twice; the key is missing; same key, other request | D9 | `PrescriptionIT.aRetryDoesNotIssueTwice` |
| X8 | Cancelling twice, after expiry, by the patient; racing cancellations | D7 | `PrescriptionIT.cancellationRules`, `…racingCancellationsGiveOne` |
| X9 | Replacement leaves two active prescriptions, or a half-done state | D8 | `PrescriptionIT.aReplacementCancelsTheOldOne` |
| X10 | An expired prescription shown as active | D5 | `PrescriptionIT.anExpiredPrescriptionIsShownAsExpired` |
| X11 | A stranger, another doctor, a pharmacist or staff reads; reads not audited | D10 | `PrescriptionSecurityIT.readsFollowTheCareRelationship_andAreAudited` |
| X12 | A patient sees another patient's or a lapsed dependant's prescriptions | D10 | `PrescriptionSecurityIT.thePatientListIsIsolated` |
| X13 | Anonymous access; routes missing from the API document | D10 | `PrescriptionSecurityIT.everyRouteRefusesAnonymousCallers`, `OpenApiDocumentTest`, `EndpointHardeningIT` |
| X14 | Scraping or flooding | D11 | `PrescriptionLimitsIT` |
| X15 | The clinical role reads or writes other modules' tables | D12 | `DatabaseRoleIsolationTest` |

## 6. Risk rating

Highest: a forged or altered prescription can hurt a patient and enables drug misuse. The strongest controls are the verified,
current prescriber, the care relationship, immutability, and the audit trail. Residual risks are listed in the report.

## 7. Controls beyond the code

Clinical governance sets the maximum validity, the list of medicines that need extra legal controls, and when a pharmacist
may look up a prescription (Phase 6); a verification code or QR is decided with Phase 6.

## 8. Not covered

Dispensing, pharmacist lookup, verification codes, medicine catalogue, allergy and interaction checks, controlled medicines,
refills, attachments, break-glass access, retention.
