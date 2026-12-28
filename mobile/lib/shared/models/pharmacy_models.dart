import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';

/// One line handed over: which item of the prescription, how much and from which batch. No medicine name is ever sent.
@immutable
class DispensedLine {
  const DispensedLine({required this.line, required this.quantity, required this.batchNumber, required this.expiryDate});

  factory DispensedLine.fromJson(Json j) => DispensedLine(
    line: reqInt(j, 'line'),
    quantity: reqInt(j, 'quantity'),
    batchNumber: reqString(j, 'batchNumber'),
    expiryDate: reqString(j, 'expiryDate'),
  );

  final int line;
  final int quantity;
  final String batchNumber;

  /// `yyyy-MM-dd`, a calendar date with no time or zone.
  final String expiryDate;

  Map<String, Object> toJson() => {
    'line': line,
    'quantity': quantity,
    'batchNumber': batchNumber,
    'expiryDate': expiryDate,
  };
}

@immutable
class Dispensing {
  const Dispensing({
    required this.id,
    required this.dispensedAt,
    required this.pharmacistName,
    required this.counselled,
    required this.lines,
  });

  factory Dispensing.fromJson(Json j) => Dispensing(
    id: reqString(j, 'id'),
    dispensedAt: reqDateTime(j, 'dispensedAt'),
    pharmacistName: reqString(j, 'pharmacistName'),
    counselled: reqBool(j, 'counselled'),
    lines: objectList(j, 'lines', DispensedLine.fromJson),
  );

  final String id;
  final DateTime dispensedAt;
  final String pharmacistName;
  final bool counselled;
  final List<DispensedLine> lines;
}

/// A prescription the patient sent to one pharmacy, as the patient sees it.
@immutable
class PharmacyShare {
  const PharmacyShare({
    required this.id,
    required this.prescriptionId,
    required this.facilityId,
    required this.facilityName,
    required this.status,
    required this.sharedAt,
    required this.expiresAt,
    this.rejectionReason,
    required this.dispensings,
  });

  factory PharmacyShare.fromJson(Json j) => PharmacyShare(
    id: reqString(j, 'id'),
    prescriptionId: reqString(j, 'prescriptionId'),
    facilityId: reqString(j, 'facilityId'),
    facilityName: reqString(j, 'facilityName'),
    status: ShareStatus.parse(j['status']),
    sharedAt: reqDateTime(j, 'sharedAt'),
    expiresAt: reqDateTime(j, 'expiresAt'),
    rejectionReason: j['rejectionReason'] == null ? null : ShareRejectionReason.parse(j['rejectionReason']),
    dispensings: objectList(j, 'dispensings', Dispensing.fromJson),
  );

  final String id;
  final String prescriptionId;
  final String facilityId;
  final String facilityName;
  final ShareStatus status;
  final DateTime sharedAt;
  final DateTime expiresAt;
  final ShareRejectionReason? rejectionReason;
  final List<Dispensing> dispensings;
}

/// A pharmacy where the signed-in pharmacist dispenses.
@immutable
class MyPharmacy {
  const MyPharmacy({required this.facilityId, required this.name, required this.address});

  factory MyPharmacy.fromJson(Json j) => MyPharmacy(
    facilityId: reqString(j, 'facilityId'),
    name: reqString(j, 'name'),
    address: reqString(j, 'addressText'),
  );

  final String facilityId;
  final String name;
  final String address;
}

/// One waiting prescription at the counter. No medicine is named until it is opened.
@immutable
class QueueEntry {
  const QueueEntry({
    required this.shareId,
    required this.status,
    required this.patientReference,
    required this.prescriberName,
    required this.sharedAt,
    required this.expiresAt,
    required this.itemCount,
  });

  factory QueueEntry.fromJson(Json j) => QueueEntry(
    shareId: reqString(j, 'shareId'),
    status: ShareStatus.parse(j['status']),
    patientReference: reqString(j, 'patientReference'),
    prescriberName: reqString(j, 'prescriberName'),
    sharedAt: reqDateTime(j, 'sharedAt'),
    expiresAt: reqDateTime(j, 'expiresAt'),
    itemCount: reqInt(j, 'itemCount'),
  );

