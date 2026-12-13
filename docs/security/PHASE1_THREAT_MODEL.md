# Phase 1 design note and threat model

Scope: Phase 1 (Foundation) of HCP-ARCH-003 section 29: identity, audit, patient registry, professional registry
with manual verification, facility registry, and static emergency signposting. Written before implementation, as
HCP-ARCH-003 section 31.2 requires. Sources read: HCP-PRD-001 sections 5, 6, 7, 16, 17, 19; HCP-CLIN-002
sections 3, 5, 6, 9, 13-15, 17, 21, 23; HCP-ARCH-003 sections 3-6, 12, 20-23, 27, 31; HCP-UX-004 sections 4.1, 5, 6,
12, 13, 27; and figures 3 (registry lookup), 5/6 (data models), 10 (authorization flow), 11 (sign-in), 12 (data zones).

## 1. Design decisions

| # | Decision | Reason |
|---|---|---|
| D1 | The token proves who the caller is. Roles and account status are read from the platform database on every request. Token role claims are ignored. | Figure 10 builds the authorization context in the backend. A role removed or an account suspended takes effect on the next request, not when the token expires. |
| D2 | Privileged roles (platform admin, verification officer, clinical reviewer, support agent, compliance officer, DPO/security officer) can only be granted by a platform administrator, never by the user, and every change is audited. | Prevents self-escalation. PRD section 5 separates these duties. |
| D3 | Patient and professional are not grantable roles. They are derived from owning a patient or professional profile, and every such endpoint is "own record only" (`/me`). | No endpoint takes a patient or professional id from the client, so cross-patient access (IDOR) cannot be expressed. |
| D4 | Facility context comes from the caller's membership row, never from a client-supplied tenant id. A caller who is not a member gets 404, not 403. | HCP-ARCH-003 section 12; avoids confirming that a facility exists. |
| D5 | Each module connects to PostgreSQL with its own database role (`afya_m_<schema>`). The shared `afya_app` role has no data rights and is used only for health checks. | HCP-ARCH-003 sections 22.1 and 31.6. A bug or injection in one module cannot reach another module's schema. |
| D6 | The audit record is written before the module's own transaction commits. If the audit write fails, the change is rolled back. | An unaudited sensitive change must not exist. A transactional outbox (figure 13) would make this atomic; until then the rare case (audit written, commit fails) over-reports rather than under-reports. |
| D7 | The audit table is append-only (database trigger plus revoked rights) and hash-chained. | Tamper-evident audit (CLIN-002 section 23). |
| D8 | Identity attributes of patients and the professional registration number are encrypted in the application (AES-256-GCM, bound to the row) and the registration number has a keyed hash for duplicate detection. | HCP-ARCH-003 sections 6 and 9; identity vault separated from other data. |
| D9 | Registry lookup goes through an adapter port. No regulator has authorized access, so the only adapter returns `NOT_AUTHORIZED`, which routes to manual review. Nothing is ever "verified" without a human decision. | CLIN-002 section 3: fail closed; do not assume a public portal is an API. |
| D10 | Emergency guidance is static content served without an account, payment or database. It carries a review status and refuses to start in production until clinical governance has approved it. It shows an emergency number only if one is configured. | CLIN-002 section 9, PRD section 16. The documents give no official number, so none is shipped. |

## 2. Assets and trust boundaries

| Asset | Where | Sensitivity |
|---|---|---|
| Patient legal name, date of birth, phone | `patients.patient_identity` (encrypted) | High, identity vault |
| Professional registration number and verification evidence | `professionals.*` (number encrypted) | High |
| Role assignments, account status | `identity.*` | High (privilege) |
| Audit trail | `audit.audit_events` | High (integrity) |
| Facility legal data, licences, location | `facilities.*` | Medium |
| Emergency guidance | classpath resource | Low, but availability-critical |

Trust boundaries: internet to API (bearer token, rate limit, size limit); API to PostgreSQL (one role per module);
API to Redis (rate limit counters only, no health data); API to regulators (adapter port, none enabled).

## 3. Abuse scenarios and controls (STRIDE)

