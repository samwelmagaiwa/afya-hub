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

  /// Only a doctor or a dentist prescribes and refers. It decides what is shown; the server decides again (`403`).
  bool get prescribes => this == medicalPractitioner || this == dentist;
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
  awaitingPayment('AWAITING_PAYMENT'),
  confirmed('CONFIRMED'),
  checkedIn('CHECKED_IN'),
  inProgress('IN_PROGRESS'),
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
      this == pendingProvider ||
      this == awaitingPayment ||
      this == confirmed ||
      this == checkedIn ||
      this == rescheduleRequested;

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
  paymentNotMade('PAYMENT_NOT_MADE'),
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
  appointmentProviderArrived('APPOINTMENT_PROVIDER_ARRIVED'),
  appointmentPaymentRequired('APPOINTMENT_PAYMENT_REQUIRED'),
  appointmentPaid('APPOINTMENT_PAID'),
  appointmentReminder('APPOINTMENT_REMINDER'),
  labResultReady('LAB_RESULT_READY'),
  labResultCritical('LAB_RESULT_CRITICAL'),
  labCriticalUnacknowledged('LAB_CRITICAL_UNACKNOWLEDGED'),
  imagingResultReady('IMAGING_RESULT_READY'),
  imagingResultCritical('IMAGING_RESULT_CRITICAL'),
  imagingCriticalUnacknowledged('IMAGING_CRITICAL_UNACKNOWLEDGED'),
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

/// A payment's state at the payment provider. `succeeded` follows only a callback the server has verified.
enum PaymentStatus with WireEnum {
  initiated('INITIATED'),
  pending('PENDING'),
  succeeded('SUCCEEDED'),
  failed('FAILED'),
  expired('EXPIRED'),
  unknown('UNKNOWN');

  const PaymentStatus(this.wire);
  @override
  final String wire;
  static PaymentStatus parse(Object? raw) => parseWire(values, raw, unknown);

  /// Nothing more will happen to this payment.
  bool get isFinal => this == succeeded || this == failed || this == expired;
}

enum RefundState with WireEnum {
  none('NONE'),
  partial('PARTIAL'),
  full('FULL'),
  unknown('UNKNOWN');

  const RefundState(this.wire);
  @override
  final String wire;
  static RefundState parse(Object? raw) => parseWire(values, raw, unknown);
}

enum RefundStatus with WireEnum {
  requested('REQUESTED'),
  approved('APPROVED'),
  submitted('SUBMITTED'),
  succeeded('SUCCEEDED'),
  failed('FAILED'),
  rejected('REJECTED'),
  unknown('UNKNOWN');

  const RefundStatus(this.wire);
  @override
  final String wire;
  static RefundStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

/// A payout to a professional. Only [succeeded] means the money was sent; anything the app does not know is shown as
/// still in progress, never as paid.
enum PayoutStatus with WireEnum {
  requested('REQUESTED'),
  reviewed('REVIEWED'),
  approved('APPROVED'),
  submitted('SUBMITTED'),
  succeeded('SUCCEEDED'),
  failed('FAILED'),
  rejected('REJECTED'),
  cancelled('CANCELLED'),
  unknown('UNKNOWN');

  const PayoutStatus(this.wire);
  @override
  final String wire;
  static PayoutStatus parse(Object? raw) => parseWire(values, raw, unknown);

  /// The person may still withdraw the request.
  bool get canCancel => this == requested || this == reviewed;

  /// Not final: waiting for staff or with the provider.
  bool get isOpen => this == requested || this == reviewed || this == approved || this == submitted || this == unknown;
}

enum RefundReason with WireEnum {
  appointmentCancelled('APPOINTMENT_CANCELLED'),
  appointmentNotPayable('APPOINTMENT_NOT_PAYABLE'),
  serviceIssue('SERVICE_ISSUE'),
  duplicatePayment('DUPLICATE_PAYMENT'),
  goodwill('GOODWILL'),
  other('OTHER'),
  unknown('UNKNOWN');

