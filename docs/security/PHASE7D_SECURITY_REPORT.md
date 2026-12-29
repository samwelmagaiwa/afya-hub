# Phase 7, slice D: security report (result notifications and critical escalation)

Threat model: [PHASE7D_THREAT_MODEL.md](PHASE7D_THREAT_MODEL.md), written before the code. Labels follow the project's
security policy: **verified** (a test ran and passed), **implemented, not tested**, **not implemented**.

**Not ready for real patients:** notifications are in the app only (no SMS, push or call), and the escalation times are
placeholders with no clinical sign-off.

## What was built

A released result is announced to the referring clinician, and to the patient when they may read it. A critical result that
stays unacknowledged is raised again to the clinician and to whoever released it, every 30 minutes, at most 3 times
(`afya.results.*`). Two work-list routes for the clinician. Migration `V31` (`V30` is left for telehealth: merge that first,
or renumber this one). No new right.

## Controls and their evidence

| Control | State | Test |
|---|---|---|
| Patient is not told of a critical result until it is acknowledged; told once after | verified | `LaboratoryIT.aCriticalResultIsAnnouncedToTheClinicianAloneAndEscalatedUntilAcknowledged`, `RadiologyIT` (same name, report) |
| Nothing is announced before a result is released | verified | `LaboratoryIT.anOrdinaryResultIsAnnouncedToBothAndNeverEscalated` |
| Escalation waits for its time, happens once per level, stops at the last level | verified | the laboratory critical test |
| Escalation stops after acknowledgement | verified | the radiology critical test |
| Work list shows only the caller's own referrals; staff, patients and anonymous callers are refused | verified | `LaboratoryIT.theCriticalWorkListShowsOnlyTheCallersOwnReferrals` |
| An entry holds a kind and an id only | implemented | the inbox has no field for anything else (Phase 3 design) |
| Ended guardianship: the account holder is not told | implemented, not tested | same rule as reading; no test ends a guardianship between order and release |
| Recipient account looked up only for an active profile | implemented, not tested | |
| Two servers escalating at once | implemented, not tested | lock and primary key; no concurrent test |
| Delivered outbox rows purged after 30 days; give-up after 10 failures | implemented, not tested | |
| App: an unknown entry kind opens nothing | verified | `diagnostics_test.dart` |
| The work list records each consultation whose results it shows, once per consultation | verified | `LaboratoryIT.theCriticalWorkListRecordsWhoseResultsItShowed`, `RadiologyIT.theCriticalWorkListRecordsWhoseReportsItShowed` |
| The work list is ordered longest waiting first, so a long list never leaves out the most overdue | verified | `LaboratoryIT.theCriticalWorkListShowsTheLongestWaitingFirst`, `RadiologyIT.theCriticalWorkListShowsTheLongestWaitingFirst` |
| Rate limits and the other audit rows | implemented, not tested | |

All SQL uses bound parameters.

## Runs

Mobile: `flutter analyze` clean, `flutter test` 482 passed.

Backend: `./mvnw verify`: 710 tests, all passed. Maven warned that the test JVM took over 30 seconds to exit, as it did in earlier
runs before this slice.

Not run: secret, dependency and static scanners (gitleaks, trivy, semgrep), ZAP, load and penetration tests. The screens were
not viewed on a device.

## Not implemented

SMS, push or telephone notification; a cover clinician who can acknowledge; a report of results still unacknowledged after the
last escalation.
