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
