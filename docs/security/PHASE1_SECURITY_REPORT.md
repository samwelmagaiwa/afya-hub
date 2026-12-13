# Phase 1 security report

Scope: backend Phase 1 (identity, audit, patient registry, professional registry with manual verification, facility
registry, emergency signposting). Threat model: [PHASE1_THREAT_MODEL.md](PHASE1_THREAT_MODEL.md). Standard:
HCP-ARCH-003 section 31.

Run of record: `./mvnw -o verify` in `backend-api`, 267 tests, 0 failures, against real PostgreSQL/PostGIS, Redis and
RabbitMQ containers (including a versioned-path architecture rule). The count before the later changes below was 161.

Later changes, found while verifying this report against the code: public routes now ignore any `Authorization` header
(an expired token or a suspended account no longer blocks the emergency page; two tests added); a refusal by a business
rule (for example an officer deciding their own application) is now written to the audit trail like a refusal by the
security layer; and audit entries were cut to the minimum: no identifiers beyond the resource, no raw URLs (a denied
request records only the route pattern), and no detail map where the action and resource already say it.
Also added: facility search, licence review, profile and branch changes with an append-only history, affiliation details,
patient consent records, dependants (under 18, authority only declared) and `Idempotency-Key` on the two creates a retry
would duplicate. See T22 to T31 in the threat model. Checking this batch against HCP-ARCH-003 section 31 afterwards found two gaps, fixed and
tested: the facility search had no stricter limit against scraping, and free text accepted markup (stored XSS).
The API is documented in [openapi-v1.yaml](../api/openapi-v1.yaml). A test (`OpenApiDocumentTest`) fails if a route is
added, removed or changed in the code without the document following.

## Status per control

**Verified and passing** (a test that was run covers it)

| Control | Evidence |
|---|---|
| Token signature, issuer, audience, expiry, not-before, required claims, max lifetime | `JwtValidationTest` (19), `SecurityBaselineTest` |
| Roles come from the database; a role claim in the token grants nothing; unknown account starts with no roles | `IdentityAuthorizationIT` |
| Suspended account is rejected (401) even with a valid token; role changes take effect at once | `IdentityAuthorizationIT` |
| Privilege escalation: only a platform admin grants roles; no self-change; no change to a suspended account | `IdentityAuthorizationIT` |
| Every 403 is recorded in the audit trail without revealing the policy | `IdentityAuthorizationIT` |
| Patient data reachable only through the caller's own account (no id in any route); other patients' ids give 404 | `PatientRegistryIT` |
| Mass assignment: unknown JSON fields rejected on patient, professional and facility requests | `PatientRegistryIT`, `ProfessionalFlowIT`, `FacilityFlowIT` |
| Server-side validation of names, dates, phones, languages, registration numbers, coordinates, licence dates; errors do not echo input | `PatientDetailsTest`, `PatientRegistryIT`, `ProfessionalFlowIT`, `FacilityFlowIT`, `DataLeakageIT`, `GeoPointTest` |
| Consent: registration must name the current privacy notice version | `PatientRegistryIT` |
| Patient identity and professional registration numbers encrypted at rest (AES-256-GCM, bound to row and column, key rotation, weak keys refused) | `FieldCipherTest`, `DataLeakageIT`, `ProfessionalFlowIT` |
| No personal data in audit rows, accounts or profile tables | `DataLeakageIT`, `AuditIntegrityIT` |
| Audit is append-only for every role (trigger plus revoked rights) and edits that bypass the trigger are detected by the hash chain | `AuditIntegrityIT`, `DatabaseRoleIsolationTest`, `AuditChainTest` |
| Reading the audit trail is itself audited; only compliance roles can read it (platform admin cannot) | `AuditIntegrityIT` |
| Professional verification fails closed: no regulator API means every application waits for an officer; nothing is "verified" otherwise | `ProfessionalFlowIT` |
| Approval needs evidence and a future licence date; rejection and information requests need a reason | `ProfessionalEligibilityTest`, `ProfessionalFlowIT`, `FacilityFlowIT` |
| Reviewer cannot decide their own application or facility; a facility admin cannot approve their own affiliation | `ProfessionalFlowIT`, `FacilityFlowIT` |
| Two officers deciding at once: exactly one wins | `ProfessionalFlowIT` |
| One verified holder per registration number; duplicate claims flagged | `ProfessionalFlowIT` |
| Lapsed licence stops bookability without any job; suspension stops it at once | `ProfessionalFlowIT`, `ProfessionalEligibilityTest` |
| Verification history cannot be edited or deleted | `ProfessionalFlowIT`, `DatabaseRoleIsolationTest` |
| Facility context from membership only; non-members get the same 404 as for a missing facility; affiliation ids cannot be used across facilities; unverified or suspended facility cannot take affiliations | `FacilityFlowIT` |
| Per-module database roles: own schema only, no schema changes, audit and role catalogue protected, PostGIS usable by the facilities role | `DatabaseRoleIsolationTest` (12) |
| Rate limiting per user and address with `Retry-After`; stricter limit on sensitive writes; body size limit (413); chunked bodies refused (411) | `ApiLimitsIT` |
| Rate limiter outage: API fails closed (503) except the emergency route | `RateLimitFilterTest` (filter level) |
| Emergency guidance: public, read-only, no invented number, flagged until approved, hostile `lang` values refused; the application refuses to start in `prod` unless content is approved; a malformed number stops startup | `EmergencyGuidanceIT`, `EmergencyGuidanceTest` |
| Deny by default: every route needs sign-in except health and emergency guidance; every controller has an authorization policy and a versioned path; layering and module boundaries | `ArchitectureTest`, `EmergencyGuidanceIT`, `SecurityBaselineTest` |
| Unexpected errors return a generic body with a reference, no internals | `SecurityBaselineTest`, `DataLeakageIT` |

