import 'json_helpers.dart';

/// Enums of the API contract (docs/api/openapi-v1.yaml). Each has an `unknown` value for forward compatibility.

enum ServiceFamily with WireEnum {
  consultation('CONSULTATION'),
  nursing('NURSING'),
  physiotherapy('PHYSIOTHERAPY'),
  pharmacy('PHARMACY'),
  laboratory('LABORATORY'),
  radiology('RADIOLOGY'),
  unknown('UNKNOWN');

  const ServiceFamily(this.wire);
  @override
  final String wire;
  static ServiceFamily parse(Object? raw) => parseWire(values, raw, unknown);
}

enum ServiceMode with WireEnum {
  facility('FACILITY'),
  homeVisit('HOME_VISIT'),
  teleConsult('TELE_CONSULT'),
  unknown('UNKNOWN');

  const ServiceMode(this.wire);
  @override
  final String wire;
  static ServiceMode parse(Object? raw) => parseWire(values, raw, unknown);
}

enum EquipmentModel with WireEnum {
  providerSupplied('PROVIDER_SUPPLIED'),
  patientSupplied('PATIENT_SUPPLIED'),
  facilitySupplied('FACILITY_SUPPLIED'),
  unknown('UNKNOWN');

  const EquipmentModel(this.wire);
  @override
  final String wire;
  static EquipmentModel parse(Object? raw) => parseWire(values, raw, unknown);
}

enum Profession with WireEnum {
  medicalPractitioner('MEDICAL_PRACTITIONER'),
  dentist('DENTIST'),
  nurse('NURSE'),
  midwife('MIDWIFE'),
  pharmacist('PHARMACIST'),
  laboratoryPractitioner('LABORATORY_PRACTITIONER'),
  laboratoryTechnician('LABORATORY_TECHNICIAN'),
  radiographer('RADIOGRAPHER'),
  physiotherapist('PHYSIOTHERAPIST'),
  unknown('UNKNOWN');

  const Profession(this.wire);
  @override
  final String wire;
  static Profession parse(Object? raw) => parseWire(values, raw, unknown);
}

enum Jurisdiction with WireEnum {
  mainland('TZ-MAINLAND'),
  zanzibar('TZ-ZANZIBAR'),
  unknown('UNKNOWN');

  const Jurisdiction(this.wire);
  @override
  final String wire;
  static Jurisdiction parse(Object? raw) => parseWire(values, raw, unknown);
}

enum FacilityType with WireEnum {
  hospital('HOSPITAL'),
  clinic('CLINIC'),
  dispensary('DISPENSARY'),
  pharmacy('PHARMACY'),
  laboratory('LABORATORY'),
  diagnosticCentre('DIAGNOSTIC_CENTRE'),
  unknown('UNKNOWN');

  const FacilityType(this.wire);
  @override
  final String wire;
  static FacilityType parse(Object? raw) => parseWire(values, raw, unknown);
}

enum FacilityStatus with WireEnum {
  submitted('SUBMITTED'),
  verified('VERIFIED'),
  rejected('REJECTED'),
  suspended('SUSPENDED'),
  unknown('UNKNOWN');

