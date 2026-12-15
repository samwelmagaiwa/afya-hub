# Phase 5, slice B: security report

Scope: refunds (manual with two people, and automatic on cancellation), provider refund and dispute callbacks, disputes, the
daily provider statement and its exceptions queue, and the staff routes for them. Threat model:
[PHASE5B_THREAT_MODEL.md](PHASE5B_THREAT_MODEL.md). Risk level: High (money going out).

Status words: **Verified and passing** (a test that ran), **Implemented but not tested**, **Not implemented**,
**Blocked** (cannot be done here).

## Scenarios

| # | Scenario | Status | Evidence |
|---|---|---|---|
| R1 | Parallel refund requests exceed the payment | Verified and passing | `RefundIT.parallelRequestsCannotRefundMoreThanWasPaid` (4 parallel requests, one created; the database trigger refuses the rest even when the application is bypassed) |
| R2 | The requester decides their own refund; wrong roles act | Verified and passing | `RefundSecurityIT.noOneApprovesTheirOwnRefund` (one account holding both rights is still refused; the database check agrees), `onlyTheRightRolesAct` (patients, nurse, facility owner, verification officer, compliance, super admin, unassigned all `403`), `anonymousCallersAreRefused` |
| R3 | Unpaid, expired, unknown or disputed payment; zero, negative, fractional, huge amounts; hostile notes | Verified and passing | `RefundIT.onlyPaidPaymentsAreRefundedForWhatIsLeft`, `hostileRequestsAreRefused`, `aRepeatedRequestIsTheSameRefund`, `aRejectedRefundSendsNothing_andTheFirstDecisionStands` |
| R4 | Forged, replayed or mismatched refund callbacks; success the provider does not confirm | Verified and passing | `RefundCallbackIT` (7 tests: forged signatures, unconfirmed success and failure, amount, currency and reference mismatches, replay, a callback of the wrong type, a late success after a confirmed failure) |
| R5 | Two success callbacks book twice | Verified and passing | `RefundCallbackIT.racingConfirmationsPostOnce` (6 parallel callbacks, one posting) |
| R6 | Cancelling a paid appointment refunds once; failures are capped; the switch works | Verified and passing | `AutoRefundIT` (6 tests: full refund and no repeat, appointment that stands, partly refunded by hand, refund already on its way, open dispute, failure limit then staff take over), `AutoRefundOffIT` |
| R7 | Dispute opens, blocks refunds, is won or lost; replays and mismatches change nothing | Verified and passing | `DisputeIT` (6 tests including a lost dispute booked once, a closed dispute that never flips, mismatches, forged and malformed callbacks) |
| R8 | A matching statement raises nothing; a difference raises one exception once; resolving needs the right and a note | Verified and passing | `StatementReconciliationIT` (4 tests: agreeing books, the four exception kinds, a missing refund, catch-up window) |
| R9 | The ledger stays balanced and equals what went back and what was lost | Verified and passing | `RefundLedgerIT.theBooksAlwaysBalance`, `anUnbalancedOrRewrittenPostingIsRefusedByTheDatabase` |
| R10 | Staff views leak personal data; a payer reads someone else's refund; payers reach staff routes | Verified and passing | `PaymentOpsSecurityIT` (no identity-like field in any staff response; another payer gets `404`; payer `403` on staff routes), `RefundSecurityIT.everyStaffReadIsAudited`, `listsAreCappedAndFiltersValidated` |
| R11 | Flooding staff routes | Verified and passing | `PaymentOpsLimitsIT` (writes 30 a minute, reads 60 a minute, per user) |
| R12 | The payments role rewriting refund, statement or ledger history | Verified and passing | `DatabaseRoleIsolationTest.paymentsModuleRole_cannotChangeTheBooksOrReadOtherModules` (extended) |
| R13 | Sandbox off: nothing can be sent anywhere | Verified and passing | `PaymentsOffIT.noRefundOrStatementWorkHappensWithoutAProvider` |
| R14 | The access table drifts | Verified and passing | `AccessMatrixTest`, `AccessMatrixDocumentTest`; the document [ACCESS_RIGHTS_MATRIX.md](ACCESS_RIGHTS_MATRIX.md) was regenerated |

