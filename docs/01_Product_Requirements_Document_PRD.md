TANZANIA-WIDE INTEGRATED HEALTHCARE PLATFORM

Product Requirements Document (PRD)

Functional scope, workflows, user roles, business rules and acceptance baseline

| Document ID | HCP-PRD-001 |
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

Version 1.1 adds the approved technology stack, a system architecture overview, security requirements and the MVP implementation roadmap, with the sequencing points below resolved (sections 21-24). Detailed architecture, database, DevOps and client specifications are in HCP-ARCH-003 and HCP-UX-004; regulatory and clinical technical controls are in HCP-CLIN-002. No v1.0 product requirement has been removed.

## Contents

## List of figures

Figure 1. System context and main data flows

Figure 2. Use cases: patient services

Figure 3. Use cases: provider and facility services

Figure 4. Use cases: platform operations, governance and compliance

Figure 5. Professional onboarding and regulatory lookup: outcomes and system behaviour

Figure 6. Patient service discovery with radius expansion

Figure 7. Pharmacy order lifecycle with the prescription gate

Figure 8. Laboratory and radiology workflows

Figure 9. Appointment states and transitions

Figure 10. Payment states and transitions

Figure 11. Follow-up and care episode flow

Figure 12. Emergency signposting and coordination flow

Figure 13. Layered architecture: clients, gateway, modular monolith, infrastructure and external systems

Figure 14. MVP implementation roadmap: eight phases

## 1. Executive summary

The product is a Tanzania-wide, multi-provider healthcare access platform connecting patients to verified healthcare professionals and licensed/approved healthcare facilities. It supports discovery, booking and coordination across doctors, nurses, pharmacists, pharmacies, physiotherapists, laboratories, radiology centres and other approved service categories. It is a healthcare marketplace and care-coordination layer; it is not itself a substitute for a licensed provider, regulator, hospital information system or PACS.

The platform must reduce the friction of finding an appropriate provider, checking availability, arranging care at a facility or at home, completing a teleconsultation, obtaining prescribed medicines or diagnostic services, and following up after care.

*[Diagram] Figure 1. System context and main data flows*

## 2. Product goals and measurable outcomes

| Goal | Measure / target to baseline during pilot |
|---|---|
| Trusted supply | 100% of published regulated professionals have a current verified registration/licence state or an explicitly approved exception state. |
| Facility integrity | 100% of bookable facilities have a verified facility identity, location, service list and applicable licence status. |
| Booking reliability | Track booking confirmation, provider acceptance, cancellation, no-show and completed-service rates. |
| Search relevance | Measure zero-result rate, distance-to-result, service match accuracy and stale stock/availability rate. |
| Care continuity | Measure follow-up invitation, response and clinician-review completion. |
| Privacy and security | No unresolved critical security findings at launch; all access to clinical data is attributable and auditable. |
| Operational resilience | Define and test service availability, recovery time and recovery point objectives before production. |

## 3. Product principles

- Patient safety outranks conversion, commission, proximity and convenience.

- Regulatory source records are authoritative for professional/facility status; platform profile data supplements, but does not overwrite, regulatory facts.

- Patient identity is private. A Patient ID is a pseudonymous reference, not an authentication secret and not anonymization.

- Only verified, eligible providers and facilities may be bookable for regulated services.

- Providers control their own schedules and service offerings subject to scope-of-practice and facility authorization.

- Insurance is excluded from MVP and must not be required to complete a booking or payment.

- Existing PACS remains an external system. This project does not build, replace or operate a PACS.

- All external integrations must be replaceable through adapters and documented contracts.

## 4. Product scope

### 4.1 In scope for MVP

- Patient account registration, identity profile, Patient ID, dependants with delegated access and emergency contacts.

- Professional onboarding using regulatory registration number lookup where an authority has provided approved API access; user confirmation of returned data; supplementary profile completion; submission.

- Manual review fallback when a regulator integration is unavailable, inconclusive or down.

- Professional work affiliations: add one or more current workplaces/facilities; facility representative approval and facility verification before facility services are bookable.

- Facility onboarding and service catalogue for clinics, hospitals, pharmacies, laboratories, radiology centres and physiotherapy/nursing providers.

- Location-based provider and service discovery across Tanzania using GPS or entered location, with configurable radius expansion.

- Doctor consultation booking for online, facility and home modes where clinically and legally permitted.

