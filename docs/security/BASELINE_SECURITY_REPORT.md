# Security report: platform baseline (backend, database roles, identity configuration)

Date: 12 December 2026. Format required by HCP-ARCH-003 section 31.12. Scope: the backend baseline in `backend-api`, the PostgreSQL role model, the development stack in `infrastructure/`, and the CI workflows. No clinical feature exists yet, so **no patient data is processed**. This report covers controls, not features.

**Status labels** (as the policy requires): *Verified* = an automated test in the repository ran and passed on the author's machine; *Checked by hand* = I ran a command or script once and saw the result, but no repeatable test exists; *Implemented, not tested*; *Not implemented*; *Blocked* = needs a decision or an external dependency.

**Important limits.** All test results below come from one Windows machine. The GitHub Actions run for this branch has not happened yet. Nothing here says the platform is secure; it says which controls exist and how well each is proven.

## 1. What was implemented

| Control | Where |
|---|---|
| Stateless bearer-token API, deny by default, only `/actuator/health` public | `SecurityConfig` |
| Token rules: signature, issuer, audience, expiry, not-before, **plus required claims** (`exp`, `sub`) and a bounded lifetime (default 15 minutes) | Spring resource server + `RequiredClaimsValidator` |
| Strict CORS allow-list (no wildcard), security headers, one error contract with no internals | `SecurityConfig`, `GlobalExceptionHandler` |
| **One database role per module**, a separate migration role, and a connection-only application role | `infrastructure/postgresql/init/01-roles-and-extensions.sh` |
| Architecture rules: module independence, hexagonal layers, entities never exposed, every endpoint declares an authorization policy, no field injection | `ArchitectureRules` |
| Keycloak realm as code: PKCE (S256) clients, no direct password grant, brute-force protection, 5-minute tokens, rotating refresh tokens, `afya-api` audience | `infrastructure/keycloak/realm-config/afya-realm.json` |
| Hardened dev containers, loopback-only ports, secrets from an ignored `.env` | `infrastructure/docker` |
| CI with pinned actions, read-only token, secret scan, Dependabot, CODEOWNERS | `.github/` |

## 2. Sensitive data processed, attack surface, threats considered

- **Data:** none. The database holds empty module schemas. Test tokens and generated development passwords only.
- **Attack surface today:** one authenticated endpoint (`GET /api/v1/system/ping`), the health probe, and the development-only service ports on `127.0.0.1`.
- **Threats considered (STRIDE, abridged):** forged, tampered, expired, replayed-too-late or wrong-audience tokens; algorithm confusion (`none`, HMAC with the public key); token lifetime abuse; a compromised module reading or writing another module's data; a compromised application account changing the schema; privilege creep in database roles; module-boundary erosion; unprotected endpoints; entity or stack-trace leakage; cross-origin calls from unapproved sites.

## 3. Tests executed and results

`./mvnw verify` in `backend-api`: **58 tests, 0 failures** (Java 25, Spring Boot 4.2.0, Docker running). Per class:

| Test class | Tests | What it proves |
|---|---|---|
| `JwtValidationTest` | 19 | Using the application's real decoder against a local OpenID provider: a valid token (and one with several audiences) is accepted; expired, not-yet-valid, wrong issuer, wrong or missing audience, missing `exp` or `sub`, over-long lifetime (including with `iat` omitted), tampered payload, wrong signing key (even with the trusted key id), unknown key id, `alg: none`, HMAC signed with the public key, malformed tokens, a token in the query string and Basic authentication are all rejected with 401. |
| `DatabaseRoleIsolationTest` | 7 | Against a real PostGIS container running the real init script and the real Flyway migration: every module role can read and write only its own schema and gets "permission denied" on all 17 others; no module role can create, alter, drop or truncate tables, create schemas or create in `public`; the application connection role has no data rights; the migration role is not a superuser; no role is privileged and every role has a connection limit; wrong passwords are refused. |
| `ArchitectureTest` | 12 | The rules above hold for the production code. |
| `ArchitectureRulesCatchViolationsTest` | 8 | Each rule flags a deliberately wrong sample (cross-module use, framework in the domain, entity in the wrong place, entity exposed by a controller, endpoint without a policy, shared code depending on a module) and accepts a correct one. |
| `SecurityBaselineTest` | 9 | 401 without a token, no 404 leak on unknown paths, headers, CORS accepted and refused, no internals in a 500 body, wildcard CORS refused at start-up. |
| `HealthcareApplicationTests` | 3 | The application starts against real PostGIS, Redis and RabbitMQ; migrations create the 18 schemas; PostGIS works. |

**Mutation check of the database test (checked by hand, once):** I temporarily gave the identity role read access to the patients schema; `DatabaseRoleIsolationTest` failed as intended. I then restored the script. An earlier, weaker mutation did not fail the test (it granted nothing that applied to tables created later); the second one did.

