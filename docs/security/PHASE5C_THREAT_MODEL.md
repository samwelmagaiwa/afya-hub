# Phase 5, slice C: payouts to professionals — threat model

Written before the code (HCP-ARCH-003 section 31). Builds on [PHASE5A_THREAT_MODEL.md](PHASE5A_THREAT_MODEL.md) and
[PHASE5B_THREAT_MODEL.md](PHASE5B_THREAT_MODEL.md). Risk level: **High** (money leaves the platform to a destination a user
types in; two new staff powers over money).

## Scope

In: the professional's earnings balance, a destination for payouts (a mobile-money number), withdrawal requests, a two-person
approval, sending the payout through the provider port, the provider's payout callback, the ledger posting, the payout line on
the provider statement, staff routes, notifications about destination changes.

Out (later): bank accounts, a real provider, tax and withholding, platform fees (still zero), payouts to facilities, scheduled
batch payouts, invoices or statements for professionals, checking that the number belongs to the professional by name.

## Choices made by the product owner (2026-12-15)

| Question | Answer | Consequence |
|---|---|---|
| How is a professional paid? | The professional **requests a withdrawal** | No batch job; a balance stays until asked for; one open request at a time |
| Hold after the visit | **7 days after the visit is completed** | Needs the completion time; late refunds and disputes are netted before anything is paid |
| Who approves? | **Two people, existing roles**: a support agent reviews, a different platform administrator approves | Two new permissions on existing roles, no new role; reviewer, approver and the professional must all differ |
| Destination | The professional sets **one mobile-money number; a change waits 48 hours** | Number encrypted, shown masked; pending change visible and cancellable; notification on every change |

## Decisions

