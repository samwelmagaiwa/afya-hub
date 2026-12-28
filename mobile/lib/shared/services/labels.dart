import '../../l10n/app_localizations.dart';
import '../design_system/afya_theme.dart';
import '../models/api_enums.dart';

/// Translated names and colours for the API's enums. The server's English labels are never shown.
extension ServiceFamilyLabel on ServiceFamily {
  String label(AppLocalizations l) => switch (this) {
    ServiceFamily.consultation => l.familyConsultation,
    ServiceFamily.nursing => l.familyNursing,
    ServiceFamily.physiotherapy => l.familyPhysiotherapy,
    ServiceFamily.pharmacy => l.familyPharmacy,
    ServiceFamily.laboratory => l.familyLaboratory,
    ServiceFamily.radiology => l.familyRadiology,
    ServiceFamily.unknown => l.familyConsultation,
  };
}

extension ServiceModeLabel on ServiceMode {
  String label(AppLocalizations l) => switch (this) {
    ServiceMode.facility => l.modeFacility,
    ServiceMode.homeVisit => l.modeHomeVisit,
    ServiceMode.teleConsult => l.modeTeleConsult,
    ServiceMode.unknown => l.modeFacility,
  };
}

extension EquipmentLabel on EquipmentModel {
  String label(AppLocalizations l) => switch (this) {
    EquipmentModel.providerSupplied => l.equipmentProvider,
    EquipmentModel.patientSupplied => l.equipmentPatient,
    EquipmentModel.facilitySupplied => l.equipmentFacility,
    EquipmentModel.unknown => l.equipmentProvider,
  };
}

extension ProfessionLabel on Profession {
  String label(AppLocalizations l) => switch (this) {
    Profession.medicalPractitioner => l.profMedicalPractitioner,
    Profession.dentist => l.profDentist,
    Profession.nurse => l.profNurse,
    Profession.midwife => l.profMidwife,
    Profession.pharmacist => l.profPharmacist,
    Profession.laboratoryPractitioner => l.profLabPractitioner,
    Profession.laboratoryTechnician => l.profLabTechnician,
    Profession.radiographer => l.profRadiographer,
    Profession.physiotherapist => l.profPhysiotherapist,
    Profession.unknown => l.profMedicalPractitioner,
  };
}

extension JurisdictionLabel on Jurisdiction {
  String label(AppLocalizations l) => switch (this) {
    Jurisdiction.mainland => l.jurisdictionMainland,
    Jurisdiction.zanzibar => l.jurisdictionZanzibar,
    Jurisdiction.unknown => l.jurisdictionMainland,
  };
}

extension FacilityTypeLabel on FacilityType {
  String label(AppLocalizations l) => switch (this) {
    FacilityType.hospital => l.facilityHospital,
    FacilityType.clinic => l.facilityClinic,
    FacilityType.dispensary => l.facilityDispensary,
    FacilityType.pharmacy => l.facilityPharmacy,
    FacilityType.laboratory => l.facilityLaboratory,
    FacilityType.diagnosticCentre => l.facilityDiagnostic,
    FacilityType.unknown => l.facilityClinic,
  };
}

extension FacilityStatusLabel on FacilityStatus {
  String label(AppLocalizations l) => switch (this) {
    FacilityStatus.submitted => l.facilityStatusSubmitted,
    FacilityStatus.verified => l.facilityStatusVerified,
    FacilityStatus.rejected => l.facilityStatusRejected,
    FacilityStatus.suspended => l.facilityStatusSuspended,
    FacilityStatus.unknown => l.facilityStatusSubmitted,
  };

  Tone get tone => switch (this) {
    FacilityStatus.verified => Tone.success,
    FacilityStatus.rejected || FacilityStatus.suspended => Tone.danger,
    _ => Tone.warning,
  };
}

extension ProfessionalStatusLabel on ProfessionalStatus {
  String label(AppLocalizations l) => switch (this) {
    ProfessionalStatus.submitted => l.proStatusSubmitted,
    ProfessionalStatus.infoRequested => l.proStatusInfoRequested,
    ProfessionalStatus.verified => l.proStatusVerified,
    ProfessionalStatus.rejected => l.proStatusRejected,
    ProfessionalStatus.suspended => l.proStatusSuspended,
    ProfessionalStatus.unknown => l.proStatusSubmitted,
  };

  Tone get tone => switch (this) {
    ProfessionalStatus.verified => Tone.success,
    ProfessionalStatus.rejected || ProfessionalStatus.suspended => Tone.danger,
    _ => Tone.warning,
  };
}