  const FacilityStatus(this.wire);
  @override
  final String wire;
  static FacilityStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum ProfessionalStatus with WireEnum {
  submitted('SUBMITTED'),
  infoRequested('INFO_REQUESTED'),
  verified('VERIFIED'),
  rejected('REJECTED'),
  suspended('SUSPENDED'),
  unknown('UNKNOWN');

  const ProfessionalStatus(this.wire);
  @override
  final String wire;
  static ProfessionalStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum AppointmentStatus with WireEnum {
  pendingProvider('PENDING_PROVIDER'),
  confirmed('CONFIRMED'),
  checkedIn('CHECKED_IN'),
  rescheduleRequested('RESCHEDULE_REQUESTED'),
  completed('COMPLETED'),
  noShow('NO_SHOW'),
  cancelled('CANCELLED'),
  expired('EXPIRED'),
  unknown('UNKNOWN');

  const AppointmentStatus(this.wire);
  @override
  final String wire;
  static AppointmentStatus parse(Object? raw) => parseWire(values, raw, unknown);

  /// The patient can still move or cancel it.
  bool get isOpen =>
      this == pendingProvider || this == confirmed || this == checkedIn || this == rescheduleRequested;

  /// Moving to another slot is allowed (the API also checks that it has not started).
  bool get canReschedule => this == pendingProvider || this == confirmed || this == rescheduleRequested;
}

enum StatusReason with WireEnum {
  patientRequest('PATIENT_REQUEST'),
  patientLateCancel('PATIENT_LATE_CANCEL'),
  patientReschedule('PATIENT_RESCHEDULE'),
  providerRequest('PROVIDER_REQUEST'),
  providerDeclined('PROVIDER_DECLINED'),
  noResponse('NO_RESPONSE'),
  unknown('UNKNOWN');

  const StatusReason(this.wire);
  @override
  final String wire;
  static StatusReason parse(Object? raw) => parseWire(values, raw, unknown);
}

enum EncounterStatus with WireEnum {
  inProgress('IN_PROGRESS'),
  completed('COMPLETED'),
  unknown('UNKNOWN');

  const EncounterStatus(this.wire);
  @override
  final String wire;
  static EncounterStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum ClinicalRecordType with WireEnum {
  note('NOTE'),
  assessment('ASSESSMENT'),
  advice('ADVICE'),
  referral('REFERRAL'),
  followUp('FOLLOW_UP'),
  unknown('UNKNOWN');

  const ClinicalRecordType(this.wire);
  @override
  final String wire;
  static ClinicalRecordType parse(Object? raw) => parseWire(values, raw, unknown);
}

enum NursingOutcome with WireEnum {
  performed('PERFORMED'),
  declined('DECLINED'),
  escalated('ESCALATED'),
  unknown('UNKNOWN');

  const NursingOutcome(this.wire);
  @override
  final String wire;
  static NursingOutcome parse(Object? raw) => parseWire(values, raw, unknown);
}

enum NotificationKind with WireEnum {
  appointmentRequested('APPOINTMENT_REQUESTED'),
  appointmentConfirmed('APPOINTMENT_CONFIRMED'),
  appointmentDeclined('APPOINTMENT_DECLINED'),
  appointmentCancelled('APPOINTMENT_CANCELLED'),
  appointmentExpired('APPOINTMENT_EXPIRED'),
  appointmentRescheduleRequested('APPOINTMENT_RESCHEDULE_REQUESTED'),
  appointmentRescheduled('APPOINTMENT_RESCHEDULED'),
  appointmentCheckedIn('APPOINTMENT_CHECKED_IN'),
  appointmentReminder('APPOINTMENT_REMINDER'),
  unknown('UNKNOWN');

  const NotificationKind(this.wire);
  @override
  final String wire;
  static NotificationKind parse(Object? raw) => parseWire(values, raw, unknown);
}

enum ConsentStatus with WireEnum {
  notSet('NOT_SET'),
  granted('GRANTED'),
  withdrawn('WITHDRAWN'),
  unknown('UNKNOWN');

  const ConsentStatus(this.wire);
  @override
  final String wire;
  static ConsentStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum ConsentPurpose with WireEnum {
  notifications('NOTIFICATIONS'),
  serviceImprovement('SERVICE_IMPROVEMENT'),
  unknown('UNKNOWN');

  const ConsentPurpose(this.wire);
  @override
  final String wire;
  static ConsentPurpose parse(Object? raw) => parseWire(values, raw, unknown);
}

enum Relationship with WireEnum {
  child('CHILD'),
  ward('WARD'),
  unknown('UNKNOWN');

  const Relationship(this.wire);
  @override
  final String wire;
  static Relationship parse(Object? raw) => parseWire(values, raw, unknown);
}
