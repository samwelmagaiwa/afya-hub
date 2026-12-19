# Phase 5, slice C: security report

Scope: payouts to professionals. A professional sets one mobile-money number (a change waits 48 hours), asks to withdraw money
that is at least 7 days past the completed visit, a support agent reviews, a different platform administrator approves, and the
payout goes to the provider and is closed by the provider's confirmed callback. Threat model:
[PHASE5C_THREAT_MODEL.md](PHASE5C_THREAT_MODEL.md). Risk level: High (money going out).

Status words: **Verified and passing** (a test that ran), **Implemented but not tested**, **Not implemented**,
**Blocked** (cannot be done here).

## Scenarios

| # | Scenario | Status | Evidence |
|---|---|---|---|
| Q1 | Parallel requests spend one balance twice; amounts below minimum, above cap, zero, negative, fractional, wrong types | Verified and passing | `PayoutRequestIT.parallelRequestsCannotSpendTheBalanceTwice` (8 parallel requests, one created; 6 parallel retries with one key, one payout), `hostileRequestsAreRefused`, `aRequestIsRecordedOnceAndRepeatsReturnTheSame`, `moneyStillInHoldCannotBeAskedFor` |
| Q2 | Money in hold, from visits not completed, disputed or refunded is paid | Verified and passing | `PayoutBalanceIT.onlyCompletedAndSeasonedEarningsAreAvailable`, `refundsAndDisputesComeOffTheBalance`, `whatWasPaidOutIsNotAvailableAgainAndARefundAfterwardsShowsAsShortfall` |
| Q3 | A hijacked session redirects money at once | Verified and passing | `PayoutAccountIT.aNewDestinationWaitsAndCanBeCancelled` (cannot be used while waiting, cancel, notices), `aChangeWaitsWhileAPayoutIsOpen` |
| Q4 | The full number leaks (response, database, audit, staff view) | Verified and passing | `PayoutAccountIT.theNumberIsNeverShownInFull`, `PayoutOpsSecurityIT.staffViewsNameNoOneAndHideTheNumber`. Application logs: no code path logs the number (reviewed, no test reads log output). |
| Q5 | Bad numbers; one number on two professionals | Verified and passing | `PayoutAccountIT.badNumbersAreRefused`, `oneNumberOneProfessional` |
| Q6 | Reviewer approves their own review; professional processes their own payout; wrong roles act | Verified and passing | `PayoutSecurityIT.noOneApprovesWhatTheyReviewed` and `noOneProcessesTheirOwnPayout` (an account holding both rights is still refused; the database checks refuse the row as well), `onlyTheRightRolesAct` |
| Q7 | One professional reads or cancels another's payout, balance or destination | Verified and passing | `PayoutSecurityIT.professionalsSeeOnlyTheirOwn` (`404`, the same as a missing id; no route takes a professional id) |
| Q8 | Forged, replayed, mismatched or unconfirmed payout callbacks; late failure after success | Verified and passing | `PayoutCallbackIT` (4 tests), `RefundCallbackIT.aRefundCallbackCannotTouchAPayment` |
| Q9 | Approval after the balance shrank; destination changed after the request | Verified and passing | `PayoutFlowIT.approvalChecksTheBalanceAgain`, `aChangedDestinationStopsTheSend`, `anAdministratorCannotApproveWhatWasNotReviewed` |
| Q10 | Full flow works and is audited once per step | Verified and passing | `PayoutFlowIT` (6 tests: request to money sent with five audit actions and notification, rejections, failed payout frees the slot) |
| Q11 | The ledger stays balanced; one posting per payout; history cannot be rewritten | Verified and passing | `PayoutLedgerIT` (3 tests, including checks the database enforces on its own) |
| Q12 | Statement matches, differs or misses a payout | Verified and passing | `StatementReconciliationIT.payoutsAreMatchedAndMissingOnesFlagged` |
| Q13 | Flooding professional and staff routes | Verified and passing | `PayoutLimitsIT` (3 tests: professional writes 10 a minute, reads 60, staff 30 and 60) |
| Q14 | The payments role deleting or rewriting payouts and their history; other modules reading them | Verified and passing | `DatabaseRoleIsolationTest.paymentsModuleRole_cannotChangeTheBooksOrReadOtherModules` (extended) |
| Q15 | Payouts off: nothing can be set or asked for | Verified and passing | `PayoutsOffIT` |
| Q16 | The access table drifts | Verified and passing | `AccessMatrixTest`, `AccessMatrixDocumentTest`; [ACCESS_RIGHTS_MATRIX.md](ACCESS_RIGHTS_MATRIX.md) regenerated |
| Q17 | A suspended professional moves money | Verified and passing | `PayoutSecurityIT.aSuspendedProfessionalCannotMoveMoneyButCanCancel` |

