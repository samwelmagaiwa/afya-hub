import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'facility_models.dart';
import 'json_helpers.dart';

@immutable
class RegistryLookup {
  const RegistryLookup({required this.lookupId, required this.outcome, required this.expiresAt});

  factory RegistryLookup.fromJson(Json j) => RegistryLookup(
    lookupId: reqString(j, 'lookupId'),
    outcome: reqString(j, 'outcome'),
    expiresAt: reqDateTime(j, 'expiresAt'),
  );

  /// Valid for 24 hours and for one use.
  final String lookupId;

  /// Today always `NOT_AUTHORIZED`: the lookup verifies nobody and a person decides later.
  final String outcome;
  final DateTime expiresAt;
}

@immutable
class Professional {
  const Professional({
    required this.id,
    required this.profession,
    required this.jurisdiction,
    required this.displayName,
    required this.status,
    required this.registrationNumberMasked,
    required this.bookable,
    required this.statusLabel,
  });

  factory Professional.fromJson(Json j) => Professional(
    id: reqString(j, 'id'),
    profession: Profession.parse(j['profession']),
    jurisdiction: Jurisdiction.parse(j['jurisdiction']),
    displayName: reqString(j, 'displayName'),
    status: ProfessionalStatus.parse(j['status']),
    registrationNumberMasked: reqString(j, 'registrationNumberMasked'),
    bookable: reqBool(j, 'bookable'),
    statusLabel: reqString(j, 'statusLabel'),
  );

  final String id;
  final Profession profession;
  final Jurisdiction jurisdiction;
  final String displayName;
  final ProfessionalStatus status;
  final String registrationNumberMasked;

  /// True only while verified and the licence has not lapsed.
  final bool bookable;

  /// The server's English label. The app shows its own translated text chosen by [status].
  final String statusLabel;
}

@immutable
class Facility {
  const Facility({
    required this.id,
    required this.legalName,
    this.tradingName,
    required this.facilityType,
    required this.jurisdiction,
    required this.addressText,
    required this.status,
    required this.operational,
    this.myRole,
    this.hfrIdentifier,
    this.licences = const [],
    this.operatingHours = const [],
  });

  factory Facility.fromJson(Json j) => Facility(
    id: reqString(j, 'id'),
    legalName: reqString(j, 'legalName'),
    tradingName: optString(j, 'tradingName'),
    facilityType: FacilityType.parse(j['facilityType']),
    jurisdiction: Jurisdiction.parse(j['jurisdiction']),
    addressText: reqString(j, 'addressText'),
    status: FacilityStatus.parse(j['status']),
    operational: reqBool(j, 'operational'),
    myRole: optString(j, 'myRole'),
    hfrIdentifier: optString(j, 'hfrIdentifier'),
    licences: objectList(j, 'licences', Licence.fromJson),
    operatingHours: objectList(j, 'operatingHours', OperatingHours.fromJson),
  );

  final String id;
  final String legalName;
  final String? tradingName;
  final FacilityType facilityType;
  final Jurisdiction jurisdiction;
  final String addressText;
  final FacilityStatus status;
  final bool operational;

  /// `OWNER`, `ADMIN` or `STAFF`; null for someone who is not a member.
  final String? myRole;
  final String? hfrIdentifier;
  final List<Licence> licences;
  final List<OperatingHours> operatingHours;

  /// Owner and administrator change the facility and decide staff requests; the server checks it again.
  bool get isAdmin => myRole == 'OWNER' || myRole == 'ADMIN';

  String get displayName => (tradingName != null && tradingName!.isNotEmpty) ? tradingName! : legalName;

  /// Owner, administrator and staff may check patients in.
  bool get canCheckIn => myRole == 'OWNER' || myRole == 'ADMIN' || myRole == 'STAFF';
}
