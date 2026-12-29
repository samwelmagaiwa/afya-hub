# Phase 7, slice C: threat model (radiology referrals and reports)

Written before the code, as HCP-ARCH-003 section 31.2 requires. It details section 7C of
[the P2 design](../architecture/PHASE7_P2_LAB_RADIOLOGY_EMERGENCY_DESIGN.md). Release rules are those of the
[laboratory slice](PHASE7B_THREAT_MODEL.md). Risk level: **High** (radiation exposure; a wrong or missed report changes treatment).

## 1. Scope

An examination list; what each centre offers and at what price; a clinician's referral from a consultation; the centre scheduling it;
the examination being performed; the report, its corrections, release and the acknowledgement of a critical finding.
Out: images and any PACS function, booking through appointment slots, payment, notifications, escalation, screening questionnaires.

## 2. Decisions

- **R1** The examination list is empty until one reviewer adds an entry and another approves it. The modality is a closed list.
- **R2** Only the responsible professional of a consultation in progress, holding `IMAGING_ORDER_PLACE`, refers.
- **R3** The centre is a verified facility offering radiology. It sees the Patient ID and the referring clinician, never a name or notes.
- **R4** A verified radiographer approved there schedules and performs, and must confirm the centre's safety screening was done.
- **R5** A verified medical practitioner approved there, holding `IMAGING_REPORT`, writes the report; writing it signs it. No report
  before the examination is recorded as performed. The referring clinician cannot report their own referral.
- **R6** Reports are versions, never edited. A correction carries a reason.
- **R7** The platform keeps the study id in the centre's own image system and the report text, both encrypted. No image, no URL.
- **R8** A critical report is held from the patient until the referring clinician acknowledges it, and looks to them like no report.
- **R9** Every read is audited before the content is returned.

## 3. STRIDE

| Threat | Impact / likelihood | Control | Test |
|---|---|---|---|
| S: act as a centre or clinician | High / medium | R2, R4, R5 | other centre, other clinician, patient refused |
| T: alter a signed report | High / low | R6, append-only | role cannot update or delete |
| T: report on an examination never done | High / low | R5 | refused |
| R: "I never saw the finding" | High / medium | R8, R9 | acknowledgement recorded |
| I: report read by others | High / medium | R3, R8 | stranger 404; held report absent |
| I: report readable in the database | High / low | R7 | stored encrypted |
| I: a stored link leaks images | High / medium | R7 | only a plain identifier is accepted |
| D: flooding | Medium / low | bounds, rate limits | limits configured |
| E: a doctor elsewhere writes a report | High / medium | R5 | refused |
| D: waiting work pushed off the queue by finished referrals | High / medium | work still to do is listed apart from finished referrals, with its own larger bound | `RadiologyIT.finishedReferralsNeverPushWaitingWorkOffTheQueue` |

## 4. Accepted limits (owner decisions)

- No screening questionnaire: the radiographer only confirms the centre did its own. A platform questionnaire needs clinical approval.
- No notification or escalation for critical findings. **This must exist before real patients use the module.**
- One doctor signs a report; a second reading is not required.
- Report retention and transfer of images between providers are not set.
