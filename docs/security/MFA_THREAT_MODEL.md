# Multi-factor authentication for staff: threat model

Written before the code, as HCP-ARCH-003 section 31.2 requires. Requirement: privileged accounts (administrators,
officers, professionals, facility administrators) must use MFA (section 31.3, HCP-PRD-001 section 17).

## 1. The problem and the constraint

- A password alone can approve professionals, read the audit trail or grant roles. That is the highest open risk in the
  security report.
- **Staff roles are stored in our database, not in Keycloak** (decision D1). Keycloak does not know who is staff, so it
  cannot decide "MFA for staff only". The backend does know.
- Patients sign in on the mobile app. Their second factor is the phone OTP, which waits on ADR-011.

## 2. Design

| # | Decision | Reason |
|---|---|---|
| M1 | Keycloak runs a **step-up browser flow**: level 1 is password, level 2 adds a one-time code (TOTP). The five portal clients ask for level 2 by default | Portals are staff-only, so their users always need MFA; the mobile client stays at level 1 until ADR-011 |
| M2 | The access token carries the level reached in the `acr` claim (`1` or `2`) | Standard OIDC; the backend can see what happened at sign-in |
| M3 | The **backend ignores every staff role unless `acr` is at least 2**. The request still works as an ordinary user, but staff endpoints return 403 and are audited | The decision cannot rest on the client asking for level 2: a client or an attacker can leave it out. The backend is the boundary |
| M4 | The required level is configuration with a floor of 2: the application refuses to start with a lower value | A control that can be set to "off" gets set to off |
| M5 | A missing, non-numeric or malformed `acr` counts as level 0 | Deny by default |
| M6 | TOTP: 6 digits, 30 seconds, one step of clock tolerance, **a code cannot be used twice** | Replay protection |
| M7 | A user without a second factor is made to enrol one at the first level-2 sign-in (Keycloak required action) | No staff account can be left without MFA |
| M8 | The portals send `acr_values=2` when they start sign-in | So Keycloak asks for the code; M3 still holds if it is removed |

## 3. Abuse scenarios (STRIDE)

| # | Threat | STRIDE | Control | Test |
|---|---|---|---|---|
| F1 | Stolen or guessed staff password used on its own | S, E | Level 2 needs the code; the backend refuses staff roles on a level-1 token | `MfaEnforcementIT`; live Keycloak run |
| F2 | A level-1 token (for example from the mobile client) used against staff endpoints | E | M3: roles dropped, 403, audited | `MfaEnforcementIT` |
| F3 | Attacker removes `acr_values` from the sign-in link to avoid the code prompt | E | The portal clients default to level 2 in Keycloak; if it is bypassed anyway the token is level 1 and M3 applies | Live Keycloak run, `MfaEnforcementIT` |
| F4 | Forged or edited `acr` claim in a token | T | The token signature is validated first; an edited token is rejected | `JwtValidationTest` (existing), `MfaEnforcementIT` (odd values) |
| F5 | Odd `acr` values (`"2; x"`, `"abc"`, empty, negative, huge) accepted as level 2 | T | Only plain digits count; anything else is level 0 | `AuthenticationLevelTest` |
| F6 | Intercepted one-time code replayed | S | A code works once; 30-second window | Live Keycloak run (policy), realm test |
| F7 | A staff account with no second factor | E | Required action forces enrolment at the first level-2 sign-in | Live Keycloak run |
| F8 | Level 2 reached once, then a shared browser session keeps it for hours | S | Level 2 is valid for at most the SSO session (10 hours max); the access token is 5 minutes. A shorter MFA window is a tuning choice | Realm test |
| F9 | The setting lowered or removed in a deployment | E | Startup refuses a required level below 2 | `SecurityPropertiesTest` |
| F10 | Lost phone locks the staff member out; support bypass becomes a weakness | D, E | No bypass is built. Recovery is a platform administrator resetting the credential in Keycloak, which is audited there. Recovery codes are a later decision | Not testable here |

## 4. What this does not cover

- **Professionals and facility administrators in the backend.** Their portals (`provider-portal`, `facility-portal`) get
  the Keycloak step-up, but the backend does not yet refuse their actions on a level-1 token, because they are not platform
  roles. Closing that needs a rule per action. Recorded in the security report.
- **Professionals on the mobile app** and the patient phone OTP: blocked on ADR-011.
- **Admin accounts of Keycloak itself** (the master realm): protect with MFA and a network restriction at deployment.
- **Alerting** on repeated failed codes: monitoring is not built.
