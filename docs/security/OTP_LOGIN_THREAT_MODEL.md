# Phone-number and OTP login: threat model

Written before the code, as HCP-ARCH-003 section 31 requires. Settles ADR-011 for patient login. Status: design, 2026-12-23.

## Scope

A patient signs in, or signs up, with a Tanzanian mobile number and a one-time code sent by SMS. Professionals and staff do not use
this route: they keep the browser sign-in (Authorization Code with PKCE) with a second factor.

Out of scope: a real SMS provider (a port and a sandbox sender are built; the provider is chosen later), email login, password
recovery, the browser sign-in itself.

## The flow

1. The app checks the number (9 digits after +255, starting 6 or 7) and calls `POST /api/v1/auth/otp/challenges` with the number
   and a random per-install device id. The backend applies limits, makes a 6-digit code, stores only a keyed hash of it, sends it
   through the SMS port and returns a challenge id and two times (valid for, resend after). The answer is the same for every
   well-formed number.
2. The patient types the code. The app asks Keycloak's token endpoint for tokens (a direct grant) with `otp_challenge` and `otp_code`.
   The `afya-mobile` client is bound to a flow of one step, our authenticator `afya-phone-otp-direct-grant`; it has no password step.
3. That authenticator checks the code by calling the backend's internal verify route (a shared secret in a header, a private network
   path). The backend checks it atomically and returns the number only on success. The authenticator then finds (by username, the number's digits) or creates the Keycloak user
   for that number (new users get the default `patient` role), refuses any account that holds another role, and issues the normal
   tokens. Refresh, logout and expiry are Keycloak's, unchanged. The backend still validates every token as before.

Why this shape: Keycloak stays the only issuer of tokens and owner of sessions (HCP-ARCH-003 23.1). The code state, the limits and
the audit trail live in our database, where an atomic check, an audit row and a test are straightforward.

## Decisions

| # | Decision |
|---|---|
| O1 | **Code.** 6 digits from `SecureRandom`, valid 5 minutes, one use. Stored only as `HMAC` (the existing field-cipher blind index) of challenge id and code, never in clear. A wrong code never reveals which part was wrong. |
| O2 | **Attempts.** At most 5 wrong codes per challenge, then it is dead. At most 10 wrong codes per number per hour, then that number cannot get or check codes for an hour. A used or expired challenge never verifies again. Verification is one conditional `UPDATE`, so two parallel guesses cannot both pass. |
| O3 | **Sending limits (SMS cost and pumping).** Per number: 60 seconds between codes, 3 an hour, 10 a day. Per device id: 5 an hour. Per source address: 20 an hour. A platform-wide daily cap (default 5,000) after which no code is sent and an audit row is written. A new code kills the previous one for that number. Limits are counted in the database and are not reset by restarting. |
| O4 | **No enumeration.** Asking for a code gives the same answer and the same wording for any valid-format number, registered or not. A verify failure is one generic answer for wrong, expired, used and unknown. Limit answers (`429`) do not say which limit tripped. |
| O5 | **The number.** Normalised to `+255XXXXXXXXX`, stored encrypted (field cipher) with a blind index, masked in every answer and audit row (`255*****678`). Never logged. The challenge row is deleted after 24 hours. |
| O6 | **Internal verify route.** Under `/api/v1/internal/auth/otp`, needs the `X-Afya-Internal-Key` header equal (constant-time) to a secret of at least 32 characters from the environment. With no secret configured the route answers `404`. It is for Keycloak only; the gateway must not publish `/api/v1/internal/**` and the deployment notes say so. A wrong or missing key is audited and answered `401`. |
| O7 | **Who may use it.** The grant refuses an account that has any realm role other than `patient`, or that is disabled. Professionals and staff therefore cannot be reached by guessing codes: they need the browser flow and a second factor. |
| O12 | **Which account a number reaches.** The username (the number's digits) is the only lookup: it is unique and a person cannot change or register it, whereas an attribute could be pointed at someone else's number. The `patient` role is granted explicitly when the account is created. |
| O13 | **User profile.** First name, last name and email are not required (a phone-only patient has none, and requiring them stops the sign-in). `phoneNumber` is editable by an administrator only. |
| O8 | **Client.** Only the `afya-mobile` client has the direct grant on, and it is bound to the phone-code flow alone, so a password sent to it is never checked. The five portal clients keep it off; `KeycloakRealmConfigTest` fails if any other client turns it on or if the flow gains another step. |
| O9 | **SMS delivery.** Behind a port (`SmsSender`). The sandbox sender writes the message to a table and exists only when `afya.auth.otp.sandbox-sms.enabled=true` (off by default, like the payment sandbox). A real provider is an adapter added later, with timeouts, allow-listed host and no body logging. |
| O10 | **Audit.** Code requested, code sent, request refused by a limit (reason not shown to the caller, shown in audit), verify success, verify failure, challenge locked, number blocked, daily cap reached, internal key refused. No code and no full number in any row. |
| O11 | **Transport.** The app talks to the API and to Keycloak over TLS only. The code is sent to the token endpoint in a POST body, never in a URL. |

## Abuse scenarios and the test that proves each

| # | Scenario | Control | Test |
|---|---|---|---|
| T1 | Guess the 6-digit code | O2 | `OtpVerifyIT.fiveWrongCodesKillTheChallenge`, `tenWrongCodesBlockTheNumber`, `parallelGuessesCannotBothPass` |
| T2 | Reuse, replay or use an expired code | O1 | `OtpVerifyIT.aCodeWorksOnce`, `anExpiredCodeFails`, `aNewCodeKillsTheOldOne` |
| T3 | Pump SMS to run up cost or harass a number | O3 | `OtpChallengeIT.sendingLimitsHold` (cooldown, hour, day, device, source, daily cap) |
| T4 | Find out who has an account | O4 | `OtpChallengeIT.everyWellFormedNumberGetsTheSameAnswer`, `OtpVerifyIT.allFailuresLookTheSame` |
| T5 | Bad or hostile input (letters, other countries, long strings, injection, wrong types) | O5 | `OtpChallengeIT.badInputIsRefused` |
| T6 | The number or the code leaks (answers, audit, database, logs) | O1, O5, O10 | `OtpChallengeIT.nothingSecretIsStoredOrShown` |
| T7 | Call the internal verify route without the key, with a wrong key, or when it is off | O6 | `OtpInternalSecurityIT` |
| T8 | A staff or professional account is taken over through a guessed code | O7 | Grant test against a real Keycloak (see below) |
| T9 | Another client uses the grant | O8 | Grant test against a real Keycloak |
| T10 | The database role rewrites or deletes history it should not | O10 | `DatabaseRoleIsolationTest` (extended) |
| T11 | Flooding the public route | O3 | `OtpLimitsIT` (route limit with the limiter on) |
| T12 | Sandbox sender on by mistake | O9 | `OtpSandboxOffIT`: no sender, no code, a clear `422`/`503` |

Grant tests (T8, T9, a full sign-in, refresh, wrong code, reused code) run against a throwaway Keycloak container started for the
test, not against any shared environment. Their result is recorded in the security report, and the status says so if they could not
be run.

## Not covered

A real SMS provider and its delivery receipts; SIM-swap and number-recycling risk (an SMS code proves possession of the number now,
not of the person; the Patient ID and later steps do not rely on it alone, and a note about it goes in the user guide); device
attestation (the device id is only a rate-limit key and can be faked, so it is never the only limit); trivy, semgrep and ZAP;
high availability of Keycloak.