| # | Scenario | STRIDE | Controls | Test |
|---|---|---|---|---|
| T1 | Forged, expired, wrong-audience or over-long token | S | Baseline JWT validation (earlier work) | `JwtValidationTest`, `SecurityBaselineTest` |
| T2 | Suspended user keeps using a valid token | S, E | Account status read on every request; suspended = 401 | `IdentityAuthorizationIT` |
| T3 | User grants themselves, or another user, a privileged role | E | Only `PLATFORM_ADMIN`; cannot change own roles; cannot grant to a suspended account; last administrator cannot be removed | `IdentityAuthorizationIT` |
| T4 | Client sends extra fields (`roles`, `status`, `userId`) to change what they should not | E (mass assignment) | Request DTOs with an allowlist; unknown JSON fields are rejected | `IdentityAuthorizationIT`, `ProfessionalFlowIT` |
| T5 | Reading another patient's record | I (IDOR) | No id in any patient endpoint; record is found by the caller's own user id | `PatientRegistryIT` |
| T6 | Reading another facility's data or acting as its administrator | I, E | Membership lookup from the token's user; 404 for non-members; client tenant ids do not exist | `FacilityFlowIT` |
| T7 | Professional approves their own application or affiliation | E, R | Reviewer must differ from applicant; facility administrators cannot approve their own affiliation | `ProfessionalFlowIT`, `FacilityFlowIT` |
| T8 | Two reviewers decide the same application at once | T | Decision is a conditional update on status and version | `ProfessionalFlowIT` |
| T9 | Applicant edits regulator-sourced facts after submission | T | Registration fields are written once; only the officer's decision sets status, validity and source reference | `ProfessionalFlowIT` |
| T10 | Someone claims another professional's registration number | S | Keyed hash detects the duplicate and flags the case for the officer; at most one verified holder per number (partial unique index) | `ProfessionalFlowIT` |
| T11 | Expired licence still counts as verified | T | "Bookable" is computed from status and licence end date at read time | `ProfessionalEligibilityTest` |
| T12 | Registry outage or ambiguous result produces "verified" | S, T | The adapter port returns an outcome that never maps to verified; only an officer decision does | `ProfessionalFlowIT` |
| T13 | Audit rows altered or deleted by a bug, an insider or the module role | T, R | Trigger blocks UPDATE, DELETE and TRUNCATE; rights revoked; hash chain detects any edit that bypasses the trigger | `AuditIntegrityIT` |
| T14 | Sensitive values in logs, audit details or error bodies | I | Audit details are an allowlist of short strings; errors use one generic contract; identity fields never logged | `DataLeakageIT` |
| T15 | SQL injection through text fields | T, I, E | Bound parameters only (no string-built SQL); payload round-trip test | `ProfessionalFlowIT` |
| T16 | Request flooding, oversized or chunked bodies | D | Redis fixed-window rate limit per user or address; body size limit; 411 for chunked writes | `ApiLimitsIT`, `RateLimitFilterTest` |
| T17 | Ciphertext of one row copied into another | T | AES-GCM with row-bound associated data; decrypt fails if moved | `FieldCipherTest` |
| T18 | A weak or missing encryption key | I | Application refuses to start without 32-byte keys; key ids support rotation | `FieldCipherTest` |
| T19 | Emergency route blocked by a login wall, payment, database or Redis outage | D | Public endpoint, static content, rate limiter fails open for this path only | `EmergencyGuidanceIT` |
| T20 | Unapproved clinical text reaches production | I, T | Production profile refuses to start unless the content is marked approved | `EmergencyGuidanceTest` |
| T21 | Probing for authorization gaps goes unnoticed | R | Every 403, by the security layer or by a business rule, is audited with the route pattern only | `IdentityAuthorizationIT` |
| T22 | Facility search used to list or scrape facilities, or widened with `%`/`_` | I | Verified facilities only; 3 to 60 characters; at most 20 results; wildcards escaped; summary without licences or coordinates; own limit of 30 a minute per user | `FacilityDetailsIT`, `ApiLimitsIT` |
| T23 | Facility changes its address or hours without a trace | R, T | Only an administrator; every change recorded in an append-only history (trigger and revoked rights) | `FacilityDetailsIT`, `DatabaseRoleIsolationTest` |
| T24 | An unverified or expired licence makes a facility look operational | S | Licence has its own status decided by an officer; `operational` computed at read time from status and end date | `FacilityDetailsIT` |
| T25 | Inconsistent affiliation periods (current with an end date, end before start, far-future start) | T | Validated in the service and by a database check | `FacilityDetailsIT` |
| T26 | A licence, branch or dependant of another account or facility reached by changing an id | I (IDOR) | Every lookup is scoped by facility or guardian; a foreign id is "not found" | `FacilityDetailsIT`, `PatientConsentDependantsIT` |
| T27 | Consent withdrawn but history lost, or consent recorded against an old notice | R, T | Append-only events; granting needs the current notice version | `PatientConsentDependantsIT` |
| T28 | An adult, or a claim of authority, is recorded as a verified dependant | S | Under 18 only; authority is `DECLARED`, never verified without evidence; scope limited to booking; expires after a year or at 18 | `PatientConsentDependantsIT` |
| T29 | Dependant name or date of birth readable in lists, logs or the database | I | Encrypted with row-bound keys; shown only through an audited identity route | `PatientConsentDependantsIT` |
| T30 | A retried create makes a duplicate; a key replayed by another user or with another request | T, S | `Idempotency-Key` scoped to the caller, 24 hours, keyed hash of the request, different request refused; concurrent duplicates resolve to one | `IdempotencyIT` |
| T31 | Markup or control characters in free text (names, addresses, summaries, reasons) become stored XSS in a web client | T, I | Facility and professional free text rejects `<`, `>` and control characters; clients must also render text as text | `FreeTextSafetyIT` |

## 4. Not covered in Phase 1 (recorded so they are not mistaken for done)

- Evidence upload for manual verification: needs the object-storage decision and a malware scanner (section 31.5).
  Officers record the source reference and note instead.
- MFA enforcement for privileged accounts: a Keycloak policy, not testable here (section 31.3).
- Patient phone OTP and rate limits on OTP: ADR-011 and the Keycloak SMS extension.
- Privacy requests (access, correction, erasure) and emergency contacts: not built yet.
- Adult dependants and verified dependant authority: need the person's own consent and proof of authority (evidence storage).
- Facility services and capability: Phase 2 (service catalogue).
- Transactional outbox and events: Phase 3 onward.
- Anomaly alerts (section 31.10): the audit trail provides the data; alerting needs the monitoring stack.