**Defect found by these tests and fixed:** the audit hash was computed over a time truncated to microseconds, but the
JDBC driver rounds, so about half of the stored events would have failed chain verification. The event time is now
truncated when the event is created (`NewAuditEvent`). Covered by `AuditIntegrityIT` and `AuditChainTest`.

**Implemented but not tested**

- Protection against removing or suspending the last platform administrator: the logic exists, but the API cannot
  reach that state (the caller is itself an administrator and cannot act on themselves), so no test drives it.
- Bootstrap of the first platform administrator from `afya.identity.bootstrap-admin-subject`.
- Rate-limiter outage behaviour against a real stopped Redis (the filter is tested with a failing limiter, not a real outage).
- The `prod` startup refusal is tested on the service, not by booting the full application with the `prod` profile.

**Not implemented**

- A written per-endpoint checklist (authentication, authorization, validation, rate limit, audit), which section 31.4
  requires. The controls exist and are tested, but the table has not been written.
- A conflict-of-interest guard for an officer who is also a member of the facility they decide. Today only the creator is
  a member, and the creator is blocked, so it cannot happen; it must be added with member management.
- Image and dependency scans (Trivy, dependency check), Semgrep and an OWASP ZAP baseline: none has been run. The dev-only
  Swagger UI image (`swaggerapi/swagger-ui:v5.17.14`) is pinned by tag, not by digest, and has not been scanned.

- Rate limiting of the audit entries written for repeated 403s. The threat model listed it; a flood of denied requests
  is limited only by the general rate limit, and each one writes an audit row.
- Evidence document upload for professionals and facilities (blocked: no object storage chosen, no malware scanner).
- Facility services, the outbox, alerts.
- Idempotency keys exist for facility registration and dependants. Other creates are naturally unique (patient profile,
  professional submission through its single-use lookup, licence, branch name, open affiliation).
- Emergency contacts, privacy requests, adult dependants, verified dependant authority (needs evidence storage).
- Monitoring and alerting (policy item 13). Repeated 403s, officer reads of registration numbers and failed chain
  verifications are recorded but nothing raises an alert.
- Row-Level Security was not evaluated (policy item 8). Isolation today is per-module database roles and schemas.
- Encryption in transit to the database is not enforced or documented: the JDBC URL comes from the environment, so
  production must set `sslmode=verify-full`.

**Blocked by infrastructure or an outside party**