- Secure teleconsultation session creation, authenticated entry, waiting room, expiring session credentials and session audit metadata.

- Nursing and homecare service catalogue with equipment/consumable responsibility per service.

- Pharmacy catalogue, inventory freshness, medicine search and prescription workflow where legally required.

- Laboratory and radiology service discovery, referral/booking coordination and result/report handoff where integrations and permissions exist.

- Care episodes, follow-up scheduling, patient-reported progress and clinician escalation.

- Payment gateway adapter for approved payment provider(s), payment status, refund and reconciliation workflows.

- Emergency assistance signposting and coordination request workflow, not a promise of emergency dispatch.

- Platform administration, verification queue, complaints, audit, analytics and support.

### 4.2 Explicitly out of scope for MVP

- Insurance eligibility, claims, pre-authorizations and insurer settlement. Keep future extension points only.

- Building, replacing, hosting or modifying the already completed PACS. Radiology integration is limited to referrals, appointment coordination and authorized report/image access links to the existing system.

- Autonomous AI diagnosis, triage decisions, prescribing or treatment changes.

- Operating an ambulance fleet or representing the platform as a national emergency dispatch service without approved providers, agreements, clinical protocols and operational capacity.

- Unlicensed medicine sales, automatic prescription substitution, or dispensing outside applicable legal controls.

- Replacing HFRS or any council registration system.

## 5. User groups and roles

| Role | Core capabilities | Restrictions |
|---|---|---|
| Patient | Register, manage own profile/dependants, search, book, pay, view own records and follow-up. | Cannot see another patient's records without delegated authority. |
| Professional applicant | Lookup registration, confirm returned data, add qualifications/specialty and submit profile. | Not bookable until required verification and licence checks pass. |
| Verified professional | Manage service profile, availability, bookings, authorized encounters and follow-up. | Can access only assigned/authorized patient and encounter information. |
| Facility owner/admin | Register facility, manage branches, staff affiliations, services, hours and inventory. | Cannot alter regulator-sourced licence facts or access unrelated facility data. |
| Facility staff | Perform assigned operational tasks such as check-in, specimen reception or stock updates. | Permission limited by job function and facility. |
| Clinical reviewer | Review clinical safety escalations, service protocols and complaints. | Clinical access requires documented role and purpose. |
| Verification officer | Review evidence, resolve mismatches and approve/reject platform onboarding. | Cannot grant a regulatory licence or alter source-of-truth status. |
| Platform administrator | Manage configuration, support and operational controls. | No default access to clinical content; privileged access is time-bound and audited. |
| DPO/security officer | Manage privacy requests, incidents, audits and access governance. | Access to content only when legally justified and approved. |

### 5.1 Use cases by actor

*[Diagram] Figure 2. Use cases: patient services*

*[Diagram] Figure 3. Use cases: provider and facility services*

*[Diagram] Figure 4. Use cases: platform operations, governance and compliance*

## 6. Professional onboarding and regulatory lookup

The intended onboarding journey begins with profession selection and regulatory registration number. The platform calls the relevant authority adapter only where a documented, authorized API or permitted verification interface exists. A public search page is not evidence of a public API, nor permission to scrape or automate it.

*[Diagram] Figure 5. Professional onboarding and regulatory lookup: outcomes and system behaviour*

| Lookup outcome | System behaviour |
|---|---|
| Exact active match | Prefill permitted fields; show regulator/source, lookup time and licence/registration status; require applicant confirmation; continue to profile completion. |
| Match but expired / inactive / suspended / restricted | Do not activate regulated services. Display neutral status, route to review or block according to regulator response and policy. |
| No match | Allow retry and manual verification submission; never label as verified. |
| Ambiguous / multiple matches | Request additional non-public matching data through a secure process or manual review; do not disclose other people's details. |
| Authority unavailable / timeout | Save draft and mark verification pending; retry with backoff; do not fail open. |
| API contract or permission absent | Use official manual verification process and retain evidence, reviewer, date and source. |

## 7. Workplace and facility affiliation

- After professional profile creation, applicant can search existing verified facilities or submit a new facility affiliation request.

- Professional selects role at facility, department/service, start date, work arrangement and whether the affiliation is current.

- Facility administrator receives an approval request and confirms employment/privileges; professional cannot self-approve.

- Facility licence/registration is checked independently. An affiliation does not validate the facility, and facility approval does not validate professional licensing.

- Multiple active affiliations are supported. Availability calendars must prevent accidental double-booking across locations.

