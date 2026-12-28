import '../../../../core/network/api_client.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/models/json_helpers.dart';
import '../../../../shared/models/pharmacy_models.dart';

/// Laboratory and radiology referrals, the work on them and their results. Nothing is kept on the phone.
class DiagnosticsRepository {
  DiagnosticsRepository(this._api);
  final ApiClient _api;

  static const _v1 = '/api/v1';

  Future<List<T>> _items<T>(String path, T Function(Json) parse) =>
      _api.getObject('$_v1$path', (j) => objectList(j, 'items', parse));

  // ---- the patient ----

  Future<List<LabOrder>> myLabOrders() => _items('/patients/me/lab-orders', LabOrder.fromJson);

  Future<List<ImagingOrder>> myImagingOrders() => _items('/patients/me/imaging-orders', ImagingOrder.fromJson);

  // ---- the referring clinician ----

  Future<List<LabOrder>> criticalLabResults() => _items('/professionals/me/critical-lab-results', LabOrder.fromJson);

  Future<List<ImagingOrder>> criticalImagingReports() =>
      _items('/professionals/me/critical-imaging-reports', ImagingOrder.fromJson);

  Future<List<Offering>> labOfferings(String facilityId) =>
      _items('/laboratories/$facilityId/tests', Offering.lab);

  Future<List<Offering>> imagingOfferings(String facilityId) =>
      _items('/radiology-centres/$facilityId/examinations', Offering.imaging);

  Future<List<LabOrder>> encounterLabOrders(String encounterId) =>
      _items('/encounters/$encounterId/lab-orders', LabOrder.fromJson);

  Future<List<ImagingOrder>> encounterImagingOrders(String encounterId) =>
      _items('/encounters/$encounterId/imaging-orders', ImagingOrder.fromJson);

  Future<LabOrder> requestLab(String encounterId, {required String facilityId, required List<String> testIds}) =>
      _api.postObject(
        '$_v1/encounters/$encounterId/lab-orders',
        LabOrder.fromJson,
        body: {'facilityId': facilityId, 'testIds': testIds},
      );

  Future<ImagingOrder> requestImaging(
    String encounterId, {
    required String facilityId,
    required String examinationId,
  }) => _api.postObject(
    '$_v1/encounters/$encounterId/imaging-orders',
    ImagingOrder.fromJson,
    body: {'facilityId': facilityId, 'examinationId': examinationId},
  );

  Future<LabOrder> cancelLab(String orderId) =>
      _api.postObject('$_v1/lab-orders/$orderId/cancellation', LabOrder.fromJson);

  Future<ImagingOrder> cancelImaging(String orderId) =>
      _api.postObject('$_v1/imaging-orders/$orderId/cancellation', ImagingOrder.fromJson);

  Future<LabOrder> acknowledgeLab(String orderId, String testId, int version) => _api.postObject(
    '$_v1/lab-orders/$orderId/results/$testId/acknowledgement',
    LabOrder.fromJson,
    body: {'version': version},
  );

  Future<ImagingOrder> acknowledgeImaging(String orderId, int version) => _api.postObject(
    '$_v1/imaging-orders/$orderId/acknowledgement',
    ImagingOrder.fromJson,
    body: {'version': version},
  );

  // ---- the laboratory ----

  Future<List<MyPharmacy>> myLaboratories() => _items('/laboratories/mine', MyPharmacy.fromJson);

  Future<List<LabOrder>> labQueue(String facilityId) => _items('/laboratories/$facilityId/orders', LabOrder.fromJson);

  Future<LabOrder> collectSpecimen(String orderId) =>
      _api.postObject('$_v1/lab-orders/$orderId/specimens', LabOrder.fromJson);

  Future<LabOrder> receiveSpecimen(String specimenId) =>
      _api.postObject('$_v1/lab-specimens/$specimenId/receipt', LabOrder.fromJson);

  Future<LabOrder> rejectSpecimen(String specimenId, String reason) => _api.postObject(
    '$_v1/lab-specimens/$specimenId/rejection',
    LabOrder.fromJson,
    body: {'reason': reason},
  );

  Future<LabOrder> enterResult(String orderId, String testId, List<LabValue> values, {String? correctionReason}) =>
      _api.postObject(
        '$_v1/lab-orders/$orderId/results/$testId',
        LabOrder.fromJson,
        body: {
          'values': [for (final v in values) v.toJson()],
          'correctionReason': ?correctionReason,
        },
      );

  Future<LabOrder> authoriseResult(String orderId, String testId, int version, {required bool critical}) =>
      _api.postObject(
        '$_v1/lab-orders/$orderId/results/$testId/authorisation',
        LabOrder.fromJson,
        body: {'version': version, 'critical': critical},
      );

  // ---- the radiology centre ----

  Future<List<MyPharmacy>> myRadiologyCentres() => _items('/radiology-centres/mine', MyPharmacy.fromJson);

  Future<List<ImagingOrder>> imagingQueue(String facilityId) =>
      _items('/radiology-centres/$facilityId/orders', ImagingOrder.fromJson);

  Future<ImagingOrder> scheduleImaging(String orderId, DateTime when) => _api.postObject(
    '$_v1/imaging-orders/$orderId/schedule',
    ImagingOrder.fromJson,
    body: {'scheduledFor': when.toUtc().toIso8601String()},
  );

  /// The radiographer's own statement that the centre's safety screening was done.
  Future<ImagingOrder> recordPerformed(String orderId) => _api.postObject(
    '$_v1/imaging-orders/$orderId/performance',
    ImagingOrder.fromJson,
    body: {'confirmsSafetyScreening': true},
  );

  Future<ImagingOrder> writeReport(
    String orderId, {
    required String studyId,
    required String findings,
    required String conclusion,
    required bool critical,
    String? correctionReason,
  }) => _api.postObject(
    '$_v1/imaging-orders/$orderId/reports',
    ImagingOrder.fromJson,
    body: {
      'studyId': studyId,
      'findings': findings,
      'conclusion': conclusion,
      'critical': critical,
      'correctionReason': ?correctionReason,
    },
  );
}
