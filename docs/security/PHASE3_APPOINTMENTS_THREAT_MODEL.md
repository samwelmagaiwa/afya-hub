# Phase 3 threat model: provider availability and appointments

Standard: HCP-ARCH-003 section 31.2 (process), 31.4 (API rules), 31.6 (database). Requirements: PRD section 13 (states,
no overlap, database constraints and locking), section 12 (no double booking across locations), Phase 3 in the build
sequence (bookings are pay-at-facility or no-charge until Phase 5), HCP-UX-004 section 4.4 (booking journey).
Written before the code.

## 1. Scope of this slice

In: a verified professional publishes bookable slots at a facility they are approved at; a patient (or the guardian of a
dependant) finds open slots and books one; the provider accepts or declines; either side cancels; the provider records
the outcome (completed or no-show); unanswered requests expire; every change is audited and kept in a status history.

Out (see section 8): payment and price, reschedule, notifications, home-visit service requests with item and cost
disclosure, check-in and in-progress (they belong to encounters, Phase 4), teleconsultation sessions (Phase 6), facility
staff views, bulk cancellation when a provider or facility is suspended.

## 2. Assets and data

| Asset | Sensitivity | Where |
|---|---|---|
| Who is booked with whom, and when | High: it reveals that a person seeks care and from whom | `appointments.appointments` |
| Provider calendar | Medium: reveals working pattern and location | `appointments.slots` |
| Patient identity | High: not stored in this module at all. Only the patient's public reference and the user-less ids needed to join | n/a |
| Status history and audit entries | Integrity-critical (repudiation) | `appointment_status_history`, audit module |

No name, phone, date of birth, diagnosis or free text about the reason for the visit is collected or stored by this slice
(HCP-UX-004: no unapproved clinical triage).

## 3. Trust boundaries and entry points

Seven new endpoints, all under `/api/v1` and behind a signed-in token: publish, list and withdraw own slots (provider);
list open slots of a discoverable provider (patient, in the discovery rate-limit bucket); book, list own, read one, cancel
(patient and provider each for their own); decide and record outcome (provider). The expiry job is an internal entry point.
Cross-module calls go only through ports: the patient registry, the professional registry and the facility registry
answer; this module never reads their tables, and they never read its tables.

## 4. Decisions

| # | Decision |
|---|---|
| D1 | Slots are explicit rows created by the provider from a window (`startsAt`, `endsAt`, `slotMinutes` 10 to 120). The server generates the rows; at most 60 per request and 300 open per provider. A slot has one family and one mode. |
| D2 | Overlap is prevented by the database, not the application: an exclusion constraint on `(professional_id, tstzrange(starts_at, ends_at))` for non-withdrawn slots. It covers every facility, so a professional cannot be in two places at once. |
| D3 | A professional can publish only while verified and current (the same test discovery uses), only at a verified facility where their affiliation is approved and current, only for a family the facility says it offers in that mode, and only for a family their profession practises. The last mapping is an assumption pending clinical sign-off. |
| D4 | Booking locks the slot row (`FOR UPDATE`), re-checks that the slot is open, in the future and still offered by a verified provider at a verified facility, then inserts. A partial unique index (one live appointment per slot) is the backstop: concurrent bookers produce exactly one winner and 409 for the rest. |
| D5 | `Idempotency-Key` is required on booking. Same key and same request returns the original appointment; same key with another request is 422; concurrent duplicates are safe (primary key on user and key). |
| D6 | A booking is `PENDING_PROVIDER` until the provider accepts (`CONFIRMED`) or declines (`CANCELLED`). Pending requests older than the response window (default 12 hours) or whose slot has started become `EXPIRED`. Only server-side transitions exist; a client never sends a status. |
| D7 | Anti-hoarding: a patient has at most 5 live future appointments; a subject (patient or dependant) cannot hold two overlapping appointments (second exclusion constraint); slots must start at least 30 minutes ahead and at most 60 days ahead. |
| D8 | Object-level authorisation on every appointment call: only the booking patient (or guardian) and the assigned professional can read or act; everyone else, including other providers and facility staff, gets 404 (hidden is the same as missing). |
| D9 | The provider sees the patient's public reference and, for a dependant, the relationship; no name. How much identity a provider should see before confirming needs a privacy decision (section 8). |
| D10 | Transitions are single conditional updates (`WHERE status = expected`), so two simultaneous decisions cannot both win. Every transition appends a history row in the same transaction. |
| D11 | Times are stored as UTC instants. Input must carry an offset or `Z`. Display in Africa/Dar_es_Salaam is a client concern. |
| D12 | No free text anywhere in this slice: enums, ids and instants only. Cancellation carries a reason code chosen by the server from who cancelled. |
| D13 | New permission `APPOINTMENT_MANAGE_ASSIGNED` (scope: care relationship, not clinical) for providers. Patients use `BOOKING_MANAGE_OWN`, providers publish with `AVAILABILITY_MANAGE`; both already exist. |
| D14 | Rate limits: bookings and other writes under `/api/v1/appointments` at 20 a minute; slot search shares the discovery read bucket (30 a minute). Slot publishing falls under the professionals write bucket (10 a minute). |
| D15 | Provider name and facility name are copied into the appointment at booking, so lists need no other module and stay readable if a provider is later suspended. They are public facts already shown by discovery. |

