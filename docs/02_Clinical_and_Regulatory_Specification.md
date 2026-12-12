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

