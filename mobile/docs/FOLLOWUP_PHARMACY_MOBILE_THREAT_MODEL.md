# Mobile: follow-up and pharmacy screens — threat model

Written before the screen code (HCP-ARCH-003 section 31). It covers the phone's side of
[PHASE7A_THREAT_MODEL.md](../../docs/security/PHASE7A_THREAT_MODEL.md) (follow-up, PR #27) and
[PHASE6A_THREAT_MODEL.md](../../docs/security/PHASE6A_THREAT_MODEL.md) (dispensing). The server decides every rule; the
phone must not weaken them or leak what the server protects. Risk level: **High** (health information, a safety warning,
and a record that medicine was handed over).

## Scope

- Patient: the follow-ups asked of them, answering one, the emergency warning; sending a prescription to a pharmacy,
  seeing what was dispensed, withdrawing the share.
- Clinician: a care episode for a consultation, scheduling and cancelling follow-ups, reading and reviewing answers,
  closing the episode, the list of their follow-ups.
- Pharmacist: their pharmacies, the waiting prescriptions, opening one, recording a dispensing, turning one away.

Medicine search (added with backend slice B): the text typed can name a condition, so it lives only in the screen with keyboard
learning off; the position is asked for when the person taps, sent once and dropped; no quantity exists to show; the
person is told to confirm with the pharmacy, and old statements are marked.

Out: keeping stock, orders and payment (not phone screens or later slices). No offline copy of anything listed above.

## Assets and boundaries

Answers, questions, episode titles, review notes, medicines, doses, batch numbers and Patient IDs cross from the server
to the phone's memory and screen. The token is the only identity; no screen sends a patient, professional or
pharmacist id of the person signed in.

## Decisions

**M1 Server is the authority.** Status, "due", red flag, remaining quantity and who may act come from the server. The
phone never works them out. It hides actions that the status makes pointless, and still handles the refusal.

**M2 Nothing clinical is stored or logged.** Providers are `autoDispose`; nothing goes to disk, preferences, routes,
notifications or logs. Server error text is never shown.

**M3 Free text stays off the keyboard's memory.** Answers in words, questions, titles, notes and batch numbers turn off
autocorrect, suggestions and personalised learning, have the server's length limits and are shown with `Text` only.

**M4 Emergency warning cannot be missed.** When the server answers `showEmergencyGuidance`, the screen replaces the
form with a red warning and a button to the emergency guidance; it stays on every later opening of that follow-up. The
answer form itself also carries a short "if this is urgent, do not wait" line with the same button. The phone never
decides that something is or is not an emergency.

**M5 No clinical thresholds for the patient.** The patient's model has no threshold or red-flag field to draw.

**M6 Irreversible actions are confirmed.** Submitting answers (once only), sending a prescription (says what the
pharmacy will see: medicines, doses, prescriber, Patient ID, not the name), withdrawing, dispensing (lines listed back),
rejecting, closing an episode and cancelling a follow-up.

**M7 One intent, one request.** Buttons are disabled while busy; scheduling and dispensing keep one `Idempotency-Key`
for the same body so a retry cannot schedule or record twice.

**M8 Dispensing input is narrow.** The pharmacist types only quantity, batch number and expiry for the server's lines;
no medicine name is sent (no substitution). Quantity is digits, at most what the server says remains; batch is letters,
digits and `. / - space`; expiry cannot be past. The review confirmation is an unticked box the pharmacist must tick.

**M9 Identity.** Patients appear as their Patient ID. No name is asked for, sent or drawn on the pharmacist or
clinician side.

## STRIDE

| Threat | Control on the phone | Test |
|---|---|---|
| S: someone opens the clinician or counter screens | entry points only for a verified professional / pharmacist; server refuses others (403/404) and the screen shows a calm message | refused answer shows no data |
| T: extra or changed fields sent | request bodies built from an allow-list; contract test against OpenAPI | exact body assertions |
| R: "I never confirmed that" | confirmation step before each irreversible action | nothing sent before confirm |
| I: health data left on the phone or keyboard | M2, M3 | free-text fields have learning off |
| D: repeated taps, retry storms | M7; 429 shows the wait time | same key on retry |
| E: patient sees clinician-only fields | M5 | patient detail draws no threshold or flag |

## Accepted risks

- Screenshots and the recent-apps preview are not blocked (same as the other clinical screens); a platform-wide
  decision for the owner.
- A follow-up reaches the patient only when they open the app (the backend has an in-app notification; no SMS or push).
- A lost phone that is unlocked shows what the signed-in person may see until the session ends.
