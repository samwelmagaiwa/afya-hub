# Web portals: sign-in and API access, threat model

Written before the code, as HCP-ARCH-003 section 31.2 requires. Applies to the shared sign-in library
(`web/projects/shared/src/lib/auth`) and the five Angular portals. First screen built on it: the compliance
portal's audit viewer.

## 1. Assets and boundaries

- **Access tokens** (5 minutes) and **refresh tokens** (rotating, reuse revokes the session) for the signed-in staff member.
- **Audit events**, which are sensitive: they show who did what, though never medical content.
- **Boundaries:** browser to Keycloak (sign-in), browser to the API (bearer token), browser to anything else.
- **Entry points:** the redirect back from Keycloak (`code` and `state` in the URL), the API responses rendered on screen.

## 2. Design decisions

| # | Decision | Reason |
|---|---|---|
| W1 | Authorization Code flow with PKCE (S256), public client, no client secret | Policy and realm already require it; a secret cannot be kept in a browser |
| W2 | Tokens live in memory only. Never `localStorage`, `sessionStorage`, cookies or the URL | Section 24 and 31.9; a script injected into the page cannot read what is not stored |
| W3 | Only the PKCE `state` and verifier use `sessionStorage`, for the length of the redirect | They are single-use and useless without the code; tokens are not in them |
| W4 | After a reload the portal starts sign-in again; Keycloak's own session makes this one redirect | The price of W2 |
| W5 | Roles come from `GET /api/v1/users/me` (the database), never from the token or local state | Backend decision D1; a stale or edited token cannot grant a screen |
| W6 | Guards hide screens for usability only; the backend decides | Section 24 |
| W7 | The bearer token is attached only to requests for the configured API origin | A request to any other host must never carry it |
| W8 | A `401` clears the in-memory session and starts sign-in again; a `403` shows a plain message and does not retry | No loops, no leaking detail |
| W9 | All API text is rendered as text (Angular interpolation); no `innerHTML`, no `bypassSecurityTrust*` | Stored XSS defence together with the backend's `PlainText` check |
| W10 | A Content-Security-Policy limits scripts to the portal itself and connections to the API and Keycloak. In development the dev server sends it (`angular.json`, compliance portal); in production the gateway must send it, because it cannot be a meta tag (no `frame-ancestors`, and the allowed origins differ per environment) | Limits what an injected script can do or reach |
| W11 | Production builds carry no source maps | Section 31.4 |
| W12 | Configuration holds only public values: issuer, client id, API origin | No secrets in client code |

## 3. Abuse scenarios (STRIDE)

| # | Threat | STRIDE | Control | Test |
|---|---|---|---|---|
| C1 | Attacker sends a victim a link with a stolen or forged `code`/`state` (login CSRF, code injection) | S, T | PKCE verifier bound to the browser; `state` checked by the library; a mismatch ends in an error, not a session | `auth.service.spec` (state mismatch) |
| C2 | Script injected into the page steals tokens | I | Tokens only in memory (not readable from storage); CSP; text-only rendering | `auth.service.spec` (nothing written to storage), `audit-page.spec` (markup shown as text); CSP not yet checked in a browser |
| C3 | Token sent to a third-party host through an API call | I | Interceptor adds the header only for the API origin; relative and look-alike hosts get none | `auth.interceptor.spec` |
| C4 | Token or personal data ends up in the URL, logs or error reports | I | No token in URLs; the callback URL is cleaned after use; no client logging of tokens or response bodies | `auth.service.spec`, code review |
| C5 | A user edits local state or the token to see an officer screen | E | The role guard reads the server's answer; every call is checked again by the backend | `role.guard.spec`; backend `IdentityAuthorizationIT` |
| C6 | Open redirect after sign-in to an attacker's site | S | The post-login path must be a relative path in the portal; anything else is replaced by `/` | `auth.service.spec` |
| C7 | An expired or revoked session keeps showing data | E | `401` ends the session; tokens renew only through the rotating refresh token | `auth.interceptor.spec` |
| C8 | Clickjacking of the sign-in or an action | T | `frame-ancestors` must be sent as an HTTP header at the gateway (a meta tag cannot set it); recorded as a deployment item | Not testable here |
| C9 | Audit viewer used to pull the whole trail | I | Backend limits: 100 per page, role-restricted, every request audited and rate-limited | Backend tests |
| C10 | A compromised dependency (the OIDC library) | T | One maintained library (`oidc-client-ts`), pinned by the lockfile; audited with `npm audit` in CI | CI `build-test` |