## Section 31.4 walk-through

| Item | Status |
|---|---|
| Authentication on every route | Verified: `EndpointHardeningIT` and `OpenApiDocumentTest` pass with the 11 new routes; all need sign-in, the callback stays the one public route. |
| Authorization / IDOR | Verified: three new rights (`PAYOUT_MANAGE_OWN`, `PAYOUT_REVIEW`, `PAYOUT_DECIDE`) on existing roles; a professional's rights are checked by profession and current standing in the service; reviewer, approver and professional must be three different people; other people's rows are `404`. |
| Input validation | Verified: whole shillings 10,000 to 5,000,000, number format and length, enum filters, notes plain text up to 200 characters, unknown fields `400`, limits and offsets capped. |
| Mass assignment | Verified: a body carrying `professionalId` or `status` is `400`; destination, amount limits and state come from the server. |
| Idempotency and races | Verified: request needs an `Idempotency-Key`; the professional's destination row is locked whenever the balance is checked; one open payout per professional (unique index); one ledger posting per payout (unique index); the first decision stands. |
| Integrity in the database | Verified: checks on state, amount, four-eyes and not-the-owner, append-only history, balanced postings, `REVOKE` of delete and truncate for the module role. |
| Secrets | None added. The only new setting is `PAYMENTS_PAYOUTS_ENABLED` (true/false). The payout number is encrypted with the existing field cipher; the test numbers are random. |
| Logging and audit | Audit rows for number change requested, cancelled and applied, payout requested, cancelled, reviewed, approved, submitted, rejected, succeeded, failed, callback rejections and every staff read; none contains a number. No INFO logging added; the notification relay logs a warning with an exception class name only. |
| Rate limits | Verified: professional writes 10 a minute, reads 60; staff writes 30, reads 60; callbacks keep their 120. |
| Error handling | Verified: the same answer for a number someone else holds as for any other refused number; no stack traces or internal ids. |
| Dependencies | None added. |
| API document | Updated in this branch: [openapi-v1.yaml](../api/openapi-v1.yaml) (validated as OpenAPI, checked by `OpenApiDocumentTest`) and [CHANGELOG.md](../api/CHANGELOG.md) (slice C entry, endpoint table, and the "Not yet" lines of slices A and B corrected). |

## Full run

`./mvnw -o verify` on this branch: 586 tests, 0 failures, build success. An earlier full run of `./mvnw -o verify` had 586 tests with one
failure: `RefundCallbackIT.aRefundCallbackCannotTouchAPayment` used `PAYOUT` as its example of an unknown callback type, and
`PAYOUT` is now a real type. The test now checks that a payout callback naming a payment changes nothing and uses another
unknown type for the malformed case. It passed afterwards, alone.

## Known risks and what is not covered

1. **No real provider.** Only the sandbox exists. A real mobile-money payout needs its own adapter, status mapping, statement format
   and signature scheme, and a review against its documentation.
2. **The provider is called inside the database transaction** when an administrator approves (the payout is sent, then marked
   submitted). With a slow real provider this holds a connection and the professional's lock; it needs a timeout, and probably a
   different order, before go-live. The merchant reference is the provider's idempotency key, so a retry after a failure after
   sending does not pay twice.
3. **No check that the number belongs to the professional.** A mobile-money name lookup is not available; the two-person review
   and the 48-hour wait are the controls.
4. **No step-up sign-in when the number is set.** It waits 48 hours, the owner is told and can cancel, but a hijacked session can
   still start a change. A stronger second factor depends on MFA at the API, tracked elsewhere.
5. **Notifications are delivered by the sweep.** A change notice can arrive after the sweep interval; if the notification module
   rejects an entry ten times it is left unsent.
6. **A shortfall is shown, not recovered.** If a refund after a payout leaves a professional with more paid out than earned, the
   balance shows it and blocks further payouts, but getting the money back is a business process, not code.
7. **A lost dispute is booked to the platform** (slice B decision); the professional's balance is not reduced by it.
8. **A payout's amount is not frozen by the database** after it is requested (only the application and the cap check limit it).
   The history and the ledger are append-only.
9. **First statement run** can raise `MISSING_AT_PROVIDER` for old payouts when real data exists; it needs a manual look.
10. **Staff can read free-text notes** other staff wrote; they are checked as plain text but not for personal data.
11. **Not run here:** trivy, semgrep and ZAP scans, and a penetration test of the payout routes. Nothing in this report claims the
    system cannot be attacked.
