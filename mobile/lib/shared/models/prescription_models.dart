import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// One medicine on a prescription. All text is plain text and is only ever shown with `Text`.
@immutable
class PrescriptionItem {
  const PrescriptionItem({
    required this.medicine,
    this.strength,
    this.form,
    required this.route,
    required this.dose,
    required this.frequency,
    required this.durationDays,
    required this.quantity,
    required this.quantityUnit,
    this.instructions,
  });

  factory PrescriptionItem.fromJson(Json j) => PrescriptionItem(
    medicine: reqString(j, 'medicine'),
    strength: optString(j, 'strength'),
    form: optString(j, 'form'),
    route: PrescriptionRoute.parse(j['route']),
    dose: reqString(j, 'dose'),
    frequency: reqString(j, 'frequency'),
    durationDays: reqInt(j, 'durationDays'),
    quantity: reqInt(j, 'quantity'),
    quantityUnit: reqString(j, 'quantityUnit'),
    instructions: optString(j, 'instructions'),
  );

  final String medicine;
  final String? strength;
  final String? form;
  final PrescriptionRoute route;
  final String dose;
  final String frequency;
  final int durationDays;
  final int quantity;
  final String quantityUnit;
  final String? instructions;

  /// The body of a request. Blank optional fields are left out, never sent empty.
  Map<String, Object> toJson() => {
    'medicine': medicine,
    if (strength != null && strength!.isNotEmpty) 'strength': strength!,
    if (form != null && form!.isNotEmpty) 'form': form!,
    'route': route.wire,
    'dose': dose,
    'frequency': frequency,
    'durationDays': durationDays,
    'quantity': quantity,
    'quantityUnit': quantityUnit,
    if (instructions != null && instructions!.isNotEmpty) 'instructions': instructions!,
  };
}

/// A signed prescription. It is never changed on the server and never written to disk by the app. The patient is
/// identified by a public reference, never by name.
@immutable
class Prescription {
  const Prescription({
    required this.id,
    required this.encounterId,
    required this.status,
    required this.issuedAt,
    required this.expiresAt,
    required this.prescriberName,
    required this.professionCode,
    required this.patientReference,
    this.replacesPrescriptionId,
    this.cancelledAt,
    this.cancellationReason,
    required this.items,
  });

  factory Prescription.fromJson(Json j) => Prescription(
    id: reqString(j, 'id'),
    encounterId: reqString(j, 'encounterId'),
    status: PrescriptionStatus.parse(j['status']),
    issuedAt: reqDateTime(j, 'issuedAt'),
    expiresAt: reqDateTime(j, 'expiresAt'),
    prescriberName: reqString(j, 'prescriberName'),
    professionCode: reqString(j, 'professionCode'),
    patientReference: reqString(j, 'patientReference'),
    replacesPrescriptionId: optString(j, 'replacesPrescriptionId'),
    cancelledAt: optDateTime(j, 'cancelledAt'),
    cancellationReason: j['cancellationReason'] == null
        ? null
        : PrescriptionCancellationReason.parse(j['cancellationReason']),
    items: objectList(j, 'items', PrescriptionItem.fromJson),
  );

  final String id;
  final String encounterId;
  final PrescriptionStatus status;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String prescriberName;
  final String professionCode;
  final String patientReference;
  final String? replacesPrescriptionId;
  final DateTime? cancelledAt;
  final PrescriptionCancellationReason? cancellationReason;
  final List<PrescriptionItem> items;
}
