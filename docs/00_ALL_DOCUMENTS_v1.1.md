# Tanzania Integrated Healthcare Platform: documentation v1.1 (all four documents)

Generated from the v1.1 Word files. Diagrams appear as "[Diagram] Figure N" captions; the images are only in the .docx files. Contents: 01 PRD (HCP-PRD-001), 02 Clinical and Regulatory (HCP-CLIN-002), 03 System Architecture and Database (HCP-ARCH-003), 04 UI/UX and MVP Implementation (HCP-UX-004).


---

<!-- 01_Product_Requirements_Document_PRD.md -->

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



---

<!-- 02_Clinical_and_Regulatory_Specification.md -->

TANZANIA-WIDE INTEGRATED HEALTHCARE PLATFORM

Clinical and Regulatory Specification

Provider eligibility, service scope, clinical safety, privacy and Tanzania regulatory controls

| Document ID | HCP-CLIN-002 |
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

Version 1.1 adds the technical controls that implement this specification on the approved stack: healthcare data protection, professional verification, clinical interoperability, auditability and regulatory integrations (sections 20-24), and points to the security engineering standard (section 25). Cross-references: HCP-ARCH-003 sections 19-31. No v1.0 control has been removed.

## Contents

## List of figures

Figure 1. Data flow: regulator registration lookup and verification

Figure 2. Professional onboarding and regulatory lookup: outcomes and system behaviour

Figure 3. Emergency signposting and coordination flow

Figure 4. Laboratory and radiology workflows

Figure 5. Data zones and their controls

Figure 6. Authorization decision flow (RBAC, ABAC, default deny, audit)

## 1. Purpose and governing principle

This specification defines the clinical and regulatory controls required before the platform lists a professional, facility or healthcare service. It is a product-control document, not a substitute for advice from Tanzanian counsel, regulator directions, facility policies or professional clinical guidelines. Every clinical workflow must be approved by an appropriately qualified clinical governance owner before release.

## 2. Jurisdiction and regulatory mapping

The product is intended for Tanzania-wide use. The initial integration and registry design must distinguish Mainland Tanzania from Zanzibar and must not assume that a Mainland council, registry, facility approval or legal rule automatically applies in Zanzibar. A jurisdiction matrix must be maintained by profession, facility type, service, regulator, legal instrument, licence/permit, renewal cycle and verification method.

| Domain | Relevant authority/system (initial mapping) | Product control |
|---|---|---|
| Medical, dental and allied health practitioners | Medical Council of Tanganyika (MCT); Ministry of Health HPRS for relevant practitioner groups | Verify registration category, registration number, current practising licence and restrictions as applicable. |
| Nursing and midwifery | Tanzania Nursing and Midwifery Council (TNMC/TNMCIS) | Verify registration/enrolment, current licence and permitted scope. |
| Pharmaceutical personnel and premises | Pharmacy Council | Verify individual personnel and premises separately; do not infer premises authorization from pharmacist registration. |
| Health laboratory practitioners | Health Laboratory Practitioners Council / HPRS route where applicable | Verify individual status and facility/service authorization. |
| Medical radiology and imaging practitioners | Relevant Medical Radiology and Imaging Professionals Council / HPRS route where applicable | Verify practitioner category, licence and scope; facility equipment permissions separately. |
| Health facilities | Ministry of Health Health Facility Registry (HFR) for Mainland and applicable jurisdictional authorities | Use facility identifier, facility category, approval/licence state, branch and address. |
| Personal data protection | Personal Data Protection Commission (PDPC) | Controller/processor registration, DPO, lawful processing, data-subject rights, security, retention and transfer compliance. |
| Payment systems | Bank of Tanzania framework and licensed payment providers | Use appropriately licensed/authorized providers; contract and verify settlement obligations. |

## 3. Regulatory integration policy

- Do not assume an authority's public portal is an API. A searchable public website does not authorize scraping, automated login, reverse engineering or reuse of data.

- Obtain written integration authorization, API specification, sandbox access, credentials, rate limits, permitted data fields, data-sharing agreement, support contacts and service-level expectations.

- Use official authority records as source of truth for regulated registration/licence status. Store source, response timestamp, query reference and verification method.

- Where API access is unavailable, use the authority's permitted manual verification route and retain evidence plus reviewer accountability.

- Do not represent platform verification as a regulator-issued licence, certificate or endorsement.

- Implement fail-closed behaviour for regulated service activation: outage, timeout or ambiguous status must not silently result in verified status.

## 4. Professional classification and scope

Professional classifications must be sourced from each regulator's current register and applicable legal instruments. The platform should store raw regulator category and normalized internal category separately. Never infer legal scope from a marketing title, degree name, years of experience or user-selected specialty.

| Internal service family | Data to capture | Control |
|---|---|---|
| Medical doctor / dentist / allied health | Regulator, registration type, number, qualification, specialty/subspecialty if recognized, licence validity, restrictions | Only services allowed by current registration/licence and verified facility privileges may be bookable. |
| Nurse / midwife | TNMC registration/enrolment category, licence, practice status, specialty where recognized | Procedure templates must be approved for the applicable nursing scope and setting. |
| Pharmacist / pharmaceutical personnel | Council category, registration/enrolment/enlistment, licence/retention status, premises affiliation | Dispensing permissions and premises licence are separate controls. |
| Physiotherapist | Applicable regulator and recognized professional category; qualification and licence | Distinguish physiotherapy from the generic word 'physiologist'. Confirm actual intended profession and regulator before launch. |
| Laboratory practitioner | Council category, registration/licence, approved role and facility | Specimen handling, test performance and result authorization roles must be explicitly assigned. |
| Radiology practitioner | Relevant council category, registration/licence and modality competence | Distinguish radiologist (medical specialist) from radiographer/sonographer and other imaging staff. |
| Other health professionals | Exact profession, authority, registration category and legal scope | Do not publish a new category until regulatory mapping and clinical approval are complete. |

## 5. Registration lookup and applicant confirmation

```
1. Applicant chooses profession and jurisdiction.
2. Applicant enters regulator-issued registration number.
3. Server calls the regulator adapter using approved credentials.
4. Adapter returns normalized result + protected raw source response.
5. UI shows only fields permitted for applicant confirmation.
6. Applicant confirms identity match and adds contact/workplace/service details.
7. System checks licence validity and restrictions.
8. Manual review resolves mismatches, missing fields or unavailable integration.
9. Publish only after platform checks pass; re-check on renewal and periodically.
```

*[Diagram] Figure 1. Data flow: regulator registration lookup and verification*

*[Diagram] Figure 2. Professional onboarding and regulatory lookup: outcomes and system behaviour*

A regulator lookup proves only what the source returns and what the integration agreement permits. It may not prove the person operating the account is the registrant. Add identity binding controls, such as verified phone/email, appropriate identity evidence, step-up verification and human review for mismatches. Avoid collecting national ID unless necessary and legally justified.

## 6. Facility and workplace verification

- Maintain a facility master record with jurisdiction, HFR ID where applicable, regulator identifiers, licence/permit type, legal name, trading name, branch, GPS point, operating status and source timestamps.

- Verify facility category and permission for each advertised service. A general clinic registration does not automatically prove it can offer every diagnostic or pharmacy service.

- Professional affiliation is a separate relationship requiring professional request and facility approval.

- Facility administrator must have delegated authority evidenced by organization appointment or equivalent process.

- Facility status, premises licence, responsible professional and service capability are independently tracked.

- Expired, suspended, closed or unverified facility status blocks new regulated bookings according to policy.

## 7. Clinical service catalogue governance

Every service must have a controlled definition before publication. The service record should include service owner, eligible professional categories, facility requirements, delivery modes, indications, exclusions, prerequisites, consent requirements, equipment/consumables, infection prevention controls, waste disposal, duration, price components, documentation template, escalation rules and version.

| Service family | Minimum safety definition |
|---|---|
| Doctor consultation | Consultation type, age/clinical limitations if applicable, online suitability, escalation/referral rules, documentation and follow-up. |
| Nursing procedures | Procedure-specific scope, prescription/referral requirement, patient suitability, medication/equipment checks, infection prevention, sharps/waste disposal and post-procedure instructions. |
| Physiotherapy | Assessment requirements, contraindication/red-flag pathway, treatment plan, session notes and progress measures. |
| Pharmacy dispensing | Prescription status, medicine legality, pharmacist validation, counselling, batch/expiry and recall controls. |
| Laboratory testing | Test catalogue, specimen type, patient preparation, collection conditions, transport, rejection criteria, quality control, result authorization and critical-result pathway. |
| Radiology | Modality, equipment/site capability, referral requirements, patient preparation, contrast screening where relevant, radiation safety, report authorization and critical-result escalation. |

## 8. Nursing equipment and consumable responsibility

The booking catalogue must use item-level responsibility. The patient must know before booking which party supplies prescribed medicine, sterile consumables, monitoring devices, PPE, sharps container and other items. Nurse/provider retains responsibility for professional suitability checks and may refuse an unsafe or incomplete setup.

- Never imply that a patient may self-administer a procedure merely because the app supports booking.

- Medication must be appropriately prescribed/authorized and checked for patient, medicine, dose, route, expiry, storage and integrity by the responsible professional.

- Define safe sharps disposal and clinical waste return/disposal for every home procedure that generates waste.

- Record equipment checks, consumables used, batch/lot where required, observations and outcome.

- Home visit availability must consider travel time, geography, staff safety, patient safety and escalation capability.

## 9. Clinical triage and emergency safety

The platform may provide symptom navigation and emergency signposting, but clinical triage rules must be authored and signed off by the clinical governance team. A generic AI model must not independently classify emergencies or reassure a patient that symptoms are safe.

- Emergency route is accessible without payment or ordinary appointment completion.

- Potentially life-threatening red flags trigger immediate emergency guidance and appropriate escalation; the app must not delay care while collecting a long questionnaire.

- Show only confirmed emergency contacts and responders; never fabricate ambulance availability or arrival time.

- Emergency coordination partners require contracts, coverage map, operational hours, response standards and escalation contacts.

