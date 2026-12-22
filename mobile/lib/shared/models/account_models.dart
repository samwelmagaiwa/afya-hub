import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

@immutable
class UserAccount {
  const UserAccount({required this.id, required this.active, required this.roles});

  factory UserAccount.fromJson(Json j) => UserAccount(
    id: reqString(j, 'id'),
    active: reqString(j, 'status') == 'ACTIVE',
    roles: (j['roles'] as List? ?? const []).whereType<String>().toList(growable: false),
  );

  final String id;
  final bool active;
  final List<String> roles;
}

@immutable
class PatientProfile {
  const PatientProfile({required this.patientId, required this.preferredLanguage, required this.status});

  factory PatientProfile.fromJson(Json j) => PatientProfile(
    patientId: reqString(j, 'patientId'),
    preferredLanguage: reqString(j, 'preferredLanguage'),
    status: reqString(j, 'status'),
  );

  /// The public Patient ID (`PTZ-XXXXX-XXXXX`). A reference, never a credential.
  final String patientId;
  final String preferredLanguage;
  final String status;
}

/// The caller's own name, date of birth and phone. Read on request only; never cached to disk or logged.
@immutable
class PatientIdentity {
  const PatientIdentity({required this.legalName, required this.dateOfBirth, required this.phone});

  factory PatientIdentity.fromJson(Json j) => PatientIdentity(
    legalName: reqString(j, 'legalName'),
    dateOfBirth: reqString(j, 'dateOfBirth'),
    phone: reqString(j, 'phone'),
  );

  final String legalName;
  final String dateOfBirth;
  final String phone;
}

/// A dependant's name and date of birth, held in memory for as long as the dialog that shows it is open.
@immutable
class DependantIdentity {
  const DependantIdentity({required this.legalName, required this.dateOfBirth});

  factory DependantIdentity.fromJson(Json j) =>
      DependantIdentity(legalName: reqString(j, 'legalName'), dateOfBirth: reqString(j, 'dateOfBirth'));

  final String legalName;
  final String dateOfBirth;
}

@immutable
class Consent {
  const Consent({required this.purpose, required this.status, this.noticeVersion});

  factory Consent.fromJson(Json j) => Consent(
    purpose: ConsentPurpose.parse(j['purpose']),
    status: ConsentStatus.parse(j['status']),
    noticeVersion: optString(j, 'noticeVersion'),
  );

  final ConsentPurpose purpose;
  final ConsentStatus status;
  final String? noticeVersion;
}

@immutable
class Dependant {
  const Dependant({
    required this.id,
    required this.patientId,
    required this.relationship,
    required this.validUntil,
    required this.inForce,
  });

  factory Dependant.fromJson(Json j) => Dependant(
    id: reqString(j, 'id'),
    patientId: reqString(j, 'patientId'),
    relationship: Relationship.parse(j['relationship']),
    validUntil: reqString(j, 'validUntil'),
    inForce: reqBool(j, 'inForce'),
  );

  final String id;
  final String patientId;
  final Relationship relationship;
  final String validUntil;

  /// Active and not past `validUntil`. Only these can be booked for.
  final bool inForce;
}

@immutable
class EmergencyGuidance {
  const EmergencyGuidance({
    required this.title,
    required this.message,
    required this.steps,
    required this.disclaimer,
    required this.approved,
    this.emergencyNumber,
  });

  factory EmergencyGuidance.fromJson(Json j) => EmergencyGuidance(
    title: reqString(j, 'title'),
    message: reqString(j, 'message'),
    steps: (j['steps'] as List? ?? const []).whereType<String>().toList(growable: false),
    disclaimer: reqString(j, 'disclaimer'),
    approved: j['reviewStatus'] == 'APPROVED',
    emergencyNumber: optString(j, 'emergencyNumber'),
  );

  final String title;
  final String message;
  final List<String> steps;
  final String disclaimer;

  /// False while clinical governance has not approved the wording.
  final bool approved;
  final String? emergencyNumber;
}