## Section 31.4 walk-through

| Item | Status |
|---|---|
| Authentication on every route | Verified: `EndpointHardeningIT` passes with the new routes; all ten staff routes need sign-in and a named right; the callback stays the one public route. |
| Authorization / IDOR | Verified: asking and deciding are different rights on different roles; the decider is never the asker; payers only see their own payment's refunds. |
| Input validation | Verified: whole shillings only, 1 to 10,000,000, reasons from a closed list (the system's two reasons cannot be sent), notes plain text up to 200 characters, unknown fields `400`, limits and offsets capped. |
| Mass assignment | Verified: a request with a `status` field is `400`; amounts, status, source and owner come from the server. |
| Idempotency and races | Verified: refund requests need a key; the payment row is locked while refunds are added; one posting per refund and per dispute (unique indexes); the first decision stands. |
| Integrity in the database | Verified: checks on state and amounts, a deferred trigger that stops refunds adding up to more than was paid, four-eyes check, append-only history and statements, `REVOKE` for the module role. |
| Secrets | None added. The only new setting is `PAYMENTS_AUTO_REFUND_ENABLED` (true/false). No secret in the diff (scanned). |
| Logging and audit | Audit rows for request, decision, submission, automatic refund, callback outcomes, dispute opened and closed, statement processed, exception raised and resolved, and every staff read. No INFO logging added; warnings carry only an exception class name. |
| Rate limits | Verified: staff writes 30 a minute, reads 60 a minute; callbacks keep their 120. |
| Error handling | Bad filters and limits are `400` or `422`; no stack traces or internal ids in answers. |
| Dependencies | None added. |
| API document | Updated in this branch: [openapi-v1.yaml](../api/openapi-v1.yaml) and [CHANGELOG.md](../api/CHANGELOG.md) (validated as OpenAPI and checked by `OpenApiDocumentTest`). |

## Full run

`./mvnw -o verify` on this branch: 550 tests, 549 passed. The one failure was `PrescriptionLimitsIT.theListHasItsOwnLimit`, a
request-limit test from an earlier phase that counts rate-limit answers across a one-minute window (it saw none, the same
timing flake as the other limit tests). It passed when run alone straight afterwards. A run that included the architecture
rules found, and this branch fixed, a staff controller that used domain enums directly (`ArchitectureTest.presentationOnlyUsesApplicationLayer`).

## Known risks and what is not covered

1. **Every cancellation is refunded in full, automatically.** This was the owner's choice. There is no late-cancellation rule,
   so a patient can book, pay and cancel minutes before the visit and get everything back, and the professional's time is not
   compensated. It can be turned off with `PAYMENTS_AUTO_REFUND_ENABLED=false`; a policy should be decided before real money.
2. **Who bears a lost dispute is undecided.** Until a contract says otherwise the loss is booked to the platform
   (`DISPUTE_LOSSES`); the professional's balance is not reduced.
3. **No real provider.** Only the sandbox exists. A real provider needs its own adapter, refund and dispute formats, statement
   format and signature scheme, and a review against its documentation. The sandbox must stay off wherever real money could move.
4. **The provider is called inside the database transaction** (sending a refund, asking before accepting a callback). With a
   slow real provider this holds a connection and a payment lock; it needs a timeout, and probably a different order, before go-live.
   If sending a refund throws, the whole step rolls back and is tried again at the next sweep; those attempts do not count
   towards the failure limit (only refunds the provider reported as failed do).
5. **Payouts to professionals are not built.** The ledger shows what is owed to a professional but nothing pays it.
6. **First statement run.** The first pull starts at yesterday; a payment settled before that and never on a statement is raised
   as `MISSING_AT_PROVIDER`. Harmless with an empty system; with existing real data the first run needs a manual look.
7. **A refund's amount is not frozen by the database** after it is requested (only the application and the total-versus-paid
   trigger limit it). The history and the ledger are append-only.
8. **Staff can see free-text notes** other staff wrote; they are checked as plain text but not for personal data.
9. **Not run here:** trivy, semgrep and ZAP scans, and a penetration test of the callback and staff routes. Nothing in this
   report claims the system cannot be attacked.
