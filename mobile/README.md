# mobile: the Flutter app

One Flutter application (Android and iOS) with a patient area and a provider area, organised as feature modules.
The verified role from Keycloak selects the area (`lib/app/user_area.dart`); the backend enforces every permission.

Layout (HCP-UX-004 section 22):

    lib/
      main.dart
      app/        app shell, role-based area selection
      core/       config, network, security, routing, storage, errors
      shared/     design system, widgets, models, services
      features/
        common/   authentication, registration, profile, notifications, payments, telehealth
        patient/  provider_discovery, facility_discovery, pharmacy_discovery, appointments, consultations,
                  nursing_services, laboratory, radiology, prescriptions, followup
        provider/ professional_onboarding, credential_verification, availability, appointments, encounters,
                  clinical_documentation, prescriptions, service_requests, earnings
      l10n/       Swahili (default) and English

Build and test:

    flutter pub get
    flutter analyze
    flutter test

Security notes (see HCP-ARCH-003 section 31.9): tokens only in Android Keystore / iOS Keychain through a secure-storage package,
TLS validation never disabled, no secrets in the app. The Android manifest already disables backups and cleartext traffic.
Generated with Flutter 3.44.1 / Dart 3.12.1.

## Running with mock data (no backend)

To use or look at the whole app with no server and no Keycloak:

    flutter run --dart-define=USE_MOCK_DATA=true

Add `--dart-define=MOCK_ROLE=professional` (or `both`) for the provider area, `MOCK_ROLE=new` for a new account (role chooser, registration forms) and `--dart-define=MOCK_SIGNED_OUT=true` to
start at the welcome screen. The data is invented and kept in memory (`lib/dev/mock_backend.dart`); a booking or a recorded
consultation changes it until the app restarts. The flag is ignored in release builds, where the mock code is compiled out.

## Running against a backend

The app reads its configuration at build time. Nothing about an environment is in the code. Copy
`config/env.example.json` to `config/env.json` (git-ignored) and fill in the values, then:

    flutter run --dart-define-from-file=config/env.json

| Key | Meaning |
|---|---|
| `API_BASE_URL` | Origin of the API (no path). The bearer token is only ever sent to this origin. |
| `KEYCLOAK_ISSUER` | Realm URL, for example `https://<host>/realms/afya`. |
| `KEYCLOAK_CLIENT_ID` | Public client, default `afya-mobile` (Authorization Code + PKCE). |
| `OAUTH_REDIRECT_URL` | Default `tz.healthcare.afya_hub:/oauthredirect`. It must be a valid redirect URI of the Keycloak client, and its scheme must match `appAuthRedirectScheme` (Android `build.gradle.kts`, override with `-PoauthRedirectScheme=...`) and `CFBundleURLTypes` (iOS `Info.plist`). |
| `PRIVACY_NOTICE_VERSION` | Must equal the backend's `PRIVACY_NOTICE_VERSION` (the API does not expose it). |
| `ALLOW_INSECURE_HTTP` | `true` only for a local backend; ignored in release builds. |

Without these the app starts, shows a calm "not configured" message and makes no network call.

## What is wired and what is layout only

`docs/ui-screen-inventory.md` lists every design, the screen that mirrors it, and whether it talks to the backend.
Screens whose feature has no backend yet (payments, pharmacy, telehealth, lab and imaging, chat, queue) are drawn from
the designs inside `PreviewScaffold`: they show a "not available yet" banner, are inert, hold no data and make no
network calls.

## Security rules in this app

- Tokens live only in the platform secure store (`flutter_secure_storage`); the access token is also kept in memory.
- Nothing is logged: no tokens, names, identifiers or health information. Errors are mapped to translated sentences;
  the server's own text is never shown.
- Server text is always drawn with `Text`, never as HTML. Clinical content is loaded when a screen opens and dropped
  when it closes; it is not cached on disk.
- The app never sends a patient, professional or facility id where the server decides it, and sends an
  `Idempotency-Key` on every write that needs one. A retry after a failure reuses the key.
- Failed requests are not repeated automatically (Riverpod's automatic retry is switched off in `main.dart`).
- Android release builds set `FLAG_SECURE` (no screenshots or recent-apps preview) and forbid cleartext traffic.
- Sign-in happens on the Keycloak page. The app never collects a password or a one-time code.