- Record request creation, location consent, dispatch/acceptance events, contact attempts, handover and closure.

- Clinical governance must approve red-flag content, languages, review cadence and incident review process.

*[Diagram] Figure 3. Emergency signposting and coordination flow*

## 10. Telehealth governance

- Confirm patient and practitioner identity; confirm patient location and jurisdiction at time of service where legally relevant.

- Before consultation, display limitations of remote assessment and how to access in-person/emergency care.

- Professional decides whether remote consultation is clinically appropriate and converts to in-person/referral when needed.

- Maintain clinical notes, diagnosis/assessment, advice, prescription/referral and follow-up in the encounter record.

- Recording is off by default; if enabled, assess legal basis, consent, storage, retention and access.

- Secure session credentials must be appointment-bound, short-lived, revocable and not reused as account credentials.

## 11. Medication and pharmacy safety

- Use authoritative medicine catalogues where licensing permits; maintain generic/brand, strength, form, route and pack size as distinct attributes.

- Apply medicine legal classification and dispensing rules by jurisdiction.

- Prescription-only medicine cannot be fulfilled without a valid prescription and pharmacist review.

- Controlled/restricted medicines require additional lawful controls and may be excluded from platform ordering where requirements cannot be met.

- Substitution requires pharmacist review and patient/prescriber authorization as applicable; never automatic substitution based only on string similarity.

- Maintain batch/expiry, recall, temperature/storage and dispensing audit records where required.

## 12. Laboratory and radiology result governance

- Use unique order and specimen identifiers; do not use patient name alone as the specimen identifier.

- Record specimen collection, chain of custody/transport where applicable, receipt, rejection, processing and authorization.

- Only authorized roles can validate/release results according to facility policy and professional scope.

- Critical results require notification to a responsible clinician, acknowledgement tracking, escalation and closure.

- Radiology booking/referral must reference the existing PACS/RIS or facility workflow where available; this project does not implement PACS.

- Images/reports are accessed through authorized, time-limited references where supported; do not create public DICOM URLs.

*[Diagram] Figure 4. Laboratory and radiology workflows*

## 13. Privacy and data protection controls

Health information is sensitive personal data. Patient ID reduces routine name exposure but does not anonymize a record if the platform can re-identify the individual. The platform must define controller/processor roles per processing activity, register as required, appoint a DPO where required, and document lawful purpose, data recipients, retention, security and cross-border transfer arrangements.

| Control | Required implementation evidence |
|---|---|
| PDPC registration | Controller/processor registration evidence and current scope. |
| DPO | Appointment, role description, contact and escalation process. |
| Privacy notice | Versioned notice describing purpose, data categories, recipients, retention and rights. |
| Lawful basis | Processing activity register with legal basis; do not assume consent is the only basis. |
| Data minimization | Field-level justification and data inventory. |
| Access control | Role/attribute policy, access reviews, break-glass procedure and access logs. |
| Data subject rights | Request intake, identity verification, decision, response timeline and evidence. |
| Retention | Approved retention schedule by record category and legal hold handling. |
| Breach response | Incident triage, containment, investigation, notification assessment and lessons learned. |
| Cross-border transfer | Data-flow map, vendor location, transfer assessment and PDPC permit/approval where required. |

## 14. Patient identity, consent and dependants

- Generate a random, non-sequential Patient ID. Keep the internal UUID separate. Patient ID must never authenticate a user.

- Identity/contact vault is separate from clinical records. Use controlled mapping service for authorized re-identification.

- Consent records are purpose-specific, versioned and time-stamped; withdrawal does not automatically erase records that must be retained by law.

- Family/dependant access requires proof of legal authority or appropriate guardian/representative basis, role scope and expiry/review.

- Emergency access ('break glass') must be limited, justified, time-bound, alerted and audited; it does not create unrestricted future access.

## 15. Security controls for regulated health platform

- Threat model patient identity, professional onboarding, council API credentials, facility tenancy, prescription fraud, pharmacy stock manipulation, payment webhook replay, telehealth token theft, insider access and data export.

- Use TLS, encryption at rest, managed secrets, key rotation, MFA, secure session management and least privilege.

- Apply object-level authorization on every patient, appointment, prescription, report and file request.

- Use immutable or tamper-evident audit storage for sensitive access and privileged actions.

- Run secure code review, SAST, dependency scanning, container scanning, DAST and independent penetration testing.

- Backups must be encrypted, access-controlled, tested and covered by retention and deletion policies.

- Never place sensitive health data, passwords, tokens or full payment data in application logs.

## 16. Clinical incident and complaint handling

Complaints involving clinical harm, unsafe practice, medicine error, privacy breach or suspected fraud must be classified, routed to a named accountable owner and reviewed within defined service levels. Preserve original evidence and avoid allowing the subject of a complaint to delete or alter it.

| Severity | Example | Response expectation |
|---|---|---|
| Critical | Suspected serious harm, unsafe clinical advice, active breach exposing health records | Immediate escalation to clinical/security lead; contain risk; follow legal notification assessment. |
| High | Wrong medicine fulfilment, serious delay, unlicensed provider listing | Urgent review; restrict affected service/provider if necessary; document resolution. |
| Medium | Repeated no-show, incorrect listing, non-critical privacy complaint | Assigned investigation and corrective action. |
| Low | General service feedback | Operational resolution and trend monitoring. |

## 17. Audit, monitoring and re-verification

- Track licence expiry and renewal windows; configurable reminders before expiry.

- Re-check source status at onboarding, before activation, periodically and on risk-triggered events where permitted.

- Re-verify facility and premises licences separately.

- Store source response snapshot or permitted evidence, normalized state, timestamp, adapter version and reviewer.

- Do not silently downgrade or upgrade provider status; create a review event and notify affected provider.

- Maintain a complaint and disciplinary status workflow without publishing unverified allegations.

## 18. Regulatory/API integration readiness checklist

| Question to authority | Evidence required before build/production |
|---|---|
| Is an API available? | Official API documentation or written confirmation that no API is offered. |
| May this platform access it? | Written authorization, agreement and permitted use case. |
| What fields can be returned? | Schema, classification dictionary, licence state definitions and data minimization rules. |
| How is identity matched? | Official matching keys, confidence/ambiguity handling and identity assurance limitations. |
| How often is status updated? | Freshness expectation, event/webhook or polling policy. |
| What are limits and SLA? | Sandbox, credentials, rate limits, downtime process, support and versioning. |
| Can results be stored? | Retention, cache, display, correction and onward disclosure terms. |
| How to handle suspension/revocation? | Notification mechanism and immediate service restriction expectations. |

## 19. Mandatory approvals before go-live

1. Legal counsel approves jurisdiction and service regulatory matrix, platform/provider responsibilities, terms and contracts.

2. Clinical governance approves all service catalogue entries, nursing procedures, triage, emergency and critical-result protocols.

3. DPO approves data inventory, lawful basis, notices, controller/processor mapping, retention, rights and cross-border assessments.

4. Security lead approves threat model, architecture controls, penetration test findings and incident response.

5. Regulatory integration owner confirms written permissions and production credentials for every live regulator adapter.

6. Operations confirms provider support, complaints, refunds, emergency partner coverage and service availability.

7. Product owner signs off acceptance tests and launch criteria.

## 20. Healthcare data protection - technical controls (v1.1)

These controls implement sections 13-15 on the approved stack (Keycloak, Spring Boot, PostgreSQL/PostGIS, Redis, RabbitMQ, MinIO/S3).

### 20.1 Authentication and authorization

- Keycloak provides centralized identity management with OAuth 2.0, OpenID Connect and MFA, secure session management, token expiration and renewal, password policies and account recovery.

- Mobile applications use Authorization Code Flow with PKCE; no client secret is embedded in any application binary.

- Authorization combines RBAC with ABAC. Decisions consider: user role; professional registration and verification status; facility membership; patient-care relationship; assigned appointment or encounter; requested action; record sensitivity; applicable jurisdiction.

- A healthcare professional must not automatically access every patient's clinical records simply because they hold a provider account.

- Patient access must enforce the patient-care relationship and purpose-based authorization.

### 20.2 Technical safeguards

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

Patient information must never be exposed through public provider discovery interfaces. Database design follows HCP-ARCH-003 section 22: UUID identifiers for sensitive and externally exposed records, module-owned data, transactions for critical operations, controlled migrations, encryption and restricted access for sensitive data, and tested backup, recovery and disaster-recovery procedures.

*[Diagram] Figure 5. Data zones and their controls*

*[Diagram] Figure 6. Authorization decision flow (RBAC, ABAC, default deny, audit)*

## 21. Professional verification - platform implementation (v1.1)

- The Professional Registry module owns professional registration and verification records; the Integration Hub module hosts one adapter per regulator (see section 24).

- Registry lookups are executed server-side only, never directly from the mobile or web clients.

- Verification remains fail-closed (section 3): outage, timeout or ambiguous status never results in verified status.

- MFA for professionals is enforced through Keycloak.

- Professional registration and verification status is an input to every authorization decision that concerns regulated services.

- Mainland Tanzania and Zanzibar keep separate regulatory and facility-registration mappings where their requirements differ.

## 22. Clinical interoperability (v1.1)

- Data models are HL7 FHIR-compatible where appropriate; only agreed profiles and use cases are implemented.

- Integration with existing hospital information systems and the existing PACS goes through the Integration Hub, and only where required. The PACS is not redeveloped.

- Laboratory and radiology coordination exchanges orders, bookings, sample collection status and results through defined ports and adapters, never by direct access to another system's database.

FHIR compatibility is an interoperability design target, not a claim of full compliance, until the relevant implementation guides, profiles, terminology and conformance tests are defined.

## 23. Auditability (v1.1)

- The Audit and Compliance module provides access logs, security monitoring and compliance reporting.

- All sensitive operations have audit trails: traceable access, changes and administrative actions.

- Audit trails for sensitive operations are immutable or tamper-evident.

- Audit events carry correlation identifiers so that a request can be traced across API, queue and integration adapters (OpenTelemetry).

- Audit data must never contain passwords, tokens, full payment data or unnecessary clinical narrative (section 15).

