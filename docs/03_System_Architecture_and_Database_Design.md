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

