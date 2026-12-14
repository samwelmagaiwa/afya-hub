# Phase 3 (appointments and booking) security report

Scope: providers publish bookable slots; a patient, or a guardian for a dependant, books one; the provider accepts or
declines; either side cancels; the provider records whether it took place; unanswered requests expire. Threat model:
[PHASE3_APPOINTMENTS_THREAT_MODEL.md](PHASE3_APPOINTMENTS_THREAT_MODEL.md). Standard: HCP-ARCH-003 section 31. The API is
in [openapi-v1.yaml](../api/openapi-v1.yaml), checked against the code by `OpenApiDocumentTest` (and validated with an
OpenAPI 3.1 validator).

## Status per control

| Control | Status | Evidence |
|---|---|---|
| Only signed-in callers, on all 11 operations (S1) | Verified and passing | `AppointmentSecurityIT.everyRoute_refusesACallerWhoIsNotSignedIn`, `EndpointHardeningIT` (reads the new routes from the OpenAPI file) |
| A patient cannot read, cancel or decide another's appointment; a stranger and another provider get 404 (S2, S3, D8) | Verified and passing | `BookingIT.aStranger_andAnotherProvider_cannotSeeAnAppointment`, `AppointmentLifecycleIT.aPatientCannotActAsTheProvider_…` |
| Only a provider decides or records an outcome (S4) | Verified and passing | same, plus `AccessMatrixTest.managingAssignedAppointments_…` |
| Publishing needs a verified, current professional with an approved affiliation at a verified facility that offers the service; the profession must practise it (S5, D3) | Verified and passing | `AvailabilityIT` (unverified, unaffiliated, suspended, wrong family, wrong mode, suspended facility, missing facility) |
| Exactly one of 20 simultaneous bookers wins a slot (S6, D4) | Verified and passing | `BookingIT.twentyPatientsRaceForOneSlot_andExactlyOneWins`; the database also refuses a second live booking per slot (unique partial index) |
| A booking and a withdrawal of the same slot never both succeed (S6) | Verified and passing | `BookingIT.aBookingAndAWithdrawalOfTheSameSlot_neverBothSucceed` (5 rounds) |
| A professional cannot be in two places, even across facilities (S7, D2) | Verified and passing | `AvailabilityIT.aProfessionalCannotBeInTwoPlacesAtOnce_…` (database exclusion constraint) |
| Hoarding limits: 5 upcoming per patient, 300 open slots per provider, no two overlapping appointments for one person (S8, D7) | Verified and passing | `BookingIT.aPatientCannotHoard_…`, `AvailabilityIT.aProfessional_cannotHoardMoreOpenSlotsThanTheLimit` |
| Unanswered requests expire and free the slot; running the sweep twice is harmless (S9) | Verified and passing | `AppointmentLifecycleIT.anUnansweredRequestExpires_…`, `…aRequestWhoseSlotStarted…` |
| Mass assignment and unknown fields refused; nobody sends a patient, provider or status (S10) | Verified and passing | `BookingIT.onlyAPatientBooks_andNothingTheClientSendsChoosesWhoOrWhat`, `AvailabilityIT.badWindows_…` |
| Idempotent booking: same key returns the first appointment, other request with that key is 422, key is required and per caller (S11, D5) | Verified and passing | `BookingIT.aRetryWithTheSameKey_…`, `…theKeyIsRequired_…` |
| Time abuse: past, inside the lead time, reversed, empty, too long, too many slots, beyond the horizon, year 9999 (S12) | Verified and passing | `AvailabilityIT.badWindows_…`, `…openSlotQueries_areBounded`, `AppointmentLifecycleIT.aBadStatusFilter_…` |
| A slot that is gone, past, withdrawn, or whose provider or facility is no longer verified is 404, the same as a missing one (S13) | Verified and passing | `BookingIT.aSlotThatIsNoLongerOffered_isMissing_notAnError` |
| Unguessable ids, uniform 404 (S14) | Verified and passing | random UUIDs; `BookingIT.aStranger…`; no enumeration signal in the status code |
| Every illegal state change refused and leaves the row unchanged (S15, D10) | Verified and passing | `AppointmentLifecycleIT.everyIllegalMove_…`; each move is one conditional update |
| Only the guardian books for a dependant in force (S16) | Verified and passing | `BookingIT.aGuardianBooksForADependant_andNobodyElseCan` |
| No user id, patient id or patient name in a response (S17, D9) | Verified and passing | `BookingIT.responsesCarryNoInternalIds_…` |
| Rate limits: bookings 20 a minute per user with `Retry-After`; slot search shares the discovery read limit (S18, D14) | Verified and passing | `AppointmentLimitsIT` |
| Audit entry and history row per transition, history cannot be changed even by the table owner (S19) | Verified and passing | `AppointmentLifecycleIT` (history and audit counts), `…theHistoryCannotBeChanged_…` |
| Injection payloads in ids, filters, enums, header, body; no echo, no stack trace, tables intact (S20) | Verified and passing | `AppointmentSecurityIT.hostileText_…`, `…anIdentifierInThePath_…` |
| Responses not cached, `nosniff`, JSON content type | Verified and passing | `AppointmentSecurityIT.theResponses_areNotCached_…` |
| Platform staff roles give no access to appointments | Verified and passing | `AppointmentSecurityIT.aStaffRole_givesNoAccessToAppointments` |
| The appointments database role cannot read or write other modules' tables | Verified and passing | `DatabaseRoleIsolationTest` and the architecture tests passed in the full run |
| Rights table: new permission held by every profession and nothing else; matrix document regenerated | Verified and passing | `AccessMatrixTest` (18), `AccessMatrixDocumentTest` |
| Concurrency between two server instances running the expiry sweep | Implemented, not tested with two instances | the sweep is one conditional statement, safe to repeat; the same-instance repeat is tested |
| Alerts on repeated book-and-cancel or a high decline or expiry rate (threat model section 7) | Not implemented | needs the monitoring stack |
| Rate limit sharing across several server instances | Implemented (Redis); tested on one instance | same as the earlier phases |