## 24. Regulatory integrations via the Integration Hub (v1.1)

- Regulator integrations with MCT, TNMC, Pharmacy Council and other professional bodies are implemented only after formal authorization, API documentation, credentials and agreed data-access conditions have been obtained.

- Do not assume that these regulatory bodies provide publicly accessible APIs.

- Mainland Tanzania and Zanzibar have separate regulatory and facility-registration mappings where their requirements differ.

- The platform must consider applicable Tanzanian legislation, including personal data protection requirements under the Personal Data Protection Act and relevant healthcare regulatory requirements.

Potential integrations handled by the Integration Hub:

- Medical professional regulatory systems.

- Healthcare facility registries.

- Payment service providers.

- SMS gateways.

- Email services.

- Push notification services.

- Existing hospital information systems.

- Existing PACS infrastructure, where required.

Asynchronous workflows use RabbitMQ with the transactional outbox pattern; consumers are idempotent so that duplicate messages cannot cause duplicate payments, appointments or notifications. The readiness checklist in section 18 still applies before any live adapter is enabled.

## 25. Security engineering controls for sensitive data (v1.1)

The platform's engineering security standard is HCP-ARCH-003 section 31. The following controls matter most for the regulated and clinical data described in this specification.

- Identity documents, professional credential evidence, prescriptions and reports are uploaded only through validated, malware-scanned, private storage and downloaded through short-lived signed links (HCP-ARCH-003 section 31.5).

- Access tokens are short-lived, refresh tokens rotate and are revoked on reuse, and login abuse (lockout, OTP abuse) is rate-limited (HCP-ARCH-003 section 31.3).

- Break-glass access requires a justification, is time-limited, is logged immediately, triggers an alert and is reviewed afterwards by clinical governance and security (HCP-ARCH-003 section 31.10).

- A health-data security incident follows the incident response plan: severity classification, escalation, evidence preservation and regulator and data-subject notification under the applicable data protection law, with the privacy lead and legal owner involved from the start.

- Critical and high security findings block the release of any feature that touches patient, professional or payment data (HCP-ARCH-003 section 31.11).

## References and source notes

Sources below are starting points for verification. Regulatory websites and online registers can change. The platform team must obtain written confirmation, current legal instruments, integration permissions, API specifications, credentials, service levels and data-sharing terms directly from each authority before production use.

| Source | Use in this documentation |
|---|---|
| Personal Data Protection Act 2022 — https://pdpc.go.tz/documents/3/PERSONAL_DATA_PROTECTION_ACT_2022.pdf | Sections on controller/processor registration, lawful processing and transborder data flow must be reviewed by counsel. |
| PDPC registration — https://pdpc.go.tz/services/registration/ | Registration process and DPO information. |
| PDPC cross-border permit — https://pdpc.go.tz/services/cross-border-data-transfer-permit/ | PDPC guidance on permits and safeguards for transfer outside Tanzania. |
| MCT — https://www.mct.go.tz/ | Practitioner search, registration types and practising licence information. |
| HPRS — https://hprs.moh.go.tz/ | Ministry of Health system for several practitioner groups including MCT, laboratory and radiology-related categories. |
| TNMCIS — https://tnmcis.tnmc.go.tz/ | Nursing and midwifery council information system. |
| Pharmacy Council — https://pc.go.tz/ | Personnel and premises e-registers/validators and licensing information. |
| HFRS — https://hfrs.moh.go.tz/ | Mainland facility registry, including pharmacies, radiology and laboratories. |
| Bank of Tanzania — https://www.bot.go.tz/PaymentSystem/regulations | National Payment Systems Act and regulations. |



---

<!-- 03_System_Architecture_and_Database_Design.md -->

TANZANIA-WIDE INTEGRATED HEALTHCARE PLATFORM

System Architecture and Database Design

Logical architecture, module boundaries, core data model, API contracts, security and deployment

| Document ID | HCP-ARCH-003 |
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

Version 1.1 changes the backend technology baseline from Laravel/PHP to Java Spring Boot, selects Angular for web, adds Keycloak, Spring Cloud Gateway, RabbitMQ and the observability stack, and adds sections 19-31 (full backend architecture, project structure, database organization, security, integration, deployment, engineering rules, standards, roadmap, open items and the security engineering standard). Superseded v1.0 statements were edited in place; section 19.2 lists them.

## Contents

## List of figures

Figure 1. Layered architecture: clients, gateway, modular monolith, infrastructure and external systems

Figure 2. System context and main data flows

Figure 3. Data flow: regulator registration lookup and verification

Figure 4. Payment states and transitions

Figure 5. Data model: identity, patients and professionals

Figure 6. Data model: facilities, affiliations and scheduling

Figure 7. Data model: clinical records, laboratory and imaging

Figure 8. Data model: pharmacy, payments, ledger, consent and audit

Figure 9. Deployment topology

Figure 10. Authorization decision flow (RBAC, ABAC, default deny, audit)

Figure 11. Data flow: sign-in with Authorization Code Flow and PKCE, and an authorized API call

Figure 12. Data zones and their controls

Figure 13. Transactional outbox and idempotent consumers

Figure 14. Data flow: booking, payment verification and confirmation

Figure 15. Data flow: teleconsultation session

Figure 16. MVP implementation roadmap: eight phases

## 1. Architecture decision summary

Recommended starting point: an API-first modular monolith with strict domain boundaries, PostgreSQL/PostGIS, Redis, RabbitMQ, Keycloak, asynchronous workers and adapter-based integrations. This provides faster delivery and simpler operations than immediate microservices while preserving a path to extract high-volume or independently governed domains later.

| Decision | Baseline | Reason |
|---|---|---|
| Backend | Java Spring Boot (currently supported release) | REST APIs, business logic, workflows and integrations; mature ecosystem, strong typing and support for DDD/hexagonal modular design. |
| Mobile | Flutter | Shared Android/iOS codebase and consistent patient/provider UX. |
| Web | Angular | Administration, facility, professional-operations, support and compliance portals. |
| Primary DB | PostgreSQL | Transactional integrity, JSONB where appropriate, mature indexing and RLS capability. |
| Geospatial | PostGIS | Radius, distance, point-in-polygon and regional search. |
| Cache/queue | Redis (cache, locks, rate limiting) + RabbitMQ (messaging) | Redis for caching, locks and rate limiting; RabbitMQ for asynchronous workflows, background processing and integration jobs, with the transactional outbox pattern. |
| Search | PostgreSQL initially; OpenSearch when query complexity/scale justifies | Avoid premature infrastructure. |
| File storage | Private S3-compatible object storage | Documents, certificates and reports with controlled signed access. |
| Telehealth | Managed WebRTC/video provider behind adapter | Avoid building video infrastructure initially. |
| PACS | Existing PACS remains external | No PACS build/replacement in this project. |
| Payments | Gateway adapter(s) | Provider can be changed without rewriting booking/payment domain. |
| Authentication | Keycloak | Centralized OAuth 2.0 / OpenID Connect, MFA and session management. |
| API gateway | Spring Cloud Gateway | Routing, versioning and gateway-level security behind the WAF/CDN. |
| Messaging | RabbitMQ | Asynchronous communication and background processing with transactional outbox. |
| Observability | Prometheus, Grafana, OpenTelemetry | Metrics, dashboards, distributed tracing and telemetry. |
| Containers | Docker now; Kubernetes in a later phase | Consistent deployment; orchestration when scale and operating capacity justify it. |

## 2. Context and logical architecture

*[Diagram] Figure 1. Layered architecture: clients, gateway, modular monolith, infrastructure and external systems*

*[Diagram] Figure 2. System context and main data flows*

## 3. Core architectural principles

- Domain ownership: each module owns its tables and business rules; other modules use application services, events or stable APIs.

- Strong authorization: authentication is not authorization; every resource access must evaluate actor, relationship, purpose, tenant and status.

- Source-of-truth preservation: external registry facts are stored as source snapshots and normalized projections; applicant edits do not alter source facts.

- Transactional consistency: booking, stock reservation and payment state changes use database transactions, idempotency and reconciliation.

- Eventual consistency only where acceptable: notifications, search indexes and analytics may lag; clinical and financial source records remain transactional.

- Privacy by design: minimize data movement, isolate identity mapping and avoid health details in search indexes and logs.

- Replaceable integrations: regulator, video and payment providers are adapters with contract tests and circuit breakers.

## 4. Domain modules and ownership

| Module | Owns | Publishes / consumes |
|---|---|---|
| Identity & Access | Platform user records linked to the Keycloak subject, role and permission mapping, delegated access (credentials, MFA and sessions are managed by Keycloak) | UserCreated, RoleChanged, AccessRevoked |
| Patient Registry | Patient profile, Patient ID, dependants, emergency contacts | PatientRegistered, PatientProfileUpdated |
| Professional Registry | Professional profile, regulator links, qualifications, licence snapshots | ProfessionalSubmitted, VerificationChanged, LicenceExpiring |
| Facility Registry | Organizations, branches, facility identifiers, licences, service capabilities | FacilityVerified, FacilityServiceChanged |
| Discovery | Search projections, geo indexes, service ranking configuration | Consumes verified provider/service/availability/stock events |
| Scheduling & Booking | Availability, slots, appointments, cancellations, resource holds | AppointmentConfirmed, AppointmentCancelled |
| Clinical Records | Encounters, notes, observations, diagnoses, care episodes, care plans | EncounterCompleted, CarePlanUpdated |
| Nursing/Homecare | Procedure catalogue, equipment responsibility, visit assignment and notes | HomeVisitAccepted, ProcedureCompleted |
| Pharmacy | Medicine catalogue, inventory, batches, orders and dispensing | StockChanged, OrderAccepted, Dispensed |
| Laboratory | Test catalogue, orders, specimens, results and release | SpecimenReceived, ResultReleased, CriticalResult |
| Radiology Coordination | Imaging catalogue, referrals, bookings, external study/report references | ImagingBooked, ReportAvailable |
| Telehealth | Session metadata and provider adapter references | SessionCreated, SessionEnded |
| Payments | Payment intents, gateway transactions, refunds and ledger | PaymentSucceeded, RefundCompleted |
| Follow-up | Schedules, questionnaires, responses and escalation state | FollowUpDue, ResponseReceived |
| Emergency | Assistance requests, handoffs and status timeline | EmergencyRequestCreated, ResponderAccepted |
| Consent & Audit | Consent versions, data access and security audit events | ConsentChanged, SensitiveAccessRecorded |
| Notifications | Templates, delivery attempts and preferences | Consumes domain events |

