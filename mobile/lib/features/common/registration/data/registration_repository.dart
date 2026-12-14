import '../../../../core/errors/api_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/registration_models.dart';

/// Professional and facility registration.
class RegistrationRepository {
  RegistrationRepository(this._api);
  final ApiClient _api;

  /// Step 1: the server asks the regulator. Today it always answers "manual verification".
  Future<RegistryLookup> lookupRegistration({
    required Profession profession,
    required Jurisdiction jurisdiction,
    required String registrationNumber,
  }) {
    return _api.postObject(
      '/api/v1/professional-registry/lookups',
      RegistryLookup.fromJson,
      body: {
        'profession': profession.wire,
        'jurisdiction': jurisdiction.wire,
        'registrationNumber': registrationNumber,
      },
    );
  }

  /// Step 2. Status and authority are decided by the server, never sent.
  Future<Professional> submitApplication({
    required String lookupId,
    required String displayName,
    String? qualificationSummary,
  }) {
    return _api.postObject(
      '/api/v1/professionals/submissions',
      Professional.fromJson,
      body: {
        'lookupId': lookupId,
        'displayName': displayName,
        if (qualificationSummary != null && qualificationSummary.isNotEmpty)
          'qualificationSummary': qualificationSummary,
      },
    );
  }

  /// Null when the person has not applied (404).
  Future<Professional?> myProfessional() async {
    try {
      return await _api.getObject('/api/v1/professionals/me', Professional.fromJson);
    } on ApiFailure catch (e) {
      if (e.kind == FailureKind.notFound) return null;
      rethrow;
    }
  }

  Future<Professional> resubmit({String? qualificationSummary}) {
    return _api.postObject(
      '/api/v1/professionals/me/resubmission',
      Professional.fromJson,
      body: {if (qualificationSummary != null && qualificationSummary.isNotEmpty) 'qualificationSummary': qualificationSummary},
    );
  }

  Future<List<Facility>> myFacilities() => _api.getList('/api/v1/facilities/mine', Facility.fromJson);

  Future<Facility> registerFacility({
    required String legalName,
    String? tradingName,
    required FacilityType facilityType,
    required Jurisdiction jurisdiction,
    String? hfrIdentifier,
    required String addressText,
    required double latitude,
    required double longitude,
    required String licenceAuthority,
    required String licenceType,
    required String licenceNumber,
    required String licenceValidTo,
    required String idempotencyKey,
  }) {
    return _api.postObject(
      '/api/v1/facilities',
      Facility.fromJson,
      idempotencyKey: idempotencyKey,
      body: {
        'legalName': legalName,
        if (tradingName != null && tradingName.isNotEmpty) 'tradingName': tradingName,
        'facilityType': facilityType.wire,
        'jurisdiction': jurisdiction.wire,
        if (hfrIdentifier != null && hfrIdentifier.isNotEmpty) 'hfrIdentifier': hfrIdentifier,
        'addressText': addressText,
        'latitude': latitude,
        'longitude': longitude,
        'licence': {
          'authority': licenceAuthority,
          'licenceType': licenceType,
          'licenceNumber': licenceNumber,
          'validTo': licenceValidTo,
        },
      },
    );
  }
}
