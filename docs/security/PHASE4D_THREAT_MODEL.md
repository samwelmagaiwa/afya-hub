# Phase 4, slice D: threat model (home-visit steps: arrived and in progress)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Builds on [PHASE3B_THREAT_MODEL.md](PHASE3B_THREAT_MODEL.md)
(home-visit disclosure, check-in) and [PHASE4A_THREAT_MODEL.md](PHASE4A_THREAT_MODEL.md) (encounters). Sources: PRD section 13
(appointment states include checked-in and in-progress), clinical specification section 8 (home visits must consider staff
and patient safety), architecture section 31.

## 1. Scope

1. **Arrival.** The assigned professional records that they have arrived at the patient's home. The appointment moves from
   `CONFIRMED` to `CHECKED_IN` (for a home visit, `CHECKED_IN` means "the provider has arrived"). The patient is notified.
2. **In progress.** A new appointment state `IN_PROGRESS`, reached when the consultation (encounter) starts. For a home
   visit the consultation cannot start before arrival is recorded. Completing the consultation completes the appointment from
   `IN_PROGRESS`.
3. **Closing a home visit where nobody is at home.** `NO_SHOW` becomes possible from `CHECKED_IN` for a home visit (the
   provider arrived, the patient was not there). It stays refused for a facility visit, where `CHECKED_IN` means the patient arrived.

Out of scope: geolocation or any proof of presence, travel tracking ("on the way"), an outcome for an unsafe visit, safety
check-ins for lone workers, panic or escalation features, rescheduling after arrival.

## 2. Assets and data

An arrival is a fact about where a named professional is at a time. The visit address (encrypted, already protected in Phase 3B)
is unchanged. The notification names the appointment and the kind of event only: no name, time or address (Phase 3B D2).

## 3. Entry points

New: `POST /api/v1/appointments/{id}/arrival`. Changed behaviour: `POST /api/v1/appointments/{id}/encounter` (needs arrival for a
home visit; marks the appointment in progress), `POST /api/v1/encounters/{id}/completion` (completes from in progress),
`POST /api/v1/appointments/{id}/outcome` (refused while in progress; `NO_SHOW` after a home-visit arrival).
The appointment module exposes one more operation on the existing `AppointmentOutcomes` port: mark in progress.

## 4. Decisions

- **D1 Who.** Only the assigned professional, verified and current, with the appointment right. Everyone else, a patient and
  facility staff included, gets 403 (not a professional) or 404 (another professional's appointment).
- **D2 When.** Only a `HOME_VISIT` appointment in `CONFIRMED`, from the check-in window before the start until the same window
  after the end (default 60 minutes each way: traffic and early starts). One conditional update: two arrivals at once, one wins.
- **D3 What is recorded.** A status change, a history row (actor kind `PROVIDER`), an audit entry, and one notification to the
  patient (kind `APPOINTMENT_PROVIDER_ARRIVED`, no text). The arrival is the provider's own statement: no location is taken,
  because a location reading can be faked and is a heavy privacy cost for little proof.
- **D4 In progress is set by starting the consultation**, never by a separate call, so the two cannot disagree. The step is
  idempotent: if the appointment was marked but the encounter failed to save, starting again heals it. A home-visit encounter
  can start only from `CHECKED_IN` (arrived).
- **D5 In progress is protected.** From `IN_PROGRESS` an appointment cannot be cancelled, rescheduled, checked in, marked
  no-show or completed through the outcome call: the only way out is completing the consultation, which then completes the
  appointment. An appointment is never `COMPLETED` while its encounter is still open.
- **D6 Constraints.** The database accepts `IN_PROGRESS`, and a person still cannot hold two overlapping live appointments with
  it. Nothing else about identity, address or notification privacy changes.
- **D7 Limits and audit.** The new route falls under the existing appointment write limit (20 a minute). Every step is audited.

## 5. Abuse scenarios and tests

| # | Scenario | Control | Test |
|---|---|---|---|
| H1 | A patient, staff, officer, another professional or a stranger records an arrival | D1 | `HomeVisitStepsIT.onlyTheAssignedProviderRecordsArrival` |
| H2 | Arrival for a facility visit, an unconfirmed, cancelled or finished appointment, too early, too late, or by a suspended professional | D1, D2 | `HomeVisitStepsIT.arrivalOnlyForAConfirmedHomeVisitInTheWindow` |
| H3 | Two arrivals at once; arrival twice | D2 | `HomeVisitStepsIT.racingArrivalsGiveOne` |
| H4 | The notification leaks details, or is not sent, or is sent twice | D3 | `HomeVisitStepsIT.thePatientIsToldOnce_withoutDetails` |
| H5 | A home-visit consultation starts before arrival; a facility consultation is affected | D4 | `HomeVisitStepsIT.aHomeVisitConsultationNeedsArrival` |
| H6 | Starting the consultation does not mark the appointment in progress; a half-done start cannot be repeated | D4 | `HomeVisitStepsIT.startingTheConsultationMarksItInProgress`, `…aHalfDoneStartHeals` |
| H7 | An appointment in progress is cancelled, rescheduled, checked in, marked no-show or completed through the outcome call | D5 | `HomeVisitStepsIT.anAppointmentInProgressIsProtected` |
| H8 | A home visit where nobody is at home cannot be closed; or a facility patient who arrived is marked no-show | D1, scope 3 | `HomeVisitStepsIT.noShowAfterAHomeArrival_butNotAtTheFacility` |
| H9 | Completing the consultation does not complete the appointment from in progress | D5 | `EncounterOutcomeIT` (existing, updated) |
| H10 | The new route is unauthenticated, accepts a malformed id, or is missing from the API document (it takes no body, so no field can be spoofed) | D1 | `HomeVisitStepsIT.theRouteRefusesAnonymousAndMalformedInput`, `OpenApiDocumentTest`, `EndpointHardeningIT` |

## 6. Risk rating

Medium. An arrival is only the provider's statement; a false one could claim a visit that did not happen. The patient sees
it at once (notification), and the history and audit keep it. No health information is added.

## 7. Not covered

Proof of presence, travel tracking, unsafe-visit outcome and lone-worker safety, rescheduling after arrival, patient confirmation
of arrival. They need decisions from clinical governance on staff and patient safety (clinical specification section 8).
