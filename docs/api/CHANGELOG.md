# API changelog

Every endpoint is versioned in the path (`/api/v<N>`). Adding an optional field or a new endpoint stays in the current
version. Removing or renaming a field, changing a type or meaning, or rejecting input that used to be valid is a
breaking change: it gets a new version, the old version keeps working and is marked deprecated (`Deprecation` and
`Sunset` headers) with its retirement date recorded here. An architecture test fails the build if a controller is not
mounted under `/api/v<N>`.

## v1 (current)

| Area | Endpoint | Who |
|---|---|---|
| Telehealth | `POST /telehealth/sessions`; `GET /telehealth/sessions/{id}`; `POST /telehealth/sessions/{id}/waiting-room`, `/admit`, `/remove`, `/join-token`, `/connection-problems`, `/end` | the patient who booked and the assigned clinician only; off by default. An open visit goes on when the consultation record is completed; a completed appointment gets no new visit |
| Radiology | `POST`, `GET /admin/imaging-examinations`; `POST /admin/imaging-examinations/{id}/approval`, `/withdrawal` | clinical reviewers |
| Radiology | `GET /imaging-examinations`; `GET /radiology-centres/{facilityId}/examinations`; `PUT /radiology-centres/{facilityId}/examinations/{examinationId}` | signed in; the centre's manager to set |
| Radiology | `POST`, `GET /encounters/{encounterId}/imaging-orders`; `POST /imaging-orders/{id}/cancellation`, `/acknowledgement` | the consultation's participants; changes by the responsible clinician |
| Radiology | `GET /patients/me/imaging-orders` | patient |
| Laboratory, Radiology | `GET /laboratories/mine`, `GET /radiology-centres/mine` | verified staff: where they work |
| Laboratory, Radiology | `GET /professionals/me/critical-lab-results`, `/critical-imaging-reports` | referring clinician |
| Notifications | new `kind` values for results and critical escalation; `subjectType` may be `LAB_ORDER` or `IMAGING_ORDER` | clients must tolerate new values |
| Radiology | `GET /radiology-centres/{facilityId}/orders`; `POST /imaging-orders/{id}/schedule`, `/performance`, `/reports` | verified staff approved there; reports by doctors only |
| Laboratory | `POST`, `GET /admin/lab-tests`; `POST /admin/lab-tests/{id}/approval`, `/withdrawal` | clinical reviewers |
| Laboratory | `GET /lab-tests`; `GET /laboratories/{facilityId}/tests`; `PUT /laboratories/{facilityId}/tests/{testId}` | signed in; the laboratory's manager to set |
| Laboratory | `POST`, `GET /encounters/{encounterId}/lab-orders`; `POST /lab-orders/{id}/cancellation`, `/results/{testId}/acknowledgement` | the consultation's participants; changes by the responsible clinician |
| Laboratory | `GET /patients/me/lab-orders` | patient |
| Laboratory | `GET /laboratories/{facilityId}/orders`; `POST /lab-orders/{id}/specimens`, `/results/{testId}`, `/results/{testId}/authorisation`; `POST /lab-specimens/{id}/receipt`, `/rejection` | verified laboratory staff approved there |
| Public | `GET /api/v1/public/emergency-guidance?lang=sw\|en` | anyone, no sign-in |
| Account | `GET /api/v1/users/me` | signed-in user |
| Account administration | `GET /api/v1/admin/users/by-subject/{subject}`, `PUT`/`DELETE /api/v1/admin/users/{userId}/roles/{role}`, `POST`/`DELETE /api/v1/admin/users/{userId}/suspension` | platform administrator |
| Patient | `POST`/`GET /api/v1/patients/me`, `GET /api/v1/patients/me/identity` | the patient themself |
| Professional | `POST /api/v1/professional-registry/lookups`, `POST /api/v1/professionals/submissions`, `GET /api/v1/professionals/me`, `POST /api/v1/professionals/me/resubmission` | the applicant |
| Professional verification | `GET /api/v1/admin/professional-verifications`, `GET …/{id}`, `POST …/{id}/decision`, `POST …/{id}/suspension` | verification officer |
| Facility | `POST /api/v1/facilities`, `GET /api/v1/facilities/mine`, `GET /api/v1/facilities/{id}`, `POST`/`GET /api/v1/facilities/{id}/affiliations`, `POST …/affiliations/{affiliationId}/decision` | facility members; affiliation request by a professional |
| Facility verification | `GET /api/v1/admin/facility-verifications`, `POST …/{id}/decision`, `POST …/{id}/suspension` | verification officer |
| Phone sign-in | `POST /api/v1/auth/otp/challenges` (app), `POST /api/v1/internal/auth/otp/verify` (Keycloak only) | anyone / Keycloak |
| Facility details | `GET /api/v1/facilities/search`, `POST /api/v1/facilities/{id}/licences`, `PATCH /api/v1/facilities/{id}/profile`, `GET /api/v1/facilities/{id}/changes`, `POST`/`GET /api/v1/facilities/{id}/branches`, `POST …/branches/{branchId}/closure` | signed-in user (search), facility members and administrators |
| Facility licence review | `POST /api/v1/admin/facility-verifications/{id}/licences/{licenceId}/decision` | verification officer |
| Consent | `GET`/`POST /api/v1/patients/me/consents` | the patient themself |
| Dependants | `POST`/`GET /api/v1/patients/me/dependants`, `GET …/{dependantId}/identity`, `DELETE …/{dependantId}` | the patient themself |
| Discovery | `GET /api/v1/discovery/facilities`, `GET /api/v1/discovery/providers` | any signed-in person (30 requests a minute, both searches together) |
| Facility services | `PUT`/`GET /api/v1/facilities/{id}/services` | facility owner or administrator (change); members and verification officers (read) |
| Appointments | `POST`/`GET /api/v1/professionals/me/availability`, `DELETE …/availability/{slotId}`, `GET /api/v1/professionals/me/appointments` | the signed-in professional (verified and current) |
| Appointments | `GET /api/v1/discovery/providers/{providerId}/slots` | any signed-in person (shares the discovery limit) |
| Appointments | `POST`/`GET /api/v1/appointments`, `GET …/{id}`, `POST …/{id}/cancel` | the patient who booked it (a guardian for a dependant); cancel also by the assigned professional |
| Appointments | `POST /api/v1/appointments/{id}/decision`, `POST …/{id}/outcome` | the assigned professional |
| Payments | `POST /api/v1/payments/intents`, `GET /api/v1/payments/{id}` | the patient who booked the appointment (10 opens and 60 reads a minute) |
| Payments | `POST /api/v1/webhooks/payments/{provider}` | the payment provider's servers, no sign-in, authenticated by signature (120 a minute per source) |
| Payouts | `GET /api/v1/payouts/balance`, `GET`/`PUT /api/v1/payouts/account`, `DELETE …/account/pending`, `POST`/`GET /api/v1/payouts`, `POST …/{id}/cancel` | the signed-in professional, their own only (10 writes and 60 reads a minute); `PUT` and `POST` need a verified, current professional |
| Payout operations | `GET /api/v1/admin/payouts`, `GET …/{id}` | support agent, platform administrator |
| Payout operations | `POST /api/v1/admin/payouts/{id}/review` (support agent), `POST …/{id}/decision` (platform administrator, never the reviewer) | staff, second factor required |
| Follow-up | `POST`/`GET /api/v1/encounters/{id}/care-episode`, `GET /api/v1/care-episodes/{id}`, `POST …/{id}/closure`, `POST …/{id}/follow-ups`, `GET /api/v1/follow-ups/{id}`, `POST …/{id}/cancellation`, `POST …/{id}/review`, `GET /api/v1/professionals/me/follow-ups` | the responsible professional of the encounter (10 writes and 60 reads a minute) |
| Follow-up | `POST /api/v1/follow-ups/{id}/responses`, `GET /api/v1/patients/me/follow-ups` | the patient who booked the encounter (a guardian for a dependant) |
| Appointments | `POST /api/v1/appointments/{id}/reschedule` | the patient who booked it (`Idempotency-Key` required) |
| Appointments | `POST /api/v1/appointments/{id}/reschedule-request` | the assigned professional |
| Appointments | `POST /api/v1/appointments/{id}/check-in` | active staff of the appointment's facility (owner, administrator, staff), or the assigned professional |
| Appointments | `POST /api/v1/appointments/{id}/arrival` | the assigned professional (home visits only) |
| Appointments | `GET /api/v1/facilities/{facilityId}/appointments` | active staff of that facility; others get 404 |
| Notifications | `GET /api/v1/notifications`, `POST …/{id}/read`, `POST …/read-all` | the signed-in person, their own entries only |
| Encounters | `POST /api/v1/appointments/{id}/encounter`, `POST /api/v1/encounters/{id}/records`, `POST …/{id}/completion` | the responsible, current professional |
| Encounters | `GET /api/v1/encounters/{id}`, `GET …/{id}/records` | the responsible professional and the patient it is about (guardian for a dependant); every read audited |
| Encounters | `GET /api/v1/professionals/me/encounters`, `GET /api/v1/patients/me/encounters` | the professional; the patient or guardian (60 reads a minute) |
| Nursing | `GET /api/v1/nursing/procedures`, `GET …/procedures/{code}` | any signed-in person; published content only (60 reads a minute) |
| Nursing | `POST /api/v1/admin/nursing-procedures`, `PUT …/{id}` | clinical reviewers (second factor); a draft is changed by its author only |
| Nursing | `POST /api/v1/admin/nursing-procedures/{id}/approval`, `…/retirement` | clinical reviewers; the approver is never the author |
| Nursing | `GET /api/v1/admin/nursing-procedures`, `GET …/{id}` | clinical reviewers |
| Nursing | `POST /api/v1/encounters/{id}/nursing-procedures`, `GET …/nursing-procedures` | the responsible nurse or midwife writes; they and the patient (guardian for a dependant) read; every read audited |
| Prescriptions | `POST /api/v1/encounters/{id}/prescriptions`, `POST /api/v1/prescriptions/{id}/cancellation` | the responsible, current doctor or dentist (the prescriber only for cancelling) |
| Prescriptions | `GET /api/v1/encounters/{id}/prescriptions`, `GET /api/v1/prescriptions/{id}` | the prescriber and the patient it is about (guardian for a dependant); every read audited |
| Prescriptions | `GET /api/v1/patients/me/prescriptions` | the patient or guardian (60 reads a minute) |
| Audit | `GET /api/v1/audit/events`, `GET /api/v1/audit/chain-verification` | compliance officer, DPO / security officer |