- Phone OTP (ADR-011 undecided).
- Regulator adapters (MCT, TNMC, pharmacy and other councils): written API access has not been given. The only adapter returns NOT_AUTHORIZED.
- Emergency content: wording is a placeholder pending clinical governance approval, there is no emergency number in the specification and none is shipped, and the Swahili text needs native review.
- The client address behind a proxy: the rate limiter uses the connection address. Behind a load balancer this needs trusted-proxy configuration, or every caller shares one limit.

## Known risks to accept or fix

0. **Counted limits can be exceeded by a race.** The caps on dependants (10), licences (10) and branches (50) are checked
   before the insert, so two simultaneous requests could pass the check together. Impact is low (a few extra rows),
   and the per-user write rate limit bounds it. Accepted for now; an advisory lock per guardian or facility would close it.
   Owner: backend. Review: before Phase 2.

1. **Audit and business transaction are separate.** The audit pool is its own connection, so the audit row commits
   before the business transaction does. If the audit write fails the action is aborted (audit or abort), but if the
   business commit fails afterwards, the trail records an action that did not happen. No event is ever lost. Closing this
   needs the outbox.
2. **Only partly tested against the live stack.** The integration tests use one database user and a stand-in token
   decoder. Per-role privileges are tested separately (`DatabaseRoleIsolationTest`). A live run with a real Keycloak
   token and the compliance portal was done (sign-in, audit viewer, sign-out); the other portals, the mobile app and
   a run with the per-module database roles under live tokens have not been done.
3. **No dependency vulnerability scan was run** for the new code (no new dependencies were added).
4. **Loss of `FIELD_KEY` makes patient identity unreadable.** It must be backed up in the secrets manager; the dev
   generator now creates `FIELD_KEY` and `BLIND_INDEX_KEY`.
5. **A valid token costs a database lookup before the rate limiter runs.** Roles and account status are read from the
   database on every request, so a flood of requests with a valid token reaches the database even once it is being
   throttled. A per-address limit before authentication would cap this.
6. **The unexpected-error log keeps the exception message.** The client sees only a reference, but a database error
   message in the server log can include values. It stays in the log, not in any response or the audit trail.
7. **Scanners not run locally:** trivy, gitleaks and semgrep are not installed on this machine. The secret scan runs in CI
   and passed on PR #2 for the commits already pushed, not for this uncommitted work.
8. **Officer access to full registration numbers** is audited per view, but there is no alert on unusual volume.

## Web sign-in and the compliance portal's audit viewer

Threat model: [WEB_AUTH_THREAT_MODEL.md](WEB_AUTH_THREAT_MODEL.md), written before the code.

| Item | Status |
|---|---|
| Authorization Code with PKCE, public client, no secret; tokens in memory only; return path checked | Verified and passing (unit tests) |
| Bearer token sent only to the API origin; 401 handling without a loop; plain error messages | Verified and passing (unit tests) |
| Role guard reads roles from the backend; the backend still decides | Verified and passing (unit tests); backend enforcement was verified earlier |
| API text shown only as text (no HTML) | Verified and passing (component test with markup in the data) |
| Production build without source maps; `npm audit` clean | Verified |
| Real sign-in against Keycloak, CORS preflight, no CSP violations, refused account (no loop) | Verified in a browser against the dev stack |
| Realm file gives access tokens a subject (`basic` scope); realm file checked as code | Defect found by the live run and fixed; `KeycloakRealmConfigTest` (4 tests) guards it |
| Signed-in officer sees the audit trail, chain verification, filter check, empty browser storage, sign-out | Verified in a browser against the dev stack |
| Expired or revoked token mid-session, silent renewal, suspended account in a browser | Implemented but not tested live (unit tests only) |
| CSP, HSTS and the other headers in production | Not implemented: a gateway task |
| MFA for platform staff | Verified and passing (backend and live Keycloak); professionals and facility administrators not yet enforced, see the section below |
| Other four portals, patient and facility screens, officer queue | Not implemented: only the shared library and the compliance portal's audit viewer exist |
| Swahili messages in the portals | Not implemented: messages are English; the i18n library is empty |

## Roles, access rights and MFA

Design: [ROLES_THREAT_MODEL.md](ROLES_THREAT_MODEL.md) and [MFA_THREAT_MODEL.md](MFA_THREAT_MODEL.md). The generated
table of every right is [ACCESS_RIGHTS_MATRIX.md](ACCESS_RIGHTS_MATRIX.md).

