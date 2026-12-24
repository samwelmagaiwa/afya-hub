# Phase 6, slice B: security report (medicine catalogue, pharmacy stock and medicine search)

Threat model: [PHASE6B_THREAT_MODEL.md](PHASE6B_THREAT_MODEL.md), written before the code. Labels follow the project's security policy:
**verified** (a test ran and passed), **implemented, not tested**, **not implemented**, **blocked**.

## What was built

Nine endpoints (tag *Medicines*): clinical reviewers add, approve, withdraw and recall; a verified pharmacy's members state and read
their stock; anyone signed in searches medicines and sees nearby pharmacies that say they have one. Migration `V26`. One patient mobile
screen (find a medicine). No new right or database role. **Changed behaviour of slice A:** a dispensing naming a recalled batch is refused.

## Controls and their evidence

| Control | State | Test (`MedicineIT` unless named) |
|---|---|---|
| Two different reviewers for a catalogue entry; platform rights only | verified | `aCatalogueEntryNeedsTwoReviewers`, `onlyReviewersManageTheCatalogue` |
| Reviewer rights need a second factor | verified | `aReviewerWithoutASecondFactorHasNoCatalogueRights` |
| Controlled products never searched, shown or stocked | verified | `aControlledProductIsNeverOffered` |
| Only the verified pharmacy's members read or write its stock; others get 404 | verified | `onlyTheVerifiedPharmacysMembersTouchItsStock` |
| Bounded, checked input; unknown fields refused | verified | `stockInputIsChecked` |
| Search text only ever text (`LIKE` characters, SQL, control characters); NaN and out-of-range positions refused | verified | `searchTextIsOnlyEverText`, `searchShowsWhoHasItWithoutQuantityOrBatch` |
| No quantity or batch in search results; nearby only | verified | `searchShowsWhoHasItWithoutQuantityOrBatch` |
| Old statements marked, then dropped; expired batches not offered | verified | `anOldStatementIsMarkedAndThenDropped`, `anExpiredBatchIsNotOffered` |
| Recalled batch not offered, restocked or dispensed, however the number is typed | verified | `aRecalledBatchIsNotOfferedRestockedOrDispensed` |
| Withdrawn product disappears and is flagged to the pharmacy | verified | `aWithdrawnProductDisappears` |
| Catalogue, recall and stock history cannot be rewritten by the module role | verified | `DatabaseRoleIsolationTest.pharmacyModuleRole_cannotRewriteTheCatalogueRecallsOrStockHistory` |
| What was searched for is not audited | verified | `searchTextIsOnlyEverText` |
| Mobile: typed text not learned by the keyboard; position sent only on request | verified | `mobile/test/features/pharmacy_test.dart` |
| Rate limits on search and stock writes | implemented, not tested | configuration in `application.yml`; the filter itself has its own tests |
| Audit rows for stock writes, recalls and withdrawals | implemented, not tested | only the approval's audit row is read by a test |

All SQL uses bound parameters.

## Found and fixed while re-checking the code against the threat model

A recall was first matched on the batch number as typed, so a recalled `AB-123` entered as `ab123` could still be dispensed. Batch
numbers are now compared on letters and digits only (verified). Control characters in the search text would have reached the database;
they are now refused first (verified).

## Full backend run

`./mvnw verify` on this branch: 677 tests, all passed. The batch-number and input fixes above were made after that run started, so
the affected tests were run again: 86 passed (all pharmacy and medicine tests, API document, endpoint hardening, database roles,
rights matrix and architecture). Mobile: `flutter analyze --fatal-infos` clean and 364 tests passed.

## Not implemented

Orders, reservation, payment and delivery (slice C); controlled medicines; a regulator's product register or price rule; bulk stock
upload; a web screen for reviewers or for keeping stock (API only).

## Remaining risks (owner: product and clinical safety; review before the pharmacy pilot)

The accepted limits in section 7 of the threat model. The most significant: stock is only what a pharmacy says it has. A recall matched
on the batch number alone can also block an unrelated medicine that happens to carry the same number. Availability considers the 200
nearest verified pharmacies only.

## Not run

Dependency and container scans (Trivy), Semgrep, Gitleaks, ZAP, load and penetration tests. The mobile screen was not viewed on a device.