## 4. Needs the deployment, not the code

- The gateway must send `Content-Security-Policy` (with `frame-ancestors 'none'`), `X-Content-Type-Options`, `Referrer-Policy`
  and HSTS for the portals. The policy used in development is in `web/angular.json` and is the starting point.
- Production `environment` values (Keycloak realm URL, API origin) are set at deployment; the file in the repository holds
  development values only.
- The backend `CORS_ALLOWED_ORIGINS` must list each portal origin exactly.
- MFA for privileged accounts is a Keycloak setting (section 31.3), still open.
- Keycloak `sslRequired: external` and HTTPS everywhere outside development.

## 5. Results

**Automated** (run in a Node 22.23 container, because the local Node 22.17 is below Angular 22's minimum):

- Shared library: 50 tests, all passing. They found two defects before release, both fixed: the role guard called
  `inject()` after an `await`, which fails in a real application, and the interceptor threw on a URL it could not parse
  instead of sending the request without the token.
- Compliance portal: 8 tests passing. All six web builds pass and `npm audit --omit=dev` reports 0 vulnerabilities.
- The production build of the compliance portal contains no source maps.

**Live run** against the dev Keycloak and a locally started backend (test user, throwaway keys, local ports only):

- Verified in a browser: an unauthenticated visit redirects to Keycloak with `response_type=code` and
  `code_challenge_method=S256`; sign-in returns to `/auth/callback`; the code exchange succeeds; the one-time code is
  removed from the address bar; no Content-Security-Policy violation appeared in the console; the browser's CORS
  preflight to the backend was accepted (the backend allowed only the portal origin).
- **Defect found and fixed:** the backend answered `401` to the signed-in user. The access token had no `sub` claim,
  because the realm file did not give the clients Keycloak's `basic` scope (which supplies it). The backend was right to
  refuse it. The realm file now lists `basic` and `acr` for every client, and `KeycloakRealmConfigTest` fails if a client
  loses `basic` (confirmed against the old file). The portal handled the refusal as designed: one sign-in, no redirect
  loop, a plain "No access" page.
- A running dev Keycloak does not re-read the realm file once the realm exists, so a stack created before this fix needs
  the scope added (or the realm recreated). It was added to the six clients of the dev realm for this run.
- After the fix, verified in the browser: `GET /api/v1/users/me` returned 200; the bootstrap platform administrator was
  shown "No access" on the audit page (administrators do not automatically see the audit trail, as designed); after a
  compliance role was given in the dev database the audit trail listed real events with only short allowlisted details;
  "Verify the chain" reported an intact chain; an invalid action filter was refused in the page without a request;
  `localStorage`, `sessionStorage` and cookies were empty and held no token; the console showed no CSP violation; and
  sign-out ended the Keycloak session and returned to the sign-in page.
- Not covered by the live run: an expired or revoked token mid-session, silent renewal, a suspended account, the
  second portal origin, and Content-Security-Policy as sent by a production gateway.
- The role for the test user was inserted directly in the dev database, so it is not in the audit trail. That is a test
  shortcut for the dev stack only; real grants go through the platform administrator's API and are audited.

## Update: second factor and roles

Staff roles apply only when the token's `acr` claim is 2 or higher (see [MFA_THREAT_MODEL.md](MFA_THREAT_MODEL.md)). The
portals now send `acr_values=2`. A portal that gets a token without the second factor shows the signed-in person
with no staff role, which the "No access" page already handles. The role list from `GET /api/v1/users/me` is the list
that applies to the current token, and the new `SUPER_ADMIN` role is part of the `Role` type.