## 5. External integration architecture

### 5.1 Regulatory registry adapter

Implement one adapter per authority/system, not one generic screen-scraper. Suggested adapters: MCT, TNMC, Pharmacy Council, HPRS professional registries and HFR facility registry. Each adapter must expose a normalized internal contract while preserving regulator-specific status and source metadata.

```
RegistryAdapter.lookup(registrationNumber, profession, jurisdiction)
  -> { outcome, authority, sourceRecordId, returnedFields,
       rawStatus, normalizedStatus, licenceValidTo,
       restrictions, sourceTimestamp, correlationId }

Outcomes: MATCH_ACTIVE | MATCH_INACTIVE | NO_MATCH | AMBIGUOUS |
          UNAVAILABLE | NOT_AUTHORIZED | CONTRACT_ERROR
```

Do not build production integrations until the authority confirms API availability, access permission, schema, sandbox, rate limits, allowed caching and service levels. MCT has a public practitioner search and HPRS is a Ministry of Health practitioner system; TNMCIS and Pharmacy Council list online services/validators. Publicly visible portals are not proof of a public API.

*[Diagram] Figure 3. Data flow: regulator registration lookup and verification*

### 5.2 Payment adapter

- PaymentProvider interface: createIntent, queryStatus, verifyWebhook, refund, reconcile and healthCheck.

- Store gateway reference, merchant reference, amount, currency, status, signature verification result and timestamps.

- Never trust client-supplied success state. Verify webhook signature and query provider when callback is ambiguous.

- Use unique idempotency key per payment intent and unique gateway event ID for webhook deduplication.

- Maintain internal double-entry ledger and daily reconciliation; do not store raw card PAN/CVV.

*[Diagram] Figure 4. Payment states and transitions*

### 5.3 Existing PACS boundary

Radiology Coordination owns referral and appointment workflow only. Existing PACS remains responsible for image acquisition, storage, viewer, DICOM lifecycle and radiology workflow already implemented. Store external accession/study identifiers and authorized report references only where the existing PACS integration contract supports them. Do not copy DICOM files into this platform unless a separately approved clinical/legal need exists.

## 6. Data architecture and identity model

Use internal UUID/ULID primary keys. Public Patient ID must be random and non-sequential (for example PTZ-<random>), unique and non-secret. Encounter IDs are separate. Do not use registration numbers, phone numbers or national IDs as primary keys.

| Data zone | Examples | Controls |
|---|---|---|
| Identity vault | Name, date of birth, phone, email, identity evidence | Restricted service access, encryption, separate permissions and audit. |
| Clinical domain | Encounters, notes, observations, prescriptions, care plans | Purpose-based access, row/tenant isolation, provenance and retention. |
| Provider registry | Professional profile, registration snapshots, facility affiliations | Source provenance, status history and re-verification. |
| Operational domain | Appointments, service requests, orders, status timelines | Tenant boundaries, idempotency and audit. |
| Financial domain | Payment intents, ledger, refunds and settlement | Strict financial roles, immutable ledger events and reconciliation. |
| Analytics zone | Aggregated service metrics | De-identification/aggregation and controlled exports. |

## 7. Proposed core relational model

*[Diagram] Figure 5. Data model: identity, patients and professionals*

*[Diagram] Figure 6. Data model: facilities, affiliations and scheduling*

*[Diagram] Figure 7. Data model: clinical records, laboratory and imaging*

*[Diagram] Figure 8. Data model: pharmacy, payments, ledger, consent and audit*

## 8. Table inventory and key fields

| Table | Important fields / notes |
|---|---|
| users | id UUID, keycloak_subject, email/phone login identifiers, status, created_at. Password hashes and MFA secrets are held in Keycloak, not in the application schema. |
| patient_profiles | id, user_id, patient_public_id unique, preferred_language, profile_status. |
| patient_identity | patient_id, legal_name, DOB, contact and identity attributes; separate restricted zone. |
| professional_profiles | id, user_id, profession_code, display_name, profile_status, jurisdiction. |
| professional_registrations | professional_id, authority_code, registration_number encrypted/tokenized where appropriate, raw_status, normalized_status, valid_from/to, source_checked_at, source_reference. |
| professional_verification_events | registration_id, event_type, source, reviewer, evidence_reference, outcome, reason, timestamp. |
| professional_facilities | professional_id, facility_id, role_at_facility, department, status, approved_by, valid_from/to. |
| healthcare_facilities | id, legal_name, trading_name, facility_type, jurisdiction, HFR identifier, status, geography point. |
| facility_licences | facility_id, authority, licence_type, licence_number, status, validity dates, source snapshot. |
| facility_services | facility_id, service_code, modes, capability metadata, active status, approved_by. |
| service_catalogue | service_code, category, clinical_definition_version, requirements, price policy, allowed modes. |
| appointments | id, patient_id, professional_id/facility_id, service_code, mode, slot, status, price_snapshot, idempotency_key. |
| encounters | id, appointment_id, patient_id, responsible_professional_id, facility_id, start/end, status. |
| care_episodes | id, patient_id, episode_type, opened_by, status, start/end. |
| clinical_records | encounter_id, record_type, content reference, author, provenance, created_at, signed_at. |
| medicines | id, ingredient, brand, strength, dosage_form, route, legal_category, catalogue_source. |
| inventory_batches | branch_id, medicine_id, batch, expiry, quantity_available, last_verified_at. |
| lab_orders | patient_id, encounter_id, test_code, facility_id, status, accession_number. |
| lab_results | lab_order_id, result_values, reference_ranges, authorizer, released_at, critical_flag. |
| imaging_orders | patient_id, encounter_id, modality, procedure_code, facility_id, status. |
| external_imaging_references | imaging_order_id, external_system, accession/study reference, secure link metadata, expiry. |
| payment_intents | booking/order reference, provider, merchant_reference, amount, currency, status, idempotency_key. |
| ledger_entries | transaction_id, account_code, debit, credit, currency, posted_at. |
| consent_records | patient_id, purpose, notice_version, lawful_basis, status, captured_at, withdrawal_at. |
| data_access_audits | actor, patient, resource, purpose, action, result, timestamp, correlation_id. |

## 9. Data modelling rules

- Use foreign keys, unique constraints, check constraints and explicit state enums/reference tables.

- Use UTC timestamps in storage and render Africa/Dar_es_Salaam time in UI; preserve original source timestamp/time zone for integrations.

- Store money as integer minor units or fixed-precision decimal with explicit currency; never floating point.

- Use PostGIS geography(Point,4326) and GiST index for distance queries; validate latitude/longitude and location accuracy.

- Encrypt sensitive identifiers and restrict lookup; use deterministic keyed hashes only where equality search is required.

- Use JSONB for source payload snapshots and flexible metadata, not as a substitute for normalized core entities.

- Maintain status history tables for licences, facilities, appointments, orders, payments and complaints.

- Never delete financial ledger entries or clinical audit events; use reversals/corrections and legal retention policy.

## 10. API conventions and contracts

Base path: /api/v1. Use JSON, OpenAPI 3.1, consistent error envelope, pagination, request correlation IDs and idempotency headers for commands that create bookings, orders or payments.

```
POST /api/v1/professional-registry/lookups
{ "authority":"MCT", "registration_number":"...", "profession":"MEDICAL_PRACTITIONER", "jurisdiction":"TZ-MAINLAND" }

POST /api/v1/professionals/onboarding-submissions
{ "lookup_id":"uuid", "confirmed_source_fields":true,
  "additional_profile":{...}, "facility_affiliations":[...] }

POST /api/v1/facility-affiliations/{id}/approve
{ "decision":"APPROVE", "role_at_facility":"..." }

GET /api/v1/discovery/providers?service=...&lat=...&lon=...&radius_km=10
POST /api/v1/appointments
{ "patient_id":"uuid", "service_code":"...", "provider_id":"uuid",
  "mode":"FACILITY", "slot_id":"uuid", "idempotency_key":"..." }

POST /api/v1/payments/intents
{ "booking_id":"uuid", "provider":"...", "return_url":"..." }
POST /api/v1/webhooks/payments/{provider}
```

## 11. API resource groups

| Group | Representative endpoints |
|---|---|
| Auth | Login, MFA, token refresh and logout use the Keycloak OIDC endpoints (Authorization Code + PKCE); POST /auth/register orchestrates platform registration |
| Patient | GET/PUT /patients/me; POST /patients/dependants; GET /patients/me/records |
| Professional | POST /professional-registry/lookups; POST /professionals/submissions; GET /professionals/me |
| Facility | POST /facilities; POST /facilities/{id}/affiliations; POST /facilities/{id}/services |
| Discovery | GET /discovery/providers; GET /discovery/facilities; GET /discovery/medicines |
| Booking | POST /appointments; GET /appointments/{id}; POST /appointments/{id}/cancel |
| Telehealth | POST /telehealth/sessions; POST /telehealth/sessions/{id}/join-token; POST /telehealth/sessions/{id}/end |
| Nursing/homecare | GET /nursing/services; POST /home-visits; POST /home-visits/{id}/accept |
| Pharmacy | GET /pharmacies/search; GET /medicines/search; POST /pharmacy-orders |
| Laboratory | GET /laboratories/search; POST /lab-orders; POST /lab-orders/{id}/specimens |
| Radiology coordination | GET /radiology-centres/search; POST /imaging-orders; GET /imaging-orders/{id} |
| Follow-up | POST /care-episodes/{id}/follow-ups; POST /follow-ups/{id}/responses |
| Emergency | POST /emergency-requests; GET /emergency-requests/{id}/timeline |
| Privacy | GET/POST /patients/me/consents; POST /privacy-requests |
| Payments | POST /payments/intents; GET /payments/{id}; POST /payments/{id}/refund |