  final String shareId;
  final ShareStatus status;
  final String patientReference;
  final String prescriberName;
  final DateTime sharedAt;
  final DateTime expiresAt;
  final int itemCount;
}

/// One item as the pharmacist sees it, with what is still owed across all pharmacies.
@immutable
class PharmacyItem {
  const PharmacyItem({
    required this.line,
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
    required this.dispensedQuantity,
    required this.remainingQuantity,
  });

  factory PharmacyItem.fromJson(Json j) => PharmacyItem(
    line: reqInt(j, 'line'),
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
    dispensedQuantity: reqInt(j, 'dispensedQuantity'),
    remainingQuantity: reqInt(j, 'remainingQuantity'),
  );

  final int line;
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
  final int dispensedQuantity;
  final int remainingQuantity;
}

/// An opened share: the minimum needed to dispense. The patient is a Patient ID, never a name.
@immutable
class PharmacistShare {
  const PharmacistShare({
    required this.id,
    required this.status,
    required this.patientReference,
    required this.prescriberName,
    required this.issuedAt,
    required this.prescriptionExpiresAt,
    required this.expiresAt,
    required this.items,
    required this.dispensings,
  });

  factory PharmacistShare.fromJson(Json j) => PharmacistShare(
    id: reqString(j, 'id'),
    status: ShareStatus.parse(j['status']),
    patientReference: reqString(j, 'patientReference'),
    prescriberName: reqString(j, 'prescriberName'),
    issuedAt: reqDateTime(j, 'issuedAt'),
    prescriptionExpiresAt: reqDateTime(j, 'prescriptionExpiresAt'),
    expiresAt: reqDateTime(j, 'expiresAt'),
    items: objectList(j, 'items', PharmacyItem.fromJson),
    dispensings: objectList(j, 'dispensings', Dispensing.fromJson),
  );

  final String id;
  final ShareStatus status;
  final String patientReference;
  final String prescriberName;
  final DateTime issuedAt;
  final DateTime prescriptionExpiresAt;
  final DateTime expiresAt;
  final List<PharmacyItem> items;
  final List<Dispensing> dispensings;
}

/// A listed product of the catalogue.
@immutable
class Medicine {
  const Medicine({
    required this.id,
    required this.ingredient,
    this.brand,
    required this.strength,
    required this.packSize,
    required this.packUnit,
    required this.prescriptionRequired,
  });

  factory Medicine.fromJson(Json j) => Medicine(
    id: reqString(j, 'id'),
    ingredient: reqString(j, 'ingredient'),
    brand: optString(j, 'brand'),
    strength: reqString(j, 'strength'),
    packSize: reqInt(j, 'packSize'),
    packUnit: reqString(j, 'packUnit'),
    prescriptionRequired: reqBool(j, 'prescriptionRequired'),
  );

  final String id;
  final String ingredient;
  final String? brand;
  final String strength;
  final int packSize;
  final String packUnit;
  final bool prescriptionRequired;
}

/// A pharmacy that says it has a medicine. There is no quantity: the platform does not tell how much.
@immutable
class MedicineOffer {
  const MedicineOffer({
    required this.facilityId,
    required this.name,
    required this.address,
    required this.distanceKm,
    required this.unitPriceTzs,
    required this.confirmedAt,
    required this.stale,
  });

  factory MedicineOffer.fromJson(Json j) => MedicineOffer(
    facilityId: reqString(j, 'facilityId'),
    name: reqString(j, 'name'),
    address: reqString(j, 'addressText'),
    distanceKm: reqDouble(j, 'distanceKm'),
    unitPriceTzs: reqInt(j, 'unitPriceTzs'),
    confirmedAt: reqDateTime(j, 'confirmedAt'),
    stale: reqBool(j, 'stale'),
  );

  final String facilityId;
  final String name;
  final String address;
  final double distanceKm;
  final int unitPriceTzs;
  final DateTime confirmedAt;
  final bool stale;
}
