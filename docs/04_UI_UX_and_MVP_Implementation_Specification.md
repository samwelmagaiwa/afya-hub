TANZANIA-WIDE INTEGRATED HEALTHCARE PLATFORM

UI/UX and MVP Implementation Specification

User journeys, screen inventory, interaction rules, backlog and release plan

| Document ID | HCP-UX-004 |
|---|---|
| Version | 1.1 — Technology stack and implementation standards added |
| Date | 12 December 2026 |
| Status | Draft for product, clinical, legal and technical review |

CONFIDENTIALITY: This document contains proposed product and system design information. It is not legal advice, a clinical protocol, or evidence that an external regulator has granted API access.

## Document control

| Item | Description |
|---|---|
| Purpose | Define a practical baseline for a Tanzania-wide digital healthcare services platform. |
| Audience | Product owner, engineering, clinical governance, compliance, operations, facility partners and external integration partners. |
| Scope baseline | Patient discovery and booking; verified professionals and facilities; teleconsultation; home/facility services; pharmacy; laboratory; radiology referrals/bookings; follow-up; emergency signposting/coordination. |
| Explicit exclusions from MVP | Insurance claims/eligibility; building or replacing PACS; autonomous diagnosis or prescribing; ambulance fleet ownership/dispatch unless separately licensed and contracted. |
| Geographic note | Designed for Tanzania-wide rollout. Regulatory and operational coverage must be validated separately for Mainland Tanzania and Zanzibar. |
| Decision status | Proposed requirements must be approved by accountable product, clinical, privacy and legal owners before implementation. |

### How to use this document

Treat each requirement as a controlled baseline. Assign an owner, priority, acceptance criteria and evidence before a feature is marked complete. Any change affecting clinical safety, personal data, provider licensing, money movement or emergency response requires documented review.

### Version 1.1 change note

Version 1.1 adds the client-side architecture and implementation standards: Flutter and Angular architecture, API integration, authentication, application security, testing and the implementation roadmap (sections 21-27). No v1.0 screen, journey or acceptance criterion has been removed.

## Contents

## List of figures

Figure 1. Patient service discovery with radius expansion

Figure 2. Use cases: patient services

Figure 3. Booking and checkout journey

Figure 4. Appointment states and transitions

Figure 5. Professional onboarding and regulatory lookup: outcomes and system behaviour

Figure 6. Use cases: provider and facility services

Figure 7. Pharmacy order lifecycle with the prescription gate

Figure 8. Laboratory and radiology workflows

Figure 9. Data flow: teleconsultation session

Figure 10. Follow-up and care episode flow

Figure 11. Emergency signposting and coordination flow

Figure 12. Use cases: platform operations, governance and compliance

Figure 13. Client architecture and integration points

Figure 14. Data flow: sign-in with Authorization Code Flow and PKCE, and an authorized API call

Figure 15. MVP implementation roadmap: eight phases

## 1. UX objective

Design a trustworthy, low-friction healthcare experience for users across Tanzania, including low-bandwidth contexts and users with different levels of digital literacy. The interface must make verification, service suitability, price, location, availability, privacy and next steps explicit. Clinical urgency must never be visually subordinated to marketplace promotion.

## 2. Experience principles

- Swahili-first with English option; use plain language and explain medical terms.

- One clear primary action per screen; avoid dense forms and unnecessary data collection.

- Show verified status, licence freshness and facility eligibility in context.

- Separate 'available', 'request pending' and 'confirmed' states.

- Show total price and responsibility for supplies before patient confirms.

- Use accessible contrast, scalable text, screen-reader labels and large touch targets.

- Support low bandwidth, resumable drafts and clear retry behaviour.

- Do not expose patient names or sensitive clinical information in push notifications by default.

## 3. Application surfaces

