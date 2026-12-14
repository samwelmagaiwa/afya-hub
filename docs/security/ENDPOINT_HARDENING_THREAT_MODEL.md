# Endpoint hardening and configuration threat model

Scope: (1) every HTTP endpoint the API documents, checked together against hostile input rather than one feature at a
time; (2) every URL, host and port the project sets, moved out of code into `.env` files. Standard: HCP-ARCH-003
section 31 (31.2 process, 31.4 API rules). Written before the changes below.

## Part 1: endpoints

### Decisions

| # | Decision |
|---|---|
| H1 | The test reads the routes from `docs/api/openapi-v1.yaml`, which `OpenApiDocumentTest` keeps equal to the code. A new endpoint is covered by the hardening test the day it is documented. |
| H2 | Only routes marked public in the document answer without a token. Everything else gives 401 for a missing, empty, malformed, oversized, wrong-scheme, unsigned (`alg: none`) or altered token. |
| H3 | Every route with `x-required-roles` gives 403 to a signed-in person without the role, and to a staff member whose sign-in had no second factor (`acr` missing, empty, 0 or 1). |
| H4 | No route answers hostile path values, bodies, content types, methods or query strings with a 5xx. A 5xx on hostile input is a defect, not "acceptable noise". |
| H5 | No response body contains a class name, package, SQL or file path. |
| H6 | Management, documentation and debug paths are not served (`/actuator/*` except health, `/v3/api-docs`, `/swagger-ui`, `/h2-console`, dotfiles, path-traversal forms). Health shows `{"status":"UP"}` and nothing else. |
| H7 | Security headers are on every answer, including 401, 403 and 404: `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Content-Security-Policy`, `Permissions-Policy` (new), `Cache-Control: no-store`, HSTS. |
| H8 | A caller-supplied `X-Correlation-Id` is replaced unless it is 8 to 64 letters, digits and hyphens (already so; now tested), so a caller cannot inject log lines or headers. |

### Abuse scenarios

| # | Threat (STRIDE) | Control | Test |
|---|---|---|---|
| E1 | Spoofing: forged or stripped token (`alg: none`, altered signature, wrong scheme) | JWT validation (signature, issuer, audience, lifetime) | `everyRoute_exceptThePublicOnes_refusesCallersWithoutAValidToken`, `aTokenForAnotherAudience...` |
| E2 | Elevation: staff role without second factor | `acr` >= 2 check | `everyPrivilegedRoute_refusesAStaffMemberWhoseSignInHadNoSecondFactor` |
| E3 | Elevation: ordinary person on a platform route | `@PreAuthorize` on every controller (ArchUnit) | `everyPrivilegedRoute_refusesASignedInPersonWithoutTheRole...` |
| E4 | Tampering and information leak: injection and traversal in path values | typed path variables, parameterised queries | `everyRoute_survivesHostilePathValues` |
| E5 | Denial and leak: malformed, deeply nested, huge or wrong-type bodies, mass assignment | strict JSON, size limits, `fail-on-unknown-properties` | `everyRouteThatTakesABody_survivesHostileBodies` |
| E6 | Information leak: methods the route does not declare, TRACE | 405 without detail, TRACE not served | `everyRoute_refusesMethodsItDoesNotDeclare...` |
| E7 | Parameter pollution, oversized or negative paging, null bytes in queries | typed binding, bounds | `queryStringsWithHostileValues_neverBreakAnything` |
| E8 | Information leak: leftover management or documentation endpoints | exposure limited to `health` | `managementAndDocumentationEndpoints_areNotExposed`, `theHealthEndpointShowsNoDetail` |
| E9 | Tampering: clickjacking, sniffing, caching of personal data | headers on every answer | `answersCarryTheSecurityHeaders_andNeverBeCached` |
| E10 | Repudiation and log injection through the correlation id | allow-list format | `aCorrelationIdFromTheCallerIsNeverTrusted...` |

## Part 2: URLs and hosts in `.env`

### Principle

A URL, host or port that differs between development, staging and production must not be a literal in code that
ships. It comes from the environment. `.env` files are ignored by Git; only `.env.example` files (placeholders, no
secrets) are committed. Three trust levels, because a browser bundle is public and cannot hold a secret:

| Place | File | Holds |
|---|---|---|
| Docker stack | `infrastructure/docker/.env` | host bind address and ports, Keycloak portal origins, secrets |
| Backend | `backend-api/.env` (optional, read at start) | database, Redis, RabbitMQ and Keycloak issuer hosts, CORS origins |
| Web portals | `web/.env` | public URLs only (issuer, API base, portal origins) |

### Risks and controls

| # | Threat | Control |
|---|---|---|
| U1 | A secret in a browser bundle | The web `.env` is for public URLs only; the generator script refuses names that look like secrets (`PASSWORD`, `SECRET`, `TOKEN`, `KEY`). |
| U2 | A development URL ships to production (`http://localhost`) | Production build refuses a non-`https` issuer or API URL (generator script), and the backend refuses to start without issuer, CORS origins left empty means no cross-origin access. |
| U3 | A wildcard or wrong redirect URI in Keycloak lets a token go to an attacker | Redirect URIs and web origins are built from the exact portal origins in `.env`, never `*`. The realm file keeps no literal host. |
| U4 | A `.env` committed by mistake | `.gitignore` already ignores `.env` and `.env.*`; `.env.example` files hold placeholders only; the CI secret scan runs on each PR. |
| U5 | The backend silently falls back to `localhost` for Redis or RabbitMQ in production | The defaults are removed: no host, no start (fail closed). Tests supply their own values. |
| U6 | Development ports published on all interfaces | The bind address comes from `.env` and defaults to `127.0.0.1`. |

### Not covered

- The OpenAPI document keeps `localhost` server and sign-in URLs. It is documentation, rendered read-only in the
  development Swagger UI; it holds no secret and does not configure anything.
- The Angular dev-server Content-Security-Policy in `angular.json` cannot read environment variables. It is a
  loopback-only development header. Production CSP is set by the web server and must list the same issuer and API origins
  as `web/.env`.
- Test code uses literal `example.test` and `localhost:0` URLs on purpose; they are fixtures, never contacted.