## A defect found while testing, and fixed

A query or path value of the wrong type (for example `?from=<text>`) returned a 400 whose message repeated the submitted
value. That broke the API's own contract (errors name fields, never values) and is reflected input. It was in the shared
error handler, so it applied to every endpoint, not only appointments. `GlobalExceptionHandler.handleTypeMismatch` now
names only the parameter. `AppointmentSecurityIT.hostileText_…` checks it for the new routes; the full suite passes.
No other endpoint has its own test for this yet.

## Known risks and assumptions to decide

1. **Profession to service-family mapping** (`ServiceFamily.practisedBy`) and the 12-hour answer window, 30-minute lead
   time, 5-appointment limit and 60-day horizon are my assumptions. They are configuration (`afya.appointments.*`) except
   the mapping, which is code. Needs clinical and product sign-off.
2. **A provider sees no patient name**, only the public reference and, for a dependant, the relationship. Probably too
   little for a real clinic; showing a name needs a privacy decision and consent wording.
3. **Suspension does not cancel future appointments.** They stay; the provider can still decline or cancel them, and
   slots stop being offered. A bulk cancel with notice to patients needs a decision.
4. **No notifications.** Nobody is told when a request arrives or is decided, so a provider may not answer within the
   window and requests will expire. There is no notification module yet.
5. **Cancellation has no notice rule** (any time before the start) and no reschedule; a patient cancels and books again.
6. **Staff of a facility cannot see the facility's appointments**, and there is no check-in endpoint, although the
   permission exists.
7. **Hoarding with many accounts** is slowed (limits, 12-hour expiry) but not prevented; nothing alerts on it.
8. **Provider and facility names and the facility address are copied into the appointment** when it is booked, so they
   stay readable if the facility is later renamed. They are public facts and are not encrypted.
9. **Time zone.** Instants are stored and returned in UTC; showing them in Africa/Dar_es_Salaam is left to the clients.

## Not in this phase

Payment and price, reschedule, notifications, home visits and nursing service requests with the "what is provided by
whom" disclosure, facility staff views and check-in, facility resource booking, and the Angular and Flutter screens.

Run of record: `./mvnw -o verify` in `backend-api`, 344 tests, 0 failures, against real PostgreSQL/PostGIS, Redis and
RabbitMQ containers. Before Phase 3 it was 303; the 41 new tests are `AvailabilityIT` (10), `BookingIT` (11),
`AppointmentLifecycleIT` (11), `AppointmentSecurityIT` (6), `AppointmentLimitsIT` (2) and one rights-table test. Trivy,
Semgrep and ZAP were not run (another agent's task). The one test renamed after that run
(`AppointmentSecurityIT.aStaffRole_givesNoAccessToAppointments`) was run again on its own and passes.
