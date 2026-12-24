# Phone-number and OTP login: security report

Date: 2026-12-24. Threat model: [OTP_LOGIN_THREAT_MODEL.md](OTP_LOGIN_THREAT_MODEL.md). Status labels: **Verified** (a test or check was run and
passed), **Written, not run** (code and tests exist but could not be run), **Not implemented**, **Blocked**.

## What was built

Backend (identity module): `POST /api/v1/auth/otp/challenges` (public), `POST /api/v1/internal/auth/otp/verify` (Keycloak only, shared key),
migration `V23__otp_login.sql`, `OtpLoginService`, an SMS port with a sandbox sender and a refusing stand-in, an hourly clean-up job.
Keycloak: an authenticator `afya-phone-otp-direct-grant` (source in `infrastructure/keycloak/phone-otp`, built by its Dockerfile), a one-step
direct-grant flow in the realm file, bound to the `afya-mobile` client only. Mobile screens: separate branch `claude/mobile-otp-login` (not part of this report).

## Status by control

| # | Control | Status |
|---|---|---|
| O1 | Code: 6 digits, `SecureRandom`, 5 minutes, one use, stored only as a keyed hash | **Verified** (`OtpChallengeIT`, `OtpVerifyIT`) |
| O2 | 5 wrong codes lock a challenge; 10 an hour block a number; a row lock makes parallel guesses take turns | **Verified** (`OtpVerifyIT`) |
| O3 | Limits per number, device, source, platform daily cap, route limit | **Verified** (`OtpChallengeIT`, `OtpDailyCapIT`, `OtpLimitsIT`) |
| O4 | Same answer for every well-formed number; one answer for every verify failure | **Verified** (`OtpChallengeIT`, `OtpVerifyIT`, `OtpKeycloakIT`) |
| O5 | Number normalised, encrypted, masked in audit; rows removed after 24 h | Normalisation, encryption and masking **Verified**. The 24-hour removal job is **implemented but not tested** |
| O6 | Internal route needs the key (constant-time compare), 404 when no key, audited refusals | **Verified** (`OtpInternalSecurityIT`, `OtpInternalOffIT`) |
| O7 | Only accounts with the `patient` role and no staff role, and not disabled, can sign in by phone | **Verified** against a real Keycloak (`OtpKeycloakIT`: `professional` role and disabled account refused). The other staff roles share that code path and were not each tried |
| O8 | Direct grant only for `afya-mobile`, bound to the code-only flow; portals have none | **Verified** (`KeycloakRealmConfigTest`, `OtpKeycloakIT`) |
| O9 | SMS behind a port; sandbox off by default; no sender means no code | **Verified** (`OtpSandboxOffIT`) |
| O10 | Audit rows for outcomes, no code and no full number | **Verified** for send, refusal, success, failure and wrong key (`OtpChallengeIT`, `OtpVerifyIT`, `OtpInternalSecurityIT`) |
| O11 | TLS between app, Keycloak and API | **Not implemented here**: deployment setting (the dev stack is plain HTTP on localhost) |
| O12 | A number reaches an account by its username only; `patient` role granted at creation | Sign-in and repeat sign-in **Verified** (`OtpKeycloakIT`) |
| O13 | Names and email not required; number editable by an administrator only | Realm content **Verified** (`KeycloakRealmConfigTest`); a user trying to edit the number was not tried |
| - | Module database role can run sign-in but not wipe it; other modules cannot read it | **Verified** (`DatabaseRoleIsolationTest`) |

## Tests run

`./mvnw -o verify` on 2026-12-24: 624 tests, 1 failure. The failure was `AccessMatrixDocumentTest` comparing a CRLF working copy
(Git `core.autocrlf` on Windows) with generated LF text; the file's content is unchanged and the test passed when rerun on an LF copy.
The failure stopped the build before packaging, so `verify -DskipTests` was run afterwards and passed. CI checks out LF.

**Emulator run, 2026-12-24** (debug build of the app, this backend and the Compose Keycloak image in separate throwaway
containers, sandbox SMS): a short number was refused on the device; a code was requested; a wrong code was refused with the
single message; the right code signed in a new account and the challenge became `USED`; patient registration with that token
returned a Patient ID. It showed that containers on this machine could not resolve `host.docker.internal`, so the development
overlay now maps it for Keycloak. Two usability points are open: the registration form does not pre-fill the verified number,
and it accepts only the `+255` form.

Not run: a physical phone, an iOS build, a release build, TLS between the parts, a real SMS provider, trivy, semgrep and ZAP.

## Known risks and limits

- **No real SMS provider.** Outside development, requesting a code answers `503`. A provider adapter is the next piece; it needs timeouts, an
  allow-listed host, delivery receipts and a spend alert (HCP-ARCH-003 section 31).
- **SIM swap and number recycling.** A code proves the person holds the number now, not who they are.
- **Source address.** The API sees the proxy's address unless forwarded headers are configured; the per-source limit is only as good as that.
- **The provider call is made inside the database transaction** (like payouts). A slow provider holds a connection and the number's lock for the timeout.
- **The device id is client-chosen**, so it is a rate-limit key only.
- **The internal route** must not be published by the gateway; the key is the only protection if it is.
- **A shape error on the verify route (`400`) comes before the key check**, so a caller without the key can learn the route's body format.
- The authenticator holds the internal key in an environment variable in the Keycloak container.
- Keycloak's own brute-force lock is not relied on for this flow; the limits here are the control.
- **Names and email are now optional for every account in the realm**, staff included. Staff accounts are created by an administrator.
- **An existing dev realm is not updated by a restart.** The flow, client binding and user profile need a fresh import or manual changes.
- The authenticator uses a Keycloak internal SPI (the server warns about it at start), so a Keycloak upgrade needs `OtpKeycloakIT` rerun.
- **Anyone who knows a number can use up its limits** and delay that person's sign-in for an hour.
