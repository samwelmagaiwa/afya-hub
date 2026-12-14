# Phase 5, slice A: threat model (prices, invoice, payment intent, verified webhook, ledger)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: PRD section 13 (price breakdown before confirmation;
payment states; only server-verified callbacks mark a payment successful; idempotency and reconciliation are mandatory; adapter
for the provider; no insurance), architecture sections 5.2, 7 (payment intents, ledger, never delete financial entries), 31.

## 1. Scope and the choices made with the product owner

| Question | Choice |
|---|---|
| Where the price comes from | Each slot carries a price set by the provider when publishing (service, plus travel and consumables for a home visit). It is copied to the appointment at booking. |
| When the patient pays | After the provider accepts. A priced appointment waits in a new state `AWAITING_PAYMENT` for a limited time, then expires and frees the slot. A free slot (price 0) works as before. |
| Provider | An adapter interface and a built-in **sandbox** provider for development and tests. No real provider, contract or credential exists yet. |
| This slice | Prices, invoice record, payment intent, verified webhook, double-entry ledger, and a reconciliation sweep. Not refunds, disputes or provider statements (slice B). |

## 2. Assets

Money amounts and the ledger (integrity above all); the link between a payment and an appointment; the webhook secret (an
environment setting, never in code); the patient's identity as payer. No card number, phone number or bank detail is collected or stored.

## 3. Entry points

New: `POST /api/v1/payments/intents`, `GET /api/v1/payments/{id}`, `POST /api/v1/webhooks/payments/{provider}` (public: authenticated by
signature, not by sign-in). Changed: publishing a slot (price), booking (price shown and acknowledged), accepting (state `AWAITING_PAYMENT`),
the appointment view (price, payment due time), the expiry sweep.

## 4. Decisions

- **D1 Money.** Whole Tanzanian shillings as integers. No fractions, no floating point, one currency (`TZS`). Each line 0 to 10,000,000 and the
  total at most 10,000,000. Negative or oversize values are refused. Travel and consumables only on a home-visit slot.
- **D2 Price is fixed at publishing and copied at booking.** A slot's price cannot change. The appointment keeps its own snapshot. For a priced slot
  the booking must carry `acknowledgedTotalAmount` equal to the slot's total: the patient cannot book without seeing the price (422 otherwise).
- **D3 Flow.** Accepting a priced appointment moves it to `AWAITING_PAYMENT` with a due time (default 12 hours, never later than the start). A
  verified payment moves it to `CONFIRMED`. Unpaid at the due time it expires and the slot is offered again. A priced appointment cannot be moved
  to another slot (cancel and book again); either party can cancel it before payment.
- **D4 Creating an intent.** Only the account that booked the appointment, only while it is `AWAITING_PAYMENT` and before the due time. The
  request names the appointment and nothing else: the amount always comes from the stored snapshot. `Idempotency-Key` is required. At most one live
  intent per appointment (unique index): a second request returns the live one, never a second charge.
- **D5 Provider adapter.** `PaymentProvider` (create, query status, verify webhook, health). The sandbox provider exists only when
  `afya.payments.sandbox.enabled=true`, needs a webhook secret of at least 32 characters from the environment (startup fails otherwise) and is
  off by default. When it is off its webhook route answers 404.
- **D6 Webhook.** Public, POST only, body at most 16 KB. Signed: `X-Afya-Signature: t=<seconds>,v1=<hex HMAC-SHA256 of "t.body">`; the
  timestamp must be within 5 minutes either way; compared in constant time. A bad or missing signature is 401 with no detail. Each provider event
  id is stored once; a repeat is acknowledged and does nothing. The payload is never trusted: before marking a payment successful the service asks
  the provider for the status and requires success, and the reference, amount and currency must match the stored intent.
- **D7 Late and odd results.** A verified success for an intent that expired, or for an appointment that was cancelled or expired meanwhile, is
  recorded as `SUCCEEDED` (the money is real) with a follow-up `REFUND_REQUIRED`, and the appointment is left alone. A mismatch in amount or
  currency is rejected, audited and changes nothing.
- **D8 Ledger.** Double entry, append-only (no update, no delete, no truncate; triggers and database rights). A posting is created only by the
  success transition, in the same transaction as the status change, and a deferred database check requires debits to equal credits per
  posting. Accounts: `GATEWAY_RECEIVABLE`, `PAYABLE_PROVIDER` (owner reference), `PLATFORM_REVENUE` (a fee of zero for now).