- Facility address, coordinates, service capability and operating hours are facility-owned fields with change history.

## 8. Patient discovery and search requirements

| ID | Requirement | Priority |
|---|---|---|
| DISC-01 | Search providers by service, specialty, profession, facility, name or patient-described need. | Must |
| DISC-02 | Search by current GPS location or manually selected location; request location permission only when needed. | Must |
| DISC-03 | Search nearest eligible results first and expand radius when no suitable result exists. | Must |
| DISC-04 | Filter by verified status, service capability, mode, availability, opening hours and price. | Must |
| DISC-05 | Rank by clinical/service suitability first, then availability, distance, transparent price and quality signals. | Must |
| DISC-06 | Show why a result is shown and distinguish verified facts from provider-entered claims. | Should |
| DISC-07 | Medicine search must match active ingredient/generic, brand, strength, dosage form and pack/quantity where known. | Must |
| DISC-08 | Show stock last-updated time; stale inventory must not be represented as guaranteed stock. | Must |
| DISC-09 | Symptom search is navigation support only; it must not provide definitive diagnosis or treatment. | Must |

Radius expansion should be configurable by region and service type. Example search rings may be 5 km, 10 km, 20 km and 50 km, but rural services may require larger rings and emergency search must use a separate protocol. Do not return a nearby provider who lacks the required service, licence or equipment merely because they are close.

*[Diagram] Figure 6. Patient service discovery with radius expansion*

## 9. Service delivery modes

| Service category | Online | Home visit | Facility visit |
|---|---|---|---|
| Doctor consultation | Where clinically appropriate | Where offered and permitted | Yes |
| Nursing procedure | Limited remote advice/assessment only where permitted | Where procedure and staffing permit | Yes |
| Physiotherapy | Remote guidance where appropriate | Where offered | Yes |
| Pharmacy | Order/refill support; dispensing controls remain | Delivery only where permitted | Collection/dispensing |
| Laboratory | Booking/results access | Sample collection for supported tests | Specimen collection/testing |
| Radiology | Booking/report access; not imaging acquisition by app | Only specific lawful mobile services if offered | Imaging at equipped centre |

## 10. Nursing service configuration

Each nursing service must define its clinical prerequisites, authorized provider category, required prescription/referral if applicable, equipment, consumables, responsible supplier, waste disposal, expected duration, price components, location modes, exclusion criteria, escalation instructions and documentation template.

| Equipment responsibility model | Meaning |
|---|---|
| Provider supplied | Nurse/provider supplies specified equipment and consumables; cost included or itemized. |
| Patient supplied | Patient supplies explicitly listed prescribed medication or approved items; provider verifies suitability before procedure. |
| Facility supplied | Equipment and consumables are provided by the approved facility. |
| Hybrid | Responsibility is assigned item by item; no ambiguity at checkout. |

The app must not assume that a patient-provided injection medicine is safe, correctly stored, prescribed or suitable. A qualified nurse must perform the required checks and may decline or escalate an unsafe request. Sharps and clinical waste handling must be defined before a home procedure is listed.

## 11. Pharmacy requirements

- Pharmacy premises and responsible personnel must have applicable verified regulatory status.

- Catalogue must support generic/brand relationships, ingredient, strength, dosage form, pack size, controlled/restricted flags and product status.

- Inventory is branch-specific and batch-aware where required; capture expiry and recall/withdrawal status.

- Prescription-only items require legally compliant prescription validation and pharmacist review.

- Pharmacist handles clinical appropriateness, counselling and permitted substitution; platform must not auto-substitute.

- Order status lifecycle: draft → submitted → pharmacist review → accepted/partially available/rejected → payment → reserved → ready/delivered → dispensed/completed → closed.

- Stock reservation must expire automatically and be concurrency-safe.

*[Diagram] Figure 7. Pharmacy order lifecycle with the prescription gate*

## 12. Laboratory and radiology requirements

- Service catalogue identifies exact test/procedure, specimen or modality, preparation, price, expected turnaround, facility capability and home collection availability.

- Laboratory workflows support order, specimen/accession identifier, collection, receipt, rejection/recollection, processing, validation, release and critical-result escalation.

- Radiology workflows support referral/order, modality, facility capability, booking, attendance, procedure status and authorized report handoff.

- Existing PACS remains the imaging system of record. Store external study/report references and secure links only where supported; do not duplicate PACS storage or implement PACS functionality.

