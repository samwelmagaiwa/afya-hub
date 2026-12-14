# Phase 3 completion: threat model (notifications, reschedule, check-in, facility view, home-visit requests)

Written before the code, as HCP-ARCH-003 section 31.2 requires. It builds on
[PHASE3_APPOINTMENTS_THREAT_MODEL.md](PHASE3_APPOINTMENTS_THREAT_MODEL.md), whose decisions D1 to D15 still apply.
The Phase 3 table of the PRD lists scheduling, service requests, provider availability and notifications; the first and
third were delivered in PR #8. This slice finishes the rest.

## 1. Scope

1. **Notifications.** An in-app inbox. Events are written to a transactional outbox in the same transaction as the
   change, and a relay delivers them to the notifications module. SMS, push and e-mail are not built (no provider
   contract exists); the inbox is the channel.
2. **Reschedule.** The patient moves an appointment to another slot of the same provider (one transaction, new request
   goes back to the provider). The provider can ask the patient to reschedule (`RESCHEDULE_REQUESTED`). Cancellation
   notice is recorded, never enforced.
3. **Check-in and the facility's view.** Facility members, or the assigned provider, check a patient in at the facility
   (`CHECKED_IN`); facility members list the facility's appointments.
4. **Service requests for home visits.** A home-visit slot carries the equipment arrangement (who supplies what,
   PRD section 10). The patient must acknowledge it and give the visit address before the request exists.
5. **Reminders.** One reminder to the patient for a confirmed appointment due within 24 hours.

Out of scope: payment and price breakdown (Phase 5), the clinical prerequisites, referral and waste-disposal rules of a
nursing service (Phase 4 documentation), service areas and travel time, SMS or push delivery, in-progress state
(Phase 4).

## 2. Assets and data

| Data | Sensitivity | Where |
|---|---|---|
| Visit address of a home visit | High: where a person lives, tied to a care request | Encrypted field (`FieldCipher`, context bound to the appointment id); readable only by the booking patient and the assigned provider; erased when the appointment ends |
| Inbox entries | Medium: reveal that a person has dealings with a provider | `notifications.inbox`; kind and appointment reference only, never a name, time or address |
| Outbox rows | Medium | `appointments.outbox`; recipient user id, kind, appointment id |
| Patient and provider user ids on an appointment | Internal | Never returned by any endpoint |
| Check-in record | Low to medium | Status history and audit entry |

## 3. Trust boundaries and entry points

New routes: `GET /api/v1/notifications`, `POST /api/v1/notifications/{id}/read`, `POST /api/v1/notifications/read-all`,
`POST /api/v1/appointments/{id}/reschedule`, `POST /api/v1/appointments/{id}/reschedule-request`,
`POST /api/v1/appointments/{id}/check-in`, `GET /api/v1/facilities/{facilityId}/appointments`. Changed bodies: publish
(equipment arrangement) and booking (acknowledgement and address). Internal: the outbox relay and the reminder and expiry
sweeps (timers, no caller).

## 4. Decisions

- **D1 Outbox, not a direct call.** Every notification is an outbox row inserted in the same transaction as the state
  change (HCP-ARCH-003 31.7), so a failed delivery never loses the event and a rolled-back change never notifies.
  Delivery is at least once; the inbox has a unique key on (source, source id), so a repeat is a no-op. The relay claims
  rows with `FOR UPDATE SKIP LOCKED`, so several instances do not collide. A row that fails 10 times is marked `DEAD` and
  an audit entry records the count (dead letters are visible, replay is a deliberate act).
- **D2 Content is neutral.** The inbox holds a kind from a fixed list, the kind of thing it refers to and its id. No
  name, time, address or clinical word (UX specification, section 2). The client fetches the appointment through the
  normal authorised endpoint to show details.
- **D3 The inbox belongs to one user.** Every query is keyed by the caller's id taken from the token; another user's
  entry is 404. Entries are removed after 90 days.
- **D4 Recipients are fixed at the time of the event** from user ids stored on the slot and appointment when they were
  created, never from request data.
- **D5 Patient reschedule is one transaction.** Lock the patient, lock the new slot, move the old appointment to
  `CANCELLED` (reason `PATIENT_RESCHEDULE`), insert the new one as `PENDING_PROVIDER`. If anything fails nothing
  changes. Same provider, same service family and mode; at most 3 reschedules in a chain. `Idempotency-Key` required.
  A confirmed appointment returns to pending: the provider approves the new time.
- **D6 Provider reschedule request** moves `PENDING_PROVIDER` or `CONFIRMED` (before it starts) to
  `RESCHEDULE_REQUESTED`; the patient reschedules or cancels. If nothing happens within 24 hours, or the start passes,
  it expires and the slot is freed.
- **D7 Cancellation notice is recorded, not enforced.** A patient cancelling within 120 minutes of the start gets reason
  `PATIENT_LATE_CANCEL` and is never blocked: blocking would stop a person leaving a slot they cannot use, or hide a
  genuine emergency. Any fee or penalty belongs to Phase 5 and needs sign-off.
- **D8 Check-in** is for facility visits only, from `CONFIRMED`, from 60 minutes before the start until the end.
  Performed by an active member of the appointment's facility who holds `FACILITY_CHECK_IN`, or by the assigned
  provider. The facility must still be verified. The patient cannot check themselves in (no remote check-in, so it
  proves presence). Anyone else gets 404.