- **D9 Reconciliation sweep.** On a timer: live intents past their time become `EXPIRED`; live intents whose appointment was cancelled or expired
  become `EXPIRED`; successful intents whose appointment was cancelled or expired get `REFUND_REQUIRED`. The sweep asks the appointment module
  through a port and never reads its tables.
- **D10 Who reads.** The payer reads their own intent; everyone else gets 404. The provider learns of payment from the appointment becoming
  `CONFIRMED` and a notification. Create, success, failure, rejection and the sweep's changes are audited.
- **D11 Invoice.** Each intent has a unique invoice number and the price breakdown. It is a record of the charge, not a tax invoice; tax
  invoicing is a regulatory item outside this slice.
- **D12 Limits.** Creating an intent 10 a minute; the webhook 120 a minute per source; reading a payment 60 a minute.
- **D13 Separation.** The `payments` schema has its own database role. The appointment module exposes a port for the facts payments needs and for
  confirming a paid appointment; neither module reads the other's tables.

## 5. Abuse scenarios and tests

| # | Scenario | Control | Test |
|---|---|---|---|
| P1 | Forged webhook: no signature, wrong secret, altered body, old or future timestamp, malformed header | D6 | `PaymentWebhookIT.forgedCallbacksAreRefused` |
| P2 | A valid event replayed | D6 | `PaymentWebhookIT.aReplayedEventDoesNothing` |
| P3 | The callback says paid but the provider says not | D6 | `PaymentWebhookIT.theProviderIsAskedBeforeSuccess` |
| P4 | Wrong amount, currency or reference; unknown reference | D6, D7 | `PaymentWebhookIT.aMismatchIsRejected` |
| P5 | Someone other than the booking account creates or reads an intent | D4, D10 | `PaymentSecurityIT.onlyThePayerCreatesAndReads` |
| P6 | The client sends an amount or other fields; malformed ids | D4 | `PaymentSecurityIT.theClientCannotChooseTheAmount` |
| P7 | Double tap, retries and parallel requests create two charges | D4 | `PaymentIntentIT.oneLiveIntentPerAppointment` |
| P8 | Pay before accept, after due, after cancel; late success | D3, D7 | `PaymentIntentIT.onlyWhileAwaitingPayment`, `PaymentWebhookIT.aLateSuccessNeedsARefund` |
| P9 | Book a priced slot without or with the wrong total | D2 | `PricedBookingIT.theTotalMustBeAcknowledged` |
| P10 | Negative, huge, fractional or misplaced prices | D1 | `PricedBookingIT.hostilePricesAreRefused` |
| P11 | Two success events at once | D6, D8 | `PaymentWebhookIT.racingSuccessesPostOnce` |
| P12 | Ledger tampering and unbalanced postings | D8 | `LedgerIT.theLedgerCannotBeChangedOrUnbalanced` |
| P13 | The sandbox runs without a secret or when disabled | D5 | `PaymentSandboxConfigTest`, `PaymentsOffIT.theWebhookIsOffWhenTheSandboxIsOff` |
| P14 | Errors or logs reveal the secret, signature or other people's data | D6, D10 | `PaymentWebhookIT.forgedCallbacksAreRefused` (no echo), `PaymentSecurityIT` |
| P15 | Flooding the intent or webhook routes | D12 | `PaymentLimitsIT` |
| P16 | The payments role touching other schemas | D13 | `DatabaseRoleIsolationTest`, `ArchitectureTest` |
| P17 | A paid appointment is confirmed, the unpaid one expires, the sweep flags refunds | D3, D9 | `PaymentFlowIT.theWholeJourney`, `PaymentFlowIT.theSweepFlagsAndExpires` |

## 6. Risk rating

High. Money moves and the ledger is the record of it. Mitigated by server-side amounts, signed and deduplicated callbacks verified against the
provider, a database-enforced balanced append-only ledger, and a sandbox that cannot run unconfigured. The residual risk is the real provider's
behaviour, which cannot be tested until a contract and sandbox keys exist.

## 7. Not covered

A real provider and its signature scheme; refunds, partial refunds, disputes and chargebacks; payouts and settlement to providers; daily
reconciliation against a provider statement; tax invoices; anti-money-laundering and know-your-customer duties; fees and taxes (modelled as
zero); currencies other than TZS; payment methods and the payer's phone number; pay-at-facility; a staff screen for follow-ups.
