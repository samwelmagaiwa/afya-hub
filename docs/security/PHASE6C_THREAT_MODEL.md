# Phase 6, slice C: threat model (pharmacy orders, reservation and delivery)

Written before the code, as HCP-ARCH-003 section 31.2 requires. Sources: PRD section 11 (order lifecycle, the prescription gate,
pharmacist review, no automatic substitution, "stock reservation must expire automatically and be concurrency-safe"). Risk level:
**High** (prescription medicine handed to the wrong person or without review; stock locked by false orders; a home address disclosed).

## 1. Scope

A patient orders listed medicines from one verified pharmacy, for collection or delivery. A pharmacist reviews, accepts in full or in
part, or rejects. The patient confirms the price, which reserves stock for a limited time. The pharmacist hands over against a code.

**Online payment is not part of this slice.** The platform's payments, refunds and payouts are built around a professional's
appointment; paying a pharmacy needs the owner's decisions first (who is paid and when, platform fee, refund on cancellation). The
price is agreed in the app and paid to the pharmacy at handover.

Also out: substitution, courier tracking, controlled medicines, delivery fees.

## 2. Assets

| Data | Sensitivity | Why |
|---|---|---|
| Order lines (what a person is buying) | health information | it names a condition |
| Delivery address and contact number | personal data | it places a person |
| Handover code | secret of the patient | it releases the medicine |
| Reserved stock | integrity | false orders keep medicine from others |

## 3. Entry points

Patient: `POST /api/v1/pharmacy-orders`, `GET /api/v1/patients/me/pharmacy-orders`, `GET /api/v1/patients/me/pharmacy-orders/{id}`,
`POST /api/v1/pharmacy-orders/{id}/confirmation`, `POST /api/v1/pharmacy-orders/{id}/cancellation`.
Pharmacist: `GET /api/v1/pharmacies/{facilityId}/orders`, `GET /api/v1/pharmacy-orders/{id}/review`,
`POST /api/v1/pharmacy-orders/{id}/decision`, `POST /api/v1/pharmacy-orders/{id}/ready`, `POST /api/v1/pharmacy-orders/{id}/handover`.

## 4. Attackers and abuse cases

Someone ordering to another person's account or reading their order; a pharmacy reading another pharmacy's orders; ordering a
prescription medicine without a prescription; many unconfirmed or abandoned orders emptying a shelf; two orders taking the last pack;
a courier or stranger collecting; guessing the handover code; a price changed after the patient agreed; a recalled batch handed over.

## 5. Decisions

- **E1 Whose order.** An order belongs to the patient who placed it. Another patient gets `404`. No dependant ordering in this slice.
- **E2 Which pharmacy.** Only a verified pharmacist approved at that verified pharmacy sees and acts on its orders; others get `404`.
  The pharmacy never receives the patient's name; the order shows the Patient ID.
- **E3 Prescription gate.** If any line needs a prescription, the order names an open share of the patient's own prescription with that
  same pharmacy. Handover of such an order needs a dispensing recorded against that share after the order was placed (not when every prescription
  line was refused). Only one open order may use a share, so one dispensing cannot release two orders.
- **E4 Lines.** 1 to 10 lines of listed medicines, 1 to 20 packs each. No substitution: a line is accepted, reduced or refused.
- **E5 Price is fixed at acceptance** from the pharmacy's stated stock price and cannot change afterwards.
- **E6 Reservation on confirmation only.** Confirming reserves batches, earliest expiry first, for 24 hours. It is done under a lock for
  each pharmacy and medicine, so two confirmations cannot take the same pack. An expired reservation stops counting by itself (no job
  has to run). Recalled and expired batches are never reserved, and a batch recalled after reservation blocks the handover.
- **E7 Hoarding.** At most 5 open orders for each patient; an order nobody decides or confirms lapses after 48 hours.
- **E8 Handover code.** A random 6-digit code, shown only to the patient, stored encrypted so the patient can read it again. Five wrong tries lock the order's
  handover until the patient asks for a new code by cancelling and ordering again.
- **E9 Delivery.** Offered only where the pharmacy says it visits homes (`HOME_VISIT`, which pharmacies could not declare before this
  slice; whether pharmacies may deliver needs regulatory sign-off). Address and contact number are encrypted per order and shown
  only to the patient and that pharmacy while the order is open; they are not returned after it closes.
- **E10 Nothing typed is free-form** except the address (plain text, bounded). Rejection reasons are a closed set.
- **E11 Replay.** Creating an order needs an `Idempotency-Key`.
- **E12 Audit.** Every change and every pharmacist read of an order is audited with ids. No notifications are sent in this slice.

## 6. STRIDE

| Threat | Impact / likelihood | Control | Test |
|---|---|---|---|
| S: act on another person's order | High / medium | E1, E2 | another patient and another pharmacy get 404 |
| T: price or lines changed after agreement | Medium / low | E5, append-only history | no route changes them; role cannot rewrite history |
| T: prescription medicine without review | High / medium | E3 | refused without a share; handover refused without a dispensing |
| T: oversell the last pack | Medium / medium | E6 | two confirmations at once |
| T: recalled batch handed over | High / low | E6 | recall after reservation blocks handover |
| R: "I never received it" | Medium / medium | E8, E12 | handover needs the code; audit row |
| I: address or purchase disclosed | High / low | E2, E9 | encrypted at rest; absent after closing; no name |
| D: stock hoarding | Medium / medium | E6, E7 | sixth open order refused; expiry releases |
| E: guess the code | Medium / low | E8, rate limit | locked after five tries |

## 7. Accepted limits (to be decided by the owner)

- No online payment (section 1); the pharmacy takes the money at handover.
- 24-hour reservation, 48-hour lapse, 5 open orders and 6-digit code are proposals.
- Delivery is the pharmacy's own arrangement; the platform does not track the courier.
- Stock is what the pharmacy says; a reservation cannot guarantee the shelf.
- Order lines (which medicine, how many) are ids in the pharmacy's own schema, not encrypted: reservations need them.
- No notification tells either side that something changed; both look in the app or portal.