| Surface | Primary audience | Core use |
|---|---|---|
| Patient mobile app | Patients and dependants | Discover, book, pay, teleconsult, follow-up and access own health information. |
| Professional mobile app | Doctors, nurses, pharmacists and other professionals | Manage profile, verification, availability, appointments, service delivery and follow-up. |
| Facility web portal | Facility owners/admins and authorized staff | Facility verification, staff affiliation, services, hours, resources, inventory and orders. |
| Platform admin portal | Verification, operations, clinical governance, DPO and support | Onboarding review, compliance, complaints, integration monitoring, audit and analytics. |

## 4. Patient journey and screen inventory

### 4.1 Patient onboarding

1. Welcome: choose Swahili/English; explain service scope and privacy at a high level.

2. Create account: phone/email, verification challenge and secure credential setup.

3. Create patient profile: collect only fields necessary for identification and care; explain why each sensitive field is needed.

4. Generate Patient ID: display once and make it available in secure profile; explain that it is not a password.

5. Optional dependants: collect representative authority and relationship; create a separate Patient ID for each dependant.

6. Emergency contact: optional/clearly explained, with contact validation.

7. Consent and privacy: versioned notice acknowledgement and purpose-specific permissions where required.

| Screen | Key components | Primary action |
|---|---|---|
| Welcome | Language, sign in, register, emergency guidance | Register / Sign in |
| Account verification | OTP or secure verification, resend and cooldown | Verify |
| Patient details | Minimum profile fields, field explanations | Save profile |
| Patient ID | Patient ID, privacy explanation, copy/share with caution | Continue |
| Dependants | Relationship, authority, access scope and expiry | Add dependant |
| Privacy centre | Notices, consent status, requests and data access information | Review / submit request |

### 4.2 Find a service

*[Diagram] Figure 1. Patient service discovery with radius expansion*

Search results must distinguish exact service matches from related suggestions. A 'nearby' result is not necessarily suitable. For medicine, present exact ingredient, strength and dosage form; for radiology, present modality/procedure and facility capability.

## 4.3 Provider profile

- Display name and professional category as verified by source where permitted.

- Verified registration status and last-checked date; do not show private regulator data unnecessarily.

- Specialty and qualifications only when supported by verified evidence or clearly labelled self-reported pending review.

- Facility affiliations and service locations.

- Modes offered: online, home, facility.

- Price and cancellation policy.

- Availability and languages.

- Verified patient feedback with moderation and complaint path.

## 4.4 Booking and checkout

1. Select service and mode.

2. Select facility/location and available slot or request a home visit.

3. Answer service-specific pre-booking questions; do not run unapproved clinical triage.

4. Show price breakdown, travel/consumable costs and equipment responsibility.

5. Confirm patient identity/profile and contact.

6. Select payment method (insurance is not shown as a required MVP option).

7. Complete payment or provider-approved pay-at-facility workflow if supported.

8. Show confirmed booking reference and next steps.

*[Diagram] Figure 2. Use cases: patient services*

*[Diagram] Figure 3. Booking and checkout journey*

*[Diagram] Figure 4. Appointment states and transitions*

## 5. Professional onboarding UX

*[Diagram] Figure 5. Professional onboarding and regulatory lookup: outcomes and system behaviour*

Important UI behaviour: never display 'Verified' while a regulator call is pending. Use explicit labels such as 'Registry match found — confirmation required', 'Verification pending', 'Manual review required' and 'Not eligible for booking'. If the applicant disputes returned fields, provide a correction/escalation route; do not let them overwrite the regulator's source facts.

## 6. Facility onboarding UX

- Search existing facility master list first to prevent duplicate facility records.

- Capture jurisdiction, legal/trading name, facility type, facility identifier, licence, branch, GPS address and authorized representative.

- Show facility verification status and exact missing requirements.

- Facility admin invites staff or reviews professional affiliation requests.

- Facility adds services, service modes, working hours, equipment/capability and price.

- Sensitive service categories remain unpublished until facility and service checks pass.

*[Diagram] Figure 6. Use cases: provider and facility services*

## 7. Nursing booking UX

