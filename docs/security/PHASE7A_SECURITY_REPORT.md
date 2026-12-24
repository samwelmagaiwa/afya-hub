# Phase 7, slice A: follow-up after a visit. Security report

Status: 2026-12-24. Threat model: [PHASE7A_THREAT_MODEL.md](PHASE7A_THREAT_MODEL.md) (written before the code). Scope: care episodes,
scheduled follow-ups with questions, the patient's answers, the clinician's review. Backend only; no phone screens yet; no
reminders or notifications.

## What was run, and the result

| Check | Result |
|---|---|
| `FollowUpIT` (11 tests) | passed |
| `FollowUpSecurityIT` (10 tests) | passed |
| `DatabaseRoleIsolationTest` (15, with a new test for the `afya_m_followup` role) | passed |
| `OpenApiDocumentTest`, `ArchitectureTest`, `ArchitectureRulesCatchViolationsTest`, access-matrix tests | passed |
| Whole backend suite (`./mvnw -o test`): 608 tests | 0 failures, 0 errors, build success |

The first run of the two new integration classes had 5 failures. All five were mistakes in the tests, not in the product: four counted
rows across the whole table, so rows made by other tests in the same run broke "nothing was written" checks; one booked two
consultations on the same doctor's slot and hit the no-overlap constraint. The counts are now scoped to the rows the test made, and the
second consultation uses another doctor. No product code changed to make them pass.

Not run: trivy, semgrep, ZAP, a penetration test, or any load test. This report does not claim the system cannot be attacked.

## Threats and the test that shows each control

| # | Threat | Control | Test |
|---|---|---|---|
| X1 | Patient, another doctor or another clinic's nurse writes in someone's episode | only the responsible professional of the encounter; no right is 403, no relationship is 404 | `FollowUpSecurityIT.onlyTheResponsibleProfessionalWrites` (counts scoped to the follow-up) |
| X2 | Answering someone else's follow-up | only the booker (or a guardian with current authority); a stranger gets 404, other roles 403; no row written | `onlyTheBookerAnswers`, `aGuardianSeesADependantsFollowUpsOnlyWhileTheirAuthorityHolds` |
| X3 | Answer before due, after the window, twice | 422; one row (primary key plus a conditional insert) | `FollowUpIT.timeRules_beforeDue_afterTheWindow_andOnlyOnce` |
| X4 | Client sets the red flag, status or ids | unknown fields are `400`; the flag is computed on the server | `FollowUpIT.theClientCannotSetTheFlagOrAnythingElseTheServerDecides` |
| X5, X6, X7 | Bad answers, script or control characters, too many items | closed sets, ranges, text checked as plain text, counts capped; nothing stored | `badAnswersAreRefused_andNothingIsStored`, `questionsAreChecked`, `theDueTimeIsBounded`, `anEpisodeHoldsAtMostTenFollowUps`, `titlesAndNotesArePlainText` |
| X8 | Racing answers, reviews, closures | one succeeds | `racingAnswersAndReviewsLeaveOne` |
| X9 | Retried schedule request | `Idempotency-Key` required; same body returns the first, another body is 422 | `scheduling_isIdempotent_andNeedsAKey` |
| X10 | Suspended doctor keeps writing | 403 on every write and the list; the patient keeps reading their own | `aSuspendedDoctorLosesAccess` |
| X11 | Patient sees thresholds or the review note | not in the patient's body | `theHappyPath_andAFlaggedAnswerNeedsReview` |
| X12 | Guardian after authority ended | not listed, 404 | `aGuardianSeesADependantsFollowUpsOnlyWhileTheirAuthorityHolds`, `theListsAreIsolated` |
| X13 | SQL in a filter, title or answer | bound parameters only (the repository joins constant fragments, never input); status filter is a closed set | `titlesAndNotesArePlainText`, `statusFiltersAreAClosedSet`; review of `JdbcFollowUpRepository` |
| X14 | Reads leave no trace, or traces hold content | one audit row per read; no title, question, answer or note in any audit row | `readsFollowTheRelationship_andAreAudited_withoutContent` |
| X15 | A database role rewrites history | triggers refuse UPDATE and DELETE; the role has no UPDATE, DELETE or TRUNCATE | `theThingsAreAppendOnly`, `DatabaseRoleIsolationTest.followUpModuleRole_…` |
| — | Content readable in the database | titles, questions, answers and notes are encrypted per row (context carries the row id) | `whatIsStoredIsEncrypted` |
| — | Anonymous callers | every route answers 401 | `everyRouteRefusesAnonymousCallers` |
| — | Flooding | 10 writes and 60 reads a minute per caller on the follow-up routes | rate-limit configuration; not load tested |

## Changes outside the new module

- `Permission` and `AccessMatrix`: two new rights (`FOLLOW_UP_MANAGE`, `FOLLOW_UP_RESPOND_OWN`), no new role; matrix document regenerated.
- The `followup` module database role and its password variable (`MODULE_DB_PASSWORD_FOLLOWUP`) added to `application.yml` and
  `backend-api/.env.example`. The dev compose file, its `.env.example` and the PostgreSQL init script already had it, so they are unchanged.
- `V24__followup.sql`: seven tables, append-only triggers, REVOKEs.
- `openapi-v1.yaml` and `docs/api/CHANGELOG.md`.

## Known risks and what is left

1. **Thresholds are the clinician's judgment.** The platform cannot tell a safe threshold from an unsafe one. No default questionnaire ships;
   clinical governance must approve any before it is offered as a template.
2. **An unread red flag is not escalated.** There are no reminders, no second reviewer and no notification kind for follow-ups in this
   slice. A flagged answer is visible only when the clinician opens the list. This needs the notification work and a staffed process
   before the feature is relied on clinically.
3. **Answers cannot be edited** (deliberate, for evidence). A mistaken answer has to be explained at the next visit.
4. The response window (due time to 7 days after) and the one-hour minimum lead are proposals for governance.
5. **Reads are audited, but nobody reviews the audit** automatically.
6. **Notification and SMS delivery, telehealth and pharmacy** are not part of this slice.
7. The new role isolation test and the integration tests ran against throwaway containers, not against a shared environment.
8. No phone screens exist yet, so nothing here has been used from the mobile app.
