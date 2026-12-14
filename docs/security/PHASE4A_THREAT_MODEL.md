# Phase 4, slice A: threat model (encounters and clinical records)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Builds on the Phase 3 models, whose decisions still apply.
The PRD line for Phase 4 is "Consultation workflows, nursing services and clinical documentation". This slice delivers
the first and the third: the encounter (the record of one consultation) and the clinical notes written in it. Nursing
service definitions, prescriptions and the home-visit "arrived" step follow in later slices. This is the first phase that
stores health information, so it is rated more strictly than anything before it.

## 1. Scope

1. **Start an encounter** from a confirmed appointment, by the assigned, current professional.
2. **Write clinical records** in it: notes, assessment, advice, referral and follow-up plan. A record is signed when
   written and can never be changed; a correction is a new record that amends an earlier one.
3. **Complete the encounter.**
4. **Read**: the responsible professional reads their encounters; the patient (or guardian of a dependant) reads their own.
   Every read of clinical content is audited.

Out of scope for this slice: nursing procedure definitions and completion notes, prescriptions, laboratory and imaging
orders, attachments, care episodes, sharing a record with another professional (referral access), break-glass access,
patient-entered data, export, retention and deletion, telehealth sessions.

## 2. Assets and data

| Data | Sensitivity | Where |
|---|---|---|
| Clinical record text (notes, assessment, advice, referral, follow-up) | Highest: health information | `encounters.clinical_records`, encrypted field (`FieldCipher`, context bound to the record id) |
| Who was seen by whom, where and when | High: reveals that care was received | `encounters.encounters` (internal ids, never returned) |
| Patient public reference | Low: random, non-secret | Responses |
| Patient name, contact, identity document | Highest | Stay in the patient module; never copied into the encounters schema |
| Audit entries of reads | Evidence | Audit trail (action, actor, encounter id, record count; never content) |

## 3. Trust boundaries and entry points

Routes: `POST /api/v1/appointments/{id}/encounter`, `GET /api/v1/encounters/{id}`, `POST /api/v1/encounters/{id}/records`,
`GET /api/v1/encounters/{id}/records`, `POST /api/v1/encounters/{id}/completion`, `GET /api/v1/professionals/me/encounters`,
`GET /api/v1/patients/me/encounters`. Callers: a professional (clinical rights), a patient or guardian. Internal: the
encounters module reads an appointment through a port implemented by the appointment module; it reads the patient and
professional registries through their ports. The encounters database role cannot read any other module's tables.

## 4. Decisions

- **D1 One owner for encounters.** A new `encounters` module owns encounters and clinical records (open item ADR-001 in
  the architecture document). The appointment module keeps scheduling only and exposes one read-only port. Rationale: the
  clinical schema gets its own database role, so a flaw in scheduling code cannot read clinical text.
- **D2 Care relationship is the only way in.** A professional reaches an encounter only if they are its responsible
  professional, verified and current now, and their profession holds `ENCOUNTER_DOCUMENT` (writing) or
  `PATIENT_RECORD_READ_ASSIGNED` (reading). Holding a profession opens nothing (PRD 23.2). A suspended professional loses
  access immediately. Facility staff, administrators and platform staff have no access.
- **D3 Start rules.** The appointment must be `CONFIRMED` or `CHECKED_IN`, assigned to the caller, and the time must be
  from 15 minutes before the start to 4 hours after the end. One encounter per appointment (unique index); starting
  again returns the existing one. The encounter copies the patient, subject, professional and facility from the
  appointment at that moment; the client sends none of them.
- **D4 Records are signed and immutable.** A record has a type from a fixed list, a body of 1 to 4000 characters, the author
  and a signed-at time equal to its creation. The database refuses `UPDATE` and `DELETE` on the table (trigger) for every
  role, the owner included. A correction is a new record with `amendsRecordId` pointing at a record of the same encounter;
  the original stays and both are shown. At most 100 records per encounter.
- **D5 Clinical text rule.** Notes need line breaks and signs such as "BP <90". The text is stored as written, but control
  characters other than line breaks and tabs are refused, and so is anything shaped like an HTML tag (`<` followed by a
  letter, `/`, `!` or `?`). Clients must still render it as text. The body is encrypted at rest.
- **D6 Completion.** Only the responsible professional, only from `IN_PROGRESS`, only with at least one record. One
  conditional update. After completion only amending records can be added. Completing the encounter does not change the
  appointment: the provider still records the outcome there (see section 8).
- **D7 Reads are audited and fail closed.** Opening an encounter, listing its records, and listing "my encounters" each write
  an audit entry (action, actor, encounter id, record count) before the response is returned; if the audit write fails the
  read fails. Content never enters an audit entry, a log line, a notification or an error.
