# Phase 6, slice A: threat model (dispensing against a digital prescription)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Builds on [PHASE4C_THREAT_MODEL.md](PHASE4C_THREAT_MODEL.md)
(prescriptions), whose decisions on encryption, append-only records and audit still apply. Sources: PRD section 11 ("pharmacy premises and
responsible personnel must have applicable verified regulatory status"; "prescription-only items require legally compliant prescription
validation and pharmacist review"; "the platform must not auto-substitute"), clinical specification section 11, architecture section 12
("a pharmacist may see a prescription and minimum dispensing context"), and acceptance rule 8 ("a pharmacy order cannot bypass
prescription validation").

## 1. Scope

The patient shares one of their active prescriptions with one verified pharmacy. A verified pharmacist working at that pharmacy reviews it
and either records what was dispensed (partly or fully) or rejects it with a reason. This is the prescription gate; later slices put
catalogue, stock, orders and payment in front of it.

Out of scope: medicine catalogue, stock, medicine search, orders, reservation, price, payment, delivery, substitution, refills, paper
prescription upload, notifications, and Pharmacy Council integration. Controlled medicines cannot be prescribed on the platform at all
(PHASE4C), so none can be dispensed through it.

## 2. Assets and data

| Data | Sensitivity | Where |
|---|---|---|
| Prescription items | Highest: medication names a condition | stay in `clinical`, encrypted; read through a port, never copied |
| What was dispensed (line, quantity, batch, expiry) | High | `pharmacy.dispensings.lines_enc`, encrypted, per-row context |
| Who shared what with which pharmacy, state, times | High | plain columns (ids, Patient ID, times, reason code) |

## 3. Entry points

`POST /api/v1/pharmacy-shares`, `GET /api/v1/patients/me/pharmacy-shares`, `POST /api/v1/pharmacy-shares/{id}/revocation`,
`GET /api/v1/pharmacies/{facilityId}/prescription-shares`, `GET /api/v1/pharmacy-shares/{id}`,
`POST /api/v1/pharmacy-shares/{id}/dispensings`, `POST /api/v1/pharmacy-shares/{id}/rejection`. Internally the module asks the clinical
module for a prescription through a new `PrescriptionDirectory` port, and the registries through the existing ports.

## 4. Attackers and abuse cases

A patient collecting the same medicine at several pharmacies; a pharmacist (or someone with their token) browsing prescriptions of people
who did not come to them; facility staff who are not pharmacists; a suspended professional or facility; another patient guessing ids; a
forged or cancelled prescription; a double tap recording a dispensing twice; a pharmacist recording a dispensing that never happened.

## 5. Decisions

- **D1 The patient opens the door.** Only the patient who booked the encounter (for themselves, or for a dependant whose authority is in
  force) shares a prescription, with one named facility. There are no codes to guess and no search over prescriptions. New right
  `PRESCRIPTION_SHARE_OWN`, held by the patient only.
- **D2 One live share per prescription.** A share ends when the patient revokes it, the pharmacy rejects it, everything is dispensed, seven
  days pass, or the prescription expires or is cancelled. The check and the insert run under a transaction lock on the prescription id.
- **D3 The pharmacist is checked on every request:** verified and current professional whose profession holds `DISPENSE`, approved
  affiliation with the facility named in the share, and the facility verified now and offering the pharmacy service. A caller who is not an
  eligible pharmacist gets 403; an eligible pharmacist of another pharmacy gets 404, the same answer as for an unknown id.
- **D4 Minimum necessary.** The pharmacist sees the items, the prescriber's name and profession, the dates, the Patient ID and the
  quantities already dispensed. A share that is no longer open is readable only by a pharmacy that dispensed under it. Never the
  patient's name, the encounter, clinical notes, other prescriptions, or which other pharmacy
  dispensed.
- **D4a Not one's own.** A pharmacist cannot record a dispensing on a prescription they shared themselves.
- **D5 No over-dispensing.** For every line, what was ever dispensed for the prescription, by any pharmacy, plus the new quantity is at most
  the prescribed quantity. Checked and inserted under the same lock as D2.
- **D6 The prescription is checked live.** The clinical module is asked for its state at the moment of each share and dispensing; a
  cancelled or expired prescription is refused.
- **D7 No substitution.** A dispensing names a line number and a quantity. No medicine name is accepted from the client.
- **D8 What a dispensing records:** per line quantity, batch number and expiry date (not in the past), whether counselling was given, and
  the pharmacist's confirmation that the prescription was reviewed (required).
- **D9 Append-only and encrypted.** Shares, closures and dispensings are never updated or deleted (triggers and revoked rights).
- **D10 Replay.** A dispensing needs an `Idempotency-Key`; the same key with another body is refused.
- **D11 No free text.** A rejection reason is one of a closed set. The batch number is limited to letters, digits and `- / . space`.
- **D12 Bounded and rate limited.** At most 10 lines; pages of at most 100; lower per-user limits on writes and reads of shares.
- **D13 Audit.** Every share, revocation, read, dispensing and rejection is recorded with ids and counts, never medicine names or batches.
- **D14 A pharmacist finds their counter (added with the mobile screens).** `GET /pharmacies/mine` answers only a verified pharmacist,
  takes no id, and returns public facts (id, name, address) of verified pharmacies where the caller's own affiliation is approved.

## 6. STRIDE

| Threat | Impact / likelihood | Control | Test |
|---|---|---|---|
| S: caller claims to be a pharmacist or a pharmacy | High / medium | D3, rights from registries, nothing from the body | staff, doctor, unverified pharmacist refused |
| T: client changes quantity owed, prescription or patient | High / medium | server reads the prescription; only share id, lines and quantities accepted; unknown fields refused | extra fields are 400 |
| T: replayed or double dispensing | High / medium | D5, D10, lock | concurrent dispensing cannot exceed the quantity |
| R: pharmacist denies a dispensing | Medium / low | D9, D13; patient sees it | history cannot be updated or deleted by the module role |
| I: browsing other people's prescriptions (BOLA) | High / medium | D1, D3, D4 | other pharmacy, other patient get 404 |
| I: medication leaks in logs or audit | High / low | D13, encryption | database holds no medicine text in pharmacy tables |
| D: scraping or flooding | Medium / medium | D12 | limits configured |
| I: learning where someone else works | Low / low | D14: no id in the request | another pharmacist gets only their own; patient and owner 403 |
| E: facility staff reads health data | High / medium | D3: facility membership is not enough | staff gets 403 |

## 7. Accepted limits (to be decided by the owner)

1. Facility verification is not a separate Pharmacy Council premises licence check; that stays manual until authority access exists.
2. The counter check that the person is the patient is the pharmacist's (they see the Patient ID only).
3. A cancellation committed in the instant between D6 and the dispensing commit is not caught.
4. A pharmacist can record a dispensing that did not happen; it is visible to the patient and audited, not prevented.
5. No notification: the patient and pharmacy see changes when they look.
