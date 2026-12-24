# Phone-number and SMS-code sign-in (mobile side)

Written before the code. The backend side is `docs/security/OTP_LOGIN_THREAT_MODEL.md` (merged in pull request 28); this
note covers only what the app does and must not do.

## Flow

1. The person types a Tanzanian mobile number. The app checks it **before any call** (9 digits after +255, first digit 6 or 7;
   `+255…`, `255…` and `0…` are accepted and turned into `+255XXXXXXXXX`). Letters, short, long and other-prefix numbers show
   an inline message and nothing is sent.
2. `POST /api/v1/auth/otp/challenges` (no token) with `{phoneNumber, deviceId}`. The answer holds a challenge id, how long the
   code is valid and when a new one may be asked for.
3. The person types the 6-digit code. The app posts it to **Keycloak's token endpoint** (`grant_type=password`, `otp_challenge`,
   `otp_code`, `client_id=afya-mobile`), not to our API. The tokens are stored exactly as in the browser (PKCE) sign-in.
4. Professionals and staff keep the browser sign-in (second tab, "Afya Hub ID").

## Rules for the app

| # | Rule | Where |
|---|---|---|
| M1 | The number is validated on the device first; the server stays the authority. | `PhoneNumber` |
| M2 | The device id is random (`Random.secure`), made once per install, kept in secure storage, never derived from hardware ids. If storage fails a per-run id is used. | `SecureDeviceIdStore` |
| M3 | The code and the number are never logged, never put in a URL, never kept after the screen closes (controllers are disposed). The code goes only in a POST body over TLS. | `AppAuthGateway.signInWithCode` |
| M4 | The token endpoint is built from the configured issuer, so a plain-http issuer is refused unless the debug-only insecure flag is on. | `AppConfig.isConfigured` |
| M5 | Every failure of the code step is one message ("not right, or it has expired"). The app never says which part was wrong, in step with the server. After 5 wrong codes on one challenge the app stops sending and asks for a new code. | OTP screen |
| M6 | A 429 shows one generic "try again later" with the wait from `Retry-After`; it does not say which limit tripped. | `failureMessage`, OTP screen |
| M7 | Buttons are disabled while a call is running, so a double tap cannot send twice. | both screens |
| M8 | Tokens are stored by `SessionManager` through the same path as the browser sign-in (secure storage only). | `SessionManager.signInWithCode` |
| M9 | Server text is never shown; only translated messages. | `failureMessage` |

## Not covered

SMS auto-fill (needs a platform SMS API and its permission review); SIM-swap and number-recycling risk (an SMS code proves the
number now, not the person); screenshot blocking (FLAG_SECURE) is not set anywhere in the app; a real SMS provider, a physical
phone and an iOS build. The automated tests use fakes; one manual run on an Android emulator against the real backend and
Keycloak passed on 2026-12-24.