Errors use one JSON contract (RFC 9457 problem details): 400 invalid input, 401 not signed in, 403 not allowed,
404 not found (also used when the caller may not know the resource exists), 409 conflict, 411/413 body limits,
422 rule violated, 429 rate limited, 500 generic with a reference. The full contract, with schemas, examples and the rules per route, is in [openapi-v1.yaml](openapi-v1.yaml) (OpenAPI 3.1); a test keeps it in step with the code.

`POST /api/v1/facilities` and `POST /api/v1/patients/me/dependants` accept an optional `Idempotency-Key` header. `POST /api/v1/appointments` requires it.

Before v1 is released: the affiliation request (`POST /api/v1/facilities/{id}/affiliations`) now also requires
`startDate`, `workArrangement` and `current` (and `endDate` when not current). That would be a breaking change once
clients exist; no client uses v1 yet, so it was made in place.

Also before v1 is released, made in place because no client uses v1 yet:

- Roles. New role value `SUPER_ADMIN`. Account administration is open to a super admin or a platform admin; only a super
  admin may grant, remove or suspend an admin-tier account (`SUPER_ADMIN`, `PLATFORM_ADMIN`).
- `GET /api/v1/users/me` lists the roles that apply to the current token. A staff role is not listed, and not applied,
  on a token that does not show a second factor (`acr` 2 or higher).