## 12. Authorization model

Use RBAC for baseline role assignment plus ABAC/resource policies for facility membership, care relationship, purpose, service assignment, jurisdiction and record sensitivity. Examples: a pharmacist may see a prescription and minimum dispensing context for an order; a radiology centre may see the imaging referral and necessary screening fields; neither receives unrestricted access to the patient's full medical history.

- Default deny. Every endpoint and object read/write must pass policy checks.

- Facility tenant context comes from authenticated membership, not a client-supplied tenant_id.

- Break-glass access is time-limited, requires reason and alerts security/clinical governance.

- Support staff cannot access clinical content by default; privileged access requires approval and audit.

- Use PostgreSQL RLS as defence in depth, not as the only authorization mechanism.

## 13. Security architecture

| Threat | Controls |
|---|---|
| Account takeover | MFA for professionals/admins, breached-password checks, rate limits, secure recovery, device/session management. |
| BOLA / IDOR | Object-level authorization, opaque IDs, negative authorization tests and tenant boundary tests. |
| Registry spoofing | Server-side regulator calls, signed/verified integration responses where supported, source snapshots and manual review. |
| Webhook replay | Signature verification, timestamp tolerance, event deduplication, idempotency and reconciliation. |
| Prescription fraud | Prescriber verification, signed/traceable prescription, expiry/status and pharmacist review. |
| Data exfiltration | Least privilege, export controls, anomaly alerts, rate limits and encrypted storage. |
| Insider misuse | Privileged access management, purpose-based access, break-glass alerts and immutable audit. |
| Telehealth link sharing | Authenticated join, appointment binding, one-time/short-lived tokens, revocation and waiting room. |
| Ransomware/data loss | Immutable/offline backups, restore drills, network segmentation and incident response. |

## 14. Deployment topology

*[Diagram] Figure 9. Deployment topology*

## 15. Environments and CI/CD

- Separate local, development, staging/UAT and production environments with separate credentials and data.

- Never copy identifiable production health data into development; use synthetic or properly de-identified datasets.

- CI pipeline: formatting/lint, unit tests, integration tests, SAST, dependency audit, secret scanning, container scan, migration validation and artifact signing.

- CD pipeline: approved release, immutable image, staging smoke tests, controlled production rollout, health checks and rollback.

- Database migrations must be backward-compatible for rolling deployments; use expand/contract migrations.

- Secrets must come from a secrets manager, not source code, .env committed to repository or container image.

## 16. Observability, resilience and SLOs

| Concern | Implementation |
|---|---|
| Metrics | API latency/error rate, queue depth, DB connections, booking conflicts, payment conversion/failure, registry adapter health, stock freshness. |
| Logs | Structured JSON, correlation IDs, no tokens/passwords/medical narrative unless strictly required and protected. |
| Tracing | Trace request across API, queue, registry/payment adapter and notification. |
| Circuit breaker | Open on repeated integration failure; show pending status and manual fallback rather than hanging user request. |
| Retry | Exponential backoff with jitter; retry only safe/idempotent calls. |
| Dead letter | Quarantine failed messages with replay tooling and operator audit. |
| Backups | Encrypted automated backups, point-in-time recovery where supported and quarterly restore exercises. |
| SLO | Set service-specific SLOs after load testing and pilot; monitor error budget. |

## 17. Scaling path

Keep the modular monolith until independent scaling, release cadence, fault isolation or team ownership justifies extraction. Likely candidates later: search/discovery, notifications, telehealth orchestration, payment orchestration, pharmacy inventory and analytics. Clinical record, identity and consent boundaries should not be split casually; distributed data access increases privacy and consistency risk.

## 18. Architecture decision records to create

1. ADR-001 Modular monolith vs microservices.

2. ADR-002 Patient identity, Patient ID and identity vault.

3. ADR-003 Regulatory integration and manual verification fallback.

4. ADR-004 Facility tenancy and row-level isolation.

5. ADR-005 Geospatial search and ranking policy.

6. ADR-006 Payment ledger and gateway adapter.

7. ADR-007 Telehealth vendor and token lifecycle.

8. ADR-008 Existing PACS integration boundary.

9. ADR-009 Data residency, cloud region and cross-border transfers.

10. ADR-010 Audit immutability and retention.

11. ADR-011 Identity provider (Keycloak): realm design, patient phone/OTP login, token lifecycle and high availability.

12. ADR-012 Repository structure and enforcement of module boundaries.

13. ADR-013 Messaging, transactional outbox and consumer idempotency (RabbitMQ).

## 19. Technology stack (v1.1)

The platform uses a modern, scalable, secure and maintainable technology stack designed to support nationwide healthcare service delivery across Tanzania. This is the approved stack; it supersedes the technology choices in section 1 where they differ.

### 19.1 Approved technology stack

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

- Flutter is used for one modular mobile application with a patient area and a provider area; the user's verified role selects the area, and each area is built as separate feature modules in one codebase and one store listing.

- Angular powers the administrative and operational web portals.

- Java Spring Boot implements the backend services and business workflows.

- PostgreSQL with PostGIS supports transactional operations and geographic searches.

- Insurance integration remains outside the initial implementation scope.

- The existing PACS infrastructure is already available and is not redeveloped as part of this project.

### 19.2 v1.0 decisions superseded by v1.1

| Area | v1.0 baseline | v1.1 decision |
|---|---|---|
| Backend | Laravel on a supported PHP/Laravel release | Java Spring Boot |
| Web | Vue 3 or Angular (select one) | Angular |
| Queue / messaging | Redis + Laravel queues; broker later if needed | RabbitMQ from the start; Redis retained for cache, locks and rate limiting |
| Authentication | Identity & Access module owning credentials, MFA and sessions | Keycloak (OAuth 2.0, OIDC, MFA); the module keeps role mapping and delegated access |
| API edge | WAF / API edge / TLS | Spring Cloud Gateway behind the WAF/CDN |
| Telehealth | Managed WebRTC/video provider behind an adapter | WebRTC-based infrastructure; self-hosted versus managed provider is decided in ADR-007, and the adapter boundary is retained |
| Observability | Metrics, logs and traces (tooling not named) | Prometheus, Grafana and OpenTelemetry |
| Orchestration | Container replicas behind a load balancer | Docker first; Kubernetes in a later phase |
| Delivery plan | Five workstreams and 15 epics (HCP-UX-004) | Eight phases (section 29); epic mapping in HCP-UX-004 section 27 |

## 20. Backend architecture (v1.1)

### 20.1 Architectural approach

The backend adopts a combination of:

1. Domain-Driven Design (DDD).

2. Hexagonal Architecture (Ports and Adapters).

3. Modular Monolith as the initial deployment model.

4. Event-Driven Architecture for asynchronous communication.

This approach provides clear separation of responsibilities, maintainability, security and scalability while avoiding unnecessary microservice complexity in the initial stages. Individual modules may later be extracted into independent services when justified by measurable performance, scaling, operational or organizational requirements. The project must not start with 15-20 independent microservices.

### 20.2 Backend modules

| Module | Responsibilities | v1.0 module |
|---|---|---|
| Identity and Access Management | Authentication integration, authorization, roles, permissions and sessions | Identity & Access |
| Patient Registry | Patient registration, unique Patient ID and demographic information | Patient Registry |
| Professional Registry | Healthcare professional registration and verification | Professional Registry |
| Facility Registry | Hospitals, clinics, pharmacies, laboratories and diagnostic centres | Facility Registry |
| Service Discovery | Provider search, service availability and geographical discovery | Discovery |
| Appointment Management | Booking, scheduling, cancellations and encounter management | Scheduling & Booking |
| Clinical Records | Clinical documentation and patient care history | Clinical Records |
| Nursing Services | Home nursing, injections, vital signs and nursing procedures | Nursing/Homecare |
| Laboratory and Radiology Coordination | Test requests, bookings, sample collection and results coordination | Laboratory; Radiology Coordination |
| Pharmacy Management | Pharmacy discovery, medicine availability and prescription workflows | Pharmacy |
| Telehealth | Secure video consultations and virtual appointments | Telehealth |
| Emergency Coordination | Emergency requests and coordination of appropriate healthcare services | Emergency |
| Finance and Payments | Service charges, payments, invoices and financial reconciliation | Payments |
| Follow-up and Care Continuity | Post-consultation follow-up and ongoing patient care | Follow-up |
| Notifications | SMS, email and push notifications | Notifications |
| Integration Hub | External systems, regulatory integrations and payment integrations | (new in v1.1; hosts the adapters of HCP-ARCH-003 section 5) |
| Audit and Compliance | Access logs, security monitoring and compliance reporting | Consent & Audit |

### 20.3 Module structure

Each backend module follows a consistent hexagonal layout. Value objects live with entities in domain/model; outbound ports are interfaces in domain/repository or application/port; adapters live in infrastructure.

```
<module>/                       e.g. patient/
|-- domain/
|   |-- model/                  # entities and value objects (Patient, PatientAddress, PatientIdentifier)
|   |-- enums/  events/  exceptions/
|   `-- repository/             # outbound ports (interfaces)
|-- application/
|   |-- command/  query/        # write and read use cases
|   |-- service/  dto/  mapper/
|   `-- port/                   # other ports (messaging, integrations)
|-- infrastructure/
|   |-- persistence/            # entity/, repository/, adapter/
|   |-- messaging/
|   `-- integration/
`-- presentation/
    `-- rest/                   # controllers, request and response models (no business logic)
