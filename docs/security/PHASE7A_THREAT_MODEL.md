# Phase 7, slice A: threat model (follow-up and care episodes)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Builds on [PHASE4A_THREAT_MODEL.md](PHASE4A_THREAT_MODEL.md) and
[PHASE4C_THREAT_MODEL.md](PHASE4C_THREAT_MODEL.md), whose decisions on encounters, care relationships, encryption and audit still
apply. Sources: clinical specification section 15 ("an encounter may open or update a care episode; the responsible clinician defines
follow-up date, channel, questionnaire, expected outcome and escalation thresholds; patient-reported symptoms are not automatically a
diagnosis; red-flag responses route to clinician review or emergency guidance based on clinically approved protocols"), business rule 9
("patient follow-up is linked to a care episode and its access is restricted to authorised participants"), the endpoint list
(`POST /care-episodes/{id}/follow-ups`, `POST /follow-ups/{id}/responses`), and the Phase 7 entry "follow-up first (P1)".

## 1. Scope

The clinician who is responsible for an encounter opens a care episode for it, schedules follow-ups in the episode (a date and a short
questionnaire with the clinician's own red-flag thresholds), and later reviews the responses. The patient (the booker, for themselves or a
dependant) answers a follow-up once, inside a window. A response that crosses a threshold is marked *needs review* and the patient is told
to seek care through the static emergency content; it is never called a diagnosis.

Out of scope for this slice: sending reminders (a reminder is a notification kind and an outbox relay, added with the notification
work below), phone or SMS channels (only `IN_APP`), free-text analysis of any kind (no symptom is ever inferred from free text),
clinically approved protocol content (thresholds are the clinician's, not the platform's), break-glass access and referral access.

## 2. Assets and data

| Data | Sensitivity | Where |
|---|---|---|
| Episode title (what is being followed) | Highest: names a condition | `followup.care_episodes.title_enc`, encrypted, per-row context |
| Questions and thresholds | High | `followup.follow_ups.questions_enc`, encrypted |
| Answers | Highest: symptoms | `followup.follow_up_responses.answers_enc`, encrypted |
| Review note | Highest | `followup.follow_up_reviews.note_enc`, encrypted |
| Who, when, state, red-flag yes/no | High | plain columns (ids, public id, times, a boolean) |

## 3. Entry points

`POST /api/v1/encounters/{id}/care-episode`, `GET /api/v1/encounters/{id}/care-episode`, `GET /api/v1/care-episodes/{id}`,
`POST /api/v1/care-episodes/{id}/follow-ups`, `POST /api/v1/care-episodes/{id}/closure`, `GET /api/v1/follow-ups/{id}`,
`POST /api/v1/follow-ups/{id}/cancellation`, `POST /api/v1/follow-ups/{id}/responses`, `POST /api/v1/follow-ups/{id}/review`,
`GET /api/v1/patients/me/follow-ups`, `GET /api/v1/professionals/me/follow-ups`. Internally the module asks the encounters module,
through the existing `EncounterDirectory` port, whether the caller has a care relationship with the encounter.

## 4. Decisions

- **F1 Who may write.** Only a verified, current professional whose profession holds the new permission `FOLLOW_UP_MANAGE` (doctor,
  dentist, nurse, midwife, physiotherapist: the professions that document encounters) and who is the encounter's responsible
  professional. The check is repeated on every write, so a suspended professional loses access at once. Everyone else, including every
  staff and platform role and every other professional, is refused (403 without the right, 404 without the relationship).
- **F2 Only the booker answers.** The patient who booked the encounter (for themselves, or for a dependant whose authority is in force)
  may answer, through `FOLLOW_UP_RESPOND_OWN`. A dependant's answers are therefore given by the guardian, as with prescriptions. The
  patient id is never accepted from the request.
- **F3 Nothing is accepted that the server decides.** No patient, professional, facility, status, red-flag value, time of response or
  question id is accepted in any body, and a body with a field the API does not define is refused (400). Question ids are assigned by the server (`q1`, `q2`, ...). A response names an id and an answer.
- **F4 The red flag is computed on the server** from the clinician's thresholds and the answers, never taken from the client. A
  `YES_NO` question may flag on `YES` or on `NO`; a `SCALE_0_10` question may flag at or above a value; a `SHORT_TEXT` question can
  never flag (the platform does not read free text). A response with at least one flag is stored with `red_flag = true`; the status
  shown is `NEEDS_REVIEW`. The patient is told only that the clinician will look at it and to use the emergency content if unwell; the
  thresholds are not shown to the patient, so an answer cannot be shaped to a known line.
- **F5 Bounded and plain.** One to ten questions of 3 to 200 characters, one to ten follow-ups per episode, a title of 3 to 100
  characters, review notes up to 500, a short-text answer up to 300, an episode per encounter (a unique index). Every text goes through
  `PlainText.checkClinical`. Types and answers are closed sets. Unknown or repeated question ids, a missing answer to a `YES_NO` or
  `SCALE_0_10` question, an answer of the wrong type, and a scale outside 0 to 10 are refused with 422.
- **F6 Time.** A follow-up is due at least one hour and at most 180 days from now. The patient may answer from the due time until
  seven days after it (the window is a proposal for clinical governance); before it the request is refused, after it the follow-up
  is `MISSED` and cannot be answered. Status is derived from facts and the clock, never stored: `CANCELLED`, `REVIEWED`, `NEEDS_REVIEW`,
  `RESPONDED`, `MISSED`, `DUE`, `SCHEDULED`.
- **F7 Once, append-only.** A response, a cancellation, a review and a closure are facts in their own tables with the key of the thing
  they belong to as primary key, so a second one is refused by the database even if two requests race. The tables refuse `UPDATE` and
  `DELETE` (a trigger) and the module's role has those rights revoked. A follow-up cannot be changed after it is created; to change it,
  cancel and schedule another.
- **F8 Idempotency.** Opening an episode is unique per encounter. Scheduling a follow-up requires an `Idempotency-Key`; the same key
  with another body is 422 and the same key with the same body returns the first follow-up.
- **F9 Reading is purposeful and audited.** The responsible professional reads their own episodes and follow-ups; the booker reads
  their own follow-ups and, when the follow-up is due or later, the questions (without thresholds) and their own answers. Nobody else
  can: 404. Every read of an episode, follow-up, response or list writes an audit entry before the content is returned; if it cannot be
  written, the read fails. Entries carry ids and counts, never a title, question, answer or note.
- **F10 No enumeration.** Ids are random UUIDs; a wrong id, a stranger's id and a deleted-looking id all answer 404 with the same
  body. List endpoints return only the caller's own rows and are bounded (1 to 100). Status filters are closed sets.
- **F11 Dependants.** A guardian's list includes a dependant's follow-ups only while the guardian's authority is in force (same check
  as prescriptions). When authority ends, the rows stay with the dependant and the guardian no longer sees them.
