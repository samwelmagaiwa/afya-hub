# Phase 5, slice A: security report

Scope: prices on slots, the `AWAITING_PAYMENT` state, payment intents, the provider callback (webhook), the double-entry
ledger and the reconciliation sweep. Threat model: [PHASE5A_THREAT_MODEL.md](PHASE5A_THREAT_MODEL.md). Risk level: High
(money, one public route that changes data).

Status words: **Verified and passing** (a test that ran), **Implemented but not tested**, **Not implemented**,
**Blocked** (cannot be done here).

## Scenarios

| # | Scenario | Status | Evidence |
|---|---|---|---|
| P1 | Forged callback: no or wrong signature, altered body, old or future timestamp, malformed header | Verified and passing | `PaymentWebhookIT.forgedCallbacksAreRefused` (14 bad headers, all `401` with no body, nothing recorded) |
| P2 | Replayed event | Verified and passing | `PaymentWebhookIT.aReplayedEventDoesNothing` |
| P3 | Callback says paid, provider says not | Verified and passing | `PaymentWebhookIT.theProviderIsAskedBeforeSuccess` |
| P4 | Wrong amount, currency or reference | Verified and passing | `PaymentWebhookIT.aMismatchIsRejected` |
| P5 | Someone other than the booking account creates or reads | Verified and passing | `PaymentSecurityIT.onlyThePayerCreatesAndReads`, `errorsDoNotRevealOtherPeoplesPayments` |
| P6 | Client chooses the amount or sends extra fields | Verified and passing | `PaymentSecurityIT.theClientCannotChooseTheAmount` |
| P7 | Double tap, retries, parallel requests | Verified and passing | `PaymentIntentIT.oneLiveIntentPerAppointment`, `parallelRequestsOpenOneCharge` |
| P8 | Pay too early or too late; late success | Verified and passing | `PaymentIntentIT.onlyWhileAwaitingPayment`, `PaymentWebhookIT.aLateSuccessNeedsARefund` |
| P9 | Priced slot booked without the right total | Verified and passing | `PricedBookingIT.theTotalMustBeAcknowledged` |
| P10 | Negative, huge, fractional, misplaced prices | Verified and passing | `PricedBookingIT.hostilePricesAreRefused`, `aFractionalPriceIsNotRoundedSilently` |
| P11 | Two success events at once | Verified and passing | `PaymentWebhookIT.racingSuccessesPostOnce` (6 parallel callbacks, one posting) |
| P12 | Ledger tampering, unbalanced postings | Verified and passing | `LedgerIT.theLedgerCannotBeChangedOrUnbalanced`; role rights in `DatabaseRoleIsolationTest.paymentsModuleRole_cannotChangeTheBooksOrReadOtherModules` |
| P13 | Sandbox without a secret, or enabled by mistake | Verified and passing | `PaymentSandboxConfigTest`, `PaymentsOffIT` |
| P14 | Errors or logs reveal secrets or other people's data | Verified and passing for the paths tested | no echo on `401`; the callback text, signature and secret are never stored or logged (`PaymentWebhookIT.theCallbackTextNeverReachesTheLogsOrAudit`); not a review of every log line in production |
| P15 | Flooding intent, read and callback routes | Verified and passing | `PaymentLimitsIT` |
| P16 | The payments role touching other schemas | Verified and passing | `DatabaseRoleIsolationTest`, `ArchitectureTest` |
| P17 | Paid appointments confirm, unpaid ones expire, the sweep flags refunds | Verified and passing | `PaymentFlowIT`, `PricedBookingIT.anUnpaidAppointmentExpiresAndFreesTheSlot` |

## Section 31.4 walk-through

| Item | Status |
|---|---|
| Authentication on every route | Verified: `EndpointHardeningIT` passes with the three new routes; only the callback is public, and it is in the document with `security: []`. |
| Authorization / IDOR | Verified: only the booking account creates and reads; others get the same `404` as for a missing id. |
| Input validation | Verified: unknown fields `400`, malformed ids `400`, prices whole shillings in range, callback format strict, body capped at 16 KB (`413`). |
| Mass assignment | Verified: the request has one field; amount, currency, status and owner come from the server. |
| Idempotency and races | Verified: key required, one live intent per appointment (advisory lock plus unique index), one posting per intent. |
| Integrity in the database | Verified: checks on amounts and status, unique indexes, deferred balance trigger, append-only ledger and history, `REVOKE` for the module role. |
| Secrets | The webhook secret comes from the environment only, at least 32 characters or startup fails, and is left out of the settings' text form. `.env.example` has an empty placeholder. No secret in the diff (scanned). |
| Logging and audit | Audit rows for create, success, failure, rejection, expiry and refund flag; none holds a body, signature, secret or provider reference. No INFO logging added. |
| Rate limits | Verified: 10 opens a minute, 60 reads, 120 callbacks per source. |
| Error handling | Callback answers carry no body; no stack traces. |
| Dependencies | None added. |
| API document | Updated in this branch: [openapi-v1.yaml](../api/openapi-v1.yaml) and [CHANGELOG.md](../api/CHANGELOG.md) (checked by `OpenApiDocumentTest`; the file validates as OpenAPI). |

## Known risks and what is not covered

1. **No real provider.** Only the sandbox exists. A real provider needs its own adapter, its own signature scheme and
   credentials, and a review against that provider's documentation. The sandbox must stay off wherever real money could move
   (`PAYMENTS_SANDBOX_ENABLED=false` is the default).
2. **The provider is called inside the database transaction** (creating a charge, and asking before accepting a success).
   With a slow real provider this holds a connection and a lock; it needs a timeout and possibly a different order before go-live.
3. **Refunds are flagged, not made.** `REFUND_REQUIRED` marks money that arrived for an appointment that can no longer use it,
   and there is no screen or process for it yet. Disputes, provider statements, payouts and a ledger-to-statement
   reconciliation are the next slice.
4. **No tax invoice, platform fee or tax.** The invoice number is a record only; fees and taxes are zero by design.
5. **Proposed limits are my choices, not a policy:** 12-hour payment window, 30-minute payment, 10,000,000 TZS ceiling and
   the request limits above. Product should confirm them.
6. **Priced appointments cannot be rescheduled** (cancel and book again). A later slice can add moving a payment.
7. **Not run here:** trivy, semgrep and ZAP scans, and a penetration test of the callback route. Nothing in this report
   claims the system cannot be attacked.