**C1 Rights.** New: `PAYOUT_MANAGE_OWN` (every profession: set the destination, request, cancel), `PAYOUT_REVIEW` (support agent),
`PAYOUT_DECIDE` (platform admin). Existing and reused: `EARNINGS_VIEW_OWN` (professional reads balance and own payouts),
`PAYMENT_OPS_VIEW` (staff read). Patients, facility roles and every other staff role: none. Default deny; every route names its
right; a professional only ever reaches rows with their own professional id (other people's ids answer `404`).

**C2 What is owed.** Per payment, the amount owed to the professional is the net of its `PAYABLE_PROVIDER` ledger lines (credits
less refund debits), counted only when the payment `SUCCEEDED`, its appointment was `COMPLETED` at least 7 days ago
(`service_completed_at` on the payment, set once by the sweep from the appointment module's own history, never moved), and no
dispute on it is open. `available` = that sum less every payout that is requested, reviewed, approved, sent or done. It is never
shown or paid below zero: a refund after a payout simply reduces later earnings (the balance view shows the shortfall).
`pending` = owed for visits still inside the hold or not yet completed. A lost dispute is still the platform's (slice B).

**C3 Request.** Whole shillings, at least the minimum (10,000) and at most the cap (5,000,000), and at most `available`. The
professional's account row is locked while the amount is checked and the request stored, so two requests cannot both spend the
same balance; only one payout may be open per professional (unique partial index as the backstop). Needs a destination that has
been active, and an `Idempotency-Key`. A suspended or unverified professional cannot request.

**C4 Destination.** Tanzanian mobile number, normalised to `255XXXXXXXXX` (`^255[67][0-9]{8}$`), stored only encrypted
(`FieldCipher`) with a blind index, shown masked (`255•••••678`). Never in logs, audit, errors, notifications or staff views in full;
decrypted only to call the provider. Setting or changing it creates a **pending** change that becomes active after 48 hours; the
professional can see it and cancel it; each step sends a notification (kind and id only). The same number cannot be active for
two professionals. While any payout is open the change is not applied (so a payout is never redirected mid-flight). A payout
records the destination version it was approved for; the provider call is refused if the active version differs.

**C5 Two people.** `REQUESTED` → support agent `review` (→ `REVIEWED`, or `REJECTED` with a note) → platform admin `decision`
(`APPROVE` → sent to the provider, or `REJECT` with a note). The approver must differ from the reviewer (service and database
check), and neither may be the professional's own account. At approval the balance is checked again with this payout counted: if a
refund or dispute has since shrunk it, approval is refused and the payout must be rejected. The professional can cancel while
`REQUESTED` or `REVIEWED`. First decision stands; repeats change nothing.

**C6 Provider port.** `createPayout(merchantPayoutReference, destination, amount, currency)` (the reference is the idempotency
key), `queryPayout(providerReference)`, statement lines of kind `PAYOUT`. The sandbox keeps its own payout books, stores only the
masked destination, and is the only adapter.

**C7 Callback.** `type: PAYOUT`; the claim counts only after `queryPayout` confirms it; amount and currency must match; success
posts once however often and in whatever order callbacks arrive; a confirmed failure releases the amount; final states do not flip.

**C8 Ledger.** Payout success posts `DR PAYABLE_PROVIDER (owner = professional) / CR GATEWAY_RECEIVABLE`, one posting per payout
(`payout_id` on the lines, `intent_id` empty, constraint: exactly one source). Append-only like the rest.

**C9 Statements.** `PAYOUT` lines on the provider statement are matched to payouts by provider reference, with the same four
exception kinds; a sent payout the provider never settled becomes `MISSING_AT_PROVIDER`.

**C10 Staff views.** Ids, amounts, states, masked destination, notes. No name, no full number. Reads audited, lists capped at 50.

**C11 Limits.** Professional writes 10 a minute, reads 60; staff as in slice B (30 / 60); callbacks 120 per source.

**C12 Audit.** Destination set, change pending, cancelled and applied; request, cancel, review, decision, submission, callback
outcomes; staff reads. Rows carry ids and amounts, never a number.

**C13 Integrity.** Checks on state and amount, four-eyes checks, append-only payout history, no deletes on payouts or destinations
for the module role, and the deferred balance trigger covers payout postings.

**C14 Switches.** `afya.payments.payouts-enabled` (default true; with no provider switched on nothing can be sent anyway), minimum,
cap, hold days and change delay in configuration; no secret.

## Abuse scenarios and the test that proves each

| # | Scenario | Decision | Test |
|---|---|---|---|
| Q1 | Two parallel requests spend one balance; request above available, below minimum, above cap, zero, negative, fractional | C3 | `PayoutRequestIT.parallelRequestsCannotSpendTheBalanceTwice`, `hostileRequestsAreRefused` |
| Q2 | Money still inside the hold, from visits not completed, disputed payments, or refunded amounts is paid | C2 | `PayoutBalanceIT.onlyCompletedAndSeasonedEarningsAreAvailable`, `refundsAndDisputesComeOffTheBalance` |
| Q3 | A hijacked session redirects money at once | C4 | `PayoutAccountIT.aNewDestinationWaitsAndCanBeCancelled`, `aChangeWaitsWhileAPayoutIsOpen` |
| Q4 | Full number leaks (response, audit, log, staff view, error) | C4, C10 | `PayoutAccountIT.theNumberIsNeverShownInFull`, `PayoutOpsSecurityIT.staffViewsNameNoOneAndHideTheNumber` |
| Q5 | A bad or duplicate number; the same number on two professionals | C4 | `PayoutAccountIT.badNumbersAreRefused`, `oneNumberOneProfessional` |
| Q6 | Reviewer approves their own review; professional processes their own payout; wrong roles act | C1, C5 | `PayoutSecurityIT.noOneApprovesWhatTheyReviewed`, `noOneProcessesTheirOwnPayout`, `onlyTheRightRolesAct` |
| Q7 | One professional reads or cancels another's payout or balance | C1 | `PayoutSecurityIT.professionalsSeeOnlyTheirOwn` |
| Q8 | Forged, replayed, mismatched or unconfirmed payout callbacks; racing successes | C7 | `PayoutCallbackIT.*` |
| Q9 | Approval after the balance shrank; destination changed after approval | C4, C5 | `PayoutFlowIT.approvalChecksTheBalanceAgain`, `aChangedDestinationStopsTheSend` |
| Q10 | The ledger stays balanced; one posting per payout | C8 | `PayoutLedgerIT.theBooksAlwaysBalance` |
| Q11 | Statement matches, differs, or misses a payout | C9 | `StatementReconciliationIT.payoutsAreMatchedAndMissingOnesFlagged` |
| Q12 | Flooding professional and staff routes | C11 | `PayoutLimitsIT` |
| Q13 | The payments role rewriting payout history or deleting payouts | C13 | `DatabaseRoleIsolationTest` (extended) |
| Q14 | Payouts off or no provider: nothing is sent | C14 | `PayoutsOffIT` |
| Q15 | The access table drifts | C1 | `AccessMatrixTest`, `AccessMatrixDocumentTest` |

## Not covered by this slice

A real provider and its payout and statement formats; checking that the number belongs to the named professional (name lookup);
tax, withholding and fees; bank accounts; scheduled batches; an incident process for a wrongly paid payout (recovery from the
professional is a business process, the ledger only shows the shortfall); step-up authentication when changing the destination
(depends on MFA at the API, tracked elsewhere); trivy, semgrep and ZAP.