- Results must be released by appropriately authorized personnel. Critical results require documented notification, acknowledgement and escalation.

*[Diagram] Figure 8. Laboratory and radiology workflows*

## 13. Booking, consultation and payment

- Appointment states: requested, pending provider, confirmed, checked-in, in-progress, completed, cancelled, no-show, reschedule-requested, expired.

- Prevent overlapping provider appointments and facility resource bookings; use database constraints/locking for concurrency.

- Price breakdown must show consultation/procedure, travel, consumables, platform fee if any, taxes/other lawful charges and total before confirmation.

- Payment states: initiated, pending, succeeded, failed, expired, refunded, partially-refunded, disputed, reconciled.

- Only server-verified payment callbacks may mark a transaction successful. Idempotency and reconciliation are mandatory.

- Payment provider integration is adapter-based. Use licensed/accredited payment service providers and contractually approved channels.

- Insurance is not part of MVP; no screen, API or workflow may require insurance details.

*[Diagram] Figure 9. Appointment states and transitions*

*[Diagram] Figure 10. Payment states and transitions*

## 14. Teleconsultation

- Only confirmed appointments generate session access.

- Both patient and professional authenticate; session tokens are high-entropy, short-lived, appointment-bound and revocable.

- Waiting room and participant identity checks are required; meeting link alone is not authentication.

- Recording is disabled by default. If introduced, separate lawful basis, informed consent, retention and access controls are required.

- Session metadata (start/end, participants, outcome, connection errors) is auditable; avoid storing unnecessary media content.

## 15. Follow-up and care episode

An encounter may open or update a care episode. The responsible clinician defines follow-up date, channel, questionnaire, expected outcome and escalation thresholds. Patient-reported symptoms are not automatically a diagnosis. Red-flag responses route to clinician review or emergency guidance based on clinically approved protocols.

*[Diagram] Figure 11. Follow-up and care episode flow*

## 16. Emergency scope

MVP emergency functionality is an emergency signposting and coordination request module. It must state clearly that the platform is not an emergency dispatch provider unless formal operational arrangements exist. For potentially life-threatening symptoms, provide immediate instructions to contact local emergency services or attend the nearest appropriate emergency facility; do not force account creation, payment or a normal booking.

*[Diagram] Figure 12. Emergency signposting and coordination flow*

## 17. Privacy, security and accessibility requirements

- Patient ID is a public-facing pseudonymous reference, not a password, bearer token or proof of identity.

- Separate identity/contact data from clinical data logically and enforce least privilege.

- Use MFA for professionals, facility administrators and privileged platform roles.

- Encrypt data in transit and at rest; protect backups, object storage and logs.

- Record access to patient records with actor, patient, purpose, resource, timestamp and outcome.

- Do not expose patient names, diagnoses, appointments or records in public directories or URLs.

- Provide Swahili and English UX; use clear low-literacy labels and accessible forms.

- Support low-bandwidth UX, resumable drafts and safe retry without duplicate booking/payment.

- Apply data minimization, retention schedules, privacy notices, data-subject request workflows and breach response.

## 18. Non-functional requirements

| Area | Baseline requirement |
|---|---|
| Availability | Set production SLO after pilot; initial target 99.5% monthly for core booking APIs, excluding agreed maintenance. |
| Performance | Typical search API p95 under 2 seconds at agreed load; booking confirmation under 3 seconds excluding external gateway latency. |
| Scalability | Horizontal scale for stateless API and workers; geospatial indexes; queues for notifications and external integrations. |
| Resilience | Retries with exponential backoff, circuit breakers, dead-letter queues, idempotent consumers and graceful degradation. |
| Security | OWASP ASVS-aligned verification, secure SDLC, SAST/DAST/dependency scanning, penetration testing and threat modelling. |
| Maintainability | Modular boundaries, API contracts, code review, automated tests, migrations and architecture decision records. |
| Observability | Structured logs, metrics, traces, correlation IDs, alerting and protected audit trails. |
| Recovery | Define and test RPO/RTO; encrypted backups; restore drills; documented disaster recovery. |
| Localization | Swahili/English, TZS, Tanzania time zone and regional address conventions. |
| Data integrity | Database constraints, transaction boundaries, audit history and reconciliation for financial/clinical events. |

## 19. MVP acceptance criteria

1. A professional can enter a registration number and receive source-backed lookup data only through an approved integration; otherwise the workflow clearly enters pending/manual verification.

