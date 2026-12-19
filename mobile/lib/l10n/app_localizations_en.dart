// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Afya Hub';

  @override
  String get languageToggle => 'Language';

  @override
  String get retry => 'Try again';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get done => 'Done';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get loading => 'Loading…';

  @override
  String get emptyGenericTitle => 'Nothing to show';

  @override
  String get errNetwork =>
      'We cannot reach the service right now. Check your connection and try again.';

  @override
  String get errTimeout => 'The answer took too long. Please try again.';

  @override
  String get errUnauthorized => 'Your session has ended. Please sign in again.';

  @override
  String get errForbidden => 'You are not allowed to do this.';

  @override
  String get errNotFound =>
      'We could not find what you were looking for. It may have been removed.';

  @override
  String get errConflict =>
      'This cannot be done in its current state. Refresh and try again.';

  @override
  String get errInvalid =>
      'Some details are not valid. Check them and try again.';

  @override
  String get errRule =>
      'This request does not meet the rules. Check what you entered.';

  @override
  String errRateLimited(String seconds) {
    return 'Too many requests. Wait $seconds seconds and try again.';
  }

  @override
  String get errRateLimitedShort =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get errServer =>
      'Something went wrong on our side. Please try again later.';

  @override
  String errServerRef(String reference) {
    return 'Something went wrong on our side. If you contact support, quote reference $reference.';
  }

  @override
  String get errUnexpected =>
      'We received an unexpected answer. Please try again later.';

  @override
  String get errNotConfigured =>
      'This app has no service address set. Contact the administrator.';

  @override
  String get errCancelled => 'Sign-in was cancelled.';

  @override
  String get notAvailableTitle => 'Not available yet';

  @override
  String get notAvailableBody =>
      'This service is not connected yet. This screen only shows its layout; nothing is sent or received.';

  @override
  String get skeletonNote => 'Layout sample';

  @override
  String get familyConsultation => 'Consultation';

  @override
  String get familyNursing => 'Nursing';

  @override
  String get familyPhysiotherapy => 'Physiotherapy';

  @override
  String get familyPharmacy => 'Pharmacy';

  @override
  String get familyLaboratory => 'Laboratory';

  @override
  String get familyRadiology => 'Radiology';

  @override
  String get modeFacility => 'At the facility';

  @override
  String get modeHomeVisit => 'Home visit';

  @override
  String get modeTeleConsult => 'Tele-consultation';

  @override
  String get equipmentProvider => 'The provider brings the equipment';

  @override
  String get equipmentPatient => 'You provide the equipment';

  @override
  String get equipmentFacility => 'The facility provides the equipment';

  @override
  String get profMedicalPractitioner => 'Medical practitioner';

  @override
  String get profDentist => 'Dentist';

  @override
  String get profNurse => 'Nurse';

  @override
  String get profMidwife => 'Midwife';

  @override
  String get profPharmacist => 'Pharmacist';

  @override
  String get profLabPractitioner => 'Laboratory practitioner';

  @override
  String get profLabTechnician => 'Laboratory technician';

  @override
  String get profRadiographer => 'Radiographer';

  @override
  String get profPhysiotherapist => 'Physiotherapist';

  @override
  String get jurisdictionMainland => 'Tanzania Mainland';

  @override
  String get jurisdictionZanzibar => 'Zanzibar';

  @override
  String get facilityHospital => 'Hospital';

  @override
  String get facilityClinic => 'Clinic';

  @override
  String get facilityDispensary => 'Dispensary';

  @override
  String get facilityPharmacy => 'Pharmacy';

  @override
  String get facilityLaboratory => 'Laboratory';

  @override
  String get facilityDiagnostic => 'Diagnostic centre';

  @override
  String get facilityStatusSubmitted => 'Awaiting verification';

  @override
  String get facilityStatusVerified => 'Verified';

  @override
  String get facilityStatusRejected => 'Rejected';

  @override
  String get facilityStatusSuspended => 'Suspended';

  @override
  String get proStatusSubmitted => 'Verification pending';

  @override
  String get proStatusInfoRequested => 'More information needed';

  @override
  String get proStatusVerified => 'Verified by the platform';

  @override
  String get proStatusRejected => 'Not eligible for booking';

  @override
  String get proStatusSuspended => 'Suspended';

  @override
  String get apptPending => 'Waiting for the provider';

  @override
  String get apptConfirmed => 'Confirmed';

  @override
  String get apptCheckedIn => 'Checked in';

  @override
  String get apptRescheduleRequested => 'New time requested';

  @override
  String get apptCompleted => 'Completed';

  @override
  String get apptNoShow => 'No show';

  @override
  String get apptCancelled => 'Cancelled';

  @override
  String get apptExpired => 'Expired';

  @override
  String get reasonPatientRequest => 'Cancelled at your request';

  @override
  String get reasonLateCancel =>
      'Cancelled less than 120 minutes before the start';

  @override
  String get reasonPatientReschedule => 'Moved to another time';

  @override
  String get reasonProviderRequest => 'Cancelled by the provider';

  @override
  String get reasonProviderDeclined => 'The provider declined the request';

  @override
  String get reasonNoResponse => 'The provider did not answer in time';

  @override
  String get notifRequested => 'An appointment request was made';

  @override
  String get notifConfirmed => 'An appointment was confirmed';

  @override
  String get notifDeclined => 'An appointment request was declined';

  @override
  String get notifCancelled => 'An appointment was cancelled';

  @override
  String get notifExpired => 'An appointment request expired';

  @override
  String get notifRescheduleRequested => 'You are asked to choose another time';

  @override
  String get notifRescheduled => 'An appointment was moved';

  @override
  String get notifCheckedIn => 'A patient was checked in';

  @override
  String get notifReminder => 'Appointment reminder';

  @override
  String get notifUnknown => 'New update about an appointment';

  @override
  String get recordNote => 'Note';

  @override
  String get recordAssessment => 'Assessment';

  @override
  String get recordAdvice => 'Advice';

  @override
  String get recordReferral => 'Referral';

  @override
  String get recordFollowUp => 'Follow-up';

  @override
  String get outcomePerformed => 'Performed';

  @override
  String get outcomeDeclined => 'Declined';

  @override
  String get outcomeEscalated => 'Escalated';

  @override
  String get encounterInProgress => 'In progress';

  @override
  String get encounterCompleted => 'Completed';

  @override
  String get relChild => 'Child';

  @override
  String get relWard => 'Ward';

  @override
  String get consentNotifications => 'Appointment notifications';

  @override
  String get consentServiceImprovement => 'Service improvement';

  @override
  String get consentGranted => 'Granted';

  @override
  String get consentWithdrawn => 'Withdrawn';

  @override
  String get consentNotSet => 'Not answered';

  @override
  String get kindEquipment => 'Equipment';

  @override
  String get kindConsumable => 'Consumable';

  @override
  String get kindMedication => 'Medication';

  @override
  String get responsibleProvider => 'Provider';

  @override
  String get responsiblePatient => 'Patient';

  @override
  String get responsibleFacility => 'Facility';

  @override
  String get welcomeTitle => 'Your health is our priority';

  @override
  String get welcomeBody =>
      'Book appointments, find health services near you and follow your visits in one place.';

  @override
  String get getStarted => 'Get started';

  @override
  String get learnMore => 'Learn more';

  @override
  String get emergencyHelp => 'Emergency help';

  @override
  String get signInTitle => 'Welcome back';

  @override
  String get signInSubtitle => 'Sign in to continue';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInExplain =>
      'You will sign in on the secure page of our identity provider. This app never sees your password or verification codes.';

  @override
  String get signInFailed => 'We could not sign you in. Please try again.';

  @override
  String get onboardTitle1 => 'Find care near you';

  @override
  String get onboardBody1 =>
      'Search verified professionals and facilities close to where you are.';

  @override
  String get onboardTitle2 => 'Book and manage appointments';

  @override
  String get onboardBody2 =>
      'Pick a time, request an appointment, move or cancel it any time before it starts.';

  @override
  String get onboardTitle3 => 'Your visit records stay private';

  @override
  String get onboardBody3 =>
      'Only you and your professional can see visit records, and every access is logged.';

  @override
  String get start => 'Start';

  @override
  String get skip => 'Skip';

  @override
  String get roleTitle => 'Welcome to Afya Hub';

  @override
  String get roleSubtitle => 'Choose how you want to continue.';

  @override
  String get roleAsPatient => 'Register as a patient';

  @override
  String get roleAsPatientHint =>
      'Book appointments and see your visit records.';

  @override
  String get roleAsProfessional => 'I am a health professional';

  @override
  String get roleAsProfessionalHint =>
      'Apply to have your registration verified.';

  @override
  String get roleAsFacility => 'Register a health facility';

  @override
  String get roleAsFacilityHint => 'Apply to have your facility verified.';

  @override
  String get signOut => 'Sign out';

  @override
  String get gateLoadFailed => 'We could not load your account.';

  @override
  String get emergencyTitle => 'Emergency help';

  @override
  String get emergencyPending =>
      'This wording is still waiting for clinical approval.';

  @override
  String emergencyNumber(String number) {
    return 'Emergency number: $number';
  }

  @override
  String get emergencyOfflineFallback =>
      'If this is dangerous, go to the nearest health facility now.';

  @override
  String get registerPatientTitle => 'Register as a patient';

  @override
  String get registerPatientIntro =>
      'We need a few details to create your patient record and your Patient ID.';

  @override
  String get fieldLegalName => 'Full legal name';

  @override
  String get fieldDateOfBirth => 'Date of birth';

  @override
  String get fieldPhone => 'Phone number';

  @override
  String get fieldLanguage => 'Language';

  @override
  String get languageSwahili => 'Swahili';

  @override
  String get languageEnglish => 'English';

  @override
  String get invalidName =>
      'Enter a valid name (letters, spaces, dots, apostrophes or hyphens).';

  @override
  String get invalidBirthDate => 'Enter a valid date of birth.';

  @override
  String get invalidPhone =>
      'Use the international format, for example +255712345678.';

  @override
  String get invalidLength => 'The text length is not valid.';

  @override
  String get registerPatientPrivacyExplain =>
      'Your name, date of birth and phone are stored encrypted and only you can see them.';

  @override
  String acceptPrivacyNotice(String version) {
    return 'I accept the privacy notice (version $version)';
  }

  @override
  String get mustAcceptPrivacy =>
      'You must accept the privacy notice to continue.';

  @override
  String get registerPatientSubmit => 'Register';

  @override
  String get registerPatientAlready =>
      'You are already registered as a patient.';

  @override
  String get registerPatientRule =>
      'The privacy notice version does not match the one in force. Update the app and try again.';

  @override
  String get professionalTitle => 'Apply as a professional';

  @override
  String get professionalStep1 => 'Step 1: registration number';

  @override
  String get professionalStep2 => 'Step 2: your details';

  @override
  String get professionalIntro =>
      'Our server checks your registration; the app never contacts a regulator.';

  @override
  String get professionalLookupDone =>
      'The number was received. A person will verify your registration manually; nothing is verified automatically yet.';

  @override
  String get fieldProfession => 'Profession';

  @override
  String get fieldJurisdiction => 'Registration area';

  @override
  String get fieldRegistrationNumber => 'Registration number';

  @override
  String get invalidRegistrationNumber =>
      'The number has 3 to 30 characters: letters, digits, / . _ or -.';

  @override
  String get registrationNumberPrivacy =>
      'Your number is never shown in full later; only the last three characters.';

  @override
  String get fieldDisplayName => 'Name shown to patients';

  @override
  String get fieldQualification => 'Summary of your qualifications (optional)';

  @override
  String get professionalCheckNumber => 'Submit number';

  @override
  String get professionalSubmit => 'Submit application';

  @override
  String get professionalLookupExpired =>
      'The number check expired or was already used. Start again.';

  @override
  String get professionalAlreadyApplied => 'You have already applied.';

  @override
  String get proStatusTitle => 'Your application status';

  @override
  String get proNoApplicationTitle => 'You have not applied as a professional';

  @override
  String get proExplainSubmitted =>
      'Your application was received and is waiting for a verification officer.';

  @override
  String get proExplainInfo =>
      'The officer needs more information. Add details below and send again.';

  @override
  String get proExplainVerified =>
      'Your registration is verified. You can use the provider area.';

  @override
  String get proExplainNotBookable =>
      'You are verified, but your licence is no longer current. You cannot receive bookings until it is renewed.';

  @override
  String get proExplainRejected => 'Your application was not accepted.';

  @override
  String get proExplainSuspended => 'Your professional account is suspended.';

  @override
  String get proResubmit => 'Send again';

  @override
  String get facilityRegisterTitle => 'Register a facility';

  @override
  String get facilityRegisterIntro =>
      'You become the owner of the facility. It cannot receive bookings until a verification officer verifies it.';

  @override
  String get fieldTradingName => 'Trading name (optional)';

  @override
  String get fieldFacilityType => 'Facility type';

  @override
  String get fieldHfr => 'Health Facility Registry number (optional)';

  @override
  String get fieldAddress => 'Address';

  @override
  String get fieldLatitude => 'Latitude';

  @override
  String get fieldLongitude => 'Longitude';

  @override
  String get invalidCoordinates => 'The position must be inside Tanzania.';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get locationUnavailable =>
      'We could not get your location. Allow location in settings or enter it by hand.';

  @override
  String get facilityLicenceSection => 'Licence';

  @override
  String get fieldLicenceAuthority => 'Issuing authority';

  @override
  String get fieldLicenceType => 'Licence type';

  @override
  String get fieldLicenceNumber => 'Licence number';

  @override
  String get fieldLicenceValidTo => 'Licence valid until';

  @override
  String get invalidLicenceDate => 'The date must be in the future.';

  @override
  String get facilitySubmit => 'Submit facility for verification';

  @override
  String get facilitySubmitted =>
      'The facility was submitted for verification.';

  @override
  String get facilityConflict =>
      'This facility is already registered or you have too many waiting submissions.';

  @override
  String get myFacilitiesTitle => 'My facilities';

  @override
  String get myFacilitiesEmptyTitle => 'You have no facilities';

  @override
  String get myFacilitiesEmptyBody =>
      'Facilities you own or work at will appear here.';

  @override
  String get checkInTitle => 'Check patients in';

  @override
  String get checkInEmptyTitle => 'No appointments right now';

  @override
  String get checkInEmptyBody =>
      'Appointments from the last 6 hours to the next 24 will appear here.';

  @override
  String get checkInAction => 'Check in';

  @override
  String get checkInDone => 'The patient was checked in.';

  @override
  String get checkInNotNow =>
      'Check-in is possible from 60 minutes before the start until the appointment ends.';

  @override
  String patientReference(String id) {
    return 'Patient reference: $id';
  }

  @override
  String get tabHome => 'Home';

  @override
  String get tabAppointments => 'Appointments';

  @override
  String get tabFind => 'Find';

  @override
  String get tabNotifications => 'Alerts';

  @override
  String get tabProfile => 'Profile';

  @override
  String get tabConsultations => 'Consultations';

  @override
  String get tabProcedures => 'Nursing';

  @override
  String get switchToProviderArea => 'Go to the provider area';

  @override
  String get switchToPatientArea => 'Go to the patient area';

  @override
  String get viewAll => 'View all';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get continueLabel => 'Continue';

  @override
  String get soon => 'Soon';

  @override
  String get unread => 'Unread';

  @override
  String get homeGreeting => 'Hello';

  @override
  String get homeQuestion => 'How can we help today?';

  @override
  String get actionFindProvider => 'Find a provider';

  @override
  String get actionAppointments => 'My appointments';

  @override
  String get actionNursing => 'Nursing services';

  @override
  String get actionEmergency => 'Emergency';

  @override
  String get actionVisits => 'Visit history';

  @override
  String get homeNextAppointment => 'Next appointment';

  @override
  String get homeNoAppointment => 'You have no upcoming appointment.';

  @override
  String get homeLoadFailed => 'We could not load your appointments.';

  @override
  String get patientIdLabel => 'Patient ID';

  @override
  String get labelDate => 'Date';

  @override
  String get labelTime => 'Time';

  @override
  String get labelWhen => 'When';

  @override
  String get labelService => 'Service';

  @override
  String get labelFacility => 'Facility';

  @override
  String get labelAddress => 'Address';

  @override
  String get labelVisitAddress => 'Visit address';

  @override
  String get labelEquipment => 'Equipment';

  @override
  String get labelPatientRef => 'Patient reference';

  @override
  String get labelReason => 'Reason';

  @override
  String get labelDistance => 'Distance';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmptyTitle => 'No notifications';

  @override
  String get notificationsEmptyBody =>
      'News about your appointments will appear here.';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get profileTitle => 'Profile';

  @override
  String get identityTitle => 'My personal details';

  @override
  String get identityHint =>
      'Name, date of birth and phone. Every view is recorded.';

  @override
  String get settingsSection => 'Settings';

  @override
  String get professionalSection => 'Professional and facilities';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutBody => 'You will need to sign in again to continue.';

  @override
  String get dependantsTitle => 'Dependants';

  @override
  String get dependantsEmptyTitle => 'No dependants';

  @override
  String get dependantsEmptyBody =>
      'Add a child or ward so you can book for them.';

  @override
  String get dependantAdd => 'Add a dependant';

  @override
  String get dependantAddIntro =>
      'You can add a child under 18. The name and date of birth are stored encrypted.';

  @override
  String get dependantAddSubmit => 'Add';

  @override
  String get fieldDependantName => 'Dependant\'s full name';

  @override
  String get fieldRelationship => 'Relationship';

  @override
  String get invalidDependantBirthDate =>
      'The date must be in the past and the child under 18.';

  @override
  String dependantValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get dependantInForce => 'In force';

  @override
  String get dependantExpired => 'Expired';

  @override
  String get dependantRemoveTitle => 'Remove dependant?';

  @override
  String get dependantRemoveBody =>
      'You will no longer be able to book for them. Existing appointments are kept.';

  @override
  String get dependantRemoveYes => 'Remove';

  @override
  String get dependantConflict => 'This dependant was already added.';

  @override
  String get dependantRule =>
      'The details were not accepted. Check the age and relationship.';

  @override
  String get consentsTitle => 'Privacy and consent';

  @override
  String get consentsIntro =>
      'Choose what you allow. You can change it at any time; the history is kept.';

  @override
  String get recordsSection => 'Clinical records';

  @override
  String get recordsEmpty => 'No records yet.';

  @override
  String get proceduresSection => 'Nursing procedures';

  @override
  String get proceduresEmpty => 'No procedures recorded.';

  @override
  String get recordAmends => 'Amends';

  @override
  String signedBy(String name, String when) {
    return 'Signed by $name, $when';
  }

  @override
  String minutes(String count) {
    return '$count min';
  }

  @override
  String get findTitle => 'Find care';

  @override
  String get tabProviders => 'Providers';

  @override
  String get tabFacilities => 'Facilities';

  @override
  String get choosePlace => 'Choose a place';

  @override
  String get choosePlaceTitle => 'Search near where?';

  @override
  String get locationPrivacy =>
      'Your position is used for this search only. It is not stored or sent anywhere else.';

  @override
  String get myLocation => 'My location';

  @override
  String get orPickCity => 'Or pick a city';

  @override
  String get locationDenied =>
      'Location permission was refused. Pick a city, or allow location in the phone settings.';

  @override
  String get locationOff =>
      'Location is turned off on the phone. Turn it on or pick a city.';

  @override
  String get cityDar => 'Dar es Salaam';

  @override
  String get cityDodoma => 'Dodoma';

  @override
  String get cityArusha => 'Arusha';

  @override
  String get cityMwanza => 'Mwanza';

  @override
  String get cityMbeya => 'Mbeya';

  @override
  String get cityZanzibar => 'Zanzibar';

  @override
  String get filtersTitle => 'Filters';

  @override
  String get filterService => 'Service';

  @override
  String get filterMode => 'Delivery mode';

  @override
  String get filterProfession => 'Profession';

  @override
  String get filterRadius => 'Starting distance';

  @override
  String get filterOpenNow => 'Open now';

  @override
  String get filterAny => 'Any';

  @override
  String get filtersReset => 'Clear filters';

  @override
  String get filtersApply => 'Apply';

  @override
  String get searchFacilityHint =>
      'Search by facility name (3 or more letters)';

  @override
  String get noResultsTitle => 'No results';

  @override
  String noResultsBody(String km) {
    return 'We found nothing within $km km. Try removing filters or choosing another place.';
  }

  @override
  String searchWidened(String km) {
    return 'Nothing closer was found, so we searched up to $km km.';
  }

  @override
  String get openNow => 'Open now';

  @override
  String get closedNow => 'Closed';

  @override
  String get facilityDetailTitle => 'Facility';

  @override
  String get facilityServices => 'Services offered';

  @override
  String get facilityNoServices => 'The facility has not listed services.';

  @override
  String get facilityClaimsNote =>
      'The services are listed by the facility itself. To book, choose a provider.';

  @override
  String get providerProfileTitle => 'Provider';

  @override
  String get verifiedProfessional => 'Registration verified';

  @override
  String get providerWorksAt => 'Works at';

  @override
  String get bookAppointment => 'Book an appointment';

  @override
  String get bookingTitle => 'Book an appointment';

  @override
  String get availableTimes => 'Available times';

  @override
  String get noSlotsTitle => 'No open slots';

  @override
  String get noSlotsBody =>
      'This provider has no open slots in the next 14 days. Try again later.';

  @override
  String get bookingFor => 'Who is the appointment for?';

  @override
  String get bookingForMyself => 'Myself';

  @override
  String get homeVisitNotice =>
      'This service is given at your home. Only the provider sees your address, and it is erased after the visit.';

  @override
  String get fieldVisitAddress => 'Visit address';

  @override
  String get visitAddressHelp =>
      '10 to 200 characters: street, building, landmark.';

  @override
  String get invalidVisitAddress => 'The address must be 10 to 200 characters.';

  @override
  String equipmentAcknowledge(String equipment) {
    return 'I understand about the equipment: $equipment';
  }

  @override
  String get mustAcknowledgeEquipment =>
      'Confirm you understand about the equipment before continuing.';

  @override
  String get bookingNoPayment =>
      'Payments are not connected yet. Nothing is charged when you book.';

  @override
  String get bookingConfirm => 'Send appointment request';

  @override
  String get slotTaken => 'Someone else took this slot. Choose another time.';

  @override
  String get bookingRule =>
      'This appointment cannot be booked. Check the dependant, address or time.';

  @override
  String get bookedTitle => 'Request sent';

  @override
  String get bookedHeadline => 'Your request was sent';

  @override
  String get bookedExplain =>
      'The appointment is confirmed when the provider accepts. They have 12 hours to answer; if not, the slot is released and you are told.';

  @override
  String get viewAppointment => 'View appointment';

  @override
  String get backToHome => 'Back to home';

  @override
  String get myAppointmentsTitle => 'My appointments';

  @override
  String get providerAppointmentsTitle => 'Assigned appointments';

  @override
  String get tabUpcoming => 'Upcoming';

  @override
  String get tabPast => 'Past';

  @override
  String get tabCancelled => 'Cancelled';

  @override
  String get noAppointmentsTitle => 'No appointments';

  @override
  String get noAppointmentsBody => 'Appointments will appear here.';

  @override
  String get appointmentDetailsTitle => 'Appointment details';

  @override
  String get waitingForProvider =>
      'Waiting for the provider to accept. They have 12 hours to answer.';

  @override
  String get rescheduledNote =>
      'This appointment was moved from an earlier one.';

  @override
  String get cancelAppointmentTitle => 'Cancel appointment';

  @override
  String get cancelAppointmentBody =>
      'The slot is released and the provider is told.';

  @override
  String get cancelLateWarning =>
      'The appointment starts in under 120 minutes. Cancelling now is recorded as late. There is no fee for now.';

  @override
  String get cancelAppointmentYes => 'Cancel appointment';

  @override
  String get reschedule => 'Reschedule';

  @override
  String get checkInByStaff =>
      'When you arrive, the facility\'s staff check you in. You cannot check yourself in from the app.';

  @override
  String get rescheduleTitle => 'Reschedule';

  @override
  String rescheduleCurrent(String when) {
    return 'Now: $when';
  }

  @override
  String get rescheduleExplain =>
      'The current appointment is cancelled and a new request goes to the same provider for approval.';

  @override
  String get rescheduleConfirm => 'Move it';

  @override
  String get rescheduleRule =>
      'This appointment cannot be moved. It may have started, or the slot is not this provider\'s.';

  @override
  String get declineTitle => 'Decline the request?';

  @override
  String get declineBody => 'The patient is told and the slot is released.';

  @override
  String get declineYes => 'Decline';

  @override
  String get decisionConflict =>
      'This request was already decided or has expired.';

  @override
  String get decisionRule =>
      'You cannot accept now. Check the status of your registration.';

  @override
  String get startConsultation => 'Start consultation';

  @override
  String get askToReschedule => 'Ask to reschedule';

  @override
  String get markNoShow => 'Patient did not come';

  @override
  String get outcomeConflict =>
      'The outcome cannot be recorded for this appointment now.';

  @override
  String get encounterStartConflict =>
      'The consultation for this appointment has already started.';

  @override
  String get encounterStartRule =>
      'The consultation cannot start now. The appointment must be accepted.';

  @override
  String get visitHistoryTitle => 'Visit history';

  @override
  String get visitHistoryHint =>
      'Consultations you have had and their records.';

  @override
  String get visitDetailTitle => 'Visit details';

  @override
  String get visitsEmptyTitle => 'No visits';

  @override
  String get visitsEmptyBody =>
      'Completed and ongoing consultations will appear here.';

  @override
  String get providerConsultationsTitle => 'My consultations';

  @override
  String get consultationTitle => 'Consultation';

  @override
  String get recordWrite => 'Write a record';

  @override
  String get recordAmend => 'Amend';

  @override
  String get recordSign => 'Sign';

  @override
  String get recordSignedWarning =>
      'A signed record can never be changed or deleted. A mistake is corrected with a new record that amends it.';

  @override
  String get fieldRecordType => 'Record type';

  @override
  String get fieldRecordBody => 'Text (plain text)';

  @override
  String get recordBodyInvalid => 'Enter between 1 and 4000 characters.';

  @override
  String get recordConflict => 'This record was already written.';

  @override
  String get recordRule =>
      'The record was not accepted. Avoid HTML tags and control characters; once completed you can only amend.';

  @override
  String get completedOnlyAmend =>
      'The consultation is completed. You can only add amending records.';

  @override
  String get completeConsultation => 'Complete consultation';

  @override
  String get completeConsultationTitle => 'Complete the consultation?';

  @override
  String get completeConsultationBody =>
      'After this you can only add amending records.';

  @override
  String get completeConsultationYes => 'Complete';

  @override
  String get completeConflict =>
      'This consultation is already completed, or you cannot complete it.';

  @override
  String get nursingTitle => 'Nursing services';

  @override
  String get nursingHint => 'Published nursing procedures.';

  @override
  String get nursingProviderHint =>
      'Published procedures and their instructions.';

  @override
  String get nursingEmptyTitle => 'No procedures yet';

  @override
  String get nursingEmptyBody =>
      'Procedures appear here once clinical governance has published them.';

  @override
  String get nursingBookingNote =>
      'Prices are not shown for now. To receive a service, book a nursing appointment with a provider.';

  @override
  String get requiresPrescription => 'Needs a prescription';

  @override
  String get requiresReferral => 'Needs a referral';

  @override
  String get bringOwnItems => 'Patient brings some items';

  @override
  String get procPrerequisites => 'Prerequisites';

  @override
  String get procExclusions => 'Who should not have it';

  @override
  String get procEscalation => 'When to escalate';

  @override
  String get procInfectionPrevention => 'Infection prevention';

  @override
  String get procWaste => 'Waste disposal';

  @override
  String get procAfterCare => 'Aftercare';

  @override
  String get procItems => 'Items needed';

  @override
  String get procedureRecord => 'Record a procedure';

  @override
  String get fieldProcedure => 'Procedure';

  @override
  String get fieldOutcome => 'Outcome';

  @override
  String get fieldReason => 'Reason (required)';

  @override
  String get fieldNoteOptional => 'Note (optional)';

  @override
  String get procedureReasonHint =>
      'Write the reason it was not done or was escalated.';

  @override
  String get procedureNoteRequired => 'Write the reason.';

  @override
  String get procedureChecksRequired =>
      'Confirm every check before recording it as performed.';

  @override
  String get procedureConflict =>
      'This procedure is already recorded as performed in this consultation.';

  @override
  String get procedureRule =>
      'The procedure was not accepted. Check the checks, your profession and the consultation type.';

  @override
  String get checkSuitability =>
      'I confirmed the patient is suitable for this procedure';

  @override
  String get checkEquipment => 'Equipment and consumables are checked';

  @override
  String get checkPrescription => 'Prescription or referral verified';

  @override
  String get checkPatientItems => 'Items the patient brought are verified';

  @override
  String get checkWaste => 'Waste was disposed of correctly';

  @override
  String get checkInstructions => 'Instructions were given to the patient';

  @override
  String get moreTitle => 'More';

  @override
  String get moreAvailable => 'Available now';

  @override
  String get moreSoon => 'Coming soon';

  @override
  String get previewSurveyTitle => 'Health questionnaire';

  @override
  String get previewSurveyHeight => 'How tall are you?';

  @override
  String get previewSurveyPain => 'Where do you have discomfort or pain?';

  @override
  String get previewSurveyGoals => 'Your goals';

  @override
  String get bodyHead => 'Head';

  @override
  String get bodyChest => 'Chest';

  @override
  String get bodyAbdomen => 'Abdomen';

  @override
  String get bodyBack => 'Back';

  @override
  String get bodyArms => 'Arms';

  @override
  String get bodyLegs => 'Legs';

  @override
  String get previewHealthTitle => 'Health summary';

  @override
  String get catMedical => 'Medical';

  @override
  String get catPersonal => 'Personal';

  @override
  String get catLifestyle => 'Lifestyle';

  @override
  String get catActivity => 'Activity';

  @override
  String get medConditions => 'Diagnosed conditions';

  @override
  String get medAllergies => 'Allergies';

  @override
  String get medMedications => 'Medications';

  @override
  String get medVaccinations => 'Vaccinations';

  @override
  String get medFamily => 'Family history';

  @override
  String get medSurgery => 'Surgical history';

  @override
  String get previewLabTitle => 'Lab results';

  @override
  String get previewLabResult => 'Test';

  @override
  String get previewStatus => 'Status';

  @override
  String get previewDownloadReport => 'Download report';

  @override
  String get period1d => '1 day';

  @override
  String get period1w => '1 week';

  @override
  String get period1m => '1 month';

  @override
  String get period1y => '1 year';

  @override
  String get previewMedicationTitle => 'Medication record';

  @override
  String get previewPrescriptionsTitle => 'Prescriptions';

  @override
  String get previewMedicine => 'Medicine';

  @override
  String get chipNew => 'New';

  @override
  String get chipActive => 'Active';

  @override
  String get chipOffers => 'Offers';

  @override
  String get previewProgress => 'Prescription steps';

  @override
  String get previewQrTitle => 'QR code for collecting medicine';

  @override
  String get previewSendPharmacies => 'Send to pharmacies';

  @override
  String get previewRefill => 'Request a refill';

  @override
  String get previewTelehealthTitle => 'Video call and chat';

  @override
  String get previewChatTitle => 'Messages';

  @override
  String get previewMessageHint => 'Type a message';

  @override
  String get previewQueueTitle => 'Queue';

  @override
  String get previewQueueNumber => 'Your queue number';

  @override
  String get previewQueueNowServing => 'Now serving';

  @override
  String get previewYourTurn => 'It is your turn';

  @override
  String get previewCreatePrescriptionTitle => 'Create a prescription';

  @override
  String get previewMedicineName => 'Medicine name';

  @override
  String get previewDose => 'Dose';

  @override
  String get timeMorning => 'Morning';

  @override
  String get timeNoon => 'Noon';

  @override
  String get timeEvening => 'Evening';

  @override
  String get foodBefore => 'Before food';

  @override
  String get foodAfter => 'After food';

  @override
  String get previewAnotherMedicine => 'Another medicine';

  @override
  String get previewCreateAction => 'Create prescription';

  @override
  String get homeWelcomeBack => 'Welcome back';

  @override
  String get homeHeroTitle => 'Your health journey starts here';

  @override
  String get homeHeroAction => 'Book an appointment today';

  @override
  String get actionBook => 'Book appointment';

  @override
  String get actionLabResults => 'Lab results';

  @override
  String get actionRecords => 'Medical records';

  @override
  String get actionVirtual => 'Consultation (virtual)';

  @override
  String get homeFeatured => 'Featured services';

  @override
  String get homeSupportTitle => '24/7 health support';

  @override
  String get homeSupportText => 'We are always here for you';

  @override
  String get recordsTitle => 'Medical records';

  @override
  String get recordsVisitsHint => 'View past visits';

  @override
  String get recordsPrescriptionsHint => 'Your prescriptions';

  @override
  String get recordsLabHint => 'Test results and reports';

  @override
  String get recordsRadiology => 'Radiology';

  @override
  String get recordsRadiologyHint => 'Imaging reports';

  @override
  String get labResultsSummary => 'Results summary';

  @override
  String get queueLiveUpdate => 'Live queue update';

  @override
  String get filterAll => 'All';

  @override
  String get bookShort => 'Book';

  @override
  String get stepTime => 'Select time';

  @override
  String get stepDetails => 'Your details';

  @override
  String get stepConfirm => 'Confirm';

  @override
  String get bookingNext => 'Next step';

  @override
  String get cancelShort => 'Cancel';

  @override
  String get brandTagline => 'Better care, healthier you';

  @override
  String get stepRegistration => 'Registration number';

  @override
  String get patientIdTitle => 'Your Patient ID';

  @override
  String get patientIdHeadline => 'You are registered';

  @override
  String get patientIdExplain =>
      'This is the number that identifies you on Afya Hub. Use it when a health facility needs to identify you.';

  @override
  String get patientIdNotPassword =>
      'It is not a password. It does not let anyone sign in to your account.';

  @override
  String get patientIdCaution =>
      'It also stays in Profile. Share it with care: anyone who has it can look you up.';

  @override
  String get previewHealthStatusTitle => 'Health status';

  @override
  String get hsOverall => 'Overall status';

  @override
  String get hsTabAnalytics => 'Analytics';

  @override
  String get hsTabCompare => 'Comparisons';

  @override
  String get hsTrend => 'Trend';

  @override
  String get hsHighlights => 'Highlights';

  @override
  String get hsPeriodDay => '1 day';

  @override
  String get hsPeriodWeek => '1 week';

  @override
  String get hsPeriodMonth => '1 month';

  @override
  String get hsPeriodYear => '1 year';

  @override
  String get hsNormal => 'Normal';

  @override
  String get hsAbnormal => 'Abnormal';

  @override
  String get hsReport => 'Report';

  @override
  String get previewActivityTitle => 'Activity';

  @override
  String get actBloodPressure => 'Blood pressure';

  @override
  String get actHeartRate => 'Heart rate';

  @override
  String get actSteps => 'Steps';

  @override
  String get actShared => 'Shared materials';

  @override
  String get previewRxDetailTitle => 'Prescription details';

  @override
  String get rxPickUp => 'Pick up';

  @override
  String get rxDelivery => 'Delivery';

  @override
  String get rxRefill => 'Refill reminder';

  @override
  String get rxHelp => 'Help with this medicine';

  @override
  String get rxDetails => 'Details';

  @override
  String get rxDose => 'Dose';

  @override
  String get rxDuration => 'Duration';

  @override
  String get previewCheckInTitle => 'Check-in';

  @override
  String get ciWelcome => 'Welcome to mobile check-in';

  @override
  String get ciWelcomeBody =>
      'When you arrive, the facility\'s staff check you in. You cannot check yourself in from the app.';

  @override
  String get ciYourTurn => 'Now it\'s your turn';

  @override
  String get ciRoom => 'Room';

  @override
  String get ciQueue => 'Your queue number';

  @override
  String get previewEmergencyContactTitle => 'Emergency contact';

  @override
  String get ecIntro =>
      'Optional. Someone we can call in an emergency. We explain why we ask before anything is saved.';

  @override
  String get ecName => 'Contact name';

  @override
  String get ecPhone => 'Phone number';

  @override
  String get ecRelationship => 'Relationship';

  @override
  String get ecSave => 'Save contact';

  @override
  String get previewPrivacyTitle => 'Privacy centre';

  @override
  String get pcNotice => 'Privacy notice';

  @override
  String get pcNoticeBody => 'Read how your information is used and protected.';

  @override
  String get pcConsents => 'Your permissions';

  @override
  String get pcConsentsBody => 'Review and change the permissions you gave.';

  @override
  String get pcRequest => 'Request a copy of your data';

  @override
  String get pcRequestBody =>
      'You are told when your request has been handled.';

  @override
  String get previewPharmacyTitle => 'Pharmacy';

  @override
  String get phSearchHint => 'Search by medicine name or ingredient';

  @override
  String get phStrength => 'Strength';

  @override
  String get phForm => 'Dosage form';

  @override
  String get phPack => 'Pack size';

  @override
  String get phRxRequired => 'Prescription required';

  @override
  String get phStock => 'Stock updated';

  @override
  String get phStatusAwaiting => 'Awaiting pharmacist';

  @override
  String get phStatusAccepted => 'Accepted';

  @override
  String get phStatusAlternative => 'Alternative proposed';

  @override
  String get phStatusUnavailable => 'Unavailable';

  @override
  String get phReviewState => 'Pharmacist review state';

  @override
  String get previewFollowUpTitle => 'Follow-up';

  @override
  String get fuNotice => 'You have a care follow-up to complete';

  @override
  String get fuQuestion => 'How do you feel today compared with your visit?';

  @override
  String get fuBetter => 'Better';

  @override
  String get fuSame => 'The same';

  @override
  String get fuWorse => 'Worse';

  @override
  String get fuRedFlag =>
      'If you notice warning signs, call the emergency number now. Do not wait for the app to answer.';

  @override
  String get fuReviewed => 'Not yet reviewed by a professional';

  @override
  String get fuNoMonitoring =>
      'This is not continuous monitoring. A professional reviews your answers.';

  @override
  String get previewTeleCheckTitle => 'Before your session';

  @override
  String get tcCamera => 'Camera';

  @override
  String get tcMic => 'Microphone';

  @override
  String get tcNetwork => 'Network';

  @override
  String get tcPrivacy => 'Find a quiet, private place.';

  @override
  String get tcWaiting => 'Waiting room';

  @override
  String get tcWaitingBody =>
      'The professional lets you in when ready. There is no permanent meeting link.';

  @override
  String get tcFallback =>
      'If the connection drops, the professional will phone you.';

  @override
  String get tcEnded => 'Session ended';

  @override
  String get tcNextSteps => 'Next steps';

  @override
  String get availTitle => 'My availability';

  @override
  String get availHint => 'Publish and withdraw the times patients can book';

  @override
  String get availIntro =>
      'Patients see open times only. A booked time cannot be withdrawn: cancel the appointment first.';

  @override
  String get availPublish => 'Publish time';

  @override
  String get availPublishTitle => 'Publish open time';

  @override
  String get availEmpty => 'You have not published any upcoming time yet.';

  @override
  String get availStateOpen => 'Open';

  @override
  String get availStateBooked => 'Booked';

  @override
  String get availStateWithdrawn => 'Withdrawn';

  @override
  String get availWithdraw => 'Withdraw';

  @override
  String get availWithdrawTitle => 'Withdraw this time?';

  @override
  String get availWithdrawBody => 'Patients will no longer be able to book it.';

  @override
  String get availWithdrawDone => 'The time was withdrawn.';

  @override
  String get availWithdrawBooked =>
      'A booked time cannot be withdrawn. Cancel the appointment first.';

  @override
  String get availFacility => 'Facility';

  @override
  String get availFamily => 'Service';

  @override
  String get availMode => 'How it is delivered';

  @override
  String get availEquipment => 'Who brings the equipment?';

  @override
  String get availEquipmentHint =>
      'The patient sees this before booking and must accept it.';

  @override
  String get availDate => 'Date';

  @override
  String get availFrom => 'From';

  @override
  String get availTo => 'To';

  @override
  String get availSlotLength => 'Length of each slot';

  @override
  String availMinutes(String n) {
    return '$n minutes';
  }

  @override
  String availSlotCount(String n) {
    return 'Slots that will be created: $n';
  }

  @override
  String availPublished(String n) {
    return '$n slots were published.';
  }

  @override
  String get availNoFacility =>
      'You have no verified facility to publish time at. An affiliation request must be approved first.';

  @override
  String get availErrSoon =>
      'The time must start at least 30 minutes from now.';

  @override
  String get availErrFar => 'The time must be within 60 days.';

  @override
  String get availErrOrder => 'The end must be after the start.';

  @override
  String get availErrFit =>
      'The window must divide exactly into slots of the chosen length.';

  @override
  String get availErrMax => 'A window holds at most 60 slots.';

  @override
  String get availErrRule =>
      'The server refused this time: the facility does not offer this service this way, you have no approved affiliation, or you reached the limit of open slots.';

  @override
  String get availErrOverlap =>
      'This overlaps another open time you already have.';

  @override
  String get labPast12 => 'Past 12 months';

  @override
  String get trendTitle => 'Result trend';

  @override
  String get trendRange => 'Range';

  @override
  String get periodAll => 'All';

  @override
  String get medAntibiotics => 'Antibiotics';

  @override
  String get medAntacids => 'Antacids';

  @override
  String get medInhalers => 'Inhalers';

  @override
  String get rangeIn => 'In range';

  @override
  String get rangeBelow => 'Below range';

  @override
  String get rangeAbove => 'Above range';

  @override
  String get hsOverallCaps => 'OVERALL HEALTH STATUS';

  @override
  String get hsBasedOn => 'Based on reports';

  @override
  String get hsLatest => 'Latest report analysis';

  @override
  String get hsLatestCard => 'Latest test';

  @override
  String get previewEPrescriptionTitle => 'E-prescription';

  @override
  String get rxMedication => 'Medication';

  @override
  String get rxFrequency => 'Frequency / Dose';

  @override
  String get rxComments => 'Comments';

  @override
  String get rxDetailsTitle => 'E-prescription details';

  @override
  String get rxId => 'E-prescription ID';

  @override
  String get rxIssued => 'Issued date';

  @override
  String get rxOverview => 'Overview';

  @override
  String get rxBrand => 'Brand name';

  @override
  String get rxPrice => 'Price';

  @override
  String get rxDeliveryMethod => 'Delivery method';

  @override
  String get rxPrescribedBy => 'Prescribed by';

  @override
  String get previewRefillTitle => 'Set refill reminder';

  @override
  String get refillIntro =>
      'Stay on track with your medications. Get notified when it\'s time to refill.';

  @override
  String get refillAll => 'All reminders';

  @override
  String get refillLeft => 'Refills left';

  @override
  String get refillLast => 'Last refilled';

  @override
  String get refillDue => 'Due';

  @override
  String get previewHelpTitle => 'Prescription help';

  @override
  String get helpTitle => 'I need help with my prescription';

  @override
  String get helpBody =>
      'Do you have any trouble with your prescription? Let\'s get in touch.';

  @override
  String get helpChat => 'Chat live support';

  @override
  String get helpAssistant => 'Ask the assistant';

  @override
  String get qrExpires => 'Expires soon';

  @override
  String get qrCollected => 'Mark as collected';

  @override
  String get qrOptions => 'Options';

  @override
  String get qrValidity => 'Valid until';

  @override
  String get qrIssuedBy => 'Issued by';

  @override
  String get ciHi => 'Hi';

  @override
  String get ciProgram => 'Here\'s your program for today.';

  @override
  String get ciNextUp => 'Next up today';

  @override
  String get ciSeeDetails => 'See details';

  @override
  String get ciArrived => 'I\'ve arrived';

  @override
  String get ciOther => 'Other appointments';

  @override
  String get ciSeeAll => 'See all';

  @override
  String get ciUpcoming => 'Upcoming';

  @override
  String get ciCheckedIn => 'Checked in';

  @override
  String get ciNumber => 'Number';

  @override
  String get ciLobby => 'You\'re in the correct lobby';

  @override
  String get ciWait => 'Please sit down and wait to be called in.';

  @override
  String get ciCalledIn => 'Called in';

  @override
  String get ciArrivedLbl => 'Arrived';

  @override
  String get ciInfo => 'Info';

  @override
  String get ciCalledBody => 'You\'ve been called in for your appointment.';

  @override
  String get ciVerify => 'First, let\'s verify your identity';

  @override
  String get ciStart => 'Start identification';

  @override
  String get surveyTitle => 'Personal details';

  @override
  String get surveyHeight => 'How tall are you?';

  @override
  String get surveyBmi => 'Calculating your body mass index';

  @override
  String get surveyBmiBody =>
      'BMI is a quick way to see if your weight is healthy for your height.';

  @override
  String get surveyPain => 'Do you have any discomfort or pain in these areas?';

  @override
  String get surveyPainHint => 'Choose all that apply';

  @override
  String get surveyNoIssues => 'I have no issues';

  @override
  String get bodyKnees => 'Knees';

  @override
  String get bodyElbows => 'Elbows';

  @override
  String get bodyNeck => 'Neck';

  @override
  String get myHealth => 'My health';

  @override
  String get hubMedical => 'Medical';

  @override
  String get hubPersonal => 'Personal';

  @override
  String get hubLifestyle => 'Lifestyle';

  @override
  String get hubDiscover => 'Discover';

  @override
  String get hubYourAppointments => 'Your appointments';

  @override
  String get hubNextAppointment => 'Next appointment';

  @override
  String get medDiagnosed => 'Diagnosed conditions';

  @override
  String get medIllness => 'Illness';

  @override
  String get medSurgical => 'Surgical history';

  @override
  String get callEnd => 'End call';

  @override
  String get chatToday => 'Today';

  @override
  String get chatVoice => 'Voice message';

  @override
  String get chatType => 'Type your message ...';

  @override
  String get rxRecent => 'Your recent prescriptions';

  @override
  String get rxViewAll => 'View all prescriptions';

  @override
  String get rxStepCollect => 'Collect';

  @override
  String get rxStepDispensed => 'Dispensed';

  @override
  String get rxWaiting => 'Waiting for offers from pharmacies';

  @override
  String get rxSendMore => 'Send to more pharmacies';

  @override
  String get rxMedicines => 'Medicines';

  @override
  String get rxNote => 'Important note';

  @override
  String get rxTypeHere => 'Type here';

  @override
  String get rxToBeTaken => 'To be taken';

  @override
  String get rxMedicationTime => 'Medication time';

  @override
  String get timeNight => 'Night';

  @override
  String get unitWeek => '1 week';

  @override
  String get homeFeaturedVirtual => 'Online doctor consultation';

  @override
  String get homeFeaturedVirtualText => 'Talk to a doctor by video or message';
}