  const RefundReason(this.wire);
  @override
  final String wire;
  static RefundReason parse(Object? raw) => parseWire(values, raw, unknown);
}

/// Derived by the server from the expiry and any cancellation.
enum PrescriptionStatus with WireEnum {
  active('ACTIVE'),
  cancelled('CANCELLED'),
  expired('EXPIRED'),
  unknown('UNKNOWN');

  const PrescriptionStatus(this.wire);
  @override
  final String wire;
  static PrescriptionStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum PrescriptionRoute with WireEnum {
  oral('ORAL'),
  topical('TOPICAL'),
  inhaled('INHALED'),
  ophthalmic('OPHTHALMIC'),
  otic('OTIC'),
  nasal('NASAL'),
  rectal('RECTAL'),
  vaginal('VAGINAL'),
  sublingual('SUBLINGUAL'),
  injection('INJECTION'),
  other('OTHER'),
  unknown('UNKNOWN');

  const PrescriptionRoute(this.wire);
  @override
  final String wire;
  static PrescriptionRoute parse(Object? raw) => parseWire(values, raw, unknown);
}

/// Why a prescriber cancelled a prescription. `replaced` is set by the server and can never be sent.
enum PrescriptionCancellationReason with WireEnum {
  enteredInError('ENTERED_IN_ERROR'),
  clinicalChange('CLINICAL_CHANGE'),
  patientRequest('PATIENT_REQUEST'),
  replaced('REPLACED'),
  unknown('UNKNOWN');

  const PrescriptionCancellationReason(this.wire);
  @override
  final String wire;
  static PrescriptionCancellationReason parse(Object? raw) => parseWire(values, raw, unknown);

  /// The reasons a prescriber may send.
  static const sendable = [enteredInError, clinicalChange, patientRequest];
}

enum WorkArrangement with WireEnum {
  employee('EMPLOYEE'),
  contractor('CONTRACTOR'),
  visiting('VISITING'),
  locum('LOCUM'),
  unknown('UNKNOWN');

  const WorkArrangement(this.wire);
  @override
  final String wire;
  static WorkArrangement parse(Object? raw) => parseWire(values, raw, unknown);

  /// The values a person may send; `unknown` is only what the app shows for a value it does not know.
  static const sendable = [employee, contractor, visiting, locum];
}

enum AffiliationStatus with WireEnum {
  pending('PENDING'),
  approved('APPROVED'),
  rejected('REJECTED'),
  ended('ENDED'),
  unknown('UNKNOWN');