A dedicated 'What is provided by whom?' panel is mandatory for home nursing procedures. Each item is listed with supplier, whether included in price and any patient preparation instruction. The patient must acknowledge the list before booking. Nurse can confirm, request missing items or decline safely after reviewing the request.

## 8. Pharmacy UX

- Search by medicine name, generic ingredient or brand.

- Show strength, dosage form, pack size and whether prescription is required.

- Display nearby branches with stock freshness timestamp, price and pickup/delivery options.

- Allow prescription upload or authorized digital prescription selection.

- Pharmacist review state must be visible: awaiting review, accepted, alternative proposed, unavailable or rejected.

- Do not recommend a clinically different product as an equivalent based on text similarity.

*[Diagram] Figure 7. Pharmacy order lifecycle with the prescription gate*

## 9. Laboratory and radiology UX

- Test/procedure details include preparation, specimen/modality, price, expected turnaround and home collection capability.

- Referral details are shown to the patient in understandable language.

- Booking status and facility instructions are clear.

- Results/report notification contains no diagnosis or sensitive detail in lock-screen preview.

- Radiology screen links to existing PACS/viewer only through authorized, time-limited access; no PACS UI or storage is developed in this project.

*[Diagram] Figure 8. Laboratory and radiology workflows*

## 10. Teleconsultation UX

- Appointment confirmation explains device, connectivity and privacy requirements.

- Pre-session check for camera/microphone/network permissions.

- Authenticated waiting room shows clinician identity and appointment context.

- Provide reconnect and phone-contact fallback instructions defined by provider.

- Session end screen provides next steps, prescription/referral status and follow-up schedule.

- Do not show a permanent reusable meeting URL.

*[Diagram] Figure 9. Data flow: teleconsultation session*

## 11. Follow-up UX

- Patient receives a neutral notification such as 'You have a care follow-up to complete'.

- Questionnaire is short, accessible and specific to the clinician-approved plan.

- Red-flag response triggers a clear safety message and escalation state.

- Patient sees whether a professional has reviewed the response; do not imply monitoring is continuous unless staffed.

*[Diagram] Figure 10. Follow-up and care episode flow*

## 12. Emergency UX

Emergency entry must be accessible from the app's main navigation and relevant symptom flows. The first screen must provide immediate emergency instructions for potentially life-threatening situations. Location permission is requested with an explanation; manual location entry is available. The interface must clearly state whether a responder has actually accepted the request. No false countdown or unverified ETA.

*[Diagram] Figure 11. Emergency signposting and coordination flow*

## 13. Admin and operational screen inventory

| Area | Screens / capabilities |
|---|---|
| Overview | KPIs, queues, integration health, pending actions and alerts. |
| Professional verification | Lookup evidence, source response, mismatch review, approve/reject/request information, expiry queue. |
| Facility verification | Facility identity, HFR/source identifiers, licences, branch, service approvals and affiliation requests. |
| Service governance | Catalogue versions, clinical approval, mode/equipment requirements and publication status. |
| Bookings | Search, status timeline, disputes, cancellation and provider no-show management. |
| Payments | Gateway events, reconciliation, refunds, settlement reports and exception queue. |
| Complaints | Case classification, evidence, assignment, SLA, resolution and escalation. |
| Privacy/security | Consent versions, data subject requests, access audit, incidents and privileged access review. |
| Integrations | Adapter health, latency, rate limits, failures, retry queue and manual fallback. |
| Configuration | Jurisdictions, councils, categories, radius policy, fees, notification templates and feature flags. |

*[Diagram] Figure 12. Use cases: platform operations, governance and compliance*

## 14. Design system and content rules

- Use a consistent design token set for typography, spacing, colour, radius, elevation and responsive breakpoints.

- Use status labels plus icons/text; do not rely on colour alone.

- Reserve red for urgent safety states, not promotional emphasis.

- Use neutral provider cards; sponsored results must be explicitly labelled and never override clinical suitability.

- Keep clinical terms exact but provide patient-friendly explanation.

