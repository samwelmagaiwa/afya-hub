# Phase 4, slice D (home-visit steps) security report

Scope: the provider's arrival at a home visit, the appointment state `IN_PROGRESS`, and closing a home visit where nobody was at
home. Threat model: [PHASE4D_THREAT_MODEL.md](PHASE4D_THREAT_MODEL.md). Standard: HCP-ARCH-003 section 31. The API is in
[openapi-v1.yaml](../api/openapi-v1.yaml) (74 paths, 89 operations, validated and checked against the code by
`OpenApiDocumentTest`); changes are listed in [CHANGELOG.md](../api/CHANGELOG.md).

## Status per control

| Control | Status | Evidence |
|---|---|---|
| Only the assigned, current professional records an arrival; patient, owner, staff, officer and strangers get 403; another professional gets 404; anonymous gets 401 (H1) | Verified and passing | `HomeVisitStepsIT.onlyTheAssignedProviderRecordsArrival` |
| Arrival only for a confirmed home visit, in the window; refused for a facility visit, an unconfirmed, finished or already-arrived appointment, too early, too late, and for a suspended professional (H2) | Verified and passing | `HomeVisitStepsIT.arrivalOnlyForAConfirmedHomeVisitInTheWindow` |
| Four arrivals at once give one change, one history row, one audit entry, one notification (H3) | Verified and passing | `HomeVisitStepsIT.racingArrivalsGiveOne` |
| The patient is told once, with no name, time or address; the provider gets nothing (H4) | Verified and passing | `HomeVisitStepsIT.thePatientIsToldOnce_withoutDetails` |
| A home-visit consultation cannot start before the arrival; a facility consultation still starts from confirmed (H5) | Verified and passing | `HomeVisitStepsIT.aHomeVisitConsultationNeedsArrival` |
| Starting the consultation marks the appointment in progress, once, with history and audit; a start cut short between the two modules heals on retry (H6) | Verified and passing | `HomeVisitStepsIT.startingTheConsultationMarksItInProgress`, `aHalfDoneStartHeals` |
| An appointment in progress cannot be cancelled (by either party), moved, checked in, marked no-show or completed through the outcome call; completing the consultation completes it (H7, H9) | Verified and passing | `HomeVisitStepsIT.anAppointmentInProgressIsProtected` |
| No-show after a home arrival is allowed; a facility patient who was checked in cannot be a no-show (H8) | Verified and passing | `HomeVisitStepsIT.noShowAfterAHomeArrival_butNotAtTheFacility` |
| The route refuses anonymous callers and a malformed id, and is in the API document (H10) | Verified and passing | `HomeVisitStepsIT.theRouteRefusesAnonymousAndMalformedInput`, `OpenApiDocumentTest`, `EndpointHardeningIT` |
| The database accepts `IN_PROGRESS`; a person cannot hold two overlapping live appointments, in progress included | Implemented and covered by existing tests | migration V18; `HomeVisitStepsIT` and the booking tests run on it. No test books a second appointment against one that is in progress |
| The completion of an encounter that was already completed in the appointment module keeps working | Verified and passing | `EncounterOutcomeIT` (existing) |

## Review against HCP-ARCH-003 section 31.4

| Item | Result |
|---|---|
| Authentication on every endpoint | The new route requires a signed-in caller. |
| Authorization at the object | The caller must be a verified, current professional with the appointment right and be the one assigned to this appointment. Nothing comes from the request: the route has no body. |
| IDOR | Another professional's appointment is a 404; a caller who is not a professional is a 403. |
| Input validation | The id is a UUID; everything else is read from the stored appointment. |
| Data exposure | The response is the existing appointment view. The notification carries a kind and the appointment id, never text. |
| Concurrency and integrity | One conditional update decides the transition; history, audit and notification are written in the same transaction. The status check and the overlap constraint include the new state. |
| Audit | `APPOINTMENT_PROVIDER_ARRIVED` and `APPOINTMENT_IN_PROGRESS` are audited with the actor. |
| Rate limiting | The route is under the existing appointment write limit. |
| Error handling | Uniform problem details. |
| Privacy | No location, travel or presence data is collected. |

## Known risks and assumptions to decide

1. An arrival is the provider's own statement. A false one is possible; the patient sees the notification at once, and the history
   and audit keep it. A proof of presence (location, a code the patient gives) needs a decision from clinical governance on staff
   and patient safety and on privacy.
2. The arrival window (60 minutes before the start until 60 minutes after the end) reuses the check-in setting. Clinical
   governance may want a different rule for home visits.
3. A home visit that goes wrong (unsafe, patient unwell, wrong address) has only the existing outcomes. An unsafe-visit outcome
   and lone-worker safety features are not built.
4. The appointment and the encounter are written in separate transactions of separate modules. A crash between them leaves the
   appointment in progress without an encounter; starting again heals it. Until then the appointment cannot be cancelled. Rare,
   visible to the provider, and fixed by repeating the step.
5. A provider who starts a consultation and never completes it leaves the appointment in progress for good. No automatic closing
   exists; a rule for this belongs with clinical governance.
6. `NO_SHOW` after arrival depends on the provider's word, like the arrival.

## Not in this slice

Proof of presence, travel tracking ("on the way"), an unsafe-visit outcome, lone-worker safety checks, rescheduling after arrival,
patient confirmation of arrival, automatic closing of a consultation left open.
