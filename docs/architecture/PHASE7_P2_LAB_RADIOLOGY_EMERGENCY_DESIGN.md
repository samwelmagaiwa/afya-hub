# Phase 7 (P2): laboratory, radiology and emergency coordination — design and threat models

**Status:** 7B (laboratory) and 7C (radiology) are now built in the backend. Where they differ from the proposal below, the
threat models govern: [7B](../security/PHASE7B_THREAT_MODEL.md), [7C](../security/PHASE7C_THREAT_MODEL.md). 7D (emergency) is not built.

**Status: design only. No code, table or route exists for anything below.** The threat models are written now so that they precede the
code, as HCP-ARCH-003 section 31.2 requires, and must be re-checked when a slice is started. Sources: HCP-PRD-001 sections 12 and 16;
HCP-CLIN-002 sections 9 and 12; HCP-ARCH-003 (data model and API list).

Build order proposed: 7B laboratory, 7C radiology (reuses 7B's order and release rules), 7D emergency (blocked on partners).

Rules all three keep, as the platform already does: the patient is known by Patient ID, never by name in another organisation's lists;
every module has its own schema and database role; histories are append-only; health content is encrypted per row; a route answers `404`
to anyone without a relationship; every read of health content is audited before it is returned; notices carry no health information.

## 7B. Laboratory referral and results

### Flow
Order (clinician in an encounter, or patient for tests that need no referral) → laboratory accepts → specimen collected (accession
number) → received, or rejected with a reason → processing → result entered → **authorised by a second permitted person** → released →
ordering clinician and patient can read. A critical result also needs acknowledgement by a named clinician, with escalation until then.

### Data (schema `laboratory`)
`test_catalogue` (code, name, specimen type, preparation, turnaround; two-person approval, as the medicine catalogue),
`facility_tests` (facility, test, price, home collection), `lab_orders` (patient, encounter, facility, test), `order_events`,
`specimens` (accession number, unique, random), `result_versions` (encrypted values, reference range, unit, critical flag, entered by,
authorised by), `critical_acknowledgements`.

### Routes (proposed)
`GET /laboratories/search`, `POST /lab-orders`, `GET /patients/me/lab-orders`, `GET /facilities/{id}/lab-orders`,
`POST /lab-orders/{id}/specimens`, `/receipt`, `/rejection`, `/results`, `/release`, `POST /lab-results/{id}/acknowledgement`.

### Threat model (risk level: High)
| Threat | Control to build | Test to write |
|---|---|---|
| Result shown to the wrong patient | order id and accession number, never a name, tie specimen to order; no free-text patient matching | cross-patient read is 404; an accession number cannot be reused |
| Result altered after release | versions only; a correction is a new version with reason, both kept | module role cannot update or delete |
| One person invents and releases a result | enterer and authoriser must differ (unless the facility has one permitted person: owner decision) | self-release refused |
| Unqualified person releases | verified laboratory practitioner approved at that facility | other roles 403 |
| Critical result nobody sees | escalation timer and acknowledgement record | unacknowledged result escalates |
| Patient reads an alarming result before a clinician explains it | release policy per test (owner and clinical decision) | held result is not returned |
| Laboratory reads more than it needs | order carries test and Patient ID only, no clinical notes | response has no notes |
| Bulk copying of results | per-user read limits, audit | limit applies |

### Decisions needed before code
Test list and reference ranges (clinical governance); who may authorise; which tests a patient may self-order; when a patient sees a
result; critical values and who is escalated to; specimen transport and home collection rules; record retention.

## 7C. Radiology referral and report handoff

### Flow
Referral (clinician) → centre with the modality accepts → booking (reuses appointment slots) → attended → report reference received →
authorised → released. **The existing PACS stays the system of record**: the platform stores an external study id and a report
reference, never images, and implements no PACS function.

### Data (schema `radiology`)
`imaging_catalogue`, `facility_modalities`, `imaging_orders`, `order_events`, `report_references` (external system, study id,
report document hash, authorised by), `safety_screening` answers where contrast or radiation applies (encrypted).

### Routes (proposed)
`GET /radiology-centres/search`, `POST /imaging-orders`, `GET /imaging-orders/{id}`, `POST /imaging-orders/{id}/booking`,
`/attendance`, `/report`.

### Threat model (risk level: High)
| Threat | Control to build | Test to write |
|---|---|---|
| A report link that anyone can open | no stored public URL; a short-lived link from the PACS for one authorised person, or in-app retrieval | expired or other user's link fails |
| SSRF or open redirect through a stored link | only configured PACS hosts; the server never follows a user-supplied address | other host refused |
| Report attached to the wrong patient | match on order id and the external study id issued for it | mismatch refused |
| Unsafe scan (pregnancy, contrast, implants) | screening questions before booking, reviewed by the centre | booking without answers refused |
| Unqualified person authorises | radiologist role distinct from radiographer | radiographer refused |

### Decisions needed before code
Whether and how the existing PACS/RIS offers an integration (without it only a manual reference is possible); screening questions;
who may authorise; referral requirement per modality.

## 7D. Emergency signposting and coordination

### What exists and what may be built
The mobile app already has a static emergency screen, whose wording still awaits clinical approval. A **coordination request** may be built only with real partners. The platform is not a
dispatch service, shows no ambulance availability or arrival time it was not given, and no AI or rule in software decides that
someone is safe.

### Flow
Person presses Emergency (no payment, no long form) → sees confirmed emergency numbers first, before anything is sent → may consent to
share position and a call-back number → request goes to the contracted coordinator → every step recorded: received, contact attempted,
accepted, handover, closed → if nobody acknowledges within the agreed time, the person is told so and shown the numbers again.

### Data (schema `emergency`)
`partners` (contract, coverage, hours), `requests` (encrypted position and number), `request_events`.

### Routes (proposed)
`POST /emergency-requests`, `GET /emergency-requests/{id}/timeline`, partner acknowledgement through a signed adapter.

### Threat model (risk level: Critical, patient safety)
| Threat | Control to build | Test to write |
|---|---|---|
| The person waits for help that is not coming | numbers shown first and kept on screen; unacknowledged requests say so and alert an operator | no acknowledgement → warning |
| The platform is down or the phone offline | numbers held in the app, no network or sign-in needed to see them | numbers shown offline |
| False or abusive requests | rate limits that never hide the numbers; verification by call-back | limited request still shows numbers |
| Position disclosed or kept | sent only with consent, encrypted, to one partner, deleted after the retention period | no position without consent |
| Forged partner acknowledgement | signed, replay-protected callbacks as for payments | bad signature refused |

### Blocked on
Contracted responders with coverage, hours and response standards; clinical governance sign-off of red-flag content; an operations
team to watch unacknowledged requests; a decision on requests without sign-in. **Do not build the request flow before these exist.**