```

### 20.4 Module rules

- Each module owns its business logic and data. Other modules must not directly modify its database tables.

- Modules communicate through defined interfaces or domain events.

- Controllers contain no business logic.

- Recommended: enforce module boundaries automatically in the build (for example with architecture tests or Spring Modulith) so that a boundary violation fails CI. To be confirmed in ADR-012.

## 21. Monorepo and project structure (v1.1)

Source code is kept in one Git repository (monorepo). Applications, backend modules, infrastructure and deployment configuration are separated and separately buildable, which gives independent frontend releases, clear code ownership and a manageable path toward a nationwide distributed platform.

```
afya-hub/
|-- mobile/                       # one Flutter app (Android and iOS), modular by feature
|   |-- lib/
|   |   |-- main.dart
|   |   |-- core/  shared/  l10n/
|   |   `-- features/             # common/  patient/  provider/  (HCP-UX-004 section 22)
|   |-- test/  integration_test/
|   `-- pubspec.yaml
|-- web/                          # one Angular workspace; five separately built portals
|   |-- projects/
|   |   |-- admin-portal/         # platform administration
|   |   |-- facility-portal/      # hospital and facility management
|   |   |-- provider-portal/      # healthcare professional operations
|   |   |-- support-portal/       # customer support
|   |   |-- compliance-portal/    # compliance and auditing
|   |   `-- shared/               # shared Angular library: auth, API client, UI components, i18n
|   |-- angular.json
|   `-- package.json
|-- backend-api/                  # Java Spring Boot (modular monolith)
|   |-- src/main/java/tz/healthcare/
|   |   |-- HealthcareApplication.java
|   |   |-- shared/           # config, security, exceptions, audit, events, utilities
|   |   `-- modules/
|   |       |-- identity/  patient/  professional/  facility/  discovery/
|   |       |-- appointment/  encounter/  clinical/  nursing/
|   |       |-- laboratory/  radiology/  pharmacy/  telehealth/  emergency/
|   |       `-- payment/  followup/  notification/  integration/  compliance/
|   |-- src/main/resources/
|   |   |-- application.yml, application-dev.yml, application-staging.yml, application-prod.yml
|   |   `-- db/migration/
|   |-- src/test/java/
|   |-- pom.xml
|   `-- Dockerfile
|-- infrastructure/
|   |-- docker/                   # docker-compose.yml, .dev.yml, .prod.yml
|   |-- gateway/  keycloak/realm-config/  postgresql/  redis/  rabbitmq/  minio/
|   |-- monitoring/               # prometheus/, grafana/
|   |-- kubernetes/               # future deployment
|   `-- scripts/
|-- integrations/
|   |-- regulatory/               # mct/, tnmc/, pharmacy-council/
|   |-- payments/  sms/  email/  hospital-systems/
|   `-- pacs/                     # existing PACS integration only
|-- docs/                         # architecture, api, database, security, deployment, user-guides, requirements
|-- scripts/                      # development, deployment, backup, maintenance
|-- .github/workflows/
|-- .gitignore
|-- README.md
`-- LICENSE
```

### 21.1 Structure notes

- There is one Flutter application (mobile/). It is modular: features live in separate modules under lib/features (common, patient and provider), with shared code in lib/core and lib/shared. One app ID means one store listing and one release pipeline. The verified role from Keycloak selects the patient or provider area; the backend still enforces every permission.

- web/ is one Angular workspace. Each portal is a separate application inside it, with its own build, deployment target and Keycloak client, and they share the library in projects/shared. The portals are static files, so they can be hosted on the same web server or CDN on separate subdomains.

- Each Angular portal is built and deployed separately so that deployment and permissions can be separated; the sensitive admin and compliance portals can be restricted by network (VPN or IP allow-list) and MFA.

- Backend business logic follows section 20; each module under modules/ owns its domain and persistence.

- Proposed clarification: adapter implementations live in the backend Integration Hub module (modules/integration). The top-level integrations/ folder holds partner-facing artefacts per system, such as API specifications, sandbox stubs, contract tests and onboarding notes. To be confirmed.

- Recommended: use path-based CI triggers so a change to one application does not rebuild every application.

### 21.2 Frontend and mobile structure

The Flutter and Angular structures are specified in HCP-UX-004 sections 22 and 23.

## 22. Database organization and geographic discovery (v1.1)

PostgreSQL is the primary relational database and PostGIS provides geographic functionality. Initially a single PostgreSQL database is used, with ownership separated by schema per module. This is a logical organization; each schema does not need to be a separate database.

```
healthcare_platform (one PostgreSQL database; one schema per module)
  identity, patients, professionals, facilities, appointments, encounters,
  clinical, nursing, laboratory, radiology, pharmacy, telehealth, emergency,
  payments, followup, notifications, integrations, audit
```

### 22.1 Database design principles

- Use UUID-based identifiers for sensitive and externally exposed records.

- Implement appropriate primary keys, foreign keys, indexes and database constraints.

- Apply database transactions to critical business operations.

- Maintain data ownership by backend module.

- Use database migrations for controlled schema changes.

- Apply encryption and access restrictions to sensitive information.

- Implement backup, recovery and disaster-recovery procedures.

- Avoid unnecessary duplication of patient and professional information.

Recommended: give each module its own database role with write access only to its own schema, so the rule that modules do not modify one another's tables is enforced by the database as well as by code review.

### 22.2 Geographic provider discovery

The search process is:

1. Identify the patient's search location.

2. Find providers and facilities offering the requested service.

3. Calculate geographical distance.

4. Prioritize the nearest eligible providers.

5. Expand the search radius if no suitable provider is available nearby.

6. Consider service availability, provider verification and operating status.

Search ranking and radius policy remain as defined in HCP-PRD-001 section 8 and ADR-005.

## 23. Authentication, authorization and security architecture (v1.1)

Security is implemented across all applications, APIs, databases and integrations.

### 23.1 Authentication

- Keycloak provides centralized identity and access management: OAuth 2.0, OpenID Connect, MFA, secure session management, token expiration and renewal, password policies and account recovery.

- Flutter mobile applications use Authorization Code Flow with PKCE. Client secrets are never embedded in mobile application binaries.

- Keycloak realm configuration is kept as code under infrastructure/keycloak/realm-config.

### 23.2 Authorization

RBAC is combined with ABAC. Access decisions consider:

- User role.

- Professional registration and verification status.

- Facility membership.

- Patient-care relationship.

- Assigned appointment or encounter.

- Requested action.

- Record sensitivity.

- Applicable jurisdiction.

A healthcare professional must not automatically access every patient's clinical records simply because they hold a provider account. Authentication is not authorization (section 3): the backend evaluates the policy on every request, not only the gateway.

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

### 23.5 Implementation notes for Keycloak

- Patient sign-up and login use a phone number with an OTP (HCP-UX-004 section 4.1). Standard Keycloak does not provide SMS OTP out of the box; an authenticator extension or an approved provider integration must be chosen and tested early. To be settled in ADR-011.

- Keycloak becomes a critical dependency for every login. Plan high availability, a backed-up database, restricted exposure of its admin console and a documented recovery procedure.

- Token validation occurs at the gateway and again in the backend services.

- Detailed, testable security requirements for tokens, APIs, files, containers, detection and release gates are in section 31.

*[Diagram] Figure 10. Authorization decision flow (RBAC, ABAC, default deny, audit)*

*[Diagram] Figure 11. Data flow: sign-in with Authorization Code Flow and PKCE, and an authorized API call*

*[Diagram] Figure 12. Data zones and their controls*

## 24. Integration Hub and event-driven communication (v1.1)

External systems are reached through a dedicated Integration Hub module. The adapter contracts in section 5 (registry adapter, payment adapter, PACS boundary) remain valid and are hosted by this module. Potential integrations:

- Medical professional regulatory systems.

- Healthcare facility registries.

- Payment service providers.

- SMS gateways.

- Email services.

- Push notification services.

- Existing hospital information systems.

- Existing PACS infrastructure, where required.

### 24.1 Event-driven communication

RabbitMQ supports asynchronous workflows. Examples:

- Patient registration completed.

- Appointment confirmed.

- Payment successfully verified.

- Consultation completed.

- Prescription issued.

- Laboratory result available.

- Follow-up reminder scheduled.

- Use the transactional outbox pattern so that database transactions and event publication remain reliable.

- Consumers are idempotent so that duplicate messages do not cause duplicate payments, appointments or notifications.

- Retry, dead-letter and circuit-breaker behaviour follows section 16.

*[Diagram] Figure 13. Transactional outbox and idempotent consumers*

*[Diagram] Figure 14. Data flow: booking, payment verification and confirmation*

## 25. Telehealth architecture (v1.1)

Telehealth supports secure online consultations between patients and assigned healthcare professionals.

- WebRTC-based audio/video communication between patients and assigned healthcare professionals.

- Appointment-linked consultation sessions.

- Short-lived access tokens.

- Patient and provider authentication.

- Secure session expiration.

- Consultation status tracking.

- Connection and participation logs.

- Controlled session termination.

- Audio and video streams are never transmitted through ordinary REST API endpoints.

- A consultation link must not provide unrestricted access to other patients or appointments.

Whether the WebRTC infrastructure is self-hosted or supplied by a managed provider remains an open decision (ADR-007); in both cases the Telehealth module reaches it through an adapter.

*[Diagram] Figure 15. Data flow: teleconsultation session*

## 26. Deployment and DevOps architecture (v1.1)

The initial deployment uses Docker containers. Recommended production components:

