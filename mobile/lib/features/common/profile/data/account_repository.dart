import '../../../../core/errors/api_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/account_models.dart';
import '../../../../shared/models/api_enums.dart';

/// The signed-in person's account, patient record, consents and dependants.
class AccountRepository {
  AccountRepository(this._api);
  final ApiClient _api;

  /// The first call after a sign-in creates the account with no roles.
  Future<UserAccount> account() => _api.getObject('/api/v1/users/me', UserAccount.fromJson);

  /// Null when the person has not registered as a patient (404).
  Future<PatientProfile?> patientProfile() async {
    try {
      return await _api.getObject('/api/v1/patients/me', PatientProfile.fromJson);
    } on ApiFailure catch (e) {
      if (e.kind == FailureKind.notFound) return null;
      rethrow;
    }
  }

  /// `dateOfBirth` is `yyyy-MM-dd`. The server decides the patient id; nothing identifying is sent besides what
  /// the person typed.
  Future<PatientProfile> registerPatient({
    required String legalName,
    required String dateOfBirth,
    required String phone,
    required String preferredLanguage,
    required String privacyNoticeVersion,
  }) {
    return _api.postObject(
      '/api/v1/patients/me',
      PatientProfile.fromJson,
      body: {
        'legalName': legalName,
        'dateOfBirth': dateOfBirth,
        'phone': phone,
        'preferredLanguage': preferredLanguage,
        'privacyNoticeVersion': privacyNoticeVersion,
      },
    );
  }

  /// Audited on the server. Call only when the person asks to see it.
  Future<PatientIdentity> identity() => _api.getObject('/api/v1/patients/me/identity', PatientIdentity.fromJson);

  /// A dependant's name and date of birth. Audited on the server; call only when the person asks to see it.
  Future<DependantIdentity> dependantIdentity(String dependantId) =>
      _api.getObject('/api/v1/patients/me/dependants/$dependantId/identity', DependantIdentity.fromJson);

  Future<List<Consent>> consents() => _api.getList('/api/v1/patients/me/consents', Consent.fromJson);

  Future<List<Consent>> setConsent({required ConsentPurpose purpose, required bool granted, String? noticeVersion}) {
    return _api.postList(
      '/api/v1/patients/me/consents',
      Consent.fromJson,
      body: {
        'purpose': purpose.wire,
        'granted': granted,
        if (granted && noticeVersion != null) 'noticeVersion': noticeVersion,
      },
    );
  }

  Future<List<Dependant>> dependants() => _api.getList('/api/v1/patients/me/dependants', Dependant.fromJson);

  Future<Dependant> addDependant({
    required String legalName,
    required String dateOfBirth,
    required Relationship relationship,
    required String idempotencyKey,
  }) {
    return _api.postObject(
      '/api/v1/patients/me/dependants',
      Dependant.fromJson,
      body: {'legalName': legalName, 'dateOfBirth': dateOfBirth, 'relationship': relationship.wire},
      idempotencyKey: idempotencyKey,
    );
  }

  Future<Dependant> removeDependant(String id) =>
      _api.deleteObject('/api/v1/patients/me/dependants/$id', Dependant.fromJson);

  /// Public: works without a token and while the rest of the platform is down.
  Future<EmergencyGuidance> emergencyGuidance(String language) => _api.getPublicObject(
    '/api/v1/public/emergency-guidance',
    EmergencyGuidance.fromJson,
    query: {'lang': language == 'en' ? 'en' : 'sw'},
  );
}
