import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/security/app_auth_gateway.dart';
import '../core/security/session.dart';
import '../core/storage/device_id_store.dart';
import '../core/storage/language_store.dart';
import '../core/storage/token_store.dart';
import '../features/common/authentication/data/phone_sign_in_repository.dart';
import '../features/common/facility/data/facility_repository.dart';
import '../features/common/notifications/data/notification_repository.dart';
import '../features/common/payments/data/payment_repository.dart';
import '../features/common/profile/data/account_repository.dart';
import '../features/common/registration/data/registration_repository.dart';
import '../features/common/telehealth/data/agora_video_engine.dart';
import '../features/common/telehealth/data/telehealth_repository.dart';
import '../features/common/telehealth/data/video_engine.dart';
import '../features/provider/availability/data/availability_repository.dart';
import '../features/patient/appointments/data/appointment_repository.dart';
import '../features/patient/consultations/data/encounter_repository.dart';
import '../features/patient/follow_up/data/follow_up_repository.dart';
import '../features/patient/nursing_services/data/nursing_repository.dart';
import '../features/common/diagnostics/data/diagnostics_repository.dart';
import '../features/patient/pharmacy/data/pharmacy_repository.dart';
import '../features/patient/prescriptions/data/prescription_repository.dart';
import '../features/provider/earnings/data/payout_repository.dart';
import '../features/patient/provider_discovery/data/discovery_repository.dart';
import '../features/patient/provider_discovery/data/location_service.dart';
import '../shared/models/account_models.dart';
import '../shared/models/registration_models.dart';
import 'user_area.dart';

// Wiring. Tests override these with fakes; nothing below holds state that outlives the app.

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final authGatewayProvider = Provider<AuthGateway>(
  (ref) => AppAuthGateway(ref.watch(appConfigProvider), null, ref.watch(httpClientProvider)),
);

/// The time source of screens that count down (the code's life and the wait before a resend). Tests replace it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final deviceIdStoreProvider = Provider<DeviceIdStore>((ref) => SecureDeviceIdStore());

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager(gateway: ref.watch(authGatewayProvider), store: ref.watch(tokenStoreProvider));
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    httpClient: ref.watch(httpClientProvider),
    tokens: ref.watch(sessionManagerProvider),
  );
});

final phoneSignInRepositoryProvider = Provider(
  (ref) => PhoneSignInRepository(ref.watch(apiClientProvider), ref.watch(deviceIdStoreProvider)),
);
final accountRepositoryProvider = Provider((ref) => AccountRepository(ref.watch(apiClientProvider)));
final registrationRepositoryProvider = Provider((ref) => RegistrationRepository(ref.watch(apiClientProvider)));
final discoveryRepositoryProvider = Provider((ref) => DiscoveryRepository(ref.watch(apiClientProvider)));
final appointmentRepositoryProvider = Provider((ref) => AppointmentRepository(ref.watch(apiClientProvider)));
final availabilityRepositoryProvider = Provider((ref) => AvailabilityRepository(ref.watch(apiClientProvider)));
final notificationRepositoryProvider = Provider((ref) => NotificationRepository(ref.watch(apiClientProvider)));
final encounterRepositoryProvider = Provider((ref) => EncounterRepository(ref.watch(apiClientProvider)));
final nursingRepositoryProvider = Provider((ref) => NursingRepository(ref.watch(apiClientProvider)));
final facilityRepositoryProvider = Provider((ref) => FacilityRepository(ref.watch(apiClientProvider)));
final paymentRepositoryProvider = Provider((ref) => PaymentRepository(ref.watch(apiClientProvider)));
final prescriptionRepositoryProvider = Provider((ref) => PrescriptionRepository(ref.watch(apiClientProvider)));
final payoutRepositoryProvider = Provider((ref) => PayoutRepository(ref.watch(apiClientProvider)));
final followUpRepositoryProvider = Provider((ref) => FollowUpRepository(ref.watch(apiClientProvider)));
final pharmacyRepositoryProvider = Provider((ref) => PharmacyRepository(ref.watch(apiClientProvider)));
final diagnosticsRepositoryProvider = Provider((ref) => DiagnosticsRepository(ref.watch(apiClientProvider)));

final telehealthRepositoryProvider = Provider((ref) => TelehealthRepository(ref.watch(apiClientProvider)));

/// The video SDK, on phones only (docs/architecture/ADR-007-telehealth-vendor-and-token-lifecycle.md). Creating it
/// touches nothing on the device; the camera and microphone are opened by joining.
final videoEngineProvider = Provider<VideoEngine>((ref) {
  final phone =
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  if (!phone) return const UnavailableVideoEngine();
  final engine = AgoraVideoEngine();
  ref.onDispose(engine.leave);
  return engine;
});

final locationServiceProvider = Provider<LocationService>((ref) => const GeolocatorLocationService());

/// The session status as state, so screens rebuild on sign-in and sign-out.
class SessionStatusNotifier extends Notifier<SessionStatus> {
  @override
  SessionStatus build() {
    final manager = ref.watch(sessionManagerProvider);
    void listener() => state = manager.status.value;
    manager.status.addListener(listener);
    ref.onDispose(() => manager.status.removeListener(listener));
    return manager.status.value;
  }
}

final sessionStatusProvider = NotifierProvider<SessionStatusNotifier, SessionStatus>(SessionStatusNotifier.new);

/// Where the chosen language is kept between launches.
final languageStoreProvider = Provider<LanguageStore>((ref) => SecureLanguageStore());

/// The language the person chose; null follows the device and falls back to Swahili. A saved choice is loaded when
/// the app starts, and every new choice is saved. A storage failure never stops the language from changing now.
class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    _restore();
    return null;
  }

  Future<void> _restore() async {
    try {
      final saved = await ref.read(languageStoreProvider).read();
      // A choice made while this was loading wins over the saved one.
      if ((saved == 'sw' || saved == 'en') && state == null) state = Locale(saved!);
    } on Object {
      // Unreadable storage: keep following the device.
    }
  }

  void choose(Locale? locale) {
    state = locale;
    if (locale == null) return;
    ref.read(languageStoreProvider).write(locale.languageCode).catchError((Object _) {});
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(LocaleNotifier.new);

/// What the signed-in person is, as far as the server says: whether they have a patient record and whether they
/// applied as a professional. It only decides which screens are shown; the server checks every request.
class AccountContext {
  const AccountContext({required this.account, this.patient, this.professional});

  final UserAccount account;
  final PatientProfile? patient;
  final Professional? professional;

  UserArea get area => areaForAccount(
    hasPatientRecord: patient != null,
    professionalStatusKnown: professional != null,
    professionalVerified: professional?.bookable ?? false,
  );
}

final accountContextProvider = FutureProvider<AccountContext>((ref) async {
  final status = ref.watch(sessionStatusProvider);
  if (status != SessionStatus.signedIn) throw StateError('not signed in');
  final accounts = ref.watch(accountRepositoryProvider);
  final registration = ref.watch(registrationRepositoryProvider);
  final account = await accounts.account();
  final patient = await accounts.patientProfile();
  final professional = await registration.myProfessional();
  return AccountContext(account: account, patient: patient, professional: professional);
});