extension AppointmentStatusLabel on AppointmentStatus {
  String label(AppLocalizations l) => switch (this) {
    AppointmentStatus.pendingProvider => l.apptPending,
    AppointmentStatus.awaitingPayment => l.apptAwaitingPayment,
    AppointmentStatus.confirmed => l.apptConfirmed,
    AppointmentStatus.checkedIn => l.apptCheckedIn,
    AppointmentStatus.inProgress => l.apptInProgress,
    AppointmentStatus.rescheduleRequested => l.apptRescheduleRequested,
    AppointmentStatus.completed => l.apptCompleted,
    AppointmentStatus.noShow => l.apptNoShow,
    AppointmentStatus.cancelled => l.apptCancelled,
    AppointmentStatus.expired => l.apptExpired,
    AppointmentStatus.unknown => l.apptPending,
  };

  Tone get tone => switch (this) {
    AppointmentStatus.confirmed || AppointmentStatus.checkedIn || AppointmentStatus.completed => Tone.success,
    AppointmentStatus.pendingProvider ||
    AppointmentStatus.awaitingPayment ||
    AppointmentStatus.rescheduleRequested => Tone.warning,
    AppointmentStatus.inProgress => Tone.info,
    AppointmentStatus.cancelled || AppointmentStatus.noShow || AppointmentStatus.expired => Tone.danger,
    AppointmentStatus.unknown => Tone.neutral,
  };
}

extension StatusReasonLabel on StatusReason {
  String label(AppLocalizations l) => switch (this) {
    StatusReason.patientRequest => l.reasonPatientRequest,
    StatusReason.patientLateCancel => l.reasonLateCancel,
    StatusReason.patientReschedule => l.reasonPatientReschedule,
    StatusReason.providerRequest => l.reasonProviderRequest,
    StatusReason.providerDeclined => l.reasonProviderDeclined,
    StatusReason.noResponse => l.reasonNoResponse,
    StatusReason.paymentNotMade => l.reasonPaymentNotMade,
    StatusReason.unknown => l.reasonPatientRequest,
  };
}

extension NotificationKindLabel on NotificationKind {
  String label(AppLocalizations l) => switch (this) {
    NotificationKind.appointmentRequested => l.notifRequested,
    NotificationKind.appointmentConfirmed => l.notifConfirmed,
    NotificationKind.appointmentDeclined => l.notifDeclined,
    NotificationKind.appointmentCancelled => l.notifCancelled,
    NotificationKind.appointmentExpired => l.notifExpired,
    NotificationKind.appointmentRescheduleRequested => l.notifRescheduleRequested,
    NotificationKind.appointmentRescheduled => l.notifRescheduled,
    NotificationKind.appointmentCheckedIn => l.notifCheckedIn,
    NotificationKind.appointmentProviderArrived => l.notifProviderArrived,
    NotificationKind.appointmentPaymentRequired => l.notifPaymentRequired,
    NotificationKind.appointmentPaid => l.notifPaid,
    NotificationKind.labResultReady => l.ntfLabResultReady,
    NotificationKind.labResultCritical => l.ntfLabResultCritical,
    NotificationKind.labCriticalUnacknowledged => l.ntfLabCriticalUnacknowledged,
    NotificationKind.imagingResultReady => l.ntfImagingResultReady,
    NotificationKind.imagingResultCritical => l.ntfImagingResultCritical,
    NotificationKind.imagingCriticalUnacknowledged => l.ntfImagingCriticalUnacknowledged,
    NotificationKind.appointmentReminder => l.notifReminder,
    NotificationKind.unknown => l.notifUnknown,
  };
}

extension ClinicalRecordTypeLabel on ClinicalRecordType {
  String label(AppLocalizations l) => switch (this) {
    ClinicalRecordType.note => l.recordNote,
    ClinicalRecordType.assessment => l.recordAssessment,
    ClinicalRecordType.advice => l.recordAdvice,
    ClinicalRecordType.referral => l.recordReferral,
    ClinicalRecordType.followUp => l.recordFollowUp,
    ClinicalRecordType.unknown => l.recordNote,
  };
}

extension NursingOutcomeLabel on NursingOutcome {
  String label(AppLocalizations l) => switch (this) {
    NursingOutcome.performed => l.outcomePerformed,
    NursingOutcome.declined => l.outcomeDeclined,
    NursingOutcome.escalated => l.outcomeEscalated,
    NursingOutcome.unknown => l.outcomePerformed,
  };
}

