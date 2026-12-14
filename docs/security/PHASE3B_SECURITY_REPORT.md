# Phase 3 completion (notifications, rescheduling, check-in, home visits) security report

Scope: the in-app notification inbox and the outbox that feeds it; the patient moving an appointment; the provider asking
for a new time; recording late cancellations; checking a patient in at the facility and the facility's own list; and the
home-visit "service request" (who supplies the equipment, and where to come). Threat model:
[PHASE3B_THREAT_MODEL.md](PHASE3B_THREAT_MODEL.md). Earlier part:
[PHASE3_SECURITY_REPORT.md](PHASE3_SECURITY_REPORT.md). Standard: HCP-ARCH-003 section 31. The API is in
[openapi-v1.yaml](../api/openapi-v1.yaml) (56 paths, checked against the code by `OpenApiDocumentTest` and validated with
an OpenAPI 3.1 validator); changes are listed in [CHANGELOG.md](../api/CHANGELOG.md).

## Status per control

| Control | Status | Evidence |
|---|---|---|
| A user reads and marks read only their own entries; another's entry is 404; list size bounded (N1, N5) | Verified and passing | `NotificationIT` (own entries, other users' entries, read twice, read-all, size and flag bounds, anonymous) |
| Entries and outbox rows carry no name, time, place or address (N2) | Verified and passing | `NotificationIT.entriesCarryNoNameTimeOrAddress` (stored rows and responses, for a home visit) |
| A refused change leaves no queued notification; a repeated delivery changes nothing (N3) | Verified and passing | `NotificationIT.aRefusedBookingLeavesNoOutboxRow`, `…deliveryIsRepeatable_…` |
| A poison row is parked after 10 attempts, audited, and does not block the rows behind it (N4) | Verified and passing | `NotificationIT.aRowThatKeepsFailingIsParkedAndAudited_…` |
| Old entries are removed (90 days) | Verified and passing | `NotificationIT.oldEntriesAreRemoved` |
| One reminder per confirmed appointment, none for others, sweep repeatable (M2) | Verified and passing | `NotificationIT.aReminderIsSentOnce_…` |
| Expiry notifies both parties | Verified and passing | `NotificationIT.anUnansweredRequest_…` |
| Reschedule is atomic: a failed one leaves the old appointment untouched and creates nothing (R1) | Verified and passing | `RescheduleIT.aFailedRescheduleChangesNothing` |
| Five racing reschedules of one appointment produce exactly one new appointment (R1) | Verified and passing | `RescheduleIT.fiveRacingReschedulesOfOneAppointment_…` |
| Same provider, family and mode only; chain limit 3 (R2) | Verified and passing | `RescheduleIT.onlyTheSameProviderAndServiceIsAllowed`, `…aChainOfMovesIsLimited` |
| Only the booker reschedules; not after the start or in a final state (R3) | Verified and passing | `RescheduleIT.onlyTheBookerCanReschedule_…` |
| Idempotency key required, same key returns the same new appointment, other request with that key refused, unknown fields refused (M1) | Verified and passing | `RescheduleIT.aRetryWithTheSameKey_…` |
| Provider's reschedule request: only the assigned provider, not twice, not after the start; unanswered ones expire after 24 h and free the slot (R4) | Verified and passing | `RescheduleIT.aProviderAsksForANewTime_…`, `…onlyTheAssignedProviderCanAsk`, `…anUnansweredRescheduleRequestExpires_…` |
| Late cancellation is recorded, not blocked (R5) | Verified and passing | `RescheduleIT.aLateCancellationIsRecordedNotBlocked_…` |
| Check-in only by active facility staff of that facility with the right, or the assigned provider; never the patient; others get 404 (C1) | Verified and passing | `CheckInIT.facilityStaffCheckAPatientIn_…`, `…anAdmin_theOwner_…`, `…nobodyElseCanCheckIn_…`, `…theBookingPatientCannotCheckThemselvesIn`, `…aRemovedMemberCannotCheckIn` |
| Check-in only for a confirmed visit at the facility, inside the window, once, and while the facility is verified (C2) | Verified and passing | `CheckInIT.onlyAConfirmedVisitAtTheFacility_…`, `…aVisitIsCheckedInOnce_…` |
| A checked-in patient cannot be marked a no-show or cancelled; the visit can be completed | Verified and passing | `CheckInIT.afterCheckIn_…` |
| Facility list only for members; non-members, other facilities, missing facilities all get the same 404 (C3) | Verified and passing | `CheckInIT.aMemberSeesOnlyTheirOwnFacility_…` |
| Facility list shows only allow-listed fields; window and page bounded (C4) | Verified and passing | `CheckInIT.theFacilityViewIsMinimal`, `…theFacilityViewIsBounded` |
| Home-visit slot declares the equipment arrangement; other modes refuse one (H1) | Verified and passing | `HomeVisitIT.aHomeVisitSlotMustSayWhoSuppliesTheEquipment_…` |
| Patient sees the arrangement before booking; booking needs the matching acknowledgement and an address (H1) | Verified and passing | `HomeVisitIT.thePatientSeesTheArrangementBeforeBooking`, `…aHomeVisitNeedsTheMatchingAcknowledgement_…`, `…aRescheduleKeepsTheAddress_…` |
| Address encrypted at rest, bound to its appointment, shown only to the two parties, never in the facility view, notifications or audit (H2) | Verified and passing | `HomeVisitIT.theAddressIsEncryptedAtRest_…`, `…aCiphertextCopiedToAnotherAppointmentIsNotReadable` |
| Address erased when the appointment is cancelled, completed or expires (H2) | Verified and passing | `HomeVisitIT.theAddressIsErasedWhenTheAppointmentEnds` |
| Markup and control characters in the address refused; length bounded (H3) | Verified and passing | `HomeVisitIT.hostileTextInTheAddressIsRefused`, `…aHomeVisitNeedsTheMatchingAcknowledgement_…` |
| No address or acknowledgement for a facility visit (H4) | Verified and passing | `HomeVisitIT.anAcknowledgementOrAddressIsRefusedForAVisitAtTheFacility` |
| Every new route refuses an anonymous caller, is documented, and meets the endpoint hardening checks | Verified and passing | `EndpointHardeningIT` (reads routes from the OpenAPI file), `OpenApiDocumentTest`, `AppointmentSecurityIT` |
| The notifications and appointments database roles cannot read or write other modules' tables; the new migrations apply under the role-per-module setup | Verified and passing | `DatabaseRoleIsolationTest`, `ArchitectureTest` |
| Rights table unchanged (no new permission); matrix document in step | Verified and passing | `AccessMatrixTest`, `AccessMatrixDocumentTest` |
| Two server instances running the relay or the sweeps at once | Implemented, not tested with two instances | the relay claims rows with `FOR UPDATE SKIP LOCKED`, the sweeps are conditional statements |
| Alerts on parked (dead) outbox rows, repeated reschedule requests, or many late cancellations | Not implemented | the dead-letter event is audited; needs the monitoring stack |
| SMS, push and e-mail delivery | Not implemented | in-app only in this phase (threat model section 8) |

