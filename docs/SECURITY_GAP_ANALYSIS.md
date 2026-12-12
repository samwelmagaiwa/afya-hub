# Security policy check of the v1.1 specification

Date: 12 December 2026. Compared against the mandatory security engineering policy for afya-hub.

**Method and limits.** I searched all four documents for each policy topic and read the security-related sections in full: HCP-ARCH-003 sections 12, 13, 15, 16, 23, 24 and 26, the security rows in HCP-PRD-001 and HCP-CLIN-002, and sections 24 to 26 of HCP-UX-004. I did not read every line of every document. A "gap" means the specification does not state the control. It does not mean the platform is insecure, because no code exists yet. Nothing here has been tested.

**Status update:** gaps 1 to 13 have been written into the specification as HCP-ARCH-003 section 31 (Security engineering standard), HCP-CLIN-002 section 25, HCP-UX-004 section 26.1 and new open items in HCP-ARCH-003 section 30. The gap list below is kept as the record of what was missing. The new requirements are specification text only; none has been implemented or tested.

## What is already covered

| Policy area | Where in the documents |
|---|---|
| Default deny, RBAC plus ABAC, tenant from membership not from the client | ARCH-003 sections 12, 23.2 |
| IDOR/BOLA controls and negative cross-patient and cross-facility tests | ARCH-003 sections 13, 26 |
| Break-glass: time-limited, reason required, alerts | ARCH-003 section 12 |
| Admin and support have no default clinical access | ARCH-003 section 12 |
| Identity vault separated from clinical data | ARCH-003 sections 6, 22 |
| PostgreSQL RLS as defence in depth only; per-module database roles (recommended) | ARCH-003 sections 12, 22.1 |
| MFA for professionals and admins; PKCE; no secrets in app binaries | ARCH-003 sections 13, 23 |
| Short-lived access tokens; Keystore/Keychain storage | ARCH-003 section 24, UX-004 section 24 |
| Payment webhook verification, replay protection, idempotency, no trusted client success | ARCH-003 sections 5, 13 |
| Transactional outbox, idempotent consumers, dead-letter queues | ARCH-003 sections 16, 24 |
| Secrets from a secrets manager; no production data in development | ARCH-003 section 15 |
| CI: SAST, dependency audit, secret scan, container scan, artifact signing | ARCH-003 section 15 |
| Encrypted backups, restore drills, immutable audit trail | ARCH-003 sections 13, 16; PRD section 18 |
| No tokens or passwords in logs; no health data in client logs | ARCH-003 section 16, UX-004 section 25 |
| Telehealth join tokens: short-lived, appointment-bound, revocable | ARCH-003 section 13 |
| OWASP ASVS and API Top 10 named as the test baseline | ARCH-003 section 26, UX-004 section 26 |

## Gaps, in priority order

Priority is my judgement of how much each gap would weaken the build if left out.

### High

1. **File uploads** (identity documents, prescriptions, reports, credentials). The documents say only "secure file uploads". Missing: extension allowlist, MIME and file-signature checks, size limits, random storage names, malware scanning, private buckets, short-lived signed download URLs, retention and secure deletion.
2. **Token lifecycle and authentication abuse.** Missing: refresh-token rotation and revocation, JWT validation rules (issuer, audience, not-before, scopes) at both the gateway and the backend, account lockout or progressive throttling, credential-stuffing and brute-force controls, and OTP abuse limits (SMS cost and pumping). Phone OTP login is still an open item (ADR-011).
3. **Container and infrastructure hardening.** Only "container vulnerability scanning" is stated. Missing: non-root containers, read-only filesystems, dropped capabilities, pinned image versions, no Docker socket mounts, restricted container networking, minimal exposed ports, and a rule that PostgreSQL, Redis, RabbitMQ and the Keycloak admin console are never public. There is no section on securing Redis (authentication, network restriction, key expiry, no sensitive records cached) or RabbitMQ (TLS, least-privilege virtual hosts, payload validation, minimal patient data in events).
4. **Release gates and severity rules.** No Critical, High, Medium, Low scale and no rule that Critical and High findings block release until fixed and retested. No risk-acceptance register (justification, compensating controls, owner, review date).
5. **Security engineering process.** Threat modelling is named, but there is no STRIDE template, no per-feature threat-model step, and no security report after each feature (data processed, attack surface, controls, tests run, results, remaining risks, with status labels such as verified, implemented but not tested, not implemented, blocked).

### Medium

6. **API and backend rules.** Missing: strict CORS policy, request size limits, security headers, the rule that JPA entities are never exposed (DTOs only; the module layout has a `dto/` folder but no rule), mass-assignment protection, SSRF protection with outbound allowlists for integrations, and a requirement that errors never leak stack traces or internals.
7. **Angular hardening.** XSS and CSRF are mentioned. Missing: strict Content Security Policy, a ban on unsafe `bypassSecurityTrust`, disabled production source maps, and no sensitive data in URLs, analytics events or client error reports.
8. **Flutter hardening (OWASP MASVS).** MASVS is not referenced. Missing: TLS validation rule and certificate pinning policy (with a rotation plan if used), deep-link handling, screenshot restrictions on sensitive screens, secure local database, root/jailbreak risk assessment, and secure build and signing.
9. **Database privileges.** Separate migration and application accounts, and connection limits, are not stated. Per-module roles are only "recommended".
10. **Detection and incident response.** Anomaly alerts are mentioned, but the specific detections are missing: repeated authorization failures, privilege changes, patient-ID enumeration, bulk exports, abnormal request rates, unusual database activity and suspicious downloads. "Incident response" appears, but there is no procedure or escalation path.
11. **Payment card data.** The architecture uses a payment-provider interface, but no document states that card details are never stored and that tokenized provider payments are used. This is a one-line rule to add.

### Low

12. **Supply chain.** Dependency scanning and artifact signing exist. Missing: a software bill of materials, pinned dependency versions and a trusted-repository rule.
13. **Named tools** (OWASP ZAP, Semgrep, Trivy, Gitleaks, Dependency-Check, SonarQube) are not listed. The documents correctly say "SAST, DAST and dependency scanning", so naming tools can wait for the CI design.

## Suggested fix

Add a new section to HCP-ARCH-003, "Security engineering standard (v1.2)", covering items 1 to 12 with testable requirements, and add the required security tests and the release gate to HCP-UX-004 section 26. Add the file-upload and token rules to HCP-CLIN-002 where it lists privacy controls. Each requirement should state how it will be tested.
