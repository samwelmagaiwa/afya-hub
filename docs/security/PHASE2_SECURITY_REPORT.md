# Phase 2 (discovery) security report

Scope: facility discovery, provider discovery, service availability (open now and the services a facility says it offers)
and the facility's own service declaration. Threat model: [PHASE2_DISCOVERY_THREAT_MODEL.md](PHASE2_DISCOVERY_THREAT_MODEL.md).
Standard: HCP-ARCH-003 section 31. The API is in [openapi-v1.yaml](../api/openapi-v1.yaml), checked against the code by
`OpenApiDocumentTest` (48 operations).

Run of record: at the end of this file.

## Status per control

| Control | Status | Evidence |
|---|---|---|
| Signed-in callers only (S1) | Verified and passing | `DiscoveryIT.anonymousCallers_areRefused` |
| Only verified facilities; hidden is the same as missing (S3, D12) | Verified and passing | `DiscoveryIT.showsOnlyVerifiedFacilities…` (submitted, rejected, suspended, and suspended after being verified) |
| Only verified, current professionals with an approved, current affiliation at a verified facility (S4) | Verified and passing | `DiscoveryIT.aProfessionalWhoIsNotCurrentlyVerifiedAndApproved…` (profile suspended, registration lapsed, registration suspended, affiliation ended, facility suspended), `…aPendingAffiliation…` |
| No registration number, qualification text, account id or contact detail in a result (S5) | Verified and passing | `DiscoveryIT.aVerifiedProfessional…isShown_withPublicFieldsOnly`, `…theSearchersLocationIsNeverEchoed…` |
| Searcher's location never echoed in a result or an error (S9) | Verified and passing | `DiscoveryIT.theSearchersLocationIsNeverEchoed…`, `…anErrorNeverRepeatsTheLocationOrTheQuery` |
| Searcher's location never stored, logged or audited (S9, S18) | Implemented, reviewed in the diff; not tested by a test that inspects logs | No code path writes it; INFO logging is off. See the gateway risk below |
| Strict read limit shared by both searches (S2, D2) | Verified and passing | `DiscoveryIT.aCallerCannotSweep…` (429 with `Retry-After`) |
| Result size and radius bounded (S8, D3, D4) | Verified and passing | `DiscoveryIT.aFacilityBeyondTheLargestRing…`, `…badCoordinatesAndParameters…` |
| Bad coordinates, NaN, Infinity, injection payloads, bad enums refused (S6, S7) | Verified and passing | `DiscoveryIT.badCoordinatesAndParameters…`, `…freeText_isCheckedAndTakenLiterally` |
| Markup in free text refused, `%` `_` `'` taken literally (S10, D11) | Verified and passing | `DiscoveryIT.freeText…` |
| Ring expansion only while nothing is found; reports the ring used | Verified and passing | `DiscoveryIT.whenSomethingIsFoundInTheFirstRing…`, `…aFacilityThirtyKilometresAway…` |
| Open facilities first, then nearest; unknown hours never shown as open | Verified and passing | `DiscoveryIT.openFacilitiesRankBefore…` |
| Distances rounded to 0.1 km (D10) | Verified and passing | `DiscoveryIT.aFacilityThirtyKilometresAway…` |
| Services are labelled as the facility's own claims; filter by service and mode (S19, DISC-06) | Verified and passing | `DiscoveryIT.services_areLabelledAsTheFacilitysOwnClaims…` |
| Only a facility owner or administrator changes services; staff, strangers, other facilities' members and officers get 404 (S11, S12) | Verified and passing | `FacilityServicesIT.onlyAnOwnerOrAdmin…` |
| A facility cannot claim what its type or the mode cannot offer (S14) | Verified and passing | `FacilityServicesIT.aFacilityCannotClaim…` |
| Mass assignment, markup in enums, oversized lists refused (S10, S15) | Verified and passing | `FacilityServicesIT.malformedBodies…` |
| Replacing services is idempotent (S16) | Verified and passing | `FacilityServicesIT.anOwner_declaresServices…` |
| A rejected facility cannot change services (S13) | Verified and passing | `FacilityServicesIT.aRejectedFacility…` |
| Every change audited and in the facility history | Verified and passing | `FacilityServicesIT.everyChange_isAudited…` |
| `DISCOVERY_SEARCH` right in the rights table | Verified and passing | `AccessMatrixTest`, `AccessMatrixDocumentTest` |
| API document matches the code | Verified and passing | `OpenApiDocumentTest`; validated with openapi-spec-validator |
| Module isolation: discovery has no database access; the other modules answer through two ports returning public fields | Verified and passing | ArchUnit rules in the full run |
| Alert on unusual search volume per account | Not implemented | Only the limit slows a sweep |
| Verification of a facility's service claims by an officer | Not implemented | Claims are shown as claims |
| Facility type to service mapping signed off by clinical and regulatory staff | Blocked (needs people) | Assumption D7, in `ServiceFamily` |
| Query-string logging switched off at the gateway for `/api/v1/discovery` | Blocked (deployment) | See below |
| Dependency, container and static scans (trivy, semgrep, ZAP) | Not run | Not installed here; the CI secret scan runs on the pull request |

## Known risks to accept or fix

1. **The searcher's location is in the URL.** The application does not log it, but a gateway or proxy normally logs the
   whole URL. Production needs query-string logging off for `/api/v1/discovery` at every hop. Owner: infrastructure.
   Before: any production traffic.
2. **A slow sweep by a legitimate-looking account is not detected.** 30 requests a minute and a result cap slow it;
   nothing alerts on it. A patient account is cheap to create. Owner: backend. Before: public launch.
3. **Rankings are simple.** Open now, then distance. Clinical suitability, price and quality signals (DISC-05) need
   data that does not exist yet.
4. **Home visits have no service area.** The distance to a home-visit result is the distance to the facility.
5. **Only the facility's main location is searched**, not its branches.
6. **Live queries, no search index.** Fine at pilot size; measure against the 2-second target (PRD section 14) before scale.

## Not in this phase

Medicine search and stock freshness (DISC-07, DISC-08), symptom navigation (DISC-09), price filter, provider
availability slots (Phase 3), emergency search (separate protocol), the Angular and Flutter screens for discovery.

Run of record: `./mvnw -o verify` in `backend-api`, 291 tests, 0 failures, against real PostgreSQL/PostGIS, Redis and
RabbitMQ containers. Before Phase 2 it was 267; the 24 new tests are `DiscoveryIT` (17), `FacilityServicesIT` (6) and one
rights-table test. The test run found one defect while the feature was being written: a class-level validation
annotation made an out-of-range radius return 500 instead of 400. It was fixed and the case is tested.