- Facility membership. The person who registers a facility is its `OWNER` (`myRole` was `ADMIN`). `ADMIN` and `STAFF`
  keep their meaning; there is exactly one active owner per facility.
- Profession. New value `LABORATORY_TECHNICIAN`.

## Changes by phase

What a client can see changed in each completed phase, in addition to the endpoint table above. Every phase and every
fix that changes what a client sees gets an entry here and, where a route or schema changed, in
[openapi-v1.yaml](openapi-v1.yaml), in the same pull request.

### Phone sign-in for patients (settles ADR-011)

New in v1, additive. The browser sign-in with PKCE is unchanged and is still the only way in for professionals and staff.

- **`POST /api/v1/auth/otp/challenges`** (`requestSignInCode`, no token): body `phoneNumber` (Tanzanian mobile, `+255…`, `255…` or `0…`) and `deviceId`
  (a random per-install string). Sends a six-digit code by SMS, valid five minutes, once; answers `201` with `challengeId`, `validForSeconds`,
  `resendAfterSeconds`. The answer is the same for every well-formed number. Limits answer `429` with `Retry-After` and never say which one:
  a minute between codes per number, 3 an hour and 10 a day per number, 5 an hour per device, 20 an hour per source address, a platform
  daily cap, an hour's block after 10 wrong codes on a number. `503` when no SMS sender is configured; `422` for a number that is not a Tanzanian mobile.
- **Then the app asks Keycloak, not this API, for tokens**: `POST /realms/afya/protocol/openid-connect/token` with `client_id=afya-mobile`,
  `grant_type=password`, `otp_challenge`, `otp_code`, `scope=openid`. No password is read: the client is bound to a one-step flow that checks the
  code. Wrong, expired, used and unknown codes all give `401 invalid_grant`; five wrong codes lock the challenge. A first sign-in creates the
  account with the `patient` role; an account that holds any other role cannot sign in this way. Tokens, refresh and logout are Keycloak's, as before.
