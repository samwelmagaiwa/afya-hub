import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// A licence on a facility. It counts only while an officer has verified it and it has not expired.
@immutable
class Licence {
  const Licence({
    required this.id,
    required this.authority,
    required this.licenceType,
    required this.licenceNumber,
    required this.validTo,
    required this.status,
    required this.valid,
  });

  factory Licence.fromJson(Json j) => Licence(
    id: reqString(j, 'id'),
    authority: reqString(j, 'authority'),
    licenceType: reqString(j, 'licenceType'),
    licenceNumber: reqString(j, 'licenceNumber'),
    validTo: reqString(j, 'validTo'),
    status: LicenceStatus.parse(j['status']),
    valid: reqBool(j, 'valid'),
  );

  final String id;
  final String authority;
  final String licenceType;
  final String licenceNumber;

  /// `yyyy-MM-dd`.
  final String validTo;
  final LicenceStatus status;
  final bool valid;
}

/// One day's opening hours. Weekday 1 is Monday, 7 is Sunday. Times are `HH:mm`.
@immutable
class OperatingHours {
  const OperatingHours({required this.weekday, required this.opens, required this.closes});

  factory OperatingHours.fromJson(Json j) => OperatingHours(
    weekday: reqInt(j, 'weekday'),
    opens: _hhmm(reqString(j, 'opens')),
    closes: _hhmm(reqString(j, 'closes')),
  );

  final int weekday;
  final String opens;
  final String closes;

  Map<String, Object> toJson() => {'weekday': weekday, 'opens': opens, 'closes': closes};

  static String _hhmm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
}

/// What a facility says it offers (its own claim, not verified): a service family and the ways it is delivered.
@immutable
class ServiceOffer {
  const ServiceOffer({required this.family, required this.modes});

  factory ServiceOffer.fromJson(Json j) => ServiceOffer(
    family: ServiceFamily.parse(j['family']),
    modes: [for (final m in (j['modes'] as List? ?? const [])) ServiceMode.parse(m)],
  );

  final ServiceFamily family;
  final List<ServiceMode> modes;

  Map<String, Object> toJson() => {
    'family': family.wire,
    'modes': [for (final m in modes) m.wire],
  };
}

/// A request to work at a facility. The server's answer names no person, only the role asked for.
@immutable
class Affiliation {
  const Affiliation({
    required this.id,
    required this.roleAtFacility,
    this.department,
    required this.status,
    required this.requestedAt,
    required this.startDate,
    required this.workArrangement,
    required this.current,
    this.endDate,
  });

  factory Affiliation.fromJson(Json j) => Affiliation(
    id: reqString(j, 'id'),
    roleAtFacility: reqString(j, 'roleAtFacility'),
    department: optString(j, 'department'),
    status: AffiliationStatus.parse(j['status']),
    requestedAt: reqDateTime(j, 'requestedAt'),
    startDate: reqString(j, 'startDate'),
    workArrangement: WorkArrangement.parse(j['workArrangement']),
    current: reqBool(j, 'current'),
    endDate: optString(j, 'endDate'),
  );

  final String id;
  final String roleAtFacility;
  final String? department;
  final AffiliationStatus status;
  final DateTime requestedAt;
  final String startDate;
  final WorkArrangement workArrangement;
  final bool current;
  final String? endDate;
}

@immutable
class Branch {
  const Branch({required this.id, required this.name, required this.addressText, required this.status});

  factory Branch.fromJson(Json j) => Branch(
    id: reqString(j, 'id'),
    name: reqString(j, 'name'),
    addressText: reqString(j, 'addressText'),
    status: BranchStatus.parse(j['status']),
  );

  final String id;
  final String name;
  final String addressText;
  final BranchStatus status;
}

/// One line of a facility's change history. The person who changed it is an id the app does not show.
@immutable
class FacilityChange {
  const FacilityChange({required this.changedAt, required this.field, this.oldValue, this.newValue});

  factory FacilityChange.fromJson(Json j) => FacilityChange(
    changedAt: reqDateTime(j, 'changedAt'),
    field: reqString(j, 'field'),
    oldValue: optString(j, 'oldValue'),
    newValue: optString(j, 'newValue'),
  );

  final DateTime changedAt;

  /// `ADDRESS`, `LOCATION`, `TRADING_NAME`, `OPERATING_HOURS`, `LICENCE_ADDED`, `BRANCH_ADDED`, `BRANCH_CLOSED`, or
  /// something newer: shown as it is.
  final String field;
  final String? oldValue;
  final String? newValue;
}

/// A verified facility as search shows it: no licences, coordinates or identifiers.
@immutable
class FacilitySummary {
  const FacilitySummary({
    required this.id,
    required this.displayName,
    required this.facilityType,
    required this.jurisdiction,
    required this.addressText,
  });

  factory FacilitySummary.fromJson(Json j) => FacilitySummary(
    id: reqString(j, 'id'),
    displayName: reqString(j, 'displayName'),
    facilityType: FacilityType.parse(j['facilityType']),
    jurisdiction: Jurisdiction.parse(j['jurisdiction']),
    addressText: reqString(j, 'addressText'),
  );

  final String id;
  final String displayName;
  final FacilityType facilityType;
  final Jurisdiction jurisdiction;
  final String addressText;
}