2. The applicant can confirm permitted source-returned fields, complete additional details and submit without changing regulatory facts.

3. A facility affiliation request can be approved by an authorized facility representative and independently verified.

4. A patient can search a service around a selected location and receive only eligible providers/facilities.

5. A provider can publish availability and receive a booking without double-booking.

6. A confirmed teleconsultation requires authenticated patient and provider access and expires/revokes as configured.

7. A nursing service clearly discloses who supplies each item and the total cost before booking.

8. A pharmacy order cannot bypass prescription validation for a prescription-only medicine.

9. Patient follow-up is linked to a care episode and its access is restricted to authorized participants.

10. All sensitive record access and privileged administrative actions are logged and reviewable.

11. Insurance is absent from mandatory MVP flows; PACS is not reimplemented.

## 20. Risks, dependencies and open decisions

| Risk / dependency | Mitigation / decision required |
|---|---|
| Council API access is not guaranteed | Obtain written API/data-sharing approval, sandbox, schema, rate limits and SLA. Build manual fallback. |
| Registry data mismatch | Store raw source response securely, normalized snapshot, timestamp, correlation ID and review outcome; never overwrite source facts. |
| Facility records differ across systems | Use facility master ID plus HFR identifier where applicable; reconcile names, branch and licence status. |
| Tanzania-wide jurisdiction | Map Mainland and Zanzibar legal/regulatory pathways before launch in each jurisdiction. |
| Clinical liability and service scope | Appoint clinical governance lead; approve service catalogue and SOPs; legal review provider/platform responsibilities. |
| Payment provider dependency | Adapter pattern, idempotent webhook verification, reconciliation and alternate provider strategy. |
| Stale pharmacy stock | Timestamp stock updates; expire stale availability; confirm with pharmacy before charging. |
| Emergency expectations | Clear scope, real responder agreements and no unsupported ETA/dispatch claims. |

## 21. Approved technology stack (v1.1)

The platform uses a modern, scalable, secure and maintainable technology stack designed to support nationwide healthcare service delivery across Tanzania.

| System layer | Technology | Purpose |
|---|---|---|
| Mobile Application | Flutter | One modular app with patient and provider areas: registration, discovery, appointments, consultations, payments and service delivery |
| Web Applications | Angular | Administration, facility management, professional operations and reporting |
| Backend | Java Spring Boot | REST APIs, business logic, workflows and system integrations |
| Primary Database | PostgreSQL | Transactional and relational data management |
| Geospatial Database | PostGIS | Location-based provider and healthcare facility discovery |
| Caching | Redis | Performance optimization, caching and rate limiting |
| Message Broker | RabbitMQ | Asynchronous communication and background processing |
| Authentication | Keycloak | Centralized identity management, OAuth 2.0, OpenID Connect and MFA |
| API Gateway | Spring Cloud Gateway | API routing, versioning and gateway-level security |
| Object Storage | MinIO / S3-compatible storage | Secure storage of documents and attachments |
| Monitoring | Prometheus + Grafana | System performance and infrastructure monitoring |
| Observability | OpenTelemetry | Distributed tracing and application telemetry |
| Containerization | Docker | Consistent application deployment |
| Orchestration | Kubernetes (future phase) | Container orchestration and horizontal scaling |
| Telehealth | WebRTC-based infrastructure | Secure audio and video consultations |

### 21.1 Technology implementation decisions

- Flutter is used for one modular mobile application with a patient area and a provider area; the user's verified role selects the area, and each area is built as separate feature modules in one codebase and one store listing.

- Angular powers the administrative and operational web portals.

- Java Spring Boot implements the backend services and business workflows.

- PostgreSQL with PostGIS supports transactional operations and geographic searches.

- Insurance integration remains outside the initial implementation scope.

- The existing PACS infrastructure is already available and is not redeveloped as part of this project.

## 22. System architecture overview (v1.1)

The backend initially combines the following approaches:

1. Domain-Driven Design (DDD).

2. Hexagonal Architecture (Ports and Adapters).

3. Modular Monolith as the initial deployment model.

4. Event-Driven Architecture for asynchronous communication.

This approach provides clear separation of responsibilities, maintainability, security and scalability while avoiding unnecessary microservice complexity in the initial stages. Individual modules may later be extracted into independent services when justified by measurable performance, scaling, operational or organizational requirements. The project must not start with 15-20 independent microservices.

### 22.1 Business modules

