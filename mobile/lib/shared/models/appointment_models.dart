import 'package:flutter/foundation.dart';

import 'api_enums.dart';
import 'json_helpers.dart';
import 'payment_models.dart';

@immutable
class AppointmentSubject {
  const AppointmentSubject({required this.publicId, this.relationship});

  factory AppointmentSubject.fromJson(Json j) =>
      AppointmentSubject(publicId: reqString(j, 'publicId'), relationship: optString(j, 'relationship'));

  /// The public reference of the patient (or dependant). No name, no internal id.
  final String publicId;
  final String? relationship;
}

@immutable
class Appointment {
  const Appointment({
    required this.id,
    required this.status,
    this.statusReason,
    required this.startsAt,
    required this.endsAt,
    required this.family,
    required this.mode,
    this.equipmentModel,
    required this.providerId,
    required this.providerName,
    required this.facilityId,
    required this.facilityName,
    this.facilityAddress,
    required this.subject,
    this.visitAddress,
    this.rescheduledFrom,
    this.price,
    this.paymentDueAt,
  });

  factory Appointment.fromJson(Json j) => Appointment(
    id: reqString(j, 'id'),
    status: AppointmentStatus.parse(j['status']),
    statusReason: j['statusReason'] == null ? null : StatusReason.parse(j['statusReason']),
    startsAt: reqDateTime(j, 'startsAt'),
    endsAt: reqDateTime(j, 'endsAt'),
    family: ServiceFamily.parse(j['family']),
    mode: ServiceMode.parse(j['mode']),
    equipmentModel: j['equipmentModel'] == null ? null : EquipmentModel.parse(j['equipmentModel']),
    providerId: reqString(j, 'providerId'),
    providerName: reqString(j, 'providerName'),
    facilityId: reqString(j, 'facilityId'),
    facilityName: reqString(j, 'facilityName'),
    facilityAddress: optString(j, 'facilityAddress'),
    subject: AppointmentSubject.fromJson(reqObject(j, 'subject')),
    visitAddress: optString(j, 'visitAddress'),
    rescheduledFrom: optString(j, 'rescheduledFrom'),
    price: j['price'] == null ? null : Price.fromJson(reqObject(j, 'price')),
    paymentDueAt: optDateTime(j, 'paymentDueAt'),
  );

  final String id;
  final AppointmentStatus status;
  final StatusReason? statusReason;

  /// The price stored when it was booked; null for appointments that carry none.
  final Price? price;

  /// While the appointment waits for payment: the time by which it must be paid.
  final DateTime? paymentDueAt;
  final DateTime startsAt;
  final DateTime endsAt;
  final ServiceFamily family;
  final ServiceMode mode;
  final EquipmentModel? equipmentModel;
  final String providerId;
  final String providerName;
  final String facilityId;
  final String facilityName;
  final String? facilityAddress;
  final AppointmentSubject subject;

  /// Home visits only, and only until the appointment ends. Never cached.
  final String? visitAddress;
  final String? rescheduledFrom;

  bool get isHomeVisit => mode == ServiceMode.homeVisit;
}

/// What a facility's staff see: no name, contact or address of the patient.
@immutable
class FacilityAppointment {
  const FacilityAppointment({
    required this.id,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.family,
    required this.mode,
    required this.providerName,
    required this.subjectPublicId,
  });

  factory FacilityAppointment.fromJson(Json j) => FacilityAppointment(
    id: reqString(j, 'id'),
    status: AppointmentStatus.parse(j['status']),
    startsAt: reqDateTime(j, 'startsAt'),
    endsAt: reqDateTime(j, 'endsAt'),
    family: ServiceFamily.parse(j['family']),
    mode: ServiceMode.parse(j['mode']),
    providerName: reqString(j, 'providerName'),
    subjectPublicId: reqString(j, 'subjectPublicId'),
  );

  final String id;
  final AppointmentStatus status;
  final DateTime startsAt;
  final DateTime endsAt;
  final ServiceFamily family;
  final ServiceMode mode;
  final String providerName;
  final String subjectPublicId;
}

@immutable
class NotificationEntry {
  const NotificationEntry({
    required this.id,
    required this.kind,
    required this.subjectId,
    required this.createdAt,
    required this.read,
  });

  factory NotificationEntry.fromJson(Json j) => NotificationEntry(
    id: reqString(j, 'id'),
    kind: NotificationKind.parse(j['kind']),
    subjectId: reqString(j, 'subjectId'),
    createdAt: reqDateTime(j, 'createdAt'),
    read: reqBool(j, 'read'),
  );

  final String id;
  final NotificationKind kind;

  /// The appointment it is about. The entry itself holds no name, time or place.
  final String subjectId;
  final DateTime createdAt;
  final bool read;

  NotificationEntry asRead() =>
      NotificationEntry(id: id, kind: kind, subjectId: subjectId, createdAt: createdAt, read: true);
}

@immutable
class Inbox {
  const Inbox({required this.items, required this.unread});

  factory Inbox.fromJson(Json j) =>
      Inbox(items: objectList(j, 'items', NotificationEntry.fromJson), unread: reqInt(j, 'unread'));

  final List<NotificationEntry> items;
  final int unread;
}
