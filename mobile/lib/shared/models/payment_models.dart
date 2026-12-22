import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// A price in whole Tanzanian shillings, as stored on the appointment when it was booked. The app never works out a
/// price: it shows what the server says.
@immutable
class Price {
  const Price({
    required this.serviceAmount,
    required this.travelAmount,
    required this.consumablesAmount,
    required this.platformFeeAmount,
    required this.taxAmount,
    required this.totalAmount,
    required this.currency,
  });

  factory Price.fromJson(Json j) => Price(
    serviceAmount: reqInt(j, 'serviceAmount'),
    travelAmount: reqInt(j, 'travelAmount'),
    consumablesAmount: reqInt(j, 'consumablesAmount'),
    platformFeeAmount: reqInt(j, 'platformFeeAmount'),
    taxAmount: reqInt(j, 'taxAmount'),
    totalAmount: reqInt(j, 'totalAmount'),
    currency: reqString(j, 'currency'),
  );

  final int serviceAmount;
  final int travelAmount;
  final int consumablesAmount;
  final int platformFeeAmount;
  final int taxAmount;
  final int totalAmount;
  final String currency;

  bool get isFree => totalAmount == 0;
}

/// A refund as the payer sees it.
@immutable
class PatientRefund {
  const PatientRefund({
    required this.id,
    required this.amount,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.settledAt,
  });

  factory PatientRefund.fromJson(Json j) => PatientRefund(
    id: reqString(j, 'id'),
    amount: reqInt(j, 'amount'),
    reason: RefundReason.parse(j['reason']),
    status: RefundStatus.parse(j['status']),
    createdAt: reqDateTime(j, 'createdAt'),
    settledAt: optDateTime(j, 'settledAt'),
  );

  final String id;
  final int amount;
  final RefundReason reason;
  final RefundStatus status;
  final DateTime createdAt;
  final DateTime? settledAt;
}

/// A payment and its invoice record. No payer, patient or provider identifier comes back, and none is kept.
@immutable
class Payment {
  const Payment({
    required this.id,
    required this.appointmentId,
    required this.status,
    required this.invoiceNumber,
    required this.amounts,
    required this.provider,
    this.expiresAt,
    required this.createdAt,
    this.settledAt,
    this.refundRequired = false,
    required this.refundedAmount,
    required this.refundState,
    required this.disputed,
    required this.refunds,
  });

  factory Payment.fromJson(Json j) => Payment(
    id: reqString(j, 'id'),
    appointmentId: reqString(j, 'appointmentId'),
    status: PaymentStatus.parse(j['status']),
    invoiceNumber: reqString(j, 'invoiceNumber'),
    amounts: Price.fromJson(reqObject(j, 'amounts')),
    provider: reqString(j, 'provider'),
    expiresAt: optDateTime(j, 'expiresAt'),
    createdAt: reqDateTime(j, 'createdAt'),
    settledAt: optDateTime(j, 'settledAt'),
    refundRequired: j['followUp'] == 'REFUND_REQUIRED',
    refundedAmount: reqInt(j, 'refundedAmount'),
    refundState: RefundState.parse(j['refundState']),
    disputed: reqBool(j, 'disputed'),
    refunds: objectList(j, 'refunds', PatientRefund.fromJson),
  );

  final String id;
  final String appointmentId;
  final PaymentStatus status;
  final String invoiceNumber;
  final Price amounts;
  final String provider;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final DateTime? settledAt;

  /// Money arrived that the appointment cannot use and has not gone back yet.
  final bool refundRequired;
  final int refundedAmount;
  final RefundState refundState;
  final bool disputed;
  final List<PatientRefund> refunds;
}
