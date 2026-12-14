# Phase 4, slice B: threat model (nursing procedures)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Builds on [PHASE4A_THREAT_MODEL.md](PHASE4A_THREAT_MODEL.md),
whose decisions D1 to D12 still apply. Sources: PRD section 10 (nursing service configuration, equipment responsibility,
"a qualified nurse must perform the required checks and may decline or escalate an unsafe request"), clinical
specification section 7 (controlled service definitions before publication), EPIC-09 (procedure catalogue, item
responsibility, completion note).

## 1. Scope

1. **A catalogue of nursing procedures.** A definition holds what the specifications require: who may perform it, the
   delivery modes, whether a prescription or referral is needed, prerequisites, exclusions, escalation instructions,
   infection prevention, waste and sharps disposal, post-procedure instructions, expected duration, and the list of
   equipment, consumables and medicines with who supplies each. Versions are immutable once published; a change is a new
   version. Publishing needs a second person (the author cannot approve). The platform holds the mechanism, not the
   clinical content: no definition is seeded, clinical governance writes them.
2. **A procedure record in an encounter.** The responsible nurse or midwife records the outcome of one procedure:
   `PERFORMED`, `DECLINED` or `ESCALATED`, with the pre-procedure checks, a note, and (for performed) confirmation of
   waste disposal and post-procedure instructions. Records are signed and immutable.
3. **Completing the consultation completes the appointment** (closes the gap noted in slice A).

Out of scope: linking a bookable slot to a catalogue procedure, the price components and total cost (Phase 5), service
areas, supply-chain or stock of consumables, procedure templates rendered per procedure (the template is stored as text),
physiotherapy, doctor-only procedures, prescriptions, "arrived" and "in progress" visit steps.

## 2. Assets and data

| Data | Sensitivity | Where |
|---|---|---|
| Procedure definitions | Medium: clinical safety content; wrong content can harm | `nursing.procedure_definitions` and `procedure_items`; public once published |
| Procedure record note | Highest: health information | `nursing.procedure_records`, encrypted field, context bound to the record id |
| Checks and outcome of a procedure | High | same table |
| Who approved a definition | Evidence | definition row and audit |

## 3. Trust boundaries and entry points

Authoring (platform clinical reviewers only): `POST/GET /api/v1/admin/nursing-procedures`, `GET/PUT .../{id}`,
`POST .../{id}/approval`, `POST .../{id}/retirement`. Public to any signed-in person: `GET /api/v1/nursing/procedures`,
`GET /api/v1/nursing/procedures/{code}`. Clinical: `POST/GET /api/v1/encounters/{encounterId}/nursing-procedures`.
Internal: the nursing module reads an encounter through a port implemented by the encounters module; the encounters
module marks the appointment completed through a port implemented by the appointment module.

## 4. Decisions

- **D1 Two permissions, two people.** `SERVICE_CATALOGUE_AUTHOR` and `SERVICE_CATALOGUE_APPROVE` are held by the clinical
  reviewer role only (platform role, second factor required). The approver must be a different user from the author.
  Nobody else, including administrators and verification officers, can author or approve.
- **D2 Published content is immutable.** Only a draft can be changed (by its author). Once published, the database refuses a
  change to the content or the items (trigger); only the status and retirement fields may move. A change is a new draft
  with the next version number. At most one published version per code (partial unique index); approving a new version
  retires the previous one in the same transaction.
- **D3 Definitions must be complete to be approved.** Escalation instructions, infection prevention, waste disposal and
  post-procedure instructions are required and non-empty; at least one authorised profession (`NURSE`, `MIDWIFE`) and one
  delivery mode; a prescription-only medicine supplied by the patient is only allowed when the procedure requires a
  prescription (PRD section 10: patient-supplied items must be explicitly listed and prescribed). Text uses the clinical
  text rule (no markup, no control characters), with length bounds. The platform checks completeness, not clinical
  correctness: that is the reviewers' job and is why two people are needed.
- **D4 Recording needs the whole picture.** The caller must be the encounter's responsible professional, verified and
  current, hold `NURSING_PROCEDURE_PERFORM`, and have a profession the definition authorises. The encounter must be in
  progress, for the nursing family, in a mode the definition allows. The definition must be published now; the record
  stores the code and version it was done under.
- **D5 A procedure is only recorded as performed when the checks say so.** `PERFORMED` requires: suitability checked,
  equipment and consumables checked, prescription or referral verified (if the definition requires one), patient-supplied
  items verified (if any), waste disposed of as defined, post-procedure instructions given. If any is false the
  server answers 422 and says to record `DECLINED` or `ESCALATED`. `DECLINED` and `ESCALATED` need a reason in the note.
  The checks are the nurse's attestation; the platform cannot see the room.
- **D6 Records are signed and immutable**, as in slice A: trigger on update and delete, no delete right for the module
  role, text encrypted with a per-record context. One `PERFORMED` record per procedure code per encounter (partial unique
  index); `Idempotency-Key` required.
