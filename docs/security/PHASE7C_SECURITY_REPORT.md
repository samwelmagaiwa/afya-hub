# Phase 7, slice C: security report (radiology referrals and reports)

Threat model: [PHASE7C_THREAT_MODEL.md](PHASE7C_THREAT_MODEL.md), written before the code. Labels follow the project's security policy:
**verified** (a test ran and passed), **implemented, not tested**, **not implemented**, **blocked**.

**Not ready for real patients:** nobody is notified of a critical report, there is no screening questionnaire, and the release rules
have no clinical sign-off.

## What was built

An examination list approved by two reviewers, each centre's prices, referral from a consultation, scheduling, recording the
examination, signed reports with corrections as new versions, and acknowledgement of critical reports. Migration `V29`.
**New right:** `IMAGING_ORDER_PLACE` (doctors and dentists). **New database password setting:** `MODULE_DB_PASSWORD_RADIOLOGY`.
No image is stored and no PACS function exists. Booking through appointment slots was not built: the centre sets a time.

## Controls and their evidence

| Control | State | Test (`RadiologyIT`) |
|---|---|---|
| Report only after the examination, only by a doctor of the centre; radiographer neither writes nor reads it | verified | `aReportIsWrittenByTheCentresDoctorAfterTheExamination` |
| Examination not recorded without the screening confirmation; only a radiographer records it | verified | the same |
| Report and study identifier encrypted | verified (not readable in the table) | the same |
| Held critical report is absent for the patient; only the referring clinician releases it | verified | `aCriticalReportWaitsForTheReferrer_andACorrectionNeedsAReason` |
| Corrections need a reason and are new versions | verified | the same |
| Other patients, clinicians and centres see and change nothing; a web address or markup is refused | verified | `nobodyElseSeesOrTouchesTheReferral_andNoWebAddressIsStored` |
| Examination list needs two reviewers; only offered examinations are ordered | verified | `theExaminationListNeedsTwoReviewers_andOnlyOfferedOnesAreOrdered` |
| The module's database role cannot change history; other modules cannot read reports | verified | `DatabaseRoleIsolationTest.radiologyModuleRole_cannotRewriteReportsOrBeReadByOthers` |
| The referring clinician cannot report their own referral | implemented, not tested | no test has one person in both places |
| Finished referrals never push work still to do off the queue | verified | `RadiologyIT.finishedReferralsNeverPushWaitingWorkOffTheQueue` |
| Rate limits; audit rows | implemented, not tested | configuration and calls; no test reads them |

All SQL uses bound parameters.

## Full backend run

`./mvnw verify`, with both slices: 704 tests, all passed.

Not run: secret, dependency and static scanners (gitleaks, trivy, semgrep), ZAP, load and penetration tests.

## Not implemented

- Paging of the work queue: past 200 referrals still to do, the oldest are not listed.
Notification and escalation of critical findings, screening questionnaire, appointment booking, web and mobile screens, payment,
second reading, transfer of images between providers.