- **`POST /api/v1/internal/auth/otp/verify`** (`verifySignInCodeForKeycloak`) is for Keycloak only, authenticated by `X-Afya-Internal-Key`; with no key
  configured it is `404`. Apps never call it, and the gateway must not publish `/api/v1/internal/**`.
- Configuration: `AUTH_OTP_INTERNAL_KEY` (shared with Keycloak) and `AUTH_OTP_SANDBOX_SMS_ENABLED` (development only). No real SMS provider yet:
  until one is added, phone sign-in answers `503` outside development.

### Phase 5, slice C: payouts to professionals

New in v1, all additive. Nothing that worked before is refused.

- **Professional routes** (new tag *Payouts*, under `/api/v1/payouts`): `GET /balance` (`getPayoutBalance`),
  `GET`/`PUT /account` (`getPayoutAccount`, `setPayoutAccount`), `DELETE /account/pending` (`cancelPayoutAccountChange`),
  `POST /` (`requestPayout`, `Idempotency-Key` required), `GET /` (`listMyPayouts`), `POST /{id}/cancel` (`cancelPayout`).
  Only the caller's own rows are reachable; someone else's payout is `404`. Setting a number and asking for a payout need a
  verified, current professional (`403` otherwise); reading and cancelling stay possible after a suspension.
- **Staff routes** (new tag *Payout operations*, under `/api/v1/admin/payouts`): `GET /`, `GET /{id}`, `POST /{id}/review`
  (`reviewPayout`), `POST /{id}/decision` (`decidePayout`). Staff see ids, amounts, states, notes and a masked number, never a
  name or a full number.
- **Who may do what.** New rights on existing roles, no new role: every profession holds `PAYOUT_MANAGE_OWN`, `SUPPORT_AGENT`
  holds `PAYOUT_REVIEW`, `PLATFORM_ADMIN` holds `PAYOUT_DECIDE`. Two people are needed: the reviewer and the approver must differ,
  and neither can be the professional themself (`403`, also enforced by the database).
- **What can be withdrawn.** Earnings from visits completed more than 7 days ago, less refunds and what is already paid or
  asked for; never below zero. `GET /balance` also shows what is still in hold, not yet completed, disputed, and a `shortfallAmount`
  when a refund after a payout left more paid out than earned. Whole shillings, at least 10,000 and at most 5,000,000 a payout, one
  open payout at a time.
- **Payout number.** A Tanzanian mobile-money number, `+255…`, `255…` or `0…`. The first number and every change wait 48 hours
  before use, can be cancelled meanwhile, and are not applied while a payout is open. It is stored encrypted and only ever
  shown masked (`255*****678`). One number belongs to one professional.
- **States.** `REQUESTED`, `REVIEWED`, `APPROVED`, `SUBMITTED`, `SUCCEEDED`, `FAILED`, `REJECTED`, `CANCELLED`. A payout is `SUCCEEDED`
  only after the provider's confirmed callback; a professional can cancel until it is approved.
- **Provider callback.** `type` also accepts `PAYOUT` (`merchantReference` is the payout's reference, `status` `SUCCEEDED` or
  `FAILED`). Existing callbacks are unchanged. The provider's statement now also carries payout lines, which are matched like the
  others (`PAYOUT` is a new `itemKind` value on reconciliation exceptions).
- **Notifications.** New kinds `PAYOUT_ACCOUNT_CHANGE_PENDING`, `PAYOUT_ACCOUNT_CHANGED`, `PAYOUT_ACCOUNT_CHANGE_CANCELLED`,
  `PAYOUT_SUCCEEDED`, `PAYOUT_FAILED`, `PAYOUT_REJECTED`; `subjectType` also has `PAYOUT` and `PAYOUT_ACCOUNT`. Clients that switch on
  `kind` or `subjectType` must handle the new values. No entry carries an amount or a number.
- **Switch.** `afya.payments.payouts.enabled=false` (env `PAYMENTS_PAYOUTS_ENABLED`) stops new numbers and new requests (`422`);
  balances stay readable.
- **Limits.** Professional writes 10 a minute, reads 60 a minute; staff writes 30, reads 60; per user.
- **Not yet.** A real provider and real mobile-money payout (only the sandbox exists), a name check on the receiving number, tax
  and withholding statements, batch payouts, and a process for recovering a shortfall.

### Phase 5, slice B: refunds, disputes, provider statements

New in v1, all additive. Nothing that worked before is refused.

