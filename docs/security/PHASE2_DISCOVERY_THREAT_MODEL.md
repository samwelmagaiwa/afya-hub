# Phase 2 (discovery): threat model

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: HCP-PRD-001 section 8 (DISC-01 to DISC-09),
section 23.2 and section 24 (roadmap); HCP-ARCH-003 section 22.2 (geographic discovery), section 12, section 31.2,
31.4 and 31.6; HCP-CLIN-002 section 4 (professions) and section 6 (service catalogue and responsibilities).

## 1. What this slice builds

| Part | In this slice |
|---|---|
| Facility discovery | `GET /api/v1/discovery/facilities`: verified facilities near a point, with ring expansion (5, 10, 20, 50 km) |
| Provider discovery | `GET /api/v1/discovery/providers`: verified professionals with an approved, current affiliation at a verified facility near the point |
| Service availability | Service families a facility says it offers, and whether it is open now (from its opening hours, Africa/Dar_es_Salaam) |
| Facility service declaration | `PUT`/`GET /api/v1/facilities/{id}/services`: a facility member with the right sets what the facility offers |

**Not in this slice** (so nobody reads silence as done): medicine search and stock freshness (DISC-07, DISC-08; pharmacy
phase), symptom navigation (DISC-09), price filter and quality signals (no pricing or ratings exist), provider
appointment slots (Phase 3), branch locations (only the main facility location is searched), per-region ring policy
(rings are one configurable list for now), search projections and a separate index (live queries on the GiST index
until measurements say otherwise; ADR-005 is still open).

## 2. Assets and data

| Asset | Handling |
|---|---|
| The searcher's location | The most sensitive input: where a patient is and what they look for. Used for one query. **Never stored, never logged, never in the audit trail, never in an error message** |
| What the searcher looked for (service, profession) | Same: not stored and not logged |
| Public facility facts (name, type, address, coordinates, hours, services) | Returned only for facilities with status `VERIFIED` |
| Public provider facts (opaque id, display name, profession, role at facility, facility) | Returned only for professionals who are verified, with a current registration, and approved at a verified facility. **No registration number, no qualification text, no user id, no contact details** |
| Facility-entered service claims | Shown as the facility's own claim, separate from verified facts (DISC-06) |

## 3. Trust boundaries and entry points

Two query endpoints (any signed-in caller) and two facility-service endpoints (facility members). Modules stay apart:
discovery has no database access of its own; it asks the facility registry and the professional registry through ports
that return only the public fields above, so the module database roles stay as they are.

## 4. Decisions

| # | Decision | Reason |
|---|---|---|
| D1 | Signed-in callers only; no anonymous discovery | Scraping and bulk harvesting of provider data need an identity to rate-limit and to block |
| D2 | A strict per-user read limit (30 a minute) for both discovery paths | Scraping. A walker sweeping the country in small circles is the abuse to slow |
| D3 | Results capped (`size` at most 50, default 20); nearest-first, no offset paging | Offset paging lets a caller page through everything |
| D4 | The search radius is bounded: the largest ring is the ceiling (config, default 50 km, never above 500 km) | Whole-country sweeps in one call |
| D5 | Only verified facilities, only verified professionals with a current licence, only approved current affiliations | PRD section 8: never show someone who lacks the licence or service |
| D6 | A professional counts only while their registration is `ACTIVE`, verified, not past `valid_to`, and the profile is `VERIFIED` | A suspended or lapsed professional disappears at once |
| D7 | Services are a fixed list of families with delivery modes; a family must fit the facility type (a laboratory service needs a facility that can run one) | "Do not return a nearby provider who lacks the required service, licence or equipment". The type mapping is an assumption pending clinical and regulatory confirmation |
| D8 | Declaring services needs the same right as editing the facility profile (`FACILITY_PROFILE_UPDATE`); staff cannot | Least privilege |
| D9 | Coordinates in a result are the facility's published location; the caller's own point is never echoed back | No reflection of the searcher's location; the result is the facility's public data |
| D10 | Distances are rounded to 0.1 km | A precise distance to a provider's coordinates from three chosen points is trilateration of a home-based provider; facilities are public by nature, so this limits the risk for the later home-visit providers |
| D11 | Free text (`q`) passes the shared plain-text check and is escaped for `LIKE` | Stored-XSS and wildcard abuse |
| D12 | Search never reveals why a facility is hidden (not verified, suspended, no services): a hidden one is the same as a missing one | Enumeration of onboarding state |