**Checked by hand against the running development stack (not repeatable tests):** Redis refuses commands without the password; the RabbitMQ management API returns 401 without credentials; all published ports are bound to 127.0.0.1; the API accepted a real Keycloak token and rejected no token, a garbage token and a token with the wrong audience, and its `/actuator/env` returned 401 without a token and 404 with one. This ran after the changes in this report, with the API connecting as the connection-only database role.

## 4. Vulnerabilities found and fixed

| # | Severity | Finding | Fix | Status |
|---|---|---|---|---|
| 1 | High (would be, once real data exists) | The resource server's default checks accepted tokens with no `exp`, no `sub`, or a 24-hour lifetime. Found by `JwtValidationTest` before any data existed. | `RequiredClaimsValidator`; the lifetime is bounded by `exp - iat` **and** by time left until `exp`, because Spring fills a missing `iat` from `exp`, which would otherwise sidestep the first bound. | Verified |
| 2 | Medium | My earlier database setup gave one application account read and write on every module schema, contrary to section 31.6 ("a requirement, not only a recommendation"). | Per-module roles; the application connection role now has no data rights. | Verified |
| 3 | Low | The integration-test container images lagged the pinned development versions. | Aligned to PostGIS 17-3.7, RabbitMQ 4.4.1, Redis 8.6.10. | Verified |
| 4 | Low | Shell scripts could be checked out with Windows line endings and fail in Linux containers. | `.gitattributes` forces LF. | Implemented, not tested |

## 5. Status of the section 31 requirements this work touched

| Requirement | Status |
|---|---|
| JWT signature, issuer, audience, expiry, not-before, required claims; tokens for another audience rejected (31.3) | Verified |
| Access tokens 5 to 15 minutes (31.3) | Realm sets 5 minutes: checked by hand; API caps at 15 minutes: verified |
| Refresh-token rotation and reuse revocation (31.3) | Realm configured (`revokeRefreshToken`, no reuse): implemented, not tested |
| Lockout, MFA for privileged roles, breached-password checks, OTP limits (31.3) | Lockout configured, not tested; the rest not implemented; OTP blocked on ADR-011 |
| Per-module database roles, separate migration account, connection limits (31.6) | Verified |
| DTOs only, entities never exposed, every endpoint declares authorization (31.4) | Verified by architecture rules (no module code exists yet to exercise them) |
| CORS, headers, error contract (31.4) | Verified |
| Request size limits (31.4) | Implemented, not tested |
| Rate limiting, idempotency keys, outbound allow-lists, webhook checks (31.4) | Not implemented |
| Module boundaries enforced in the build (20.4, ADR-012) | Verified for the rules written; the final choice of ArchUnit or Spring Modulith stays open (ADR-012) |
| Redis and RabbitMQ rules (31.7) | Redis: authentication checked by hand. RabbitMQ TLS, per-service users, outbox: not implemented |
| Container hardening, image scanning (31.8) | Partly implemented (no-new-privileges, dropped capabilities, read-only for Postgres and Redis); Trivy not implemented |
| Files (31.5), detection and alerting (31.10), incident response plan, risk register (31.11), Angular CSP, Flutter MASVS items (31.9) | Not implemented |
| Semgrep, dependency audit for Maven, container scan in CI | Not implemented |
| Authentication method, certificate pinning decision, risk-register owner | Blocked on decisions (ADR-011, ADR-012 and the open items in HCP-ARCH-003 section 30) |

## 6. Remaining risks

1. The mobile redirect URI in the realm is a custom scheme (`tz.healthcare.afyahub:/oauth2redirect`). Another Android app can register the same scheme and try to intercept the authorization code; PKCE reduces but does not remove the risk. Verified HTTPS app links are the safer design. Decision needed.
2. The committed realm contains `http://localhost:420x/*` redirect URIs for development. The production realm must be a separate file; none exists.
3. Per-module database roles exist, but the application still has one primary datasource. Each module will need its own datasource wired to its role when the module is built; until then nothing exercises those roles from application code.
4. Authorization above "authenticated" (roles, attributes, care relationships) is not built. Any valid token for this realm can call every authenticated endpoint.
5. The test results have not yet run on GitHub Actions for this branch, and the Docker-based tests need a Docker-capable runner.
6. TLS is not enabled between the application and PostgreSQL or RabbitMQ in the development stack. Keycloak runs in development mode.
7. No security monitoring, alerting or incident process exists.

## 7. Deployment considerations

The development overlay and `.env` generation script are for a developer machine only. Production needs: a secrets manager for the 21 database passwords and the other secrets, TLS everywhere, a production realm, Keycloak in production mode behind TLS with a fixed hostname, network restrictions on every management interface, encrypted backups with restore tests, and the CI scans listed as not implemented.