The Spring Boot backend is divided into these business modules: Identity, Patient Registry, Professional Registry, Facility Registry, Service Discovery, Appointment Management, Clinical Records, Nursing Services, Laboratory and Radiology Coordination, Pharmacy Management, Telehealth, Emergency Coordination, Finance and Payments, Follow-up and Care Continuity, Notifications, Integration Hub, Audit and Compliance.

Each module owns its business logic and data. Other modules must not directly modify its database tables.

### 22.2 High-level layers

*[Diagram] Figure 13. Layered architecture: clients, gateway, modular monolith, infrastructure and external systems*

## 23. Security requirements (v1.1)

Security is implemented across all applications, APIs, databases and integrations.

### 23.1 Authentication

- Keycloak provides centralized identity and access management using OAuth 2.0, OpenID Connect and Multi-Factor Authentication (MFA).

- Secure session management, token expiration and renewal, password policies and account recovery.

- Flutter mobile applications use Authorization Code Flow with PKCE. Client secrets are never embedded in mobile application binaries.

### 23.2 Authorization

Role-Based Access Control (RBAC) is combined with Attribute-Based Access Control (ABAC). Access decisions consider:

- User role.

- Professional registration and verification status.

- Facility membership.

- Patient-care relationship.

- Assigned appointment or encounter.

- Requested action.

- Record sensitivity.

- Applicable jurisdiction.

A healthcare professional must not automatically access every patient's clinical records simply because they hold a healthcare provider account.

### 23.3 Data protection

- HTTPS/TLS for all external communications.

- Encryption at rest for sensitive data.

- Secure secret and credential management.

- Input validation and output encoding.

- SQL injection prevention.

- Cross-Site Scripting (XSS) prevention.

- Cross-Site Request Forgery (CSRF) protection where applicable.

- API rate limiting.

- Secure file uploads.

- Dependency and vulnerability scanning.

- Regular security assessments and penetration testing.

- Immutable or tamper-evident audit trails for sensitive operations.

Patient information must never be exposed through public provider discovery interfaces.

### 23.4 Regulatory compliance

- Regulator integrations with MCT, TNMC, Pharmacy Council and other professional bodies are implemented only after formal authorization, API documentation, credentials and agreed data-access conditions have been obtained.

- Do not assume that these regulatory bodies provide publicly accessible APIs.

- Mainland Tanzania and Zanzibar have separate regulatory and facility-registration mappings where their requirements differ.

- The platform must consider applicable Tanzanian legislation, including personal data protection requirements under the Personal Data Protection Act and relevant healthcare regulatory requirements.

## 24. MVP implementation roadmap (v1.1)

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

*[Diagram] Figure 14. MVP implementation roadmap: eight phases*

The phases above define the engineering build sequence. The P0/P1/P2 epic priorities in HCP-UX-004 section 15 remain the release-scope priorities; HCP-UX-004 section 27 maps each epic to a phase. Sequencing choices made in this roadmap: regulator requests and payment contracting start in Phase 1; bookings are pay-at-facility or no-charge until payments go live in Phase 5; emergency signposting ships in Phase 1; the pharmacy pilot (P1) moves into Phase 6 with telehealth; follow-up (P1) precedes laboratory, radiology and emergency coordination (P2) in Phase 7.

## References and source notes

Sources below are starting points for verification. Regulatory websites and online registers can change. The platform team must obtain written confirmation, current legal instruments, integration permissions, API specifications, credentials, service levels and data-sharing terms directly from each authority before production use.

| Source | Use in this documentation |
|---|---|
| MCT — https://www.mct.go.tz/ | Public practitioner search and online services are visible; API access must be separately agreed. |
| TNMCIS — https://tnmcis.tnmc.go.tz/ | Council information system and verification/licensure services; no public API contract assumed. |
| Pharmacy Council — https://pc.go.tz/ | Personnel and premises e-registers/validators are listed; API access must be confirmed. |
| HPRS — https://hprs.moh.go.tz/ | Ministry of Health practitioner registration system includes MCT and other practitioner categories. |
| HFRS — https://hfrs.moh.go.tz/ | Official Health Facility Registry for Mainland facilities; use as an authoritative reference subject to approved access. |
| PDPC — https://pdpc.go.tz/ | Personal data protection registration and compliance guidance. |
| Bank of Tanzania — https://www.bot.go.tz/PaymentSystem/regulations | National payment systems laws and regulatory material. |

