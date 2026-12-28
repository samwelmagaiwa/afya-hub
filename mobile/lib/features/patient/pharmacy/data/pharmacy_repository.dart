import '../../../../core/network/api_client.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/json_helpers.dart';
import '../../../../shared/models/order_models.dart';
import '../../../../shared/models/pharmacy_models.dart';

/// Sharing a prescription with a pharmacy and dispensing against it. Nothing is kept on the phone.
class PharmacyRepository {
  PharmacyRepository(this._api);
  final ApiClient _api;

  // ---- the patient ----

  Future<List<PharmacyShare>> mine() => _api.getObject(
    '/api/v1/patients/me/pharmacy-shares',
    (j) => objectList(j, 'items', PharmacyShare.fromJson),
    query: {'size': '50'},
  );

  Future<PharmacyShare> share({required String prescriptionId, required String facilityId}) => _api.postObject(
    '/api/v1/pharmacy-shares',
    PharmacyShare.fromJson,
    body: {'prescriptionId': prescriptionId, 'facilityId': facilityId},
  );

  Future<PharmacyShare> revoke(String id) =>
      _api.postObject('/api/v1/pharmacy-shares/$id/revocation', PharmacyShare.fromJson);

  // ---- finding a medicine (nothing searched for is kept, here or on the server) ----

  Future<List<Medicine>> searchMedicines(String text) => _api.getObject(
    '/api/v1/medicines',
    (j) => objectList(j, 'items', Medicine.fromJson),
    query: {'q': text},
  );

  Future<List<MedicineOffer>> availability(String medicineId, {required double latitude, required double longitude}) =>
      _api.getObject(
        '/api/v1/medicines/$medicineId/availability',
        (j) => objectList(j, 'items', MedicineOffer.fromJson),
        query: {'lat': latitude.toStringAsFixed(5), 'lon': longitude.toStringAsFixed(5)},
      );

  // ---- orders: the patient ----

  /// [idempotencyKey] keeps a retry after a dropped connection from ordering twice.
  Future<PharmacyOrder> placeOrder({
    required String facilityId,
    required String medicineId,
    required int quantity,
    required bool delivery,
    String? shareId,
    String? address,
    String? phone,
    required String idempotencyKey,
  }) => _api.postObject(
    '/api/v1/pharmacy-orders',
    PharmacyOrder.fromJson,
    idempotencyKey: idempotencyKey,
    body: {
      'facilityId': facilityId,
      'shareId': ?shareId,
      'fulfilment': delivery ? 'DELIVERY' : 'PICKUP',
      if (delivery) 'address': address,
      if (delivery) 'phone': phone,
      'lines': [
        {'medicineId': medicineId, 'quantity': quantity},
      ],
    },
  );

  Future<List<PharmacyOrder>> myOrders() =>
      _api.getObject('/api/v1/patients/me/pharmacy-orders', (j) => objectList(j, 'items', PharmacyOrder.fromJson));

  Future<PharmacyOrder> myOrder(String id) =>
      _api.getObject('/api/v1/patients/me/pharmacy-orders/$id', PharmacyOrder.fromJson);

  Future<PharmacyOrder> confirmOrder(String id) =>
      _api.postObject('/api/v1/pharmacy-orders/$id/confirmation', PharmacyOrder.fromJson);

  Future<PharmacyOrder> cancelOrder(String id) =>
      _api.postObject('/api/v1/pharmacy-orders/$id/cancellation', PharmacyOrder.fromJson);

  // ---- orders: the pharmacist ----

  Future<List<PharmacyOrder>> orderQueue(String facilityId) => _api.getObject(
    '/api/v1/pharmacies/$facilityId/orders',
    (j) => objectList(j, 'items', PharmacyOrder.fromJson),
  );

  Future<PharmacyOrder> reviewOrder(String id) =>
      _api.getObject('/api/v1/pharmacy-orders/$id/review', PharmacyOrder.fromJson);

  /// [quantities] is what the pharmacy can supply for each line; it cannot name another medicine.
  Future<PharmacyOrder> acceptOrder(String id, Map<int, int> quantities) => _api.postObject(
    '/api/v1/pharmacy-orders/$id/decision',
    PharmacyOrder.fromJson,
    body: {
      'lines': [
        for (final e in quantities.entries) {'line': e.key, 'quantity': e.value},
      ],
    },
  );

  Future<PharmacyOrder> rejectOrder(String id, OrderRejectionReason reason) {
    if (!OrderRejectionReason.sendable.contains(reason)) {
      throw ArgumentError.value(reason, 'reason', 'not a value that can be sent');
    }
    return _api.postObject(
      '/api/v1/pharmacy-orders/$id/decision',
      PharmacyOrder.fromJson,
      body: {'rejectionReason': reason.wire},
    );
  }

  Future<PharmacyOrder> markOrderReady(String id) =>
      _api.postObject('/api/v1/pharmacy-orders/$id/ready', PharmacyOrder.fromJson);

  Future<PharmacyOrder> handOverOrder(String id, String code) =>
      _api.postObject('/api/v1/pharmacy-orders/$id/handover', PharmacyOrder.fromJson, body: {'code': code});

  // ---- the pharmacist ----

  Future<List<MyPharmacy>> myPharmacies() =>
      _api.getObject('/api/v1/pharmacies/mine', (j) => objectList(j, 'items', MyPharmacy.fromJson));

  Future<List<QueueEntry>> queue(String facilityId) => _api.getObject(
    '/api/v1/pharmacies/$facilityId/prescription-shares',
    (j) => objectList(j, 'items', QueueEntry.fromJson),
    query: {'size': '50'},
  );

  Future<PharmacistShare> open(String id) => _api.getObject('/api/v1/pharmacy-shares/$id', PharmacistShare.fromJson);

  /// [confirmsPrescriptionReviewed] is the pharmacist's own statement and must be true.
  Future<void> dispense(
    String id, {
    required List<DispensedLine> lines,
    required bool counselled,
    required bool confirmsPrescriptionReviewed,
    required String idempotencyKey,
  }) => _api.postObject(
    '/api/v1/pharmacy-shares/$id/dispensings',
    (_) {},
    idempotencyKey: idempotencyKey,
    body: {
      'lines': [for (final line in lines) line.toJson()],
      'counselled': counselled,
      'confirmsPrescriptionReviewed': confirmsPrescriptionReviewed,
    },
  );

  Future<void> reject(String id, ShareRejectionReason reason) {
    if (!ShareRejectionReason.sendable.contains(reason)) {
      throw ArgumentError.value(reason, 'reason', 'not a value that can be sent');
    }
    return _api.postObject('/api/v1/pharmacy-shares/$id/rejection', (_) {}, body: {'reason': reason.wire});
  }
}
