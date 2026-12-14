import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'appointment_models.dart';
import 'json_helpers.dart';

@immutable
class Encounter {
  const Encounter({
    required this.id,
    required this.appointmentId,
    required this.status,
    required this.startedAt,
    this.completedAt,
    required this.family,
    required this.mode,
    required this.providerName,
    required this.facilityId,
    required this.subject,
  });

  factory Encounter.fromJson(Json j) => Encounter(
        id: reqString(j, 'id'),
        appointmentId: reqString(j, 'appointmentId'),
        status: EncounterStatus.parse(j['status']),
        startedAt: reqDateTime(j, 'startedAt'),
        completedAt: optDateTime(j, 'completedAt'),
        family: ServiceFamily.parse(j['family']),
        mode: ServiceMode.parse(j['mode']),
        providerName: reqString(j, 'providerName'),
        facilityId: reqString(j, 'facilityId'),
        subject: AppointmentSubject.fromJson(reqObject(j, 'subject')),
      );

  final String id;
  final String appointmentId;
  final EncounterStatus status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final ServiceFamily family;
  final ServiceMode mode;
  final String providerName;
  final String facilityId;
  final AppointmentSubject subject;
}

/// A signed record. Never changed; a correction is a later record that amends it. Its text is plain text and is
/// only ever rendered with `Text`, never as HTML. Not cached to disk.
@immutable
class ClinicalRecord {
  const ClinicalRecord({
    required this.id,
    required this.type,
    required this.body,
    required this.authorName,
    this.amendsRecordId,
    required this.signedAt,
  });

  factory ClinicalRecord.fromJson(Json j) => ClinicalRecord(
        id: reqString(j, 'id'),
        type: ClinicalRecordType.parse(j['type']),
        body: reqString(j, 'body'),
        authorName: reqString(j, 'authorName'),
        amendsRecordId: optString(j, 'amendsRecordId'),
        signedAt: reqDateTime(j, 'signedAt'),
      );

  final String id;
  final ClinicalRecordType type;
  final String body;
  final String authorName;
  final String? amendsRecordId;
  final DateTime signedAt;
}

@immutable
class ProcedureItem {
  const ProcedureItem({required this.name, required this.kind, required this.responsible, this.note});

  factory ProcedureItem.fromJson(Json j) => ProcedureItem(
        name: reqString(j, 'name'),
        kind: reqString(j, 'kind'),
        responsible: reqString(j, 'responsible'),
        note: optString(j, 'note'),
      );

  final String name;
  final String kind;
  final String responsible;
  final String? note;
}

@immutable
class NursingProcedure {
  const NursingProcedure({
    required this.code,
    required this.version,
    required this.name,
    required this.summary,
    required this.expectedMinutes,
    required this.requiresPrescription,
    required this.requiresReferral,
    required this.hasPatientItems,
    this.prerequisites,
    this.exclusionCriteria,
    this.escalationInstructions,
    this.infectionPrevention,
    this.wasteDisposal,
    this.postProcedureInstructions,
    this.items = const [],
  });

  factory NursingProcedure.fromJson(Json j) {
    final items = objectList(j, 'items', ProcedureItem.fromJson);
    return NursingProcedure(
      code: reqString(j, 'code'),
      version: reqInt(j, 'version'),
      name: reqString(j, 'name'),
      summary: reqString(j, 'summary'),
      expectedMinutes: reqInt(j, 'expectedMinutes'),
      requiresPrescription: optBool(j, 'requiresPrescription') ?? false,
      requiresReferral: optBool(j, 'requiresReferral') ?? false,
      hasPatientItems: items.any((i) => i.responsible == 'PATIENT'),
      prerequisites: optString(j, 'prerequisites'),
      exclusionCriteria: optString(j, 'exclusionCriteria'),
      escalationInstructions: optString(j, 'escalationInstructions'),
      infectionPrevention: optString(j, 'infectionPrevention'),
      wasteDisposal: optString(j, 'wasteDisposal'),
      postProcedureInstructions: optString(j, 'postProcedureInstructions'),
      items: items,
    );
  }

  final String code;
  final int version;
  final String name;
  final String summary;
  final int expectedMinutes;
  final bool requiresPrescription;
  final bool requiresReferral;

  /// The procedure lists items the patient supplies, so the nurse must verify them.
  final bool hasPatientItems;
  final String? prerequisites;
  final String? exclusionCriteria;
  final String? escalationInstructions;
  final String? infectionPrevention;
  final String? wasteDisposal;
  final String? postProcedureInstructions;
  final List<ProcedureItem> items;

  bool get needsPrescriptionOrReferral => requiresPrescription || requiresReferral;
}

@immutable
class ProcedureRecord {
  const ProcedureRecord({
    required this.id,
    required this.procedureCode,
    required this.procedureVersion,
    required this.outcome,
    required this.note,
    required this.authorName,
    required this.signedAt,
  });

  factory ProcedureRecord.fromJson(Json j) => ProcedureRecord(
        id: reqString(j, 'id'),
        procedureCode: reqString(j, 'procedureCode'),
        procedureVersion: reqInt(j, 'procedureVersion'),
        outcome: NursingOutcome.parse(j['outcome']),
        note: optString(j, 'note') ?? '',
        authorName: reqString(j, 'authorName'),
        signedAt: reqDateTime(j, 'signedAt'),
      );

  final String id;
  final String procedureCode;
  final int procedureVersion;
  final NursingOutcome outcome;
  final String note;
  final String authorName;
  final DateTime signedAt;
}