| Item | Status |
|---|---|
| One catalogue of 43 permissions and one table of who holds them; default deny | Verified and passing (`AccessMatrixTest`, 16 tests) |
| The rights document is generated from the code and compared in a test | Verified and passing (`AccessMatrixDocumentTest`) |
| Platform roles: super admin, admin, verification officer, clinical reviewer, support agent, compliance officer, DPO/security officer | Verified and passing (`IdentityAuthorizationIT`, `RoleManagementIT`, `MfaEnforcementIT`) |
| Super admin manages the admin tier; an admin cannot create, change or suspend an admin-tier account; last super admin protected | Verified and passing (`RoleManagementIT`) |
| Endpoints check a permission, not a role name (audit, verification, user administration) | Verified and passing |
| Professions: doctor (medical practitioner), dentist, nurse, midwife, pharmacist, physiotherapist, laboratory practitioner (laboratorian), laboratory technician, radiographer | Implemented as registry values; rights verified in the table. Not enforced by endpoints, because the clinical endpoints do not exist yet |
| Only a doctor or dentist prescribes, only a pharmacist dispenses, only a laboratorian authorises a result | Verified and passing as table rules (`AccessMatrixTest`); enforcement comes with those endpoints |
| No platform role (including super admin and admin) has any clinical right, except the purpose-bound clinical review | Verified and passing (`AccessMatrixTest`) |
| Facility roles: owner, admin, staff; one owner per facility; creator is the owner | Verified and passing (`FacilityFlowIT`, `FacilityDetailsIT`, database constraint `facility_members_one_owner_idx`) |
| Owner-only management of facility admins; staff and admin assignment endpoints | Not implemented (no endpoint yet; the right exists in the table) |
| Staff roles are valid only with a second factor (token `acr` 2 or higher); a missing, malformed or lower level drops all staff roles; refused calls are audited | Verified and passing (`MfaEnforcementIT`, 16 tests; `AuthenticationLevelTest`, 22) |
| The required level cannot be configured below 2 | Verified and passing (`AuthenticationLevelTest`) |
| Keycloak step-up flow (password, then one-time code), five portals default to level 2, mobile stays at level 1 | Verified and passing against a throwaway Keycloak 26.8.2 (realm import, enrolment forced, second sign-in asks for a code, wrong code refused, a used code refused, mobile gets level 1) and in `KeycloakRealmConfigTest` |
| Portal asks for level 2 (`acr_values=2`) | Verified and passing (web unit test) |
| MFA for professionals and facility administrators | Not implemented in the backend: their rights are not platform roles. The portals ask for level 2 and Keycloak enforces it for those portals, but the API does not yet check the level for facility or professional endpoints |
| Phone OTP for patients | Blocked (ADR-011) |
| Separation of duties between administrators and auditors | Not implemented (one person can hold both); recorded as a risk |
| Time-bound privileged access and break-glass | Not implemented |
| Alert on a staff role refused for lack of a second factor | Not implemented (the refusals are in the audit trail) |

Things to know, not hidden:

- A caller can ask Keycloak for level 1 and get a level 1 token for a portal client (tested: scenario E). This is safe
  because the API drops staff roles on that token, but it means the second factor is enforced by the API, not by the
  login page alone.
- The live Keycloak run drove the sign-in over HTTP with a script, not in a browser; the enrolment page and the code
  page were exercised, the screens were not looked at.
- The dev Keycloak of this project was not changed by this work; run `docker compose down -v` for its Keycloak or apply
  the realm change through the admin API to get the new flow there, because an existing realm is not re-imported.
- Migration V10 gives `SUPER_ADMIN` to the account whose administrator role came from the bootstrap setting. Any other
  existing administrator stays a platform administrator and cannot manage the admin tier until a super admin says so.

## Logging

INFO output is off by default (`logging.level.root` is `WARN`, no start-up banner, no log file); `LOG_LEVEL` raises it
for an investigation. The security record is the audit trail in the database, which this does not change.
Verified by `LoggingConfigTest`. Not covered: logs of the Docker images of the dev stack (PostgreSQL, Keycloak,
RabbitMQ, Redis), which have their own settings.