## Review against HCP-ARCH-003 section 31.4

| Item | Result |
|---|---|
| Authentication on every endpoint | All 7 new routes require a signed-in caller; checked from the OpenAPI file by `EndpointHardeningIT`. |
| Authorization at the object, not only the route | Every read and change of an appointment checks that the caller is a party (patient who booked, assigned provider, or active member of the facility with the right). The facility id in the path of the facility list is only a lookup; membership is checked from the database. |
| IDOR | Appointments, notification entries and facilities answer 404 for anyone who may not know they exist. Tested for each. |
| Input validation | Free text (the address) goes through `PlainText`, then length checks; enums by pattern at the edge and by value in the service; ids are UUIDs; unknown fields refused. |
| Injection | All SQL is parameterised; the address is bound, never joined; the hostile-text test passes and the table stays intact. |
| Output encoding and data exposure | Responses are allow-lists; the address is decrypted only for the two parties; the facility view and notifications omit it. |
| Secrets and keys | No secret in code or tests; the address is encrypted with the existing field key and a per-appointment context. New configuration is in `application.yml` and `.env.example` (`MODULE_DB_PASSWORD_NOTIFICATIONS`). |
| Concurrency and integrity | Patient advisory lock, row lock on the slot, conditional updates, exclusion constraints, unique index; reschedule cancels the old appointment before inserting the new one in one transaction. |
| Audit | Reschedule, reschedule request, check-in, expiry and dead letters are audited; history rows record who moved what. Reading is not audited (see risk 1). |
| Logging | The relay logs only a row id and an exception class; no recipient, address or message content. |
| Rate limiting | The three new `POST` routes under `/api/v1/appointments` fall under its strict limit (20 a minute per user). The inbox, its two `POST` routes and the facility list (members only) use the general limit only; the strict limits cover non-`GET` calls on `/api/v1/facilities` and not this `GET`. The rate limit itself is verified by `AppointmentLimitsIT` for bookings; the new routes' limit is not separately tested. |
| Error handling | Uniform problem details; no value is echoed. |
| Data retention | Inbox entries 90 days; delivered outbox rows 7 days; the address is erased when the appointment ends. |

## Known risks and assumptions to decide

1. Reading is not audited: the inbox, the facility list and appointment reads leave no trace. A staff member browsing the
   facility list is not recorded. Same trade-off as in part 1; decide whether staff reads of patient references must be logged.
2. Delivery is in-app only. A patient who does not open the app misses a reminder or a request to choose another time,
   and an unanswered reschedule request expires after 24 hours. SMS and push are a later phase.
3. The equipment arrangement is the provider's declaration and the address is the patient's. The platform does not verify
   either, geocode the address, or check a service area, price or travel time.
4. A late cancellation is recorded only. No fee, no-show penalty or provider compensation follows from it; that needs a
   policy decision and the payments phase.
5. A provider can ask for a new time repeatedly and let the patient's slot expire. The strict rate limit bounds the pace,
   but there is no per-provider counter or alert. Watch the reschedule-request and expiry rates once there is traffic.
6. A parked (dead) outbox row is only audited. Someone has to look at it; there is no automatic retry after 10 attempts.
7. Check-in times use the server clock; a facility with a wrong wall clock cannot change them.
8. Home-visit slots published before this change had no equipment declaration; the migration withdrew them, so providers
   must publish them again. No client used them yet.

## Not in this phase

SMS, push and e-mail; fees for late cancellation or no-shows; a "provider has arrived" step for home visits; an
"in progress" status; registering walk-in patients at the facility; price, travel and service-area checks.
