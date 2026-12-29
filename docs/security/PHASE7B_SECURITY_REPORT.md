# Phase 7, slice B: security report (laboratory referrals and results)

Threat model: [PHASE7B_THREAT_MODEL.md](PHASE7B_THREAT_MODEL.md), written before the code. Labels follow the project's security policy:
**verified** (a test ran and passed), **implemented, not tested**, **not implemented**, **blocked**.

**Not ready for real patients:** nobody is notified of a critical result, and the release rules have no clinical sign-off.

## What was built

A test list approved by two reviewers, each laboratory's prices, referral from a consultation, specimen collection, receipt and
rejection, results entered by one person and authorised by another, corrections as new versions, and acknowledgement of critical
results. Migration `V28`. **New right:** `LAB_ORDER_PLACE` (doctors and dentists). **New database password setting:**
`MODULE_DB_PASSWORD_LABORATORY`, which every deployment must set before upgrading.

## A defect found and fixed

No laboratory practitioner or technician could ever be registered: the authority code `HEALTH_LABORATORY_COUNCIL` is 25 characters
and two columns in `V5` allowed 24, so the registry lookup answered `500`. `V28` widens both columns. It has been on `master` since
Phase 1.

## Controls and their evidence

| Control | State | Test (`LaboratoryIT`) |
|---|---|---|
| Released only after a second person authorises; technician cannot authorise | verified | `aResultIsReleasedOnlyAfterASecondPersonAuthorisesIt` |
| The enterer cannot authorise their own result | verified | `whoeverEnteredAResultCannotAuthoriseIt` |
| Held critical result looks to the patient like one not ready; only the referring clinician releases it | verified | `aCriticalResultReachesThePatientOnlyAfterTheClinicianHasSeenIt` |
| Corrections are new versions with a reason; the old stands until the new is authorised | verified | `aCorrectionIsANewVersion_...` |
| Other patients, clinicians, laboratories and anonymous callers see and change nothing | verified | `nobodyElseSeesOrTouchesTheReferral` |
| Laboratory view carries the Patient ID, no name | verified | `aResultIsReleasedOnlyAfterASecondPersonAuthorisesIt` |
| No result without a received specimen; rejected specimens are collected again; markup refused | verified | `aRejectedSpecimenIsCollectedAgain_andNoResultComesWithoutOne` |
| Test list needs two reviewers; only approved, offered tests can be ordered | verified | `theTestListNeedsTwoReviewers_...` |
| Result values encrypted and bound to their row | verified (not readable in the table) | `aResultIsReleasedOnlyAfterASecondPersonAuthorisesIt` |
| The module's database role cannot change history; other modules cannot read results | verified | `DatabaseRoleIsolationTest.laboratoryModuleRole_cannotRewriteResultsOrBeReadByOthers` |
| Finished referrals never push work still to do off the queue | verified | `LaboratoryIT.finishedReferralsNeverPushWaitingWorkOffTheQueue` |
| Rate limits; audit rows | implemented, not tested | configuration and calls; no test reads them |
| Bounds under concurrent requests (versions, referral limit) | implemented, not tested | advisory locks |

All SQL uses bound parameters.

## Full backend run

`./mvnw verify` with this slice: 699 tests, one failure (`RescheduleIT`, a notification test). It passes alone. The relay delivers the
oldest 100 pending events per call and the new tests leave more behind, so the appointment test base now clears the backlog before
each test. The full run that follows that change is recorded in [PHASE7C_SECURITY_REPORT.md](PHASE7C_SECURITY_REPORT.md).

## Not implemented

- Paging of the work queue: past 200 referrals still to do, the oldest are not listed.
- Notification and timed escalation of critical results. A held result waits until the clinician opens the consultation.
- A list for a clinician of critical results waiting across consultations.
- Web and mobile screens, payment, analyser integration, self-ordered tests, home collection.

## Decisions needed from the owner

Who may authorise when a laboratory has one practitioner; who may acknowledge when the referring clinician cannot; when patients see
results; the test list itself; retention.