- **F12 Rate limits.** Writes use the strict write bucket (10 a minute); reads of follow-ups and episodes use the strict read bucket (60 a
  minute), like other clinical history.
- **F13 Errors.** Problem responses carry no stack, no SQL, no id of another record and no personal data; a rule violation names the
  rule in plain words.
- **F14 SQL.** All SQL is bound parameters in a repository on the module's own role. No query is built from a request value. Status
  filters are decided in code from a closed set, not spliced into SQL.

## 5. Abuse scenarios and the planned test for each

| # | Scenario | Control | Test |
|---|---|---|---|
| X1 | A patient, nurse of another clinic or another doctor schedules a follow-up in someone's episode | F1 | only the responsible professional writes; others 403 or 404; count unchanged |
| X2 | A patient answers a follow-up about someone else's encounter | F2, F10 | stranger 404; no row written |
| X3 | Answering before the due time, after the window, or twice | F6, F7 | 422 before and after; second answer refused; one row |
| X4 | The client sends `redFlag: true`, a status, a patient id or a question id of its own | F3, F4 | unknown fields refused (400); flag follows answers |
| X5 | A scale answer of 11, -1 or `abc`; a `YES_NO` answer of `MAYBE`; a missing answer; a repeated id | F5 | 422 for each, nothing stored |
| X6 | Script, control characters or very long text in a title, question, answer or note | F5 | refused; nothing stored |
| X7 | A thousand follow-ups or questions in one request | F5 | 422 at the limits |
| X8 | Two racing responses, reviews or closures | F7 | exactly one succeeds |
| X9 | A retried schedule request after a lost answer | F8 | same key returns the first; a different body is 422 |
| X10 | A suspended doctor keeps writing | F1 | 403 after suspension |
| X11 | The patient reads the clinician's thresholds or the review note | F4, F9 | not in the patient's body |
| X12 | A guardian reads a dependant's follow-ups after authority ended | F11 | not listed, 404 |
| X13 | SQL in a status filter, a title or an answer | F14 | closed set 422; text stored as text, tables intact |
| X14 | Reading leaves no trace | F9 | audit has an entry per read, without content |
| X15 | A database role tries to change a response | F7 | trigger refuses UPDATE and DELETE |

## 6. Residual risks

- Thresholds are the clinician's judgment; the platform cannot tell a safe threshold from an unsafe one. Clinical governance must approve
  default questionnaires before any is offered as a template (none ships in this slice).
- A red flag the clinician never opens is not escalated by the platform: reminders and escalation to a second reviewer need the
  notification work and a staffed process.
- The patient can answer untruthfully or give a wrong answer by mistake; there is no way to edit an answer (by design, for evidence).
  A mistaken answer can be explained to the clinician in the visit that follows.
- The response window and the one-hour minimum are proposals for governance.