- Use explicit time zone and date formats; show appointment time in Africa/Dar_es_Salaam.

- Confirm before irreversible actions such as cancellation, payment, consent withdrawal and record export.

## 15. MVP backlog and priority

| Epic | Stories / deliverables | Priority |
|---|---|---|
| EPIC-01 Identity | Patient account, OTP, Patient ID, dependant authorization, MFA for professionals | P0 |
| EPIC-02 Provider registry | Profession selection, regulator lookup adapter, applicant confirmation, manual review, licence status | P0 |
| EPIC-03 Facility registry | Facility search/create, licence checks, branch, staff affiliation approval | P0 |
| EPIC-04 Service catalogue | Service definitions, modes, pricing, equipment responsibility, publication controls | P0 |
| EPIC-05 Discovery | GPS/manual location, PostGIS radius search, filters, suitability ranking | P0 |
| EPIC-06 Scheduling | Availability, booking, reschedule/cancel, conflict prevention and notifications | P0 |
| EPIC-07 Doctor consultation | Online/facility/home mode, encounter shell, clinical documentation baseline | P0 |
| EPIC-08 Telehealth | Secure session, waiting room, expiring join credentials, audit metadata | P1 |
| EPIC-09 Nursing/homecare | Procedure catalogue, item responsibility, home visit request, completion note | P1 |
| EPIC-10 Pharmacy | Medicine catalogue, stock freshness, prescription checks, order and fulfilment | P1 |
| EPIC-11 Payments | Gateway adapter, webhook verification, ledger, refunds and reconciliation | P1 |
| EPIC-12 Follow-up | Care episode, schedule, patient questionnaire, escalation queue | P1 |
| EPIC-13 Laboratory/radiology | Service discovery, referrals, booking, specimen/report status integration | P2 |
| EPIC-14 Emergency | Emergency signposting and coordinated request with approved partners | P2 |
| EPIC-15 Analytics | Operational KPIs, quality metrics and privacy-safe aggregated reporting | P2 |

## 16. Suggested delivery sequence

| Workstream | Indicative duration | Exit criteria |
|---|---|---|
| Discovery and governance | 3–5 weeks | PRD signed, clinical/legal/privacy owners named, authority/API requests initiated, service catalogue baseline. |
| UX and architecture foundation | 3–4 weeks | Approved journeys, clickable prototype, ERD, threat model, OpenAPI baseline and deployment design. |
| Core MVP build | 8–12 weeks | Identity, provider/facility onboarding, search, booking, admin verification and audit tested. |
| Consultation and operational services | 6–8 weeks | Telehealth, nursing/homecare, pharmacy and payments integrated in staging. |
| Pilot and controlled launch | 4–6 weeks | UAT, security testing, clinical simulation, provider training, support operations and go-live approvals. |

These estimates are planning ranges, not commitments. They assume a cross-functional team, timely access to regulator/payment integration partners and clinical/legal decisions. Regulatory integration lead time may exceed engineering lead time and should be started immediately.

## 17. MVP definition of done

- All P0 acceptance criteria pass in staging and UAT.

- Provider registry status cannot be spoofed through client requests.

- Facility and professional approvals are independently enforced.

- Search excludes unverified/ineligible providers and stale/unavailable services appropriately.

- Booking concurrency tests show no double booking under agreed load.

- Payment callback replay and forged callback tests fail safely.

- Patient data authorization tests cover cross-patient and cross-facility access.

- Clinical service catalogue and home nursing responsibilities are approved.

- Privacy notices, consent records, DPO workflow and retention policy are approved.

- Backup restore, incident response and support runbooks are tested.

- Existing PACS is integrated only at the agreed boundary; no PACS replacement code is in release.

## 18. UAT scenarios

