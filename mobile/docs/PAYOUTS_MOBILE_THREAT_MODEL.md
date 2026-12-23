# Mobile: earnings and payouts screens — threat model

Written before the code (HCP-ARCH-003 section 31). It covers only the phone's side of backend Phase 5 slice C
([PHASE5C_THREAT_MODEL.md](../../docs/security/PHASE5C_THREAT_MODEL.md), PR #25). The server decides every rule
(balance, hold, limits, four-eyes approval, 48 hour wait); the phone must not weaken them and must not leak what the
server protects. Risk level: **High** (the screens move money to a number a person types).

## Scope

In: a "Earnings and payouts" area for a verified professional: the balance (`GET /payouts/balance`), the payout number
(`GET`/`PUT /payouts/account`, `DELETE /payouts/account/pending`), asking for a payout (`POST /payouts`), the history
(`GET /payouts`) and withdrawing a request (`POST /payouts/{id}/cancel`).

Out: staff review and approval (admin tools, not on the phone), bank accounts, tax, statements for professionals.

## Decisions

**P1 Server is the authority.** The phone shows amounts exactly as sent (whole shillings, integers) and never adds,
subtracts or converts them. Minimum, maximum and available come from `GET /payouts/balance`; the phone only uses them to
stop an obviously bad request before it is sent. The request body is exactly `{"amount": <int>}`; the payout number
request body is exactly `{"phoneNumber": "<text>"}`. The professional id, destination and state are never sent.

**P2 The payout number is a secret in transit and on screen.** The full number exists only in the text field while it is
typed and in the single `PUT`. The field turns off suggestions, autocorrect and personalised keyboard learning, is cleared
once the request is sent, is never logged, stored, put in a route, a snackbar or an error, and is never read back: the
server returns only the masked form (`255*****678`), and that is all that is ever drawn.

**P3 A typo must not send money to a stranger.** Before the `PUT` the phone checks the shape (Tanzanian mobile,
`+255`, `255` or `0` then 6 or 7 and eight digits, spaces and hyphens ignored; the server checks again) and shows the number
back for the person to confirm, with the plain-words warning that the number becomes active after 48 hours and can be
cancelled until then. A rejected number shows one calm sentence; the phone does not say whether another person uses it
(the server answers the same either way and the phone keeps it that way).

**P4 A hijacked session must be visible.** A change that is waiting is shown on the earnings screen with the masked number,
the date it becomes active and a "Cancel this change" button, not hidden in a sub-menu. The phone offers no way around the
wait. Step-up authentication for this change is a backend item (tracked there); until then this is a stated residual risk.

**P5 One request, one money movement.** `POST /payouts` carries an `Idempotency-Key`. One key stands for one amount: the
same amount retried after a dropped connection reuses the key, another amount gets a new key (the server answers `422` to
the same key with another amount). The button is disabled while the request is in flight. After the first answer the key
is dropped. A second open payout is refused by the server (`422`) and by the phone, which hides the form while
`payoutOpen` is true.

**P6 Confirm before sending.** Asking for a payout shows a confirmation with the amount, the masked destination and the
sentence that two members of staff must approve it before anything is sent. Nothing is sent before the person confirms.

**P7 Amount input is strict.** Digits only; thousands separators and spaces are stripped; a decimal point, a minus sign,
letters or an empty field are refused on the phone and never sent; the value is checked against the server's minimum,
maximum and available amount.

**P8 No server text and no detail in failures.** Failures use the shared `failureMessage` (translated, generic); `403`,
`422` and `429` have their own plain sentences ("not allowed for your account now", "cannot be done now", "try again in
N seconds"). Raw response bodies, request bodies and numbers are not logged.

**P9 Nothing financial on disk.** The balance, history and number state live in auto-disposed Riverpod providers in
memory only and are re-read from the server; nothing is cached to files or preferences. The existing sign-out clears the
session; the providers are re-created for the next sign-in.

**P10 Access.** The area is reached only from the provider area. The server still enforces verified-and-current (`403`
otherwise); the phone shows that answer as a sentence, not as an empty screen.

**P11 Honest labels.** Statuses follow the API (`REQUESTED`, `REVIEWED`, `APPROVED`, `SUBMITTED`, `SUCCEEDED`, `FAILED`,
`REJECTED`, `CANCELLED`); an unknown value is shown as "in progress", never as paid. Only `SUCCEEDED` is drawn as paid.
Cancelling is offered only for `REQUESTED` and `REVIEWED`.

## Abuse scenarios and the test that proves each

| # | Scenario | Decision | Test |
|---|---|---|---|
| M1 | Amount below the minimum, above the maximum or above available, zero, negative, fractional, letters: nothing is sent | P1, P7 | `payouts_test`: hostile amounts |
| M2 | Number with wrong shape (letters, `0812…`, too short, too long, `++`) is refused and nothing is sent | P3 | `payouts_test`: bad numbers |
| M3 | The request bodies contain only the allowed field; the contract check passes (path, method, key) | P1, P5 | `payouts_test`, `FakeBackend` contract check |
| M4 | Double tap or retry sends one money request; same amount reuses the key, another amount uses a new key | P5 | `payouts_test`: idempotency |
| M5 | The full number is not shown after saving; only the masked value from the server is drawn | P2 | `payouts_test`: masked only |
| M6 | A waiting change is shown with its date and can be cancelled | P4 | `payouts_test`: pending change |
| M7 | A payout is not sent before the confirmation; cancel works only for open states; an unknown status never reads as paid | P6, P11 | `payouts_test` |
| M8 | `403`, `422`, `429` and `500` show translated generic sentences, never server text | P8 | `payouts_test`: failures |
| M9 | The form is hidden while a payout is open; no payout number set means the screen asks for one first | P5, P3 | `payouts_test` |
| M10 | The screens fit a 360 dp phone at large text | — | `payouts_test`: layout |

## Residual risks (stated, not hidden)

- Step-up authentication when changing the destination is not available at the API yet (backend item).
- The balance is visible in the Android recent-apps thumbnail like any other screen of the app; the app does not set
  `FLAG_SECURE` anywhere today. Adding it is an app-wide decision, not made here.
- A number the person types correctly but that belongs to someone else (a wrong but valid number) cannot be detected;
  the 48 hour wait, the cancel button and the two-person approval are the controls.
- The payout screens depend on PR #25, which is not merged yet. If its contract changes, the contract check in the tests
  (it reads `docs/api/openapi-v1.yaml`) is what will fail.