## 5. Abuse scenarios (STRIDE)

| # | Threat | STRIDE | Control | Test |
|---|---|---|---|---|
| S1 | Anonymous scraping of every provider | I | D1: 401 without a token | `DiscoveryIT` |
| S2 | Signed-in scraping with a sweep of points | I, D | D2 strict limit, D3, D4; 429 | `DiscoveryIT`, `ApiLimitsIT` |
| S3 | A facility that is not verified (submitted, rejected, suspended) appears in results | I, S | Query filters `VERIFIED` | `DiscoveryIT` |
| S4 | A professional that is not verified, suspended, lapsed, or not approved at the facility appears | I, S | D5 and D6 in the professional port and the facility port | `DiscoveryIT` |
| S5 | Registration number, user id or qualification text leaks through the provider result | I | The port returns only the allowed fields; response schema checked | `DiscoveryIT`, `OpenApiDocumentTest` |
| S6 | SQL injection through `q`, `service`, `profession`, coordinates | T | Bound parameters, enums for fixed values, strict parsing | `DiscoveryIT` (payloads) |
| S7 | `NaN`, `Infinity`, out-of-range or missing coordinates crash the query or return everything | D | Finite check and range check, 400 with a fixed message | `DiscoveryIT` |
| S8 | A huge radius or size returns everything | D | D3, D4 | `DiscoveryIT` |
| S9 | Searcher location appears in a log, audit row or error | I | Not logged; the error contract does not echo input; logging is WARN | `DiscoveryIT` (error body), review of the diff |
| S10 | Markup in `q` or in a service declaration is stored and later rendered | T, I (XSS) | D11; declarations take enums only, no free text | `DiscoveryIT`, `FacilityServicesIT` |
| S11 | A non-member declares services for someone else's facility (IDOR) | E | Membership of the path facility decides; others get 404 | `FacilityServicesIT` |
| S12 | Facility staff, or a member of another facility, changes the services | E | D8 | `FacilityServicesIT` |
| S13 | A rejected or suspended facility edits its services | T | Same rule as the profile: only while not rejected | `FacilityServicesIT` |
| S14 | A facility claims a service its type cannot offer (a clinic claiming radiology) | T | D7: refused with 422 | `FacilityServicesIT` |
| S15 | Mass assignment: status, verified flag, ids in the body | E | Unknown fields rejected; body has only enums | `FacilityServicesIT` |
| S16 | Replayed or doubled service updates | T | The call replaces the whole set, so it is idempotent by design | `FacilityServicesIT` |
| S17 | A suspended facility keeps appearing for a while | I | Live queries, no cache or projection | `DiscoveryIT` |
| S18 | A caller's search is used to track them over time | I | Nothing stored (S9) | review |
| S19 | A pharmacy or laboratory facility is shown for a service it only claims, as if verified | S | Result separates `verified` facts from `claimed` services (DISC-06) | `DiscoveryIT` |

## 6. Risk rating

| Risk | Impact | Likelihood | Rating |
|---|---|---|---|
| Scraping the provider list (S2) | Medium | High | **High**, mitigated by D1 to D4 and the limit; residual risk is a patient account used slowly. Detection: alert on volume is not built |
| Searcher location leak (S9) | High | Low | **Medium**, controlled by never storing it |
| Unverified provider shown (S3, S4) | High (patient trust, safety) | Low | **Medium** |
| Service claim wrong (S14, S19) | Medium | Medium | **Medium**; claims are labelled as claims |

## 7. Not covered (recorded so it is not mistaken for done)

- No alert on unusual search volume per account (the strict limit only slows it).
- Facility service claims are not verified by anyone; a verification officer cannot yet approve a claim.
- The facility-type to service mapping needs clinical and regulatory sign-off (D7).
- Searches by a suspended account fail like any other request; there is no emergency-search protocol here (PRD: emergency
  search uses a separate protocol and is outside this slice).
- **The place travels in the query string** (`lat`, `lon`), which the specification's route shape requires
  (`GET /discovery/providers?service=...&lat=...&lon=...`). The application does not log it, but a gateway, load
  balancer or proxy in front of it usually logs the full URL. Production must switch off query-string logging for
  `/api/v1/discovery` at every hop, or the searcher's location ends up in access logs. This cannot be tested from the
  application; it is a deployment check. A `POST` search would avoid it but departs from the specified route.

