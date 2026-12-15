# Phase 5, slice B: refunds, disputes and statement reconciliation — threat model

Written before the code (HCP-ARCH-003 section 31). Builds on [PHASE5A_THREAT_MODEL.md](PHASE5A_THREAT_MODEL.md).
Risk level: **High** (money leaves the platform; new staff powers over money; provider callbacks change balances).

## Scope

In: refunds (automatic on cancellation, and requested/approved by staff), the provider's refund and dispute callbacks,
disputes and their ledger effect, daily provider statement pull, matching against the ledger, an exceptions queue, staff
screens' API, refund and dispute facts in the patient's payment view.

Out (later): payouts to providers, tax invoices, platform fees and taxes, evidence handling for disputes, a real
provider, currency other than TZS, refunds to a different payer or channel.

## Choices made by the product owner (2026-12-14)

| Question | Answer | Consequence |
|---|---|---|
| Who may refund? | No new role: support agent requests, platform admin approves | Four new permissions on existing roles; requester and approver must differ |
| When? | **Automatic full refund on every cancellation** of a paid appointment | Needs guards: one refund only, attempt limit, off switch, no refund during a dispute |
| Statements | The provider adapter pulls the daily statement | `fetchStatement` on the provider port; a job; the sandbox serves its own books |
| Scope | Refunds, statements, disputes; payouts later | |

Risk the owner accepted, recorded here: with no late-cancellation rule, a patient who cancels minutes before a visit gets the
full amount back, so a provider can lose the booking and the fee for nothing. This is a business rule, not a security one.
It is switchable (`afya.payments.auto-refund-enabled`) and the report lists it for product review.

## Decisions

**B1 Rights.** `PAYMENT_OPS_VIEW` (support agent, platform admin), `REFUND_REQUEST` (support agent), `REFUND_DECIDE`
(platform admin), `PAYMENT_EXCEPTION_RESOLVE` (platform admin). They are in `AccessMatrix` (one table), checked with
`hasAuthority`, valid only with a second factor like every platform role. Patients, professionals and facility staff have
none. A super admin has none (admin tier only). The matrix document is regenerated.

**B2 Refunds.** A refund belongs to one successful payment, in whole shillings, `1 <= amount <= refundable`, where
`refundable = total - (refunds that are requested, approved, submitted or succeeded)`. The payment row is locked
(`SELECT ... FOR UPDATE`) while a refund is created or decided, so parallel requests cannot over-refund, and a deferred
database trigger refuses any state where active refunds exceed the payment (defence in depth). States:
`REQUESTED -> APPROVED -> SUBMITTED -> SUCCEEDED | FAILED`, or `REQUESTED -> REJECTED`. Automatic refunds start at
`APPROVED` with no requester (`source = AUTOMATIC`). A manual refund needs a reason (`SERVICE_ISSUE`, `DUPLICATE_PAYMENT`,
`GOODWILL`, `OTHER`) and a note of at most 200 plain-text characters (control characters and tags refused). The approver is
never the requester (service rule and a `CHECK`). Nobody can change an amount after the request. No refund while a dispute
is open, and none against a payment that is not `SUCCEEDED`.

**B3 Automatic refund.** The existing sweep (D9) already finds successful payments whose appointment is cancelled, expired or
missing. It now also creates one automatic refund of the whole refundable amount (reason `APPOINTMENT_CANCELLED` or
`APPOINTMENT_NOT_PAYABLE`) when the switch is on, there is no dispute, and fewer than 3 automatic refunds have failed for
that payment (so a failing provider cannot cause an endless retry loop). A payment is never refunded automatically twice for the
same money: the refundable amount and the unique reference make a repeat a no-op. After the attempt limit the payment stays
`REFUND_REQUIRED` for the staff queue.

**B4 Provider port.** `createRefund(merchantRefundReference, providerReference, amount, currency)` (the merchant reference is
the idempotency key at the provider, so a retry cannot refund twice), `queryRefund`, `queryDispute`,
`fetchStatement(day)`. The sandbox implements them against its own books.

**B5 Callbacks.** The signed callback gains a `type`: `PAYMENT` (as before, the default), `REFUND` and `DISPUTE`. Everything
from D6 still applies: signature first, event id once, strict format, and the body is a claim. A claimed refund result takes
effect only when `queryRefund` agrees, and the amount and currency must equal the stored refund. A dispute event takes
effect only as `queryDispute` reports it, for a payment of ours, with an amount no larger than the payment.

