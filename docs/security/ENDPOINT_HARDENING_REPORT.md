# Endpoint hardening and configuration report

Threat model: [ENDPOINT_HARDENING_THREAT_MODEL.md](ENDPOINT_HARDENING_THREAT_MODEL.md). Standard: HCP-ARCH-003 section 31.4.

## What was found and fixed

| Finding | Fix | Test |
|---|---|---|
| A person with no platform role who called an admin or audit route with a body got **400** (validation ran before authorisation), learning what the route accepts. | URL-level rule in `SecurityConfig`: `/api/v1/admin/**` and `/api/v1/audit/**` need a platform role before the request is read. Method-level permissions still decide exactly. | `everyPrivilegedRoute_refuses...` (two tests) |
| `/actuator` answered with an index page listing what exists. | `management.endpoints.web.discovery.enabled: false` | `managementAndDocumentationEndpoints_areNotExposed` |
| No `Permissions-Policy` header. | Added (camera, microphone, geolocation, payment, usb off). | `answersCarryTheSecurityHeaders_andNeverBeCached` |
| `REDIS_HOST` and `RABBITMQ_HOST` fell back to `localhost`. | Defaults removed; no host, no start. | full verify |
| The new URL-level rule made a refusal reach the audit trail without its route (the route is only known once a controller is matched). | The denial handler now matches the request to its route pattern first; still the pattern only, never the raw URL. | `IdentityAuthorizationIT.theAuditTrail_keepsToTheMinimum...` |
| Literal URLs: Keycloak realm redirect URIs, compose published ports, Angular environment file. | Moved to `.env` files (see below). | realm substitution tested on a real Keycloak |

## How URLs are held now

- `infrastructure/docker/.env` (+ `.env.example`): portal origins, mobile redirect URI, bind address and host ports. The realm file holds `${PORTAL_*_ORIGIN}` and `${MOBILE_REDIRECT_URI}`.
- `backend-api/.env` (+ `.env.example`, read at start; real environment variables win): database, Redis, RabbitMQ, issuer, CORS origins, server port.
- `web/.env` (+ `.env.example`): `WEB_KEYCLOAK_ISSUER`, `WEB_API_BASE_URL` only. `scripts/write-environments.mjs` generates the portals' `environment.ts` (not committed). It refuses secret-looking names and URL credentials, and `npm run build:release` refuses non-https URLs.

## Status per control

| Control | Status |
|---|---|
| 401 on every non-public route for missing, empty, malformed, oversized and wrong-scheme credentials | Verified and passing |
| 403 on every platform route for no role, and for a staff sign-in without a second factor | Verified and passing |
| No 5xx and no internal detail for hostile path values, bodies, content types, methods and query strings on every documented route | Verified and passing |
| Management, documentation and debug paths not served; health shows no detail | Verified and passing |
| Security headers on 200, 401, 403, 404 and public answers | Verified and passing |
| Correlation id cannot inject log lines | Verified and passing |
| Signature, issuer, audience and altered-token checks against a real key | Verified and passing (`JwtValidationTest`, earlier) |
| Realm redirect URIs come from `.env`; only the configured origin per client is accepted, others refused | Verified (throwaway Keycloak 26.8.2, driven over HTTP; container removed) |
| Web generator: dev, release (https only), secret-name and URL-credential refusals | Verified (run in a Node 22 container) |
| Web tests | Verified and passing |
| Rate limiter on hostile-input tests | Switched off for `EndpointHardeningIT` only, so requests reach the application; the limiter is proven by `ApiLimitsIT` and `DiscoveryIT` |
| `.env` files not committed | Verified: Git ignores `.env`, tracks only `.env.example`; CI secret scan runs on the pull request |
| Dependency, container and static scans (trivy, semgrep, ZAP) | Not run (not installed here) |

## Known limits

- `EndpointHardeningIT` uses the stand-in token decoder; real signature checks are in `JwtValidationTest`.
- A path-variable that cannot be parsed on a non-platform route can still give 400 before authorisation (method security); it reveals nothing beyond the public API document.
- The OpenAPI document keeps `localhost` server and sign-in URLs (documentation only). The Angular dev-server CSP in `angular.json` keeps loopback addresses (it cannot read environment variables). Production CSP and TLS belong to the gateway, which does not exist yet.
- The dev Keycloak already running on this machine keeps its old realm until it is re-imported (a running Keycloak does not re-import).
- Gateway and proxies must not log query strings for `/api/v1/discovery` (Phase 2 report).

## Test-suite weaknesses found by the full run

- `DiscoveryIT` picked random places over the whole country; with 50 km search rings another test's facility could land in range (failed once in a full run). Places now come from a grid wide enough that rings never meet.
- `ApiLimitsIT.anonymousCallers_areLimitedPerAddress_withRetryAfter` failed once in a full run and passed on rerun. The limiter counts per calendar minute, so a test that straddles a minute boundary can see two windows. Not fixed: it needs a controllable clock in the limiter test. Recorded so it is not mistaken for a regression.

Run of record: `./mvnw -o verify` in `backend-api`, 303 tests, 0 failures (291 before this work; 12 new in `EndpointHardeningIT`). Web: all test suites pass in a Node 22 container.