- **D8 The patient's own record.** The booking patient reads the encounters of appointments they booked, including those for
  a dependant while their authority over that dependant is in force; once it ends they lose access to that dependant's
  encounters. A patient cannot write.
- **D9 Uniform "not found".** Any caller who may not know an encounter exists gets 404, the same as for a random id.
- **D10 Idempotency and limits.** Adding a record requires `Idempotency-Key` (a double tap must not write the note twice).
  Writes fall under a strict limit of 30 a minute per user; the two list endpoints and record reads share a lower read limit
  of 60 a minute so a stolen session cannot scrape the history quickly.
- **D11 Minimal responses.** Patient shown by public reference only; no internal ids, no names; provider name as it was when
  the encounter started.
- **D12 No deletion in this slice.** Retention and deletion need an approved schedule (HCP-REG section 9). Until then nothing
  is deleted, and nothing is exported.

## 5. Abuse scenarios and tests

| # | Scenario | Control | Test |
|---|---|---|---|
| E1 | A professional reads or writes in another professional's encounter | D2, D9 | `EncounterSecurityIT.anotherProfessionalCannotReadOrWrite` |
| E2 | A professional opens an encounter for an appointment that is not theirs | D2, D3 | `EncounterStartIT.onlyTheAssignedProviderStarts` |
| E3 | A patient or stranger reads someone else's encounter or records | D8, D9 | `EncounterSecurityIT.aPatientSeesOnlyTheirOwn`, `…aStrangerGetsNotFound` |
| E4 | Facility staff, administrators, verification officers or compliance staff read clinical content | D2 | `EncounterSecurityIT.noStaffRoleReachesClinicalContent` |
| E5 | A suspended or unverified professional keeps access | D2 | `EncounterSecurityIT.aSuspendedProfessionalLosesAccess` |
| E6 | A guardian reads a dependant's record after their authority ended | D8 | `EncounterSecurityIT.aGuardianLosesAccessWhenTheAuthorityEnds` |
| E7 | An encounter started for a pending, cancelled, expired or far-off appointment | D3 | `EncounterStartIT.onlyAConfirmedAppointmentInTheWindow` |
| E8 | Two encounters for one appointment, by racing requests | D3 | `EncounterStartIT.racingStartsGiveOneEncounter` |
| E9 | A record is edited or deleted after signing, even by the database owner | D4 | `ClinicalRecordIT.aSignedRecordCannotBeChanged` |
| E10 | A correction overwrites instead of amending, or amends another encounter's record | D4 | `ClinicalRecordIT.aCorrectionAmendsAndKeepsTheOriginal` |
| E11 | Clinical text stored in plain text, copied between rows, or logged | D5, D7 | `ClinicalRecordIT.theBodyIsEncryptedAtRest`, `…aCiphertextCopiedToAnotherRecordIsNotReadable` |
| E12 | Markup, control characters or oversized text in a record | D5 | `ClinicalRecordIT.hostileTextIsRefused`, `…lengthsAreBounded` |
| E13 | Writing into a completed encounter, or completing an empty one, or completing twice | D6 | `ClinicalRecordIT.completionRules` |
| E14 | A read leaves no trace, or the audit entry holds content | D7 | `EncounterSecurityIT.everyReadIsAudited_andNoContentIsInTheAudit` |
| E15 | A note is written twice by a retry; unknown fields sent (mass assignment) | D10 | `ClinicalRecordIT.aRetryDoesNotWriteTwice`, `…unknownFieldsAreRefused` |
| E16 | Scraping the history with a stolen session | D10 | `EncounterLimitsIT` |
| E17 | Injection in ids, filters, enums and text | D5, parameter binding | `EncounterSecurityIT.hostileInput…` |
| E18 | The encounters role reads other modules' tables | D1 | `DatabaseRoleIsolationTest` |

## 6. Risk rating

Highest in the platform so far (health information; PDPA sensitive data). Residual risk after the controls above: a
verified professional who is the responsible professional can read their own patients' notes for any reason (insider
misuse). The controls are the audit of every read and the care-relationship rule; no alerting exists yet.

## 7. Controls beyond the code

Retention schedule and legal hold (not defined); DPO approval of the data inventory entry for clinical records; alerting on
unusual read volumes; encrypted backups and key rotation for the field key (existing); break-glass procedure for emergencies.

## 8. Not covered

Break-glass and referral access for other professionals; patient-entered data; attachments; prescriptions, orders and
nursing completion notes (next slices); linking encounter completion to the appointment outcome (two modules, two
transactions: needs an event, planned with the nursing slice); retention, deletion and export; alerting.
