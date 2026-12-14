import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/clinical_models.dart';
import '../../../../shared/models/json_helpers.dart';

/// Consultations and their signed clinical records. Reads are audited on the server. Nothing returned here is
/// written to disk by the app.
class EncounterRepository {
  EncounterRepository(this._api);
  final ApiClient _api;

  Future<List<Encounter>> mineAsPatient({EncounterStatus? status}) => _api.getList(
        '/api/v1/patients/me/encounters',
        Encounter.fromJson,
        query: {'status': status?.wire, 'size': '50'},
      );

  Future<List<Encounter>> mineAsProfessional({EncounterStatus? status}) => _api.getList(
        '/api/v1/professionals/me/encounters',
        Encounter.fromJson,
        query: {'status': status?.wire, 'size': '50'},
      );

  Future<Encounter> get(String id) => _api.getObject('/api/v1/encounters/$id', Encounter.fromJson);

  Future<List<ClinicalRecord>> records(String encounterId) => _api.getObject(
        '/api/v1/encounters/$encounterId/records',
        (j) => objectList(j, 'items', ClinicalRecord.fromJson),
      );

  /// The patient, provider and facility are copied from the appointment on the server: no body.
  Future<Encounter> start(String appointmentId) =>
      _api.postObject('/api/v1/appointments/$appointmentId/encounter', Encounter.fromJson);

  Future<ClinicalRecord> addRecord({
    required String encounterId,
    required ClinicalRecordType type,
    required String body,
    required String idempotencyKey,
    String? amendsRecordId,
  }) {
    return _api.postObject(
      '/api/v1/encounters/$encounterId/records',
      ClinicalRecord.fromJson,
      idempotencyKey: idempotencyKey,
      body: {
        'type': type.wire,
        'body': body,
        'amendsRecordId': ?amendsRecordId,
      },
    );
  }

  Future<Encounter> complete(String encounterId) =>
      _api.postObject('/api/v1/encounters/$encounterId/completion', Encounter.fromJson);

  // Nursing procedures done in a consultation

  Future<List<ProcedureRecord>> procedureRecords(String encounterId) => _api.getObject(
        '/api/v1/encounters/$encounterId/nursing-procedures',
        (j) => objectList(j, 'items', ProcedureRecord.fromJson),
      );

  Future<ProcedureRecord> recordProcedure({
    required String encounterId,
    required String procedureCode,
    required NursingOutcome outcome,
    required bool suitabilityChecked,
    required bool equipmentChecked,
    required bool wasteDisposed,
    required bool instructionsGiven,
    bool? prescriptionVerified,
    bool? patientItemsVerified,
    String? note,
    required String idempotencyKey,
  }) {
    return _api.postObject(
      '/api/v1/encounters/$encounterId/nursing-procedures',
      ProcedureRecord.fromJson,
      idempotencyKey: idempotencyKey,
      body: {
        'procedureCode': procedureCode,
        'outcome': outcome.wire,
        'suitabilityChecked': suitabilityChecked,
        'equipmentChecked': equipmentChecked,
        'prescriptionVerified': ?prescriptionVerified,
        'patientItemsVerified': ?patientItemsVerified,
        'wasteDisposed': wasteDisposed,
        'instructionsGiven': instructionsGiven,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
  }
}