extension EncounterStatusLabel on EncounterStatus {
  String label(AppLocalizations l) => switch (this) {
    EncounterStatus.inProgress => l.encounterInProgress,
    EncounterStatus.completed => l.encounterCompleted,
    EncounterStatus.unknown => l.encounterInProgress,
  };

  Tone get tone => this == EncounterStatus.completed ? Tone.success : Tone.warning;
}

extension RelationshipLabel on Relationship {
  String label(AppLocalizations l) => switch (this) {
    Relationship.child => l.relChild,
    Relationship.ward => l.relWard,
    Relationship.unknown => l.relChild,
  };
}

extension ConsentPurposeLabel on ConsentPurpose {
  String label(AppLocalizations l) => switch (this) {
    ConsentPurpose.notifications => l.consentNotifications,
    ConsentPurpose.serviceImprovement => l.consentServiceImprovement,
    ConsentPurpose.unknown => l.consentNotifications,
  };
}

extension ConsentStatusLabel on ConsentStatus {
  String label(AppLocalizations l) => switch (this) {
    ConsentStatus.granted => l.consentGranted,
    ConsentStatus.withdrawn => l.consentWithdrawn,
    _ => l.consentNotSet,
  };
}

extension PaymentStatusLabel on PaymentStatus {
  /// A sentence that tells the person where the payment stands.
  String message(AppLocalizations l) => switch (this) {
    PaymentStatus.initiated => l.payStatusInitiated,
    PaymentStatus.pending || PaymentStatus.unknown => l.payStatusPending,
    PaymentStatus.succeeded => l.payStatusSucceeded,
    PaymentStatus.failed => l.payStatusFailed,
    PaymentStatus.expired => l.payStatusExpired,
  };

  Tone get tone => switch (this) {
    PaymentStatus.succeeded => Tone.success,
    PaymentStatus.failed || PaymentStatus.expired => Tone.danger,
    PaymentStatus.initiated || PaymentStatus.pending || PaymentStatus.unknown => Tone.warning,
  };
}

extension RefundStatusLabel on RefundStatus {
  String label(AppLocalizations l) => switch (this) {
    RefundStatus.requested || RefundStatus.unknown => l.refundRequested,
    RefundStatus.approved => l.refundApproved,
    RefundStatus.submitted => l.refundSubmitted,
    RefundStatus.succeeded => l.refundSucceeded,
    RefundStatus.failed => l.refundFailed,
    RefundStatus.rejected => l.refundRejected,
  };

  Tone get tone => switch (this) {
    RefundStatus.succeeded => Tone.success,
    RefundStatus.failed || RefundStatus.rejected => Tone.danger,
    _ => Tone.warning,
  };
}

extension RefundReasonLabel on RefundReason {
  String label(AppLocalizations l) => switch (this) {
    RefundReason.appointmentCancelled || RefundReason.unknown => l.refundReasonCancelled,
    RefundReason.appointmentNotPayable => l.refundReasonNotPayable,
    RefundReason.serviceIssue => l.refundReasonService,
    RefundReason.duplicatePayment => l.refundReasonDuplicate,
    RefundReason.goodwill => l.refundReasonGoodwill,
    RefundReason.other => l.refundReasonOther,
  };
}

extension PayoutStatusLabel on PayoutStatus {
  String label(AppLocalizations l) => switch (this) {
    PayoutStatus.requested => l.poStatusRequested,
    PayoutStatus.reviewed => l.poStatusReviewed,
    PayoutStatus.approved => l.poStatusApproved,
    PayoutStatus.submitted => l.poStatusSubmitted,
    PayoutStatus.succeeded => l.poStatusSucceeded,
    PayoutStatus.failed => l.poStatusFailed,
    PayoutStatus.rejected => l.poStatusRejected,
    PayoutStatus.cancelled => l.poStatusCancelled,
    PayoutStatus.unknown => l.poStatusUnknown,
  };

  /// Only a confirmed payout is green; a status the app does not know is never drawn as paid.
  Tone get tone => switch (this) {
    PayoutStatus.succeeded => Tone.success,
    PayoutStatus.failed || PayoutStatus.rejected => Tone.danger,
    PayoutStatus.cancelled => Tone.neutral,
    _ => Tone.warning,
  };
}

extension PrescriptionStatusLabel on PrescriptionStatus {
  String label(AppLocalizations l) => switch (this) {
    PrescriptionStatus.active || PrescriptionStatus.unknown => l.prescStatusActive,
    PrescriptionStatus.cancelled => l.prescStatusCancelled,
    PrescriptionStatus.expired => l.prescStatusExpired,
  };