- **Staff routes** (new tag *Payment operations*, all under `/api/v1/admin`): `GET /payments`, `GET /payments/{id}`,
  `POST /payments/{id}/refunds` (`requestRefund`, `Idempotency-Key` required), `GET /refunds`, `GET /refunds/{id}`,
  `POST /refunds/{id}/decision` (`decideRefund`), `GET /disputes`, `GET /reconciliation/exceptions`,
  `POST /reconciliation/exceptions/{id}/resolution` (`resolveReconciliationException`), `GET /reconciliation/statements`.
  They show ids, amounts and states only, never who paid. Lists take `limit` (at most 50) and `offset`.
- **Who may do what.** New rights on existing roles, no new role: `SUPPORT_AGENT` asks for a refund (`REFUND_REQUEST`),
  `PLATFORM_ADMIN` decides it (`REFUND_DECIDE`) and resolves exceptions (`PAYMENT_EXCEPTION_RESOLVE`); both read
  (`PAYMENT_OPS_VIEW`). Nobody decides their own request (`403`). Both roles need the second factor like every platform role.
- **Refunds.** Whole shillings, at least 1, never more than what is left of the payment (refunded or on its way, and disputes
  lost, are taken off); the payment must be `SUCCEEDED` with no open dispute. States: `REQUESTED`, `APPROVED`, `SUBMITTED`,
  `SUCCEEDED`, `FAILED`, `REJECTED`. A refund is `SUCCEEDED` only after the provider confirms it.
- **Automatic refunds.** When an appointment with a paid payment is cancelled (or can no longer use its payment) the platform
  refunds what is left in full, without staff. The owner chose to refund every cancellation. It can be switched off with
  `afya.payments.auto-refund-enabled=false`; staff can still refund by hand. After 3 failed automatic refunds the payment waits
  for staff.
- **Patient view.** `Payment` gains `refundedAmount`, `refundState` (`NONE`, `PARTIAL`, `FULL`), `disputed` and `refunds`
  (id, amount, reason, status, dates). `followUp: REFUND_REQUIRED` now clears itself when everything is refunded.
