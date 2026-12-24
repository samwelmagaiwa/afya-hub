# Phase 6, slice C: security report (pharmacy orders, reservation and delivery)

Threat model: [PHASE6C_THREAT_MODEL.md](PHASE6C_THREAT_MODEL.md), written before the code. Labels follow the project's security policy:
**verified** (a test ran and passed), **implemented, not tested**, **not implemented**, **blocked**.

## What was built

Ten endpoints (tag *Pharmacy orders*): a patient places, follows, confirms and cancels an order; a pharmacist at that pharmacy lists,
opens, answers, marks ready and hands over. Migration `V27`. No new right or database role. **Changed behaviour:** medicine availability
no longer counts held packs, and a pharmacy may now declare `HOME_VISIT`, meaning it delivers.

**Online payment is not implemented.** Money is paid to the pharmacy at handover. Paying through the platform needs the owner's
decisions on the payee, fee and refunds.

## Controls and their evidence

| Control | State | Test (`OrderIT`) |
|---|---|---|
| Only the order's patient and that pharmacy's pharmacists see or act; others get 404 | verified | `anOrderIsSeenOnlyByItsPatientAndItsPharmacy` |
| Prescription medicines need the patient's own open share and a recorded dispensing | verified | `aPrescriptionMedicineNeedsAPrescriptionAndADispensing` |
| One open order for each prescription share | verified | the same |
| A refused prescription line does not block the other lines | verified | `refusedPrescriptionLinesDoNotBlockTheRestOfTheOrder` |
| Held stock cannot be taken twice; cancelling releases it | verified | `stockHeldForOneOrderCannotBeTakenByAnother_untilItIsReleased`, `twoConfirmationsAtOnce_holdTheLastPackOnce` |
| Unanswered orders lapse and held stock expires | verified | `anUnansweredOrderLapses_andAHeldOneExpiresAndReleasesItsStock` |
| At most 5 open orders, however many were cancelled | verified | `aPersonHasAtMostFiveOpenOrders_...`, `cancelledOrdersDoNotHideOpenOnesFromTheLimit` |
| Code: stored encrypted, shown to the patient only, five wrong tries close it | verified | `anOrderIsPlacedAcceptedConfirmedAndHandedOver`, `fiveWrongCodesCloseTheHandover_evenToTheRightOne` |
| Recalled batch not handed over | verified | `aBatchRecalledAfterItWasHeldIsNotHandedOver` |
| Delivery address encrypted; not returned once the order is over | verified | `aDeliveryAddressIsEncryptedAndGoneOnceTheOrderIsOver` |
| Replay places one order; bounded input; unknown fields refused | verified | `aPersonHasAtMostFiveOpenOrders_...`, `theOrderIsChecked` |
| History cannot be deleted by the module role | verified | `DatabaseRoleIsolationTest.pharmacyModuleRole_cannotRewriteTheCatalogueRecallsOrStockHistory` |
| Expired or withdrawn stock refused at handover | implemented, not tested | only the recall path has a test |
| Rate limits; audit rows | implemented, not tested | configuration and calls; no test reads them |

All SQL uses bound parameters.

## Full backend run

`./mvnw verify` on this branch with `master` merged in (9730d00): 691 tests, all passed.

## Not implemented

Online payment, refunds and delivery fees; substitution; courier tracking; notifications; ordering for a dependant; mobile and web
screens.

## Remaining risks (owner: product, pharmacy regulation; review before the pharmacy pilot)

The accepted limits in section 7 of the threat model. The most significant: whether pharmacies may deliver is not confirmed with the
regulator; a prescription line is free text, so only the pharmacist checks that what is ordered matches what was prescribed; the
encrypted delivery address is kept after the order ends (no retention job yet).

## Not run

Dependency and container scans (Trivy), Semgrep, Gitleaks, ZAP, load and penetration tests.