  Tone get tone => switch (this) {
    PrescriptionStatus.active => Tone.success,
    PrescriptionStatus.cancelled => Tone.danger,
    PrescriptionStatus.expired || PrescriptionStatus.unknown => Tone.neutral,
  };
}

extension PrescriptionRouteLabel on PrescriptionRoute {
  String label(AppLocalizations l) => switch (this) {
    PrescriptionRoute.oral => l.routeOral,
    PrescriptionRoute.topical => l.routeTopical,
    PrescriptionRoute.inhaled => l.routeInhaled,
    PrescriptionRoute.ophthalmic => l.routeOphthalmic,
    PrescriptionRoute.otic => l.routeOtic,
    PrescriptionRoute.nasal => l.routeNasal,
    PrescriptionRoute.rectal => l.routeRectal,
    PrescriptionRoute.vaginal => l.routeVaginal,
    PrescriptionRoute.sublingual => l.routeSublingual,
    PrescriptionRoute.injection => l.routeInjection,
    PrescriptionRoute.other || PrescriptionRoute.unknown => l.routeOther,
  };
}

extension PrescriptionCancellationReasonLabel on PrescriptionCancellationReason {
  String label(AppLocalizations l) => switch (this) {
    PrescriptionCancellationReason.enteredInError ||
    PrescriptionCancellationReason.unknown => l.prescReasonEnteredInError,
    PrescriptionCancellationReason.clinicalChange => l.prescReasonClinicalChange,
    PrescriptionCancellationReason.patientRequest => l.prescReasonPatientRequest,
    PrescriptionCancellationReason.replaced => l.prescReasonReplaced,
  };
}

extension FollowUpStatusLabel on FollowUpStatus {
  /// The patient is not told that an answer was flagged by a chip; the emergency warning is a screen of its own.
  String label(AppLocalizations l, {bool forPatient = false}) => switch (this) {
    FollowUpStatus.scheduled => l.fuStatusScheduled,
    FollowUpStatus.due => l.fuStatusDue,
    FollowUpStatus.responded => l.fuStatusResponded,
    FollowUpStatus.needsReview => forPatient ? l.fuStatusResponded : l.fuStatusNeedsReview,
    FollowUpStatus.reviewed => l.fuStatusReviewed,
    FollowUpStatus.missed => l.fuStatusMissed,
    FollowUpStatus.cancelled => l.fuStatusCancelled,
    FollowUpStatus.unknown => l.fuStatusScheduled,
  };

  Tone tone({bool forPatient = false}) => switch (this) {
    FollowUpStatus.due => Tone.warning,
    FollowUpStatus.needsReview => forPatient ? Tone.info : Tone.danger,
    FollowUpStatus.responded || FollowUpStatus.scheduled => Tone.info,
    FollowUpStatus.reviewed => Tone.success,
    FollowUpStatus.missed || FollowUpStatus.cancelled || FollowUpStatus.unknown => Tone.neutral,
  };
}

extension ReviewActionLabel on ReviewAction {
  String label(AppLocalizations l) => switch (this) {
    ReviewAction.noFurtherAction || ReviewAction.unknown => l.fuActionNone,
    ReviewAction.bookVisit => l.fuActionBook,
    ReviewAction.phoneCallMade => l.fuActionCalled,
    ReviewAction.sentToEmergencyCare => l.fuActionEmergency,
  };
}

extension QuestionTypeLabel on QuestionType {
  String label(AppLocalizations l) => switch (this) {
    QuestionType.yesNo => l.fuTypeYesNo,
    QuestionType.scale => l.fuTypeScale,
    QuestionType.shortText || QuestionType.unknown => l.fuTypeText,
  };
}

extension ShareStatusLabel on ShareStatus {
  String label(AppLocalizations l) => switch (this) {
    ShareStatus.waiting || ShareStatus.unknown => l.phStatusWaiting,
    ShareStatus.partlyDispensed => l.phStatusPartly,
    ShareStatus.dispensed => l.phStatusDispensed,
    ShareStatus.revoked => l.phStatusRevoked,
    ShareStatus.rejected => l.phStatusRejected,
    ShareStatus.expired => l.phStatusExpired,
    ShareStatus.prescriptionEnded => l.phStatusEnded,
  };

  /// Only a finished dispensing is green; an unknown status is never drawn as done.
  Tone get tone => switch (this) {
    ShareStatus.dispensed => Tone.success,
    ShareStatus.rejected => Tone.danger,
    ShareStatus.waiting || ShareStatus.partlyDispensed || ShareStatus.unknown => Tone.warning,
    ShareStatus.revoked || ShareStatus.expired || ShareStatus.prescriptionEnded => Tone.neutral,
  };
}

