import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/json_helpers.dart';
import '../../../../shared/models/prescription_models.dart';

/// Prescriptions. Every read is audited on the server before the content is returned. Nothing here is written to disk.
class PrescriptionRepository {
  PrescriptionRepository(this._api);
  final ApiClient _api;

  /// The signed-in patient's prescriptions, and those of dependants they are still guardian of. Newest first. This
  /// endpoint returns a plain array, unlike the per-consultation list.
  Future<List<Prescription>> mine({PrescriptionStatus? status}) => _api.getList(
    '/api/v1/patients/me/prescriptions',
    Prescription.fromJson,
    query: {'status': status?.wire, 'size': '50'},
  );

  Future<Prescription> get(String id) => _api.getObject('/api/v1/prescriptions/$id', Prescription.fromJson);

  /// In the order issued. The prescriber and the patient (or guardian) may read.
  Future<List<Prescription>> ofEncounter(String encounterId) => _api.getObject(
    '/api/v1/encounters/$encounterId/prescriptions',
    (j) => objectList(j, 'items', Prescription.fromJson),
  );

  /// Only a verified doctor or dentist who is responsible for a consultation in progress. The prescriber's name,
  /// profession and the signing time are the server's. [confirmsNoControlledMedicine] must be true: it is the
  /// prescriber's own statement that no controlled medicine is prescribed.
  Future<Prescription> issue({
    required String encounterId,
    required List<PrescriptionItem> items,
    required int validForDays,
    required bool confirmsNoControlledMedicine,
    required String idempotencyKey,
  }) => _api.postObject(
    '/api/v1/encounters/$encounterId/prescriptions',
    Prescription.fromJson,
    idempotencyKey: idempotencyKey,
    body: {
      'items': [for (final i in items) i.toJson()],
      'validForDays': validForDays,
      'confirmsNoControlledMedicine': confirmsNoControlledMedicine,
    },
  );

  /// Only the prescriber who wrote it, and only while it is active. `REPLACED` is the server's alone and cannot be sent.
  Future<Prescription> cancel(String id, {required PrescriptionCancellationReason reason}) {
    if (!PrescriptionCancellationReason.sendable.contains(reason)) {
      throw ArgumentError.value(reason, 'reason', 'not a reason a prescriber may send');
    }
    return _api.postObject(
      '/api/v1/prescriptions/$id/cancellation',
      Prescription.fromJson,
      body: {'reason': reason.wire},
    );
  }
}