- **D9 The facility's view** shows the public reference, service, provider name, time and status: no relationship, no
  address, no provider id. Members only; a non-member gets 404 (the facility is not confirmed to exist). Period at most
  7 days, page at most 100.
- **D10 Equipment arrangement.** A `HOME_VISIT` slot must state `PROVIDER_SUPPLIED`, `PATIENT_SUPPLIED` or
  `FACILITY_SUPPLIED`; other slots must not. Booking must repeat the arrangement as read, or it fails: the patient
  cannot book without having been shown it, and cannot be surprised if the provider changed it (a slot is not edited,
  only replaced).
- **D11 Visit address** is plain-text-checked (`PlainText`), 10 to 200 characters, required for home visits and refused
  otherwise, stored encrypted, and set to null in the same statement that moves the appointment to a final state.
- **D12 Reminders** are one outbox row per appointment, marked by `reminder_sent_at`, so a repeated sweep does not
  repeat the reminder.

## 5. Abuse scenarios and tests

| # | Threat | Control | Test |
|---|---|---|---|
| N1 | Reading another user's notifications, or marking them read (IDOR) | D3 | `NotificationIT.aUserSeesOnlyTheirOwnEntries`, `…anotherUsersEntry_isMissing_…` |
| N2 | A notification carries a name, time or address | D2 | `NotificationIT.entriesCarryNoNameTimeOrAddress` |
| N3 | A change that rolls back still notifies, or a delivery failure loses the event | D1 | `NotificationIT.aRefusedBookingLeavesNoOutboxRow`, `…deliveryIsRepeatable_…` |
| N4 | A poison row blocks the queue | D1 | `NotificationIT.aRowThatKeepsFailingIsParkedAndAudited_…` |
| N5 | Notification flood (many events to one user) | Booking limits, rate limits, 90-day purge | `NotificationIT.oldEntriesAreRemoved`, `…listSize_isBounded` |
| R1 | Reschedule leaves two live appointments, or none | D5 | `RescheduleIT.aFailedRescheduleChangesNothing`, `…fiveRacingReschedulesOfOneAppointment_…` |
| R2 | Reschedule to another provider's slot, a different service, or past the chain limit | D5 | `RescheduleIT.onlyTheSameProviderAndServiceIsAllowed`, `…aChainOfMovesIsLimited` |
| R3 | A patient reschedules someone else's appointment | D8 pattern, 404 | `RescheduleIT.onlyTheBookerCanReschedule` |
| R4 | A provider holds a slot for ever with a reschedule request | D6 | `RescheduleIT.anUnansweredRescheduleRequestExpires_…` |
| R5 | Late cancellation blocked or hidden | D7 | `RescheduleIT.aLateCancellationIsRecordedNotBlocked` |
| C1 | Check-in by the patient, by another facility's staff, a stranger, or outside the window | D8 | `CheckInIT` (each case) |
| C2 | Check-in of a home visit or tele-consultation, of a non-confirmed appointment | D8 | `CheckInIT.onlyAConfirmedVisitAtTheFacility_…` |
| C3 | A facility member reads another facility's list, or learns that a facility exists | D9 | `CheckInIT.aMemberSeesOnlyTheirOwnFacility_…` |
| C4 | Staff see more than they need (relationship, address, provider id) | D9 | `CheckInIT.theFacilityViewIsMinimal` |
| H1 | Booking a home visit without seeing the arrangement, or with a changed one | D10 | `HomeVisitIT.aHomeVisitNeedsTheMatchingAcknowledgement_…` |
| H2 | Visit address stored in plain text, shown to a third party, kept after the visit | D11 | `HomeVisitIT.theAddressIsEncryptedAtRest_…`, `…aCiphertextCopiedToAnotherAppointment…`, `…theAddressIsErasedWhenTheAppointmentEnds` |
| H3 | Markup or injection in the address | D11 | `HomeVisitIT.hostileTextInTheAddressIsRefused` |
| H4 | An address sent for a facility visit, or an arrangement sent for a facility slot | D10, D11 | `HomeVisitIT.anAcknowledgementOrAddressIsRefusedForAVisitAtTheFacility` |
| M1 | Mass assignment on the new bodies | `fail-on-unknown-properties` | per class |
| M2 | Reminders repeated on every sweep | D12 | `NotificationIT.aReminderIsSentOnce_…` |

## 6. Risk rating

Impact high for the visit address (a home, linked to a care need), medium for the rest. Likelihood medium. After the
controls above: low for notifications and check-in, medium for home visits until service areas and safety rules exist.

## 7. Controls beyond the code

- A real SMS or push channel must send only a neutral text (no name, no service, no time) and be added behind the same
  outbox. That needs a licensed provider and a message-template sign-off.
- Alert on a growing count of `DEAD` outbox rows and on a high rate of reschedules or late cancellations by one account.
  No alerting stack exists yet.

## 8. Not covered

- SMS, push and e-mail delivery; notification preferences and opt-out.
- Price, travel charge and consumables for a home visit; travel time and service area; staff-safety rules; the clinical
  prerequisites, referral and waste-disposal details of a nursing service (Phase 4 documentation).
- Fees or penalties for late cancellation or no-show (Phase 5).
- Check-in for home visits (an "arrived" step) and the in-progress state (Phase 4).
- Facility staff cannot yet act on the patient list beyond check-in (no walk-in registration).