- **D7 Reads follow slice A.** The responsible professional and the patient (or guardian while authority is in force) read
  the records of an encounter; everyone else gets 404; every read is audited before content is returned and fails if the
  audit cannot be written. The decision about who may read an encounter stays in the encounters module (one place).
- **D8 Public catalogue shows published content only**, and no author or approver identity. Drafts and retired versions are
  visible only to reviewers.
- **D9 Appointment completion.** Completing an encounter first marks its appointment `COMPLETED` (from `CONFIRMED` or
  `CHECKED_IN`, ignoring the start time, because the consultation took place), then completes the encounter. The first step
  is idempotent, so a failure between the two heals on retry. An appointment that was cancelled or expired meanwhile is
  left as it is, and the audit entry says so. The provider's own outcome call afterwards is refused (already completed).
- **D10 Limits.** Catalogue changes fall under the admin write limit (30 a minute); encounter writes and reads under the
  slice A limits.

## 5. Abuse scenarios and tests

| # | Scenario | Control | Test |
|---|---|---|---|
| P1 | A non-reviewer (admin, officer, professional, patient) authors, edits, approves or reads drafts | D1 | `ProcedureCatalogueIT.onlyClinicalReviewersAuthorOrApprove` |
| P2 | An author approves their own draft | D1 | `ProcedureCatalogueIT.theAuthorCannotApproveTheirOwnDraft` |
| P3 | A published definition or its items are changed, even by the database owner | D2 | `ProcedureCatalogueIT.aPublishedDefinitionCannotBeChanged` |
| P4 | An incomplete, oversized or hostile definition is approved; unknown fields; unprescribed patient-supplied medicine | D3 | `ProcedureCatalogueIT.aDefinitionMustBeCompleteAndPlain` |
| P5 | Two versions of one code published, by racing approvals | D2 | `ProcedureCatalogueIT.racingApprovalsLeaveOnePublishedVersion` |
| P6 | Drafts or retired versions shown to the public; author identity exposed | D8 | `ProcedureCatalogueIT.thePublicSeesPublishedContentOnly` |
| P7 | A new version silently replaces the old one for records already made | D2, D4 | `NursingRecordIT.aNewVersionRetiresTheOldOne_andOldRecordsKeepTheirVersion` |
| R1 | A non-nurse, a doctor, another nurse or a suspended nurse records a procedure | D4 | `NursingRecordIT.onlyTheResponsibleNurseRecords` |
| R2 | A procedure recorded in a completed encounter, a wrong mode, a retired or unpublished definition, or a profession not authorised | D4 | `NursingRecordIT.theEncounterAndTheDefinitionMustFit` |
| R3 | `PERFORMED` without the checks | D5 | `NursingRecordIT.performedNeedsEveryApplicableCheck` |
| R4 | Declining or escalating without a reason; declining recorded as performed | D5 | `NursingRecordIT.decliningAndEscalatingNeedAReason` |
| R5 | A record is edited or deleted; the note stored in plain text or copied between rows | D6 | `NursingRecordIT.aRecordIsSignedAndEncrypted` |
| R6 | A retry or a second `PERFORMED` for the same procedure | D6 | `NursingRecordIT.aRetryAndADuplicateAreRefused` |
| R7 | A stranger, another professional or a staff role reads the records; reads are not audited | D7 | `NursingRecordIT.readsFollowTheEncounter_andAreAudited` |
| R8 | Hostile text, unknown fields, wrong types | D3, D6 | `NursingRecordIT.hostileInputIsRefused` |
| O1 | Completing the encounter leaves the appointment unfinished, or completes a cancelled one | D9 | `EncounterOutcomeIT` |
| O2 | The new routes allow anonymous access or are missing from the API document | D1, D8 | `EndpointHardeningIT`, `OpenApiDocumentTest`, `NursingRecordIT.everyRouteRefusesAnonymous…` |
| O3 | The nursing role reads other modules' tables | module role | `DatabaseRoleIsolationTest` |
| O4 | Bulk copying of the catalogue, or flooding catalogue writes | D10 | `NursingLimitsIT` |

## 6. Risk rating

Definitions: high (a wrong published definition is a patient-safety risk and is read by every nurse). Records: highest, as
in slice A. Residual: the platform enforces completeness and two-person approval, not clinical correctness; the checks on a
procedure are attestations by the nurse.

## 7. Controls beyond the code

Clinical governance names the reviewers and signs off each definition (HCP-CLIN-002 section 7); at least two reviewers must
exist before anything can be published; a procedure is not offered to patients until the first definition is published.

## 8. Not covered

Linking slots or bookings to a procedure (so the patient sees who supplies what at booking time), pricing, stock, service
areas, rendering the documentation template, break-glass or referral access, attachments, retention and deletion.