  const AffiliationStatus(this.wire);
  @override
  final String wire;
  static AffiliationStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum LicenceStatus with WireEnum {
  submitted('SUBMITTED'),
  verified('VERIFIED'),
  rejected('REJECTED'),
  unknown('UNKNOWN');

  const LicenceStatus(this.wire);
  @override
  final String wire;
  static LicenceStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum BranchStatus with WireEnum {
  active('ACTIVE'),
  closed('CLOSED'),
  unknown('UNKNOWN');

  const BranchStatus(this.wire);
  @override
  final String wire;
  static BranchStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

/// Derived by the server from the follow-up's facts and the clock; the phone never works it out.
enum FollowUpStatus with WireEnum {
  scheduled('SCHEDULED'),
  due('DUE'),
  responded('RESPONDED'),
  needsReview('NEEDS_REVIEW'),
  reviewed('REVIEWED'),
  missed('MISSED'),
  cancelled('CANCELLED'),
  unknown('UNKNOWN');

  const FollowUpStatus(this.wire);
  @override
  final String wire;
  static FollowUpStatus parse(Object? raw) => parseWire(values, raw, unknown);

  bool get canCancel => this == scheduled || this == due;
}

enum QuestionType with WireEnum {
  yesNo('YES_NO'),
  scale('SCALE_0_10'),
  shortText('SHORT_TEXT'),
  unknown('UNKNOWN');

  const QuestionType(this.wire);
  @override
  final String wire;
  static QuestionType parse(Object? raw) => parseWire(values, raw, unknown);

  static const sendable = [yesNo, scale, shortText];
}

enum ReviewAction with WireEnum {
  noFurtherAction('NO_FURTHER_ACTION'),
  bookVisit('BOOK_VISIT'),
  phoneCallMade('PHONE_CALL_MADE'),
  sentToEmergencyCare('SENT_TO_EMERGENCY_CARE'),
  unknown('UNKNOWN');

  const ReviewAction(this.wire);
  @override
  final String wire;
  static ReviewAction parse(Object? raw) => parseWire(values, raw, unknown);

  static const sendable = [noFurtherAction, bookVisit, phoneCallMade, sentToEmergencyCare];
}

/// Where a shared prescription stands at one pharmacy.
enum ShareStatus with WireEnum {
  waiting('WAITING'),
  partlyDispensed('PARTLY_DISPENSED'),
  dispensed('DISPENSED'),
  revoked('REVOKED'),
  rejected('REJECTED'),
  expired('EXPIRED'),
  prescriptionEnded('PRESCRIPTION_ENDED'),
  unknown('UNKNOWN');

  const ShareStatus(this.wire);
  @override
  final String wire;
  static ShareStatus parse(Object? raw) => parseWire(values, raw, unknown);

  /// Still at the counter: it can be dispensed against, and the patient can take it back.
  bool get open => this == waiting || this == partlyDispensed;
}

enum ShareRejectionReason with WireEnum {
  outOfStock('OUT_OF_STOCK'),
  needsClarification('NEEDS_PRESCRIBER_CLARIFICATION'),
  safetyConcern('SAFETY_CONCERN'),
  other('OTHER'),
  unknown('UNKNOWN');

  const ShareRejectionReason(this.wire);
  @override
  final String wire;
  static ShareRejectionReason parse(Object? raw) => parseWire(values, raw, unknown);

  static const sendable = [outOfStock, needsClarification, safetyConcern, other];
}

enum OrderStatus with WireEnum {
  submitted('SUBMITTED'),
  accepted('ACCEPTED'),
  confirmed('CONFIRMED'),
  ready('READY'),
  completed('COMPLETED'),
  rejected('REJECTED'),
  cancelled('CANCELLED'),
  lapsed('LAPSED'),
  expired('EXPIRED'),
  unknown('UNKNOWN');

  const OrderStatus(this.wire);
  @override
  final String wire;
  static OrderStatus parse(Object? raw) => parseWire(values, raw, unknown);

  /// Still going on: the patient can cancel it.
  bool get open => this == submitted || this == accepted || this == confirmed || this == ready;
}

enum OrderRejectionReason with WireEnum {
  outOfStock('OUT_OF_STOCK'),
  prescriptionNotSufficient('PRESCRIPTION_NOT_SUFFICIENT'),
  cannotDeliver('CANNOT_DELIVER'),
  other('OTHER'),
  unknown('UNKNOWN');

  const OrderRejectionReason(this.wire);
  @override
  final String wire;
  static OrderRejectionReason parse(Object? raw) => parseWire(values, raw, unknown);

  static const sendable = [outOfStock, prescriptionNotSufficient, cannotDeliver, other];
}

enum LabOrderStatus with WireEnum {
  ordered('ORDERED'),
  collected('COLLECTED'),
  recollectionNeeded('RECOLLECTION_NEEDED'),
  inProgress('IN_PROGRESS'),
  completed('COMPLETED'),
  cancelled('CANCELLED'),
  unknown('UNKNOWN');

  const LabOrderStatus(this.wire);
  @override
  final String wire;
  static LabOrderStatus parse(Object? raw) => parseWire(values, raw, unknown);
}

enum ImagingOrderStatus with WireEnum {
  ordered('ORDERED'),
  scheduled('SCHEDULED'),
  performed('PERFORMED'),
  reported('REPORTED'),
  cancelled('CANCELLED'),
  unknown('UNKNOWN');

  const ImagingOrderStatus(this.wire);
  @override
  final String wire;
  static ImagingOrderStatus parse(Object? raw) => parseWire(values, raw, unknown);
}