| Scenario | Expected result |
|---|---|
| Valid active professional registration | Registry fields prefilled; applicant confirms; profile pending until other checks and workplace/facility approval pass. |
| Expired professional licence | No regulated service booking; status and renewal guidance shown; audit event created. |
| Registry API unavailable | Draft saved; pending/manual review state; no false verified badge. |
| Professional adds new workplace | Facility receives affiliation request; professional cannot self-approve. |
| Unverified facility adds radiology service | Service cannot be published/booked until required facility/service approvals pass. |
| Patient searches rural area | Radius expands according to policy; results remain service-eligible and show distance. |
| Patient books home injection | Supply responsibility, prescription requirements, price and safety instructions shown before confirmation. |
| Prescription-only medicine order | Order held for pharmacist/prescription validation; no bypass. |
| Payment webhook replay | Duplicate event does not duplicate payment or booking; reconciliation detects mismatch. |
| Patient opens another patient's record ID | Access denied and security event recorded. |
| Emergency request with no responder | Patient sees truthful status and immediate emergency alternative; no fabricated ETA. |
| Radiology booking | Referral/booking references existing PACS workflow; no PACS functionality is created. |

## 19. Pilot and rollout strategy

- Start with a controlled cohort of verified providers/facilities in representative urban and rural regions; product scope remains national.

- Run sandbox/contract tests with each authority and payment partner before live transactions.

- Train facility admins and providers on profile accuracy, availability, cancellations, patient privacy and incident escalation.

- Measure search success, appointment completion, stock freshness, response time, complaints and follow-up completion.

- Expand region by region only after local facility coverage, provider support and escalation capacity are validated.

- Do not claim nationwide service coverage merely because the app is available nationally; show actual verified provider coverage.

## 20. Decisions to close before sprint planning

1. Confirm final product name, brand, language defaults and legal entity operating the platform.

2. Confirm Mainland and Zanzibar regulatory mapping and launch sequence.

3. Confirm exact professional categories and whether 'physiologist' means physiotherapist, clinical psychologist or another category.

4. Obtain written API access positions from MCT, TNMC, Pharmacy Council, HPRS/HFR and other relevant authorities.

5. Choose initial payment gateway and settlement model; verify provider licensing/contract.

6. Choose telehealth/video provider and data processing location.

7. Confirm clinical governance lead and approval workflow.

8. Confirm cloud/data residency plan and PDPC cross-border assessment.

9. Approve MVP P0/P1 boundary, pilot regions and operational support model.

## 21. Client architecture and technology (v1.1)

The client applications use the following part of the approved stack (full stack in HCP-ARCH-003 section 19):

| System layer | Technology | Purpose |
|---|---|---|
| Mobile Application | Flutter | One modular app with patient and provider areas: registration, discovery, appointments, consultations, payments and service delivery |
| Web Applications | Angular | Administration, facility management, professional operations and reporting |
| Authentication | Keycloak | Centralized identity management, OAuth 2.0, OpenID Connect and MFA |
| API Gateway | Spring Cloud Gateway | API routing, versioning and gateway-level security |
| Telehealth | WebRTC-based infrastructure | Secure audio and video consultations |

### 21.1 Application surfaces and project locations

| v1.0 surface (section 3) | v1.1 project location | Note |
|---|---|---|
| Patient mobile app | mobile/ (patient area: lib/features/patient) | Same Flutter application as the professional app; the user's role selects the area |
| Professional mobile app | mobile/ (provider area: lib/features/provider) | Same Flutter application; available only to verified professionals (onboarding and verification screens are shown first) |
| Facility web portal | web/projects/facility-portal (Angular) | Unchanged |
| Platform admin portal | web/projects/admin-portal (Angular) | Admin areas may be split across more portals; see below |
| (not listed in v1.0) | web/projects/provider-portal, support-portal and compliance-portal (Angular) | Proposed in the v1.1 structure. Confirm which are in the MVP; section 13 admin screens could initially be role-based areas of the admin portal. |

*[Diagram] Figure 13. Client architecture and integration points*

## 22. Flutter architecture (v1.1)