## 5. Abuse scenarios (STRIDE) and the test for each

| # | Threat | Control | Test |
|---|---|---|---|
| S1 | Spoofing: anonymous or foreign-audience caller | Token validation, `@PreAuthorize` | `EndpointHardeningIT` covers the new routes automatically; unit checks per endpoint |
| S2 | IDOR: a patient reads or cancels another patient's appointment | D8, 404 | `BookingIT.aStranger_andAnotherProvider_cannotSeeAnAppointment` |
| S3 | A provider reads or decides another provider's appointment | D8 | `AppointmentLifecycleIT.aPatientCannotActAsTheProvider_andAnotherProviderCannotTouchIt` |
| S4 | A patient accepts, completes or marks their own appointment | Permission split; only providers hold `APPOINTMENT_MANAGE_ASSIGNED` | `AppointmentLifecycleIT.aPatientCannotActAsTheProvider_…` |
| S5 | Publishing for someone else, at an unaffiliated, unverified or suspended facility, as an unverified professional, for a family not offered | D3 | `AvailabilityIT.anUnverifiedProfessional_…`, `…theFacilityMustBeVerified_…`, `…aPatient_orAnUnregisteredUser_cannotPublish` |
| S6 | Double booking by concurrent requests | D4 | `BookingIT.twentyPatientsRaceForOneSlot_andExactlyOneWins` (20 simultaneous bookers, exactly one 201), `…aBookingAndAWithdrawalOfTheSameSlot_neverBothSucceed` |
| S7 | A professional in two places (overlapping slots, two facilities) | D2 | `AvailabilityIT.aProfessionalCannotBeInTwoPlacesAtOnce_…` |
| S8 | Hoarding: one patient books many slots or overlapping times | D7 | `BookingIT.aPatientCannotHoard_…`, `AvailabilityIT.aProfessional_cannotHoardMoreOpenSlotsThanTheLimit` |
| S9 | Provider never answers, blocking the slot and the patient | D6 expiry | `AppointmentLifecycleIT.anUnansweredRequestExpires_andFreesTheSlot` |
| S10 | Mass assignment: status, patientId, professionalId, facilityId in a body | `fail-on-unknown-properties`, DTO allow-list | `BookingIT.onlyAPatientBooks_andNothingTheClientSendsChoosesWhoOrWhat` |
| S11 | Replay and duplicate submission | D5 | `BookingIT.aRetryWithTheSameKey_…`, `…theKeyIsRequired_…` |
| S12 | Time abuse: past, far future, reversed, tiny or huge windows, offsets, overflow, thousands of slots | D1, D11 bounds | `AvailabilityIT.badWindows_areRefused_…`, `…openSlotQueries_areBounded` |
| S13 | Booking a withdrawn slot, or one whose provider or facility is no longer verified | D4 re-check, uniform 404 | `BookingIT.aSlotThatIsNoLongerOffered_isMissing_notAnError` |
| S14 | Enumeration of slot and appointment ids | Random UUIDs, uniform 404, read limit | covered by S2 and the hardening test |
| S15 | Illegal transitions: complete a pending one, decide twice, cancel a completed one, outcome before start | D10 | `AppointmentLifecycleIT` (matrix of every state and action) |
| S16 | Booking for someone else's dependant, or an expired or removed dependant | D8, port check | `BookingIT.aGuardianBooksForADependant_andNobodyElseCan` |
| S17 | Leaking internals: user ids, patient ids, other people's data in responses | DTOs with an allow-list | `BookingIT.responsesCarryNoInternalIds_…` |
| S18 | Scraping availability, spamming bookings | D14 | `AppointmentLimitsIT` |
| S19 | Repudiation: nobody can say who did what | Audit entry and history row per transition | `AppointmentLifecycleIT` (history and audit counts), `…theHistoryCannotBeChanged_…` |
| S20 | Injection in ids, filters and enums | Typed binding, parameterised SQL | `AppointmentSecurityIT.hostileText_…`, `…anIdentifierInThePath_…`, `EndpointHardeningIT` |

## 6. Risk rating

Impact high (care-seeking data), likelihood medium (publicly reachable, patient accounts are cheap). Residual risks are
the hoarding limits (a determined attacker with many accounts can still reserve slots until they expire, which is why
provider acceptance and expiry exist) and the identity question in D9.

## 7. Preventive and detective controls beyond the code

Alert on a patient account with repeated booking and cancelling, and on a provider who declines or lets requests expire
at a high rate. Neither exists yet.

## 8. Not covered

- Payment and price (Phase 5); bookings are no-charge or pay-at-facility.
- Reschedule and the `reschedule-requested` state: a patient cancels and books again.
- Notifications (no notification module yet): nobody is told when a request arrives or is decided.
- Home visits and nursing service requests with the "what is provided by whom" disclosure.
- Facility staff views of a facility's appointments and check-in (permission `FACILITY_CHECK_IN` exists, no endpoint).
- What happens to future appointments when a professional or facility is suspended: they remain, and slots stop being
  offered. A bulk-cancel and patient-notice process needs a decision.
- Provider-facing patient identity (D9) needs a privacy decision before names are shown.
- The profession to service-family mapping (D3) and the cancellation notice rules need clinical and product sign-off.
- Facility-level resource booking (rooms, equipment).
