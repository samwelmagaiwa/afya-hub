import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';
import 'pharmacy_models.dart';

/// One medicine of an order. [acceptedQuantity] and [unitPriceTzs] are the pharmacy's answer.
@immutable
class OrderLine {
  const OrderLine({
    required this.line,
    required this.medicine,
    required this.quantity,
    this.acceptedQuantity,
    this.unitPriceTzs,
  });

  factory OrderLine.fromJson(Json j) => OrderLine(
    line: reqInt(j, 'line'),
    medicine: Medicine.fromJson(reqObject(j, 'medicine')),
    quantity: reqInt(j, 'quantity'),
    acceptedQuantity: j['acceptedQuantity'] == null ? null : reqInt(j, 'acceptedQuantity'),
    unitPriceTzs: j['unitPriceTzs'] == null ? null : reqInt(j, 'unitPriceTzs'),
  );

  final int line;
  final Medicine medicine;
  final int quantity;
  final int? acceptedQuantity;
  final int? unitPriceTzs;
}

/// An order as the patient or the pharmacy sees it. The patient is a Patient ID. Nothing of it is kept on the phone.
@immutable
class PharmacyOrder {
  const PharmacyOrder({
    required this.id,
    required this.status,
    required this.facilityId,
    this.pharmacyName,
    required this.patientId,
    this.shareId,
    required this.delivery,
    required this.createdAt,
    this.respondBy,
    required this.lines,
    this.totalTzs,
    this.rejectionReason,
    this.handoverCode,
    this.address,
    this.phone,
  });

  factory PharmacyOrder.fromJson(Json j) {
    final delivery = j['delivery'] == null ? null : reqObject(j, 'delivery');
    return PharmacyOrder(
      id: reqString(j, 'id'),
      status: OrderStatus.parse(j['status']),
      facilityId: reqString(j, 'facilityId'),
      pharmacyName: optString(j, 'pharmacyName'),
      patientId: reqString(j, 'patientId'),
      shareId: optString(j, 'shareId'),
      delivery: reqString(j, 'fulfilment') == 'DELIVERY',
      createdAt: reqDateTime(j, 'createdAt'),
      respondBy: optDateTime(j, 'respondBy'),
      lines: objectList(j, 'lines', OrderLine.fromJson),
      totalTzs: j['totalTzs'] == null ? null : reqInt(j, 'totalTzs'),
      rejectionReason: j['rejectionReason'] == null ? null : OrderRejectionReason.parse(j['rejectionReason']),
      handoverCode: optString(j, 'handoverCode'),
      address: delivery == null ? null : optString(delivery, 'address'),
      phone: delivery == null ? null : optString(delivery, 'phone'),
    );
  }

  final String id;
  final OrderStatus status;
  final String facilityId;
  final String? pharmacyName;
  final String patientId;
  final String? shareId;
  final bool delivery;
  final DateTime createdAt;
  final DateTime? respondBy;
  final List<OrderLine> lines;
  final int? totalTzs;
  final OrderRejectionReason? rejectionReason;

  /// Sent to the patient only, while stock is held for them.
  final String? handoverCode;

  /// Sent only while the order is open.
  final String? address;
  final String? phone;
}