The mobile client is one Flutter application (mobile/) with one codebase, one app ID and one store listing. It is modular: each feature is a separate module under lib/features, and the patient and provider areas share the design system, networking, authentication and localization code in lib/core and lib/shared, so both areas look and behave the same.

```
mobile/
|-- lib/
|   |-- main.dart
|   |-- app/         # app shell, role-based routing, role gate
|   |-- core/        # config, constants, network, security, routing, storage, errors
|   |-- shared/      # design system, widgets, models, services
|   |-- features/
|   |   |-- common/    authentication/  registration/  profile/  notifications/  payments/  telehealth/
|   |   |-- patient/   provider_discovery/  facility_discovery/  pharmacy_discovery/
|   |   |              appointments/  consultations/  nursing_services/
|   |   |              laboratory/  radiology/  prescriptions/  followup/
|   |   `-- provider/  professional_onboarding/  credential_verification/  availability/
|   |                  appointments/  encounters/  clinical_documentation/  prescriptions/
|   |                  service_requests/  earnings/
|   `-- l10n/        # Swahili and English
|-- test/
|-- integration_test/
`-- pubspec.yaml
```

The provider area includes professional onboarding, credential verification, availability management, appointment management, patient encounters, clinical documentation, prescriptions, service requests and earnings/financial records, according to role.

### 22.1 Module and role rules

- After sign-in the app opens the patient or provider area according to the verified role claim from Keycloak. A user with both roles switches area without signing in again.

- An unverified professional sees only the onboarding and verification screens. Hiding screens improves usability only; the backend enforces every permission.

- A feature module depends on core and shared only, never on another feature's internals. Recommended: enforce this with an import-lint rule in CI.

- Provider features stay in their own module so that a separate Provider App can be extracted later if store policy, release cadence or a security review requires it.

- Recommended: lazy-load the provider area so patients on low-bandwidth devices do not pay for code they never use.

Swahili is the default language with an English option (section 2); all strings live in l10n.

## 23. Angular architecture (v1.1)

The web side is one Angular workspace (web/). Each portal is a separate application inside it, with its own build, deployment target and Keycloak client, so that deployment and permissions are separated, and all portals share the library in projects/shared. Structure of the admin portal:

```
web/projects/admin-portal/
|-- src/
|   |-- app/
|   |   |-- core/        # authentication, authorization, interceptors, guards, services
|   |   |-- shared/      # components, directives, pipes
|   |   |-- layouts/
|   |   |-- features/
|   |   |   |-- dashboard/  users/  patients/  professionals/  facilities/
|   |   |   `-- appointments/  services/  payments/  reports/  audit/  settings/
|   |   `-- app.routes.ts
|   `-- environments/
|-- public/
|-- tests/
`-- package.json
```

The other portals follow the same core/shared/layouts/features layout with their own feature sets. Cross-portal code (authentication, API client, design tokens, common components) lives in projects/shared.

## 24. API integration and user authentication (v1.1)

- All clients call the backend through Spring Cloud Gateway on versioned paths (/api/v1) documented with OpenAPI 3.x.

- Authentication uses Keycloak with OpenID Connect. Flutter apps use Authorization Code Flow with PKCE; client secrets are never embedded in application binaries.

- Angular portals authenticate through Keycloak and enforce route guards and interceptors; guards improve usability only, because authorization is enforced by the backend.

- MFA is required for professionals, facility administrators and privileged platform roles (HCP-PRD-001 section 17).

- Commands that create bookings, orders or payments send an idempotency key, so that a retry on a poor connection never duplicates a booking or payment.

- Consistent error contracts are mapped to clear, plain-language messages in Swahili and English.

- Telehealth media is carried by WebRTC, not by REST endpoints. The client obtains a short-lived, appointment-bound join token.

- Recommended: keep tokens in the platform secure storage on mobile (Keystore/Keychain), do not persist tokens in browser local storage, and generate API clients from the OpenAPI contract.

*[Diagram] Figure 14. Data flow: sign-in with Authorization Code Flow and PKCE, and an authorized API call*

## 25. Application security - client side (v1.1)

- Client-side validation improves usability only; the server validates all input and encodes all output.

- Cross-Site Scripting (XSS) prevention in Angular portals, and Cross-Site Request Forgery (CSRF) protection where cookies are used for authentication.

- Secure file upload handling for prescriptions, documents and attachments.

- No patient names or sensitive clinical information in push notifications or lock-screen previews (section 2).

- No tokens, passwords or health data in client logs or crash reports.

- Dependency and vulnerability scanning for Flutter and Angular packages in CI.

- Regular security assessments and penetration testing before each production milestone.

## 26. Testing standards (v1.1)

| Area | Standard |
|---|---|
| Backend | JUnit 5, Mockito and Testcontainers; every module has automated unit and integration tests |
| Angular | Jasmine/Karma or an approved modern test runner |
| Flutter | Unit, widget and integration tests |
| API | OpenAPI contract tests; negative authorization tests for cross-patient and cross-facility access |
| Performance | k6 or JMeter against the targets in HCP-PRD-001 section 18 |
| Security | OWASP ASVS and OWASP API Security Top 10 |
| Quality gates | All production deployments pass security and quality gates; each phase passes functional, security, performance and user acceptance testing |

### 26.1 Security tests and release gate

Security testing follows HCP-ARCH-003 section 31.11. For each feature the delivery team runs the categories below against a development or staging environment before merge and records the results in the feature's security report.

| Layer | Minimum security tests |
|---|---|
| Backend | Token validation, role and attribute policy, cross-patient and cross-facility access, privilege escalation, SQL injection, mass assignment, rate limits, error contracts, webhook replay |
| Angular portals | XSS and CSP checks, CSRF where cookies are used, no sensitive data in URLs, storage or error reports, production build without source maps |
| Flutter app | Secure token storage, TLS validation, deep-link handling, no sensitive data in logs, screenshot protection on sensitive screens, role gate cannot be bypassed locally |
| Files | Type and signature checks, size limits, malware test file, access-controlled downloads |
| Pipeline | Dependency scan, secret scan, container scan, static analysis; failing critical or high findings block the release |

## 27. Implementation roadmap and phase mapping (v1.1)

### 27.1 Phases

| Phase | Main deliverables |
|---|---|
| Phase 1: Foundation | Backend architecture, authentication, patient registry, professional registry (manual-verification workflow) and facility registry; static emergency signposting content; written API requests to regulators and payment-provider contracting started |
| Phase 2: Discovery | Provider search, facility search, geographical discovery and service availability |
| Phase 3: Booking | Appointment scheduling, service requests, provider availability and notifications; bookings are pay-at-facility or no-charge (provider-approved) until Phase 5 |
| Phase 4: Service Delivery | Consultation workflows, nursing services and clinical documentation |
| Phase 5: Payments | Payment integration, invoices, transaction verification and reconciliation |
| Phase 6: Telehealth and Pharmacy | Secure virtual consultations and appointment-linked sessions; pharmacy workflows (pilot) once prescriptions (Phase 4) and payments (Phase 5) are live |
| Phase 7: Healthcare Coordination | Follow-up first (P1), then laboratory, radiology and emergency coordination (P2) |
| Phase 8: Nationwide Expansion | Live regulatory adapters enabled as each written authorization is granted; regional onboarding, scalability and operational improvements |

Each phase must pass functional, security, performance and user acceptance testing before progressing to the next production milestone.

*[Diagram] Figure 15. MVP implementation roadmap: eight phases*

### 27.2 Proposed mapping of v1.0 epics to phases

| Epic | v1.0 priority | Phase | Comment |
|---|---|---|---|
| EPIC-01 Identity | P0 | 1 | Keycloak replaces in-app credential handling |
| EPIC-02 Provider registry | P0 | 1 | Phase 1 launches with the manual-verification fallback; live adapters follow as authorizations arrive (27.3) |
| EPIC-03 Facility registry | P0 | 1 |  |
| EPIC-04 Service catalogue | P0 | 2 | Needed before discovery |
| EPIC-05 Discovery | P0 | 2 |  |
| EPIC-06 Scheduling | P0 | 3 |  |
| EPIC-07 Doctor consultation | P0 | 4 |  |
| EPIC-08 Telehealth | P1 | 6 | After payments |
| EPIC-09 Nursing/homecare | P1 | 4 |  |
| EPIC-10 Pharmacy | P1 | 6 | Pilot with telehealth, once prescriptions and payments are live (27.3) |
| EPIC-11 Payments | P1 | 5 | Provider contracting starts in Phase 1; bookings before Phase 5 are pay-at-facility or no-charge (27.3) |
| EPIC-12 Follow-up | P1 | 7 | First in Phase 7, before the P2 items |
| EPIC-13 Laboratory/radiology | P2 | 7 |  |
| EPIC-14 Emergency | P2 | 1 and 7 | Static signposting in Phase 1; coordination with approved responders in Phase 7 (27.3) |
| EPIC-15 Analytics | P2 | 8 |  |

### 27.3 Sequencing choices applied in this roadmap

The following choices resolve conflicts between the eight phases and the v1.0 priorities. They are proposals and need product-owner confirmation.

- Regulatory integrations: provider verification is P0, so Phase 1 launches with the manual-verification fallback and the written authority API requests start immediately (HCP-PRD-001 section 20). Phase 8 enables each live adapter as its authorization is granted; it is not a prerequisite for launch.

- Payments: booking (Phase 3) precedes online payments (Phase 5). Until Phase 5, bookings are pay-at-facility or no-charge where the provider approves it (section 4.4); online checkout is not offered. Payment-provider licensing and contracting start in Phase 1 because they have long lead times.

- Emergency: static emergency signposting content, reachable from the main navigation (section 12; HCP-PRD-001 section 16), ships with the first release in Phase 1. Emergency coordination with approved responders stays in Phase 7.

- Pharmacy and follow-up: both are P1. The pharmacy pilot moves into Phase 6 alongside telehealth, once prescriptions (Phase 4) and payments (Phase 5) are live. Follow-up is delivered first in Phase 7, before laboratory, radiology and emergency coordination (P2).

### 27.4 Implementation order

| Priority | Component | Implementation |
|---|---|---|
| 1 | Project foundation | Git, repositories, CI/CD, Docker |
| 2 | Identity | Keycloak, roles, permissions |
| 3 | Core registries | Patient, professional and facility |
| 4 | Discovery | Geospatial provider and service search |
| 5 | Appointments | Booking and scheduling |
| 6 | Service delivery | Consultations, encounters and nursing |
| 7 | Payments | Payment integration and reconciliation |
| 8 | Telehealth and pharmacy | WebRTC integration; pharmacy workflows |
| 9 | Clinical coordination | Follow-up, then lab and radiology |
| 10 | Continuity | Notifications, reporting and operational improvements |

## References and source notes

Sources below are starting points for verification. Regulatory websites and online registers can change. The platform team must obtain written confirmation, current legal instruments, integration permissions, API specifications, credentials, service levels and data-sharing terms directly from each authority before production use.

| Source | Use in this documentation |
|---|---|
| MCT — https://www.mct.go.tz/ | Practitioner search and online services; request formal integration documentation. |
| TNMCIS — https://tnmcis.tnmc.go.tz/ | Nursing and midwifery registration system. |
| Pharmacy Council — https://pc.go.tz/ | Personnel and premises validators/e-registers. |
| HPRS — https://hprs.moh.go.tz/ | Practitioner registration system. |
| HFRS — https://hfrs.moh.go.tz/ | Facility registry for Mainland Tanzania. |
| PDPC — https://pdpc.go.tz/ | Data protection registration and cross-border guidance. |
| Bank of Tanzania — https://www.bot.go.tz/PaymentSystem/regulations | Payment system regulations and licensed provider context. |