extension ShareRejectionReasonLabel on ShareRejectionReason {
  String label(AppLocalizations l) => switch (this) {
    ShareRejectionReason.outOfStock => l.phReasonStock,
    ShareRejectionReason.needsClarification => l.phReasonClarify,
    ShareRejectionReason.safetyConcern => l.phReasonSafety,
    ShareRejectionReason.other || ShareRejectionReason.unknown => l.phReasonOther,
  };
}

extension OrderStatusLabel on OrderStatus {
  /// An accepted order waits for the patient: the pharmacy is not asked to confirm anything.
  String label(AppLocalizations l, {bool forPharmacy = false}) => switch (this) {
    OrderStatus.submitted => l.odStatusSubmitted,
    OrderStatus.accepted => forPharmacy ? l.odStatusAwaitingPatient : l.odStatusAccepted,
    OrderStatus.confirmed => l.odStatusConfirmed,
    OrderStatus.ready => l.odStatusReady,
    OrderStatus.completed => l.odStatusCompleted,
    OrderStatus.rejected => l.odStatusRejected,
    OrderStatus.cancelled => l.odStatusCancelled,
    OrderStatus.lapsed => l.odStatusLapsed,
    OrderStatus.expired => l.odStatusExpired,
    OrderStatus.unknown => l.odStatusUnknown,
  };

  /// Only a finished order is green; an unknown status is never drawn as done.
  Tone get tone => switch (this) {
    OrderStatus.completed || OrderStatus.ready => Tone.success,
    OrderStatus.rejected => Tone.danger,
    OrderStatus.submitted || OrderStatus.accepted || OrderStatus.confirmed || OrderStatus.unknown => Tone.warning,
    OrderStatus.cancelled || OrderStatus.lapsed || OrderStatus.expired => Tone.neutral,
  };
}

extension OrderRejectionReasonLabel on OrderRejectionReason {
  String label(AppLocalizations l) => switch (this) {
    OrderRejectionReason.outOfStock => l.phReasonStock,
    OrderRejectionReason.prescriptionNotSufficient => l.odReasonPrescription,
    OrderRejectionReason.cannotDeliver => l.odReasonDelivery,
    OrderRejectionReason.other || OrderRejectionReason.unknown => l.phReasonOther,
  };
}

extension LabOrderStatusLabel on LabOrderStatus {
  String label(AppLocalizations l) => switch (this) {
    LabOrderStatus.ordered => l.dxLabOrdered,
    LabOrderStatus.collected => l.dxLabCollected,
    LabOrderStatus.recollectionNeeded => l.dxLabRecollectionNeeded,
    LabOrderStatus.inProgress => l.dxLabInProgress,
    LabOrderStatus.completed => l.dxLabCompleted,
    LabOrderStatus.cancelled => l.dxLabCancelled,
    LabOrderStatus.unknown => l.dxStatusUnknown,
  };

  /// An unknown status is never drawn as done.
  Tone get tone => switch (this) {
    LabOrderStatus.ordered => Tone.warning,
    LabOrderStatus.collected => Tone.warning,
    LabOrderStatus.recollectionNeeded => Tone.danger,
    LabOrderStatus.inProgress => Tone.warning,
    LabOrderStatus.completed => Tone.success,
    LabOrderStatus.cancelled => Tone.neutral,
    LabOrderStatus.unknown => Tone.warning,
  };
}

extension ImagingOrderStatusLabel on ImagingOrderStatus {
  String label(AppLocalizations l) => switch (this) {
    ImagingOrderStatus.ordered => l.dxImgOrdered,
    ImagingOrderStatus.scheduled => l.dxImgScheduled,
    ImagingOrderStatus.performed => l.dxImgPerformed,
    ImagingOrderStatus.reported => l.dxImgReported,
    ImagingOrderStatus.cancelled => l.dxImgCancelled,
    ImagingOrderStatus.unknown => l.dxStatusUnknown,
  };

  /// An unknown status is never drawn as done.
  Tone get tone => switch (this) {
    ImagingOrderStatus.ordered => Tone.warning,
    ImagingOrderStatus.scheduled => Tone.warning,
    ImagingOrderStatus.performed => Tone.warning,
    ImagingOrderStatus.reported => Tone.success,
    ImagingOrderStatus.cancelled => Tone.neutral,
    ImagingOrderStatus.unknown => Tone.warning,
  };
}
