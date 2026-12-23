import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/facility_models.dart';
import '../../../../shared/models/registration_models.dart';

/// Looking after a facility: its details, licences, services, branches, staff requests and history. The server
/// decides who may do what (members read; owners and administrators change) and answers `404` to everyone else, so
/// the app never learns whether a facility it may not see exists.
class FacilityRepository {
  FacilityRepository(this._api);
  final ApiClient _api;

  String _base(String facilityId) => '/api/v1/facilities/$facilityId';

  Future<Facility> get(String facilityId) => _api.getObject(_base(facilityId), Facility.fromJson);

  /// Verified facilities only. [query] is 3 to 60 characters; the server refuses anything else.
  Future<List<FacilitySummary>> search(String query, {FacilityType? type}) => _api.getList(
    '/api/v1/facilities/search',
    FacilitySummary.fromJson,
    query: {'q': query, 'type': type?.wire, 'size': '20'},
  );

  /// A professional asks to work at a verified facility. An administrator of that facility decides.
  Future<Affiliation> requestAffiliation(
    String facilityId, {
    required String roleAtFacility,
    String? department,
    required String startDate,
    required WorkArrangement workArrangement,
    required bool current,
    String? endDate,
  }) {
    if (!WorkArrangement.sendable.contains(workArrangement)) {
      throw ArgumentError.value(workArrangement, 'workArrangement', 'not a value that can be sent');
    }
    return _api.postObject(
      '${_base(facilityId)}/affiliations',
      Affiliation.fromJson,
      body: {
        'roleAtFacility': roleAtFacility,
        if (department != null && department.isNotEmpty) 'department': department,
        'startDate': startDate,
        'workArrangement': workArrangement.wire,
        'current': current,
        if (!current && endDate != null) 'endDate': endDate,
      },
    );
  }

  /// Administrators only. Pending requests unless another [status] is asked for.
  Future<List<Affiliation>> affiliations(String facilityId, {AffiliationStatus? status}) =>
      _api.getList('${_base(facilityId)}/affiliations', Affiliation.fromJson, query: {'status': status?.wire});

  Future<Affiliation> decide(String facilityId, String affiliationId, {required bool approve}) => _api.postObject(
    '${_base(facilityId)}/affiliations/$affiliationId/decision',
    Affiliation.fromJson,
    body: {'decision': approve ? 'APPROVE' : 'REJECT'},
  );

  Future<List<ServiceOffer>> services(String facilityId) =>
      _api.getList('${_base(facilityId)}/services', ServiceOffer.fromJson);

  /// Replaces the whole list: one entry per family, an empty list clears it.
  Future<List<ServiceOffer>> replaceServices(String facilityId, List<ServiceOffer> offers) => _api.putList(
    '${_base(facilityId)}/services',
    ServiceOffer.fromJson,
    body: {
      'services': [for (final o in offers) o.toJson()],
    },
  );

  /// Submitted for review; it counts only after an officer verifies it.
  Future<Licence> addLicence(
    String facilityId, {
    required String authority,
    required String licenceType,
    required String licenceNumber,
    required String validTo,
  }) => _api.postObject(
    '${_base(facilityId)}/licences',
    Licence.fromJson,
    body: {'authority': authority, 'licenceType': licenceType, 'licenceNumber': licenceNumber, 'validTo': validTo},
  );

  /// Only what is passed is sent. An empty [tradingName] clears it; an empty [operatingHours] clears the hours.
  Future<Facility> updateProfile(
    String facilityId, {
    String? tradingName,
    String? addressText,
    List<OperatingHours>? operatingHours,
  }) => _api.patchObject(
    '${_base(facilityId)}/profile',
    Facility.fromJson,
    body: {
      'tradingName': ?tradingName,
      'addressText': ?addressText,
      if (operatingHours != null) 'operatingHours': [for (final h in operatingHours) h.toJson()],
    },
  );

  Future<List<FacilityChange>> changes(String facilityId) =>
      _api.getList('${_base(facilityId)}/changes', FacilityChange.fromJson);

  Future<List<Branch>> branches(String facilityId) => _api.getList('${_base(facilityId)}/branches', Branch.fromJson);

  Future<Branch> addBranch(
    String facilityId, {
    required String name,
    required String addressText,
    required double latitude,
    required double longitude,
  }) => _api.postObject(
    '${_base(facilityId)}/branches',
    Branch.fromJson,
    body: {'name': name, 'addressText': addressText, 'latitude': latitude, 'longitude': longitude},
  );

  /// A branch is closed, never deleted.
  Future<Branch> closeBranch(String facilityId, String branchId) =>
      _api.postObject('${_base(facilityId)}/branches/$branchId/closure', Branch.fromJson);
}