- **Provider callback.** The body gains optional `type` (`PAYMENT` by default, `REFUND`, `DISPUTE`) and `referenceId` (the
  provider's dispute id, required for `DISPUTE` only); `status` also accepts `OPENED`, `WON`, `LOST` for disputes. Existing
  payment callbacks are unchanged. Refunds and disputes count only after the provider confirms them when asked.
- **Disputes** are opened and closed only by the provider's callbacks. An open one blocks refunds; a lost one books the loss once;
  a closed one never changes.
- **Provider statements.** The platform pulls the provider's statement for each missing day (UTC) up to yesterday, at most
  7 days back, and matches every line with a payment, refund or dispute. A difference becomes one exception
  (`UNKNOWN_AT_PLATFORM`, `AMOUNT_MISMATCH`, `STATE_MISMATCH`, `MISSING_AT_PROVIDER`) for staff to resolve with a note.
- **Limits.** Staff writes 30 a minute, staff reads 60 a minute, per user.
- **Not yet.** Tax invoices and fees, a real provider (only the sandbox exists), and a rule for late cancellations. (Payouts
  to professionals came in slice C.)

### Phase 5, slice A: prices, payment, ledger

New in v1, all additive. Nothing that worked before is refused, except where noted.

- **Prices.** `POST /professionals/me/availability` accepts optional `serviceAmount`, and for home visits `travelAmount` and
  `consumablesAmount` (whole Tanzanian shillings, at most 10,000,000 in total; a fraction or a negative number is refused).
  Every slot and every appointment now has a `price` object (`serviceAmount`, `travelAmount`, `consumablesAmount`,
  `platformFeeAmount`, `taxAmount`, `totalAmount`, `currency: TZS`); a free slot has all zeros. The price is copied to the
  appointment at booking and does not change afterwards.
- **Booking a priced slot** needs `acknowledgedTotalAmount` equal to the slot's total (`422` otherwise). A free slot is booked as
  before. **Behaviour change for priced slots only:** a priced appointment cannot be rescheduled (`422`, cancel and book again).
- **New appointment state `AWAITING_PAYMENT`** (and `paymentDueAt`). Accepting a priced appointment moves it here instead of
  `CONFIRMED`; a confirmed payment moves it to `CONFIRMED`; an unpaid one becomes `EXPIRED` with the new
  `statusReason: PAYMENT_NOT_MADE`. Clients that switch on `status` need to handle the new value. Accepting a free appointment
  still gives `CONFIRMED`.
- **Notifications.** New kinds `APPOINTMENT_PAYMENT_REQUIRED` (patient) and `APPOINTMENT_PAID` (provider).
- **Payments.** `POST /payments/intents` (with `Idempotency-Key`) opens a payment for an appointment awaiting payment; the amount
  comes from the stored price, never from the request. `GET /payments/{id}` reads it. Only the account that booked may use them.
- **Provider callback.** `POST /webhooks/payments/{provider}` is the one public route that changes data. It is authenticated by
  an HMAC signature with a five-minute window, accepts each event once, matches reference, amount and currency, and acts on a
  success only after asking the provider. Only a sandbox provider exists, switched on by `afya.payments.sandbox.enabled`
  (off by default; the route is `404` when off). No real provider is connected yet.
- **Not yet.** Payouts (came in slice C), tax invoices and platform fees (a payment that arrives
  after its appointment was cancelled is recorded and flagged `followUp: REFUND_REQUIRED`).

### Phase 4, slice D: home-visit steps

- New endpoint: `POST /api/v1/appointments/{id}/arrival` (`recordAppointmentArrival`). The assigned professional records that they arrived
  at the patient's home: a `CONFIRMED` home visit, from 60 minutes before the start until 60 minutes after the end. The appointment
  becomes `CHECKED_IN` and the patient gets one notification, kind `APPOINTMENT_PROVIDER_ARRIVED` (new value, no text).
- New appointment state `IN_PROGRESS`. Starting the consultation (`startEncounter`) sets it; completing the consultation completes the
  appointment from it. Clients that list the statuses must accept the new value.
- `startEncounter` for a home visit now needs the arrival first (`422` otherwise). A visit at the facility is unchanged.
- While `IN_PROGRESS`, cancelling, asking for a new time, checking in and `recordAppointmentOutcome` answer `422`.
- `recordAppointmentOutcome`: `NO_SHOW` is now also allowed from `CHECKED_IN` for a home visit (the provider came and nobody was there).
  For a visit at the facility it is still refused.
- Description fix: `startEncounter` said completing the encounter does not change the appointment; since slice B it completes it.
- No location, travel or presence proof is recorded; the arrival is the provider's statement.

### Phase 4, slice C: prescriptions

- New endpoints: see the `Prescriptions` rows above (5 operations). New tag `Prescriptions`.
- A prescription is signed when issued and can never be changed or deleted; it ends by expiry (1 to 90 days, default 30) or by
  cancellation. `status` (`ACTIVE`, `CANCELLED`, `EXPIRED`) is derived, not stored. A correction is a new prescription with
  `replacesPrescriptionId`, which cancels the old one in the same step.
- `POST /api/v1/encounters/{id}/prescriptions` **requires** `Idempotency-Key` (`422` without it) and `confirmsNoControlledMedicine: true`
  (the prescriber's attestation; controlled medicines are not supported).
- Medicines are free text for now; no catalogue, allergy or interaction checks exist yet. Clients must render all text as text.
- Only a doctor or dentist prescribes. Everyone else, including a pharmacist, gets `403` to write and `404` to read; a pharmacist's
  lookup arrives with Phase 6.
- Limits: 30 writes a minute; 60 reads a minute.
- Not yet: dispensing, verification code or QR, repeats and refills, medicine catalogue.

### Phase 4, slice B: nursing procedures

- New endpoints: see the `Nursing` rows above (9 operations). New tag `Nursing`.
- The catalogue holds no content until clinical governance writes it: nothing is seeded. A definition is a draft,
  then published by a **different** reviewer, then possibly retired. A published version never changes (the database
  refuses it); a change is a new draft with the next `version`. Exactly one version of a code is published.
- A procedure record names the code and the `version` it was done under, so old records stay readable after a new
  version is published.
- `POST /api/v1/encounters/{id}/nursing-procedures` **requires** `Idempotency-Key` (`422` without it). `PERFORMED`
  needs every applicable check to be true; otherwise record `DECLINED` or `ESCALATED` with a reason in `note`.
- Behaviour change: `POST /api/v1/encounters/{id}/completion` now also completes the appointment (from `CONFIRMED` or
  `CHECKED_IN`). The provider's `POST …/outcome` afterwards finds it already completed (`4xx`). A cancelled or expired
  appointment is left as it is.
- New permissions `SERVICE_CATALOGUE_AUTHOR` and `SERVICE_CATALOGUE_APPROVE`, held by the clinical reviewer role only.
- Not yet: linking a bookable slot to a catalogue procedure, prices, stock, prescriptions, "arrived" and "in progress" visit steps.

### Phase 4, slice A: encounters and clinical records

- New endpoints: see the `Encounters` rows above (7 operations). New tag `Encounters`.
- Clinical records are signed when written and cannot be changed or deleted; a correction is a new record with
  `amendsRecordId`. After `COMPLETED` only amending records are accepted.
- `POST /api/v1/encounters/{id}/records` **requires** `Idempotency-Key` (`422` without it).
- Reading is audited and fails if the audit entry cannot be written. Staff roles (facility, platform, verification,
  compliance) have no access and get `404`. A suspended professional loses access at once; the patient keeps theirs.
- Record text is plain text: line breaks and signs such as `<90` are accepted; control characters and HTML-like tags
  are `422`. Clients must render it as text.
- Limits: 30 writes a minute per user; 60 reads a minute on encounters and the two lists.
- Not yet: nursing procedure definitions, prescriptions, attachments, break-glass and referral access, linking
  completion to the appointment outcome.

### Phase 3 completion: notifications, rescheduling, check-in, home visits

Added in place, because no client uses v1 yet. Everything new is optional for existing callers except where noted.

- New endpoints: `POST /appointments/{id}/reschedule`, `POST /appointments/{id}/reschedule-request`,
  `POST /appointments/{id}/check-in`, `GET /facilities/{facilityId}/appointments`, `GET /notifications`,
  `POST /notifications/{id}/read`, `POST /notifications/read-all`.
- `AppointmentStatus` has two new values, `CHECKED_IN` and `RESCHEDULE_REQUESTED`. `statusReason` has two new values,
  `PATIENT_LATE_CANCEL` (the patient cancelled less than 120 minutes before the start; recorded, never refused) and
  `PATIENT_RESCHEDULE`. A client that switches on these values must handle the new ones.
- `Appointment` has new fields `equipmentModel`, `visitAddress` and `rescheduledFrom` (all null when not applicable).
- Home visits. A `HOME_VISIT` slot must now carry `equipmentModel` (`PROVIDER_SUPPLIED`, `PATIENT_SUPPLIED` or
  `FACILITY_SUPPLIED`) when published, and other modes must not. Booking a home visit now needs `acknowledgedEquipment`
  equal to the slot's value and a `visitAddress` (10 to 200 characters); other modes refuse both. Home-visit slots
  published before this change had no equipment declaration and were withdrawn by the migration; providers publish them again.
- `POST …/outcome`: `COMPLETED` is also allowed from `CHECKED_IN`; `NO_SHOW` is not (the patient arrived).
- Unanswered requests: a `RESCHEDULE_REQUESTED` appointment expires after 24 hours, or when its start passes, like an
  unanswered booking request after 12 hours. Expiry now notifies both parties.
- Notifications are in-app entries that name the appointment but carry no name, time, place or address. They are queued
  with the change that causes them and delivered by a background relay, so an entry can appear a few seconds after the action.

### Phase 3: appointments and booking

- New endpoints: see the `Appointments` rows above (11 operations).
- `POST /api/v1/appointments` **requires** the `Idempotency-Key` header (`422` without it). Elsewhere the header is optional.
- A slot that is gone, past, withdrawn, or whose provider or facility is no longer verified is `404`, the same as one
  that does not exist; a slot someone else booked first is `409`.
- Limits: 20 booking attempts a minute per user; slot search shares the discovery read limit; at most 5 upcoming
  appointments per patient and 300 open slots per professional (`422`).
- Appointment responses show the patient by public reference only, never by name or internal id.
- Fix, applies to every endpoint: a query or path value of the wrong type (for example `?from=junk` or a path id that is
  not a UUID) returns `400` with `fields` naming the parameter. Before, the message repeated the submitted value.

### Phase 2: discovery, and the endpoint hardening

- New endpoints: `Discovery` and `Facility services` rows above.
- Every `/api/v1/admin/**` and `/api/v1/audit/**` route answers `403` to a caller who holds no platform role, before the
  request body is read. Before, a malformed body could get `400` first.
- The `/actuator` index page is no longer served; the response headers now include `Permissions-Policy`.

### Phase 7, slice A: follow-up after a visit

New in v1, all additive (new tag *Follow-up*, 11 operations). Nothing that worked before is refused. Written and tested as
described in [PHASE7A_SECURITY_REPORT.md](../security/PHASE7A_SECURITY_REPORT.md).

- **Care episode.** One per encounter (`POST /encounters/{id}/care-episode`, `openCareEpisode`; a second call for the same encounter is
  `409`; `GET` reads it). Closing (`POST /care-episodes/{id}/closure`) is refused with `422` while a follow-up is scheduled, due or waiting
  for review.
- **Follow-up.** `POST /care-episodes/{id}/follow-ups` (`scheduleFollowUp`, `Idempotency-Key` required; same key and body returns the
  first, another body `422`). Due between 1 hour and 180 days ahead; 1 to 10 follow-ups per episode; 1 to 10 questions of type
  `YES_NO`, `SCALE_0_10` or `SHORT_TEXT`. A clinician sets a red-flag threshold per question (`redFlagOn` `YES`/`NO` or
  `redFlagAtLeast` 0 to 10; `SHORT_TEXT` never flags). Text is plain text; markup and control characters are refused.
- **Answer.** `POST /follow-ups/{id}/responses` (`answerFollowUp`) once, from the due time until 7 days after it. The red flag is
  worked out on the server; clients cannot send it (unknown fields are `400`). A flagged answer sets `showEmergencyGuidance`.
- **Review.** `POST /follow-ups/{id}/review` with `NO_FURTHER_ACTION`, `BOOK_VISIT`, `PHONE_CALL_MADE` or `SENT_TO_EMERGENCY_CARE` and
  an optional note (500 characters, never shown to the patient).
- **Status** is derived: `SCHEDULED`, `DUE`, `RESPONDED`, `NEEDS_REVIEW`, `REVIEWED`, `MISSED`, `CANCELLED`. The patient's view
  hides thresholds, and hides the questions until the due time.
- **Who may do what.** New rights on existing roles, no new role: patients hold `FOLLOW_UP_RESPOND_OWN`; doctors, dentists, nurses,
  midwives and physiotherapists hold `FOLLOW_UP_MANAGE` and may act only on their own encounters, while verified and current (`403`
  after a suspension).
- **Not in this slice:** reminders and notifications for follow-ups (no new `kind` values yet), escalation of an unread red flag.

### Phase 6, slice A: dispensing against a digital prescription

New in v1, all additive (new tag *Pharmacy*, 8 operations). Nothing that worked before is refused. Threat model:
[PHASE6A_THREAT_MODEL.md](../security/PHASE6A_THREAT_MODEL.md).

- **Share.** The patient shares one active prescription with one verified pharmacy (`POST /pharmacy-shares`; `409` while another share
  of it is open), sees it in `GET /patients/me/pharmacy-shares`, and can withdraw it (`POST /pharmacy-shares/{id}/revocation`).
- **My pharmacies.** A verified pharmacist lists where they dispense (`GET /pharmacies/mine`).
- **Counter.** A verified pharmacist approved at that pharmacy lists what is waiting
  (`GET /pharmacies/{facilityId}/prescription-shares`), opens it (`GET /pharmacy-shares/{id}`), records what was handed over
  (`POST /pharmacy-shares/{id}/dispensings`, `Idempotency-Key` required) or turns it away
  (`POST /pharmacy-shares/{id}/rejection`). Never more than was prescribed, across all pharmacies; no substitution.
- **Not included:** medicine catalogue, stock, search, orders, payment, delivery and notifications.

### Medicine catalogue, pharmacy stock and medicine search (Phase 6, slice B)

New in v1, additive (new tag *Medicines*, 9 operations). Threat model: `docs/security/PHASE6B_THREAT_MODEL.md`.

- Clinical reviewers add catalogue entries; a different reviewer approves; entries can be withdrawn and batches recalled.
- A verified pharmacy's members state their stock by batch, with price (`PUT /pharmacies/{facilityId}/stock`).
- Anyone signed in searches medicines and sees nearby pharmacies that say they have one, without quantities.
- **Changed behaviour:** recording a dispensing is now refused (`422`) when a line names a recalled batch number.

### Pharmacy orders (Phase 6, slice C)

New in v1, additive (new tag *Pharmacy orders*, 10 operations). Threat model: `docs/security/PHASE6C_THREAT_MODEL.md`.

- A patient orders from one pharmacy, for collection or delivery; a pharmacist accepts or rejects; confirming holds stock for
  24 hours; handover needs the patient's 6-digit code. Money is paid to the pharmacy; the platform takes no payment here.
- **Changed behaviour:** medicine availability no longer counts packs held for an order.
- **Changed behaviour:** a pharmacy may declare the `HOME_VISIT` mode (it delivers); before, it was refused with `422`.

### Critical results: reads are audited per consultation (Phase 7, slice D fix)

- `GET /professionals/me/critical-lab-results` and `/critical-imaging-reports` now record an audit entry for each
  consultation whose results they return. Before, the entry named only the clinician. Requests and responses are unchanged.

### Critical results: the work lists are complete (Phase 7, slice D fix)

- **Changed behaviour:** `GET /professionals/me/critical-lab-results` and `/critical-imaging-reports` return every
  outstanding referral, longest waiting first. Before, they returned the 50 newest, so the oldest could be left off.

### Work queues: waiting work is never pushed off (Phase 7 fix)

- **Changed behaviour:** `GET /laboratories/{facilityId}/orders` and `/radiology-centres/{facilityId}/orders` list work
  still to do first (up to 200), then finished referrals (up to 50), newest first in each (before, the 100 newest of all).
