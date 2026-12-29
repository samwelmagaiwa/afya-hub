# Phase 7, slice B: threat model (laboratory referrals and results)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: HCP-PRD-001 section 12; HCP-CLIN-002 sections 6 and 12.
It details section 7B of [the P2 design](../architecture/PHASE7_P2_LAB_RADIOLOGY_EMERGENCY_DESIGN.md). Risk level: **High** (a wrong,
altered or missed result changes treatment).

## 1. Scope

A test list; each laboratory's offered tests and prices; a clinician's referral from a consultation; specimen collection, receipt and
rejection; result entry, authorisation and correction; reading by the ordering clinician and the patient; acknowledging critical
results. Out: analyser integration, self-ordered tests, home collection, payment, notifications and timed escalation, attachments.

## 2. Decisions (the strictest choice wherever clinical governance has not decided)

- **L1 No invented clinical data.** The test list is empty until a reviewer adds a test and a different reviewer approves it. The
  platform holds no reference range or critical threshold: the laboratory states the range with each value and the authoriser says
  whether the result is critical.
- **L2 Who refers.** Only the professional responsible for a consultation that is in progress, holding `LAB_ORDER_PLACE` (doctors and
  dentists). The patient cannot order for themselves.
- **L3 What the laboratory sees.** The tests, the Patient ID, the referring clinician's public name. No name of the patient and no
  clinical notes.
- **L4 Who works the order.** A verified laboratory practitioner or technician approved at that verified facility; anyone else `404`.
- **L5 Specimens** get a random accession number from the server; a rejected specimen needs a new one. Results need a received specimen.
- **L6 Two people.** The one who authorises is never the one who entered, and must hold `LAB_RESULT_AUTHORISE`.
- **L7 Results are versions.** Nothing is edited. A correction is a new version with a reason and needs authorising again; until then
  the previous authorised version stays visible.
- **L8 Release.** Authorising releases to the clinician and the patient, except that a critical result is withheld from the patient
  until the referring clinician acknowledges it. To the patient a held result looks like one that is not ready, so the holding does
  not itself announce that something is wrong. These release rules need clinical sign-off.
- **L9 Encryption and audit.** Result values are encrypted per row. Every read of an order or result is audited before it is returned.

## 3. STRIDE

| Threat | Impact / likelihood | Control | Test |
|---|---|---|---|
| S: act as a laboratory or clinician | High / medium | L2, L4 | other facility, other clinician, patient refused |
| T: alter or invent a released result | High / low | L6, L7, append-only | self-authorisation refused; role cannot update or delete |
| T: result for the wrong specimen | High / medium | L5 | no result without a received specimen; test must be on the order |
| R: "I never saw the critical result" | High / medium | L8, L9 | acknowledgement recorded with who and when |
| I: result read by others | High / medium | L3, L4, L8 | stranger 404; no name or notes in the laboratory view; unreleased hidden |
| I: values readable in the database | High / low | L9 | stored encrypted |
| D: flooding | Medium / low | bounds, rate limits | limits configured |
| E: technician authorises | High / medium | L6 | refused |
| D: waiting work pushed off the queue by finished referrals | High / medium | work still to do is listed apart from finished referrals, with its own larger bound | `LaboratoryIT.finishedReferralsNeverPushWaitingWorkOffTheQueue` |

## 4. Accepted limits (to be decided by the owner)

- A critical result waits for the clinician to look: there is no notification or timed escalation yet. **This must exist before real
  patients use the module.**
- If the referring clinician never acknowledges (leaves, is suspended), the patient never sees that result. Who else may acknowledge
  is a clinical governance decision.
- A laboratory with one practitioner cannot release results (L6).
- Reference ranges and critical judgement are the laboratory's own.
- Retention and specimen transport rules are not set.