```
Production environment
|-- API Gateway (Spring Cloud Gateway)
|-- Spring Boot backend (modular monolith)
|     Identity | Patient | Professional | Facility | Appointment | Clinical | Pharmacy
|     Telehealth | Finance | other business modules
|-- PostgreSQL + PostGIS
|-- Redis
|-- RabbitMQ
|-- Keycloak
|-- MinIO / object storage
|-- Monitoring: Prometheus, Grafana, OpenTelemetry
`-- External integrations: payment providers, SMS / email providers, regulatory systems, existing PACS
```

### 26.1 Deployment standards

- Development, staging/User Acceptance Testing (UAT) and production environments.

- Automated CI/CD pipelines and automated testing.

- Database migration management.

- Container vulnerability scanning.

- Application health checks.

- Centralized logging and performance monitoring.

- Automated backups and disaster recovery procedures.

- Deployment rollback procedures.

Kubernetes is introduced in a later phase, when deployment scale, availability requirements and operational capacity justify it. Sections 14 and 15 continue to apply.

## 27. Architecture and engineering rules (v1.1)

1. All backend business logic follows DDD and Hexagonal Architecture principles.

2. Controllers contain no business logic.

3. Each module owns its domain and persistence operations.

4. Modules communicate only through defined interfaces or domain events.

5. All APIs have versioned contracts and OpenAPI documentation.

6. All critical workflows support transactions and idempotency.

7. All sensitive operations have audit trails.

8. No secrets or production credentials are committed to Git.

9. Every module includes automated unit and integration tests.

10. All production deployments pass security and quality gates.

11. Patient data access enforces patient-care relationship and purpose-based authorization.

12. Database migrations are reviewed and version-controlled.

## 28. Additional technical standards (v1.1)

| Area | Standard or practice |
|---|---|
| API documentation | OpenAPI 3.x / Swagger |
| API design | RESTful APIs, versioning and consistent error contracts |
| Clinical interoperability | HL7 FHIR-compatible data models where appropriate |
| Software quality | SOLID, DRY, clean code and automated testing |
| Backend testing | JUnit 5, Mockito, Testcontainers |
| Angular testing | Jasmine/Karma or an approved modern test runner |
| Flutter testing | Unit, widget and integration tests |
| CI/CD | GitHub Actions, GitLab CI or equivalent |
| Security testing | OWASP ASVS, OWASP API Security Top 10 |
| Performance testing | k6 or JMeter |
| Infrastructure | Infrastructure as Code where appropriate |
| Audit | Traceable access, changes and administrative actions |
| Availability | Defined uptime targets, RPO and RTO |

FHIR compatibility is an interoperability design target, not a claim of full compliance, until the relevant implementation guides, profiles, terminology and conformance tests are defined.

## 29. Implementation order and roadmap (v1.1)

### 29.1 Implementation order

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

### 29.2 MVP roadmap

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

Recommendation: build a well-structured Spring Boot modular monolith first, enforce module boundaries, and extract services only when there is a measurable technical or business reason.

*[Diagram] Figure 16. MVP implementation roadmap: eight phases*

## 30. Open items arising from the v1.1 merge

| Item | Question to resolve | Where |
|---|---|---|
| Encounter ownership | The project structure has a separate encounter package; v1.0 placed encounters in Clinical Records, and v1.1 lists encounter management under Appointment Management. Name the single owning module before schema creation. | ADR-001 |
| Laboratory and radiology | One logical coordination module in the module list, but separate laboratory and radiology packages in the repository. Confirm the split. | ADR-001 |
| Identity vault | Section 6 requires an identity vault separate from clinical data. Decide whether it is a restricted area in the patients schema or a dedicated schema with its own database role. | ADR-002 |
| integrations/ folder | Confirm the proposed role (artefacts and contract tests) versus the Integration Hub module (adapter code). | ADR-003 |
| Mobile app model | One modular Flutter app with patient and provider areas replaces the two separate apps of the earlier proposal. Revisit only if store policy, release cadence or a security review requires a separate provider app. | HCP-UX-004 section 22 |
| Number of web portals | The structure lists five Angular portals; HCP-UX-004 section 3 lists two web surfaces. Confirm which exist in the MVP. | HCP-UX-004 |
| Patient OTP login | Select and test the Keycloak SMS/OTP approach. | ADR-011 |
| Telehealth infrastructure | Self-hosted WebRTC versus managed provider. | ADR-007 |
| Security values and tooling | Confirm the Proposed values in section 31 (access-token lifetime, signed-URL lifetime, OTP limits, alert thresholds) and choose the scanning tools. | ADR-011, section 31 |
| Certificate pinning | Decide whether the Flutter app pins certificates; if so, define the rotation and recovery procedure. | Section 31.9 |
| Risk register owner | Name the owner of the accepted-risk register and the security report review. | Section 31.11 |
| Roadmap versus epics | Four sequencing conflicts between the phases and the P0/P1/P2 epics were resolved in the v1.1 roadmap (HCP-UX-004 section 27.3). Confirm the choices. | HCP-UX-004 section 27 |

## 31. Security engineering standard (v1.1)

This section turns the security architecture of sections 12, 13 and 23 into testable engineering requirements. It applies to every feature, module, API, database operation, integration and infrastructure component. Security is an acceptance criterion for each feature, not a final phase. Values marked Proposed are starting points to be confirmed in the named ADR.

Patient records, medical histories, diagnoses, prescriptions, laboratory and radiology information, identity documents, financial transactions and professional credentials are treated as highly sensitive.

### 31.1 Principles

- Security by design and privacy by design; Zero Trust; defence in depth; least privilege; deny by default.

- Validate every input on the server and trust no client-supplied data. Frontend checks are never the only authorization mechanism.

- A valid JWT is not trusted until its signature, issuer, audience, expiry, not-before time and required claims are validated. An authenticated user is not automatically authorized.

- No security control is disabled to make a test pass, and no security warning or failed authorization check is silently ignored.

- References: OWASP ASVS, OWASP Top 10, OWASP API Security Top 10 and OWASP MASVS (mobile).

### 31.2 Security process for every feature

Before implementation, record a short threat model in the feature's design note:

1. Identify the sensitive assets and data the feature handles.

2. Identify trust boundaries and entry points.

3. Identify attackers and abuse scenarios, including insiders.

4. Analyze the attack surface and apply STRIDE (table below).

5. Rate impact and likelihood.

6. Define preventive and detective controls.

7. Define the security tests that demonstrate the controls work.

| STRIDE category | Question to ask | Typical control in this platform |
|---|---|---|
| Spoofing | Can someone pretend to be another user, professional, facility or regulator? | Keycloak with MFA, token validation, signed webhooks, server-side regulator calls |
| Tampering | Can data or messages be changed in transit, at rest or by replay? | TLS, signed events, idempotency keys, database constraints, immutable audit |
| Repudiation | Can an actor deny an action? | Audit trail with correlation IDs; break-glass logging |
| Information disclosure | Can data leak through APIs, logs, files, errors or caches? | Object-level authorization, DTOs, log redaction, private storage, minimal events |
| Denial of service | Can the feature be exhausted or locked out? | Rate limits, size limits, timeouts, circuit breakers, queue limits |
| Elevation of privilege | Can a user reach another role's or patient's data? | RBAC plus ABAC, default deny, negative authorization tests |

Attack classes to consider for every feature: SQL injection, XSS, CSRF, broken access control, IDOR/BOLA, broken authentication, privilege escalation, JWT manipulation and token theft, session hijacking, credential stuffing, brute force, API abuse and enumeration, mass assignment, SSRF, remote code execution, file upload and path traversal, insecure deserialization, business-logic abuse, race conditions, replay, denial of service, supply-chain and dependency risks, container and infrastructure misconfiguration, insider threats, unauthorized exports, storage misconfiguration, backup leakage and log leakage.

Before a change is committed: review the full diff, search for secrets and hard-coded credentials, remove unsafe debug code, verify the test results and confirm that no sensitive file was added to Git. A vulnerability found in existing code is assessed even when it is unrelated to the current task; critical issues are fixed immediately when safely in scope, and broader or breaking fixes are reported with a recommended remedy for approval.

### 31.3 Identity, tokens and authentication abuse

| Requirement | How it is verified |
|---|---|
| The gateway and every backend module validate JWT signature, issuer, audience, expiry, not-before time and required scopes or claims; tokens for another audience are rejected. | Automated tests with tampered, expired, wrong-issuer and wrong-audience tokens |
| Access tokens are short-lived. Proposed: 5 to 15 minutes, confirmed in ADR-011. | Configuration test; Keycloak realm export reviewed as code |
| Refresh tokens rotate on use; reuse of a rotated token revokes the session; logout and password change revoke tokens. | Integration tests for reuse, revocation and logout |
| Account lockout or progressive throttling after repeated failures, per account and per source; breached-password checks. | Brute-force and credential-stuffing tests against staging |
| Phone OTP is rate-limited per number, per device and per source network, with a daily cap, to prevent OTP abuse and SMS cost attacks; OTP codes are single-use and short-lived. | Abuse tests; SMS spend alert |
| Password and account recovery does not reveal whether an account exists, and recovery tokens are single-use and expire. | Enumeration test on the recovery flow |
| Privileged accounts (administrators, professionals, facility administrators) require MFA; administrative accounts are protected by network restriction. | Realm policy test; access test from an unapproved network |
| Users can list and end their own sessions and devices. | Functional and authorization tests |
| Mobile tokens live only in Android Keystore or iOS Keychain; browsers never keep tokens in local storage. | Static analysis rule and manual review |

### 31.4 API and backend rules

| Requirement | How it is verified |
|---|---|
| Every endpoint states its authentication, authorization policy, validation rules, rate limit and audit requirement in a review checklist; no endpoint ships without all five. | Pull-request checklist; ArchUnit or equivalent rule that controllers carry an authorization annotation |
| REST requests and responses use DTOs; JPA entities are never exposed. Binding to DTO fields with an explicit allowlist prevents mass assignment (for example, a client cannot set role, status or ownership fields). | Unit tests that send extra fields; static rule against entities in controllers |
| All database access uses parameterized queries or the ORM's bound parameters; no query is built by string concatenation. | Semgrep rule; SQL injection tests with common payloads |
| CORS allows only the known portal origins; no wildcard origin with credentials. | Automated test from an unapproved origin |
| Request body, upload and header size limits are set at the gateway and the application. | Oversized request tests return 413 or 431 |
| Security headers are sent (HSTS, X-Content-Type-Options, frame protection, referrer policy, a restrictive Content-Security-Policy on web applications). | ZAP baseline scan; header test in CI |
| Errors use one consistent contract. Responses never contain stack traces, SQL, file paths, secrets or infrastructure details. | Fault-injection tests inspect error bodies |
| Critical commands (bookings, orders, payments, refunds) accept an idempotency key; concurrent duplicates are safe. | Concurrency and retry tests |
| Outbound calls (regulators, payments, SMS, webhooks, file or URL fetches) go only to allowlisted destinations, with timeouts, retry limits and circuit breakers. Redirects are not followed to unlisted hosts. External responses are treated as untrusted input. | SSRF tests for internal addresses and metadata endpoints; adapter contract tests |
| Webhooks verify the signature and timestamp, deduplicate event IDs and reject replays. | Replay and tampered-signature tests |
| OpenAPI documents the security scheme and scopes of every operation. | Contract tests; spec lint in CI |

### 31.5 File and document security

Applies to identity documents, credential evidence, prescriptions, reports and all attachments.

| Requirement | How it is verified |
|---|---|
| Only allowlisted extensions and content types are accepted. The server checks the file signature (magic bytes) and ignores the client's filename and MIME type. | Upload tests with renamed executables, polyglot files and double extensions |
| File-size and count limits per upload and per user. | Oversize tests |
| Files are stored under random names in private buckets with no public access; names and paths from the client are never used (no path traversal). | Bucket policy test; path-traversal tests |
| Every file is scanned for malware before it becomes available; unscanned files are quarantined and never served. | EICAR test file in staging |
| Downloads are access-controlled by the same authorization policy as the record, using short-lived signed URLs (Proposed: a few minutes). | Cross-patient download tests; expired-URL test |
| Uploaded files are never executed or rendered inline as active content; images and PDFs are served with safe content types and download headers. | Header and rendering tests |
| Retention and secure deletion follow the retention rules in HCP-CLIN-002; deletion covers backups on expiry. | Retention job test; deletion audit |

### 31.6 Database and data security

- Each module has its own database role with write access only to its own schema (section 22.1). This is a requirement, not only a recommendation.

- The migration tool uses a separate privileged account that the running application cannot use. The application account cannot change schemas.

- Database connection limits are set per application role. Network access is restricted to the application subnets. No client application connects to the database.

- Encryption in transit (TLS) and at rest. Backups are encrypted and restores are tested at least quarterly (section 16).

- PostgreSQL Row-Level Security is evaluated for tenant and patient isolation as an additional boundary. Application-layer authorization remains mandatory.

- No plaintext passwords or authentication secrets are stored (Keycloak holds them). Full payment-card details are never stored by the platform; payments use licensed providers and tokenized references.

- Sensitive operations (reads of clinical records, exports, privilege changes, migrations) are audited.

### 31.7 Redis and RabbitMQ

| Component | Requirement |
|---|---|
| Redis | Authentication required; reachable only from the application network and never public; every key has an expiry policy; patient records and other sensitive data are not cached unless unavoidable and then with the shortest practical expiry; separate logical databases or key prefixes per purpose. |
| RabbitMQ | Authenticated TLS connections only; least-privilege virtual hosts and per-service users; payloads validated by the consumer; idempotent consumers; dead-letter queues with audited replay; events carry identifiers and the minimum data, not clinical content; management interface not public. |
| Transactional outbox | Critical business events are written in the same transaction as the change and published by the relay (section 24). Tests prove that a failed publish never loses or duplicates the effect. |

### 31.8 Containers and infrastructure

| Requirement | How it is verified |
|---|---|
| Minimal trusted base images with pinned versions; images are scanned and the build fails on critical and high findings. | Trivy (or equivalent) scan in CI |
| Containers run as a non-root user, use read-only filesystems where practical, drop unneeded Linux capabilities and run unprivileged. | Compose and manifest lint; runtime check |
| The Docker socket is never mounted into an application container. | Manifest lint rule |
| Secrets come from Docker secrets or the approved secrets manager and never from images, source or committed .env files. | Gitleaks scan; image inspection |
| Containers communicate only over defined internal networks. Only the load balancer and gateway ports are published. | Port scan of staging; network policy review |
| PostgreSQL, Redis, RabbitMQ, MinIO and the Keycloak administration console are never exposed publicly. Management interfaces are reachable only through VPN or an allow-list with MFA. | External scan from outside the network |
| Hosts: firewall rules, SSH key access only, MFA for infrastructure administration where supported, regular patching, secure TLS configuration. | Configuration audit; TLS scan |
| Separate development, staging and production configuration and credentials (section 15). | Pipeline review |

### 31.9 Web and mobile clients

Client behaviour is detailed in HCP-UX-004 sections 22 to 25. These additions are mandatory:

- Angular: a strict Content-Security-Policy; no use of bypassSecurityTrust for untrusted data; production builds without source maps or debug information; route guards used for usability only; no sensitive patient data in URLs, browser storage, analytics events or client error reports.

- Flutter (OWASP MASVS): TLS certificate validation is never disabled in production; certificate pinning is a decision to record in an ADR and, if adopted, comes with a rotation and recovery procedure; deep links are validated and cannot carry authorization; sensitive screens block screenshots where the platform supports it; the local database is encrypted; there is a documented root and jailbreak risk assessment; release builds are signed in a protected pipeline; no sensitive data in logs.

- Client-side roles and local state are never used for authorization decisions.

### 31.10 Detection, logging and incident response

Security events are logged centrally with correlation IDs. Logs never contain passwords, tokens, private keys, database credentials, full medical records, unnecessary personal identifiers or sensitive request and response payloads. Security logs are protected against modification and restricted to authorized staff.

| Detection | Alert when |
|---|---|
| Failed authentication | Repeated failures per account or source; logins from unusual locations or new devices for privileged users |
| Authorization failures | Repeated denials by one user, which can signal probing |
| Privilege changes | Any change to roles, permissions or administrator accounts |
| Patient-record access | Unusual access volume, access outside the care relationship, or access by support staff |
| Patient ID enumeration | Sequential or high-rate requests for many different patient or object IDs |
| Bulk export | Exports or downloads above a defined threshold |
| Break-glass | Every use, immediately; reviewed afterwards by clinical governance and security |
| Abnormal API rates | Request rates above the baseline per user, per client and per source |
| Database activity | Unusual queries, schema changes, or access from unexpected hosts |
| File downloads | Suspicious download patterns or repeated signed-URL requests |
| Administrative activity | Privileged actions outside approved windows |

An incident response plan defines severity levels, the on-call security contact, escalation to the product, clinical, privacy and legal owners, regulator and data-subject notification duties under the applicable data protection law, evidence preservation and a post-incident review. The plan is rehearsed before the first production release (section 31.11).

### 31.11 Security testing, severity and release gates

Every feature has security tests that are run, not only written, before it is merged. Tests run only against authorized development, staging or test environments and never destructively against production.

| Required test category | Examples |
|---|---|
| Authentication | Expired, forged and replayed tokens; lockout; OTP abuse |
| Authorization | Role and attribute policy tests for every sensitive operation |
| Cross-patient access | A patient or professional changes an ID, query parameter, payload or URL to reach another patient's data |
| Cross-facility access | A facility user tries another facility's data or a client-supplied tenant ID |
| Privilege escalation | A normal user calls administrative operations; an administrator reaches clinical content |
| Input validation and injection | SQL injection, XSS, path traversal and malformed payloads |
| CSRF and XSS | Where cookies or rendered content are involved |
| API abuse and rate limits | Enumeration, bulk requests, oversized bodies |
| File upload | Wrong types, oversize, malware test file, traversal names |
| Session and token | Revocation, rotation, reuse, storage |
| Data leakage | Responses, errors, logs and events checked for sensitive data |
| Dependency and container scans | Dependency-Check or equivalent; Trivy or equivalent; Gitleaks for secrets |
| Integration security | Webhook replay and signature tests; SSRF tests; adapter failure tests |

Suggested tooling, to be confirmed with the CI design: OWASP ZAP or Burp Suite, Semgrep, Trivy, Dependency-Check, Gitleaks, SonarQube, Testcontainers, JUnit and Mockito.

| Severity | Meaning | Release rule |
|---|---|---|
| Critical | Immediate exploitation or severe compromise of sensitive data, system integrity or availability | Blocks release until fixed and retested |
| High | Significant unauthorized access, privilege escalation or sensitive data exposure | Blocks release until fixed and retested |
| Medium | Limited security impact needing remediation | Fix within an agreed period; tracked |
| Low | Minor weakness with limited impact | Backlog |
| Informational | Hardening or improvement recommendation | Backlog |

Severity is never downgraded silently. Accepted risks are kept in a risk register with a business justification, compensating controls, an accountable owner and an expiry or review date. An unresolved critical vulnerability is not an acceptable routine risk.

### 31.12 Security report after each feature

After each feature or module is implemented, a security report is added to the pull request. It contains: features implemented; sensitive data processed; attack surfaces; threats considered; controls implemented; authentication and authorization checks; tests executed and results; vulnerabilities found and fixed; remaining risks; deployment considerations. Each item carries one status:

- Verified and passing.

- Implemented but not tested.

- Not implemented.

- Blocked by missing infrastructure or an external dependency.

A feature is never described as secure merely because it compiles or its functional tests pass. If a security requirement cannot be implemented correctly, that part is stopped, the limitation is explained and a secure alternative is proposed; no temporary insecure workaround is introduced.

## References and source notes

Sources below are starting points for verification. Regulatory websites and online registers can change. The platform team must obtain written confirmation, current legal instruments, integration permissions, API specifications, credentials, service levels and data-sharing terms directly from each authority before production use.

| Source | Use in this documentation |
|---|---|
| MCT — https://www.mct.go.tz/ | Public practitioner search and licensing information; integration permissions still required. |
| TNMCIS — https://tnmcis.tnmc.go.tz/ | Nursing and midwifery online information system. |
| Pharmacy Council — https://pc.go.tz/ | Personnel and premises registers/validators. |
| HPRS — https://hprs.moh.go.tz/ | Practitioner registration system for listed professions. |
| HFRS — https://hfrs.moh.go.tz/ | Mainland Health Facility Registry. |
| PDPC Act — https://pdpc.go.tz/documents/3/PERSONAL_DATA_PROTECTION_ACT_2022.pdf | Privacy and cross-border transfer requirements. |
| Bank of Tanzania — https://www.bot.go.tz/PaymentSystem/regulations | National payment system regulatory framework. |
| HL7 FHIR — https://hl7.org/fhir/ | Future interoperability target; implement only agreed profiles and use cases. |
| OWASP ASVS — https://owasp.org/www-project-application-security-verification-standard/ | Application security verification baseline. |



---

<!-- 04_UI_UX_and_MVP_Implementation_Specification.md -->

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