**B6 Ledger.** Same double entry, still append-only, still balanced by a deferred trigger. A refund that succeeds posts
`DR PAYABLE_PROVIDER` (the provider's share), `DR PLATFORM_REVENUE` (the fee share, `0` today), `CR GATEWAY_RECEIVABLE` (the
amount). A dispute that is lost posts `DR DISPUTE_LOSSES`, `CR GATEWAY_RECEIVABLE`; **who bears a lost dispute is a policy the
owner has not set**, so the platform bears it until a contract says otherwise. A won dispute posts nothing. Ledger rows carry
`refund_id` / `dispute_id`; the "posted once" unique index is replaced by one per posting source, so two refunds of the same
size are possible but one refund or dispute can post only once.

**B7 Disputes.** Opened only by a verified provider event. One row per provider dispute id (unique per provider). `OPEN`
blocks new refunds; `WON` / `LOST` are final. Further events for a closed dispute change nothing.

**B8 Statements.** A job pulls the statement for each missing day up to yesterday (UTC, at most 7 days of catch-up), stores
it (lines are append-only: kind `CHARGE`, `REFUND` or `CHARGEBACK`, provider reference, amount, currency) and matches each
line to our records by provider reference. A match sets `statement_matched_at` (the "reconciled" state). A difference raises
one exception (unique per provider, day, kind and reference, so a rerun raises nothing new): `UNKNOWN_AT_PLATFORM`,
`AMOUNT_MISMATCH`, or `MISSING_AT_PROVIDER` (a successful payment or refund settled before the statement day with no line).
Exceptions never change money by themselves: a person looks and resolves them with a note.

**B9 Staff API.** Under `/api/v1/admin/payments`. Staff see ids, amounts, states and reasons; no payer, patient or provider
identity, no phone, no address, no payload. Every read and write is audited and rate limited. Lists are capped (50 per page,
filters validated).

**B10 Patient view.** The patient's payment view gains `refundedAmount`, `refundState` (`NONE`, `PARTIAL`, `FULL`), `disputed`
and the patient's own refunds (amount, status, time). Others still get `404`.

**B11 Limits.** Staff writes 30 a minute, staff reads 60, per user. Callbacks stay at 120 per source.

**B12 Idempotency.** Refund requests need an `Idempotency-Key`; the same key and request returns the same refund, the same key
with another request is `422`. Decisions are idempotent by state (deciding twice does not change the first decision).

**B13 Retention.** Nothing is deleted. Refund and dispute rows are updated only along their state machine; history, ledger,
statement lines and statements are append-only for the module role.

## Abuse scenarios and the test that proves each

| # | Scenario | Decision | Test |
|---|---|---|---|
| R1 | Parallel refund requests exceed the payment | B2 | `RefundIT.parallelRequestsCannotRefundMoreThanWasPaid` |
| R2 | The requester approves their own refund; unauthorised roles act | B1, B2 | `RefundSecurityIT.noOneApprovesTheirOwnRefund`, `onlyTheRightRolesAct` |
| R3 | Refund of an unpaid, expired, unknown or disputed payment; zero, negative, fractional, huge amounts; hostile notes | B2 | `RefundIT.onlyPaidPaymentsAreRefundedForWhatIsLeft`, `hostileRequestsAreRefused` |
| R4 | Forged, replayed or mismatched refund callbacks; success not confirmed by the provider | B5 | `RefundCallbackIT.*` |
| R5 | Two success callbacks for one refund post twice | B5, B6 | `RefundCallbackIT.racingConfirmationsPostOnce` |
| R6 | Cancelling a paid appointment refunds it once, automatically; a failing provider is not retried forever; the switch works | B3 | `AutoRefundIT.*` |
| R7 | A dispute opens, blocks refunds, is won or lost; replays and mismatches change nothing | B5, B6, B7 | `DisputeIT.*` |
| R8 | A statement that matches leaves no exception; differences raise one exception once; resolving needs the right and a note | B8 | `StatementReconciliationIT.*` |
| R9 | The ledger stays balanced and equals what was refunded and lost | B6 | `RefundLedgerIT.theBooksAlwaysBalance` |
| R10 | Staff views leak personal data; a patient reads someone else's refund; patients reach staff routes | B9, B10 | `PaymentOpsSecurityIT.*` |
| R11 | Flooding staff routes | B11 | `PaymentOpsLimitsIT` |
| R12 | The payments role changing refund, statement or ledger history | B13 | `DatabaseRoleIsolationTest` |
| R13 | Sandbox off: no refund can be sent anywhere | B4 | `PaymentsOffIT` |
| R14 | The access table drifts | B1 | `AccessMatrixTest`, `AccessMatrixDocumentTest` |

## Not covered by this slice

Payouts to providers; who bears a lost dispute (policy); evidence upload for disputes; partial disputes against several
payments; refunds to a different channel; tax and fee refunds beyond a proportional fee share; a real provider's refund and
statement formats; a person-readable settlement report beyond the exceptions and statement summaries; a refund that the
provider performs without us asking (it is recorded as an unknown statement line and left to a person).
