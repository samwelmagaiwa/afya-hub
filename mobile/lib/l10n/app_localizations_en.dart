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
      'Professionals and staff sign in on the secure page of our identity provider. This app never sees your password.';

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
      'Enter a mobile number such as 0712 345 678. For another country, start with + and the country code.';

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
  String get resumeConsultation => 'Continue consultation';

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

  @override
  String get profileTabAbout => 'About';

  @override
  String get profileTabAvailability => 'Availability';

  @override
  String get providerOpenDaysHint =>
      'Open days and times in the next 14 days. You choose a time when you book.';

  @override
  String get apptAwaitingPayment => 'Waiting for payment';

  @override
  String get apptInProgress => 'In progress';

  @override
  String get reasonPaymentNotMade => 'Payment was not made in time';

  @override
  String get notifProviderArrived => 'Your provider has arrived';

  @override
  String get notifPaymentRequired => 'Payment is needed';

  @override
  String get notifPaid => 'Payment received';

  @override
  String get payTitle => 'Payment';

  @override
  String get payCta => 'Pay now';

  @override
  String payDueBy(String time) {
    return 'Pay before $time';
  }

  @override
  String get payNeededNote => 'Payment is needed to confirm this appointment.';

  @override
  String get payPriceSection => 'Price';

  @override
  String get payService => 'Service';

  @override
  String get payTravel => 'Travel';

  @override
  String get payConsumables => 'Consumables';

  @override
  String get payFee => 'Platform fee';

  @override
  String get payTax => 'Tax';

  @override
  String get payTotal => 'Total';

  @override
  String get payInvoice => 'Record number';

  @override
  String get payRecordNote => 'This is a payment record, not a tax invoice.';

  @override
  String get payStatusInitiated => 'The payment is being started.';

  @override
  String get payStatusPending =>
      'We are waiting for the payment provider to confirm. Complete the payment as the provider asks, then check the status here.';

  @override
  String get payStatusSucceeded => 'Payment received. Thank you.';

  @override
  String get payStatusFailed =>
      'The payment did not go through. You can try again.';

  @override
  String get payStatusExpired =>
      'The payment time ran out. You can start again.';

  @override
  String get payCheck => 'Check status';

  @override
  String get payNotAvailable =>
      'Online payments are not switched on yet, or this appointment does not need payment now.';

  @override
  String get payFreeNote => 'There is no charge for this appointment.';

  @override
  String get payRefunds => 'Refunds';

  @override
  String get payRefundFull => 'Fully refunded.';

  @override
  String get payRefundPartial => 'Partly refunded.';

  @override
  String get payRefundRequired =>
      'Money arrived that the appointment cannot use. It will be refunded.';

  @override
  String get payDisputed =>
      'The payment provider has an open dispute on this payment.';

  @override
  String get refundRequested => 'Waiting for a decision';

  @override
  String get refundApproved => 'Approved';

  @override
  String get refundSubmitted => 'Sent to the payment provider';

  @override
  String get refundSucceeded => 'Refunded';

  @override
  String get refundFailed => 'Did not go through';

  @override
  String get refundRejected => 'Declined';

  @override
  String get refundReasonCancelled => 'The appointment was cancelled';

  @override
  String get refundReasonNotPayable => 'The appointment could not be paid for';

  @override
  String get refundReasonService => 'A problem with the service';

  @override
  String get refundReasonDuplicate => 'Duplicate payment';

  @override
  String get refundReasonGoodwill => 'Goodwill';

  @override
  String get refundReasonOther => 'Another reason';

  @override
  String get prescriptionsTitle => 'Prescriptions';

  @override
  String get prescriptionsEmptyTitle => 'No prescriptions yet';

  @override
  String get prescriptionsEmptyBody =>
      'When a doctor prescribes after a visit, the prescription appears here.';

  @override
  String get prescStatusActive => 'Active';

  @override
  String get prescStatusCancelled => 'Cancelled';

  @override
  String get prescStatusExpired => 'Expired';

  @override
  String get prescDetailTitle => 'Prescription';

  @override
  String prescIssuedOn(String date) {
    return 'Issued $date';
  }

  @override
  String prescValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String prescBy(String name) {
    return 'By $name';
  }

  @override
  String prescMedicineCount(String count) {
    return 'Medicines: $count';
  }

  @override
  String get prescRoute => 'Route';

  @override
  String get prescDose => 'Dose';

  @override
  String get prescFrequency => 'How often';

  @override
  String get prescDuration => 'Duration';

  @override
  String prescDays(String days) {
    return '$days days';
  }

  @override
  String get prescQuantity => 'Quantity';

  @override
  String get prescInstructions => 'Instructions';

  @override
  String get prescPatientRef => 'Patient reference';

  @override
  String get prescSignedNote =>
      'Signed by the prescriber and cannot be changed.';

  @override
  String prescCancelledOn(String date) {
    return 'Cancelled $date';
  }

  @override
  String get prescReasonEnteredInError => 'Entered in error';

  @override
  String get prescReasonClinicalChange => 'Clinical change';

  @override
  String get prescReasonPatientRequest => 'Patient request';

  @override
  String get prescReasonReplaced => 'Replaced by a new one';

  @override
  String get routeOral => 'Oral';

  @override
  String get routeTopical => 'Topical';

  @override
  String get routeInhaled => 'Inhaled';

  @override
  String get routeOphthalmic => 'Eye';

  @override
  String get routeOtic => 'Ear';

  @override
  String get routeNasal => 'Nasal';

  @override
  String get routeRectal => 'Rectal';

  @override
  String get routeVaginal => 'Vaginal';

  @override
  String get routeSublingual => 'Under the tongue';

  @override
  String get routeInjection => 'Injection';

  @override
  String get routeOther => 'Other';

  @override
  String get prescribeAction => 'Prescribe';

  @override
  String get prescribeTitle => 'New prescription';

  @override
  String prescribeMedicineHeading(String n) {
    return 'Medicine $n';
  }

  @override
  String get prescribeAddMedicine => 'Add a medicine';

  @override
  String get prescribeRemoveMedicine => 'Remove this medicine';

  @override
  String get prescribeMedicine => 'Medicine';

  @override
  String get prescribeStrength => 'Strength (optional, e.g. 500 mg)';

  @override
  String get prescribeForm => 'Form (optional, e.g. capsule)';

  @override
  String get prescribeDose => 'Dose (e.g. 1 capsule)';

  @override
  String get prescribeFrequency => 'How often (e.g. three times a day)';

  @override
  String get prescribeDurationDays => 'Days of use (1 to 90)';

  @override
  String get prescribeQuantity => 'Quantity (1 to 1000)';

  @override
  String get prescribeQuantityUnit => 'Unit (e.g. capsules)';

  @override
  String get prescribeInstructions => 'Instructions (optional)';

  @override
  String get prescribeValidFor => 'Valid for days (1 to 90)';

  @override
  String get prescribeAttest =>
      'I confirm that no controlled medicine is in this prescription.';

  @override
  String get prescribeSubmit => 'Sign and send';

  @override
  String get prescribeRequired => 'This field is required';

  @override
  String get prescribeNumber => 'Enter a number in the allowed range';

  @override
  String get prescribeText => 'Plain text only, without characters like < or >';

  @override
  String get prescribeDuplicate => 'A medicine can appear only once';

  @override
  String get prescribeAttestRequired => 'Confirm before sending';

  @override
  String get prescribeRule =>
      'The prescription was not accepted. The consultation must be in progress, you must be responsible for it, and the limit must not be reached.';

  @override
  String get prescribeDone => 'The prescription was signed and sent';

  @override
  String get prescribeRulesNote =>
      'Once sent it cannot be changed, only cancelled by you.';

  @override
  String get prescCancelAction => 'Cancel prescription';

  @override
  String get prescCancelTitle => 'Cancel this prescription?';

  @override
  String get prescCancelBody =>
      'The patient will no longer be able to use it. This cannot be undone. Choose a reason:';

  @override
  String get prescCancelRule =>
      'This prescription cannot be cancelled now (it is not yours, or it is no longer active).';

  @override
  String get depIdentityAction => 'View name and date of birth';

  @override
  String get depIdentityTitle => 'Dependant\'s details';

  @override
  String get arrivalAction => 'I have arrived';

  @override
  String get arrivalNotNow =>
      'Arrival can be recorded from 60 minutes before the visit until 60 minutes after it ends, for a confirmed home visit.';

  @override
  String get arrivalDone => 'Arrival recorded. The patient has been told.';

  @override
  String get payExpires => 'Expires';

  @override
  String get fmDetailsSection => 'Facility details';

  @override
  String get fmLegalName => 'Legal name';

  @override
  String get fmTradingName => 'Trading name';

  @override
  String get fmHfr => 'HFR number';

  @override
  String get fmAddress => 'Address';

  @override
  String get fmJurisdiction => 'Jurisdiction';

  @override
  String get fmYourRole => 'Your role';

  @override
  String get fmRoleOwner => 'Owner';

  @override
  String get fmRoleAdmin => 'Administrator';

  @override
  String get fmRoleStaff => 'Staff';

  @override
  String get fmOperational =>
      'The facility is operating and can take bookings.';

  @override
  String get fmNotOperational =>
      'The facility cannot take bookings yet: it must be verified and have a verified licence that has not expired.';

  @override
  String get fmHoursSection => 'Opening hours';

  @override
  String get fmHoursNone => 'Opening hours are not set.';

  @override
  String get fmClosed => 'Closed';

  @override
  String get fmEdit => 'Edit';

  @override
  String get fmEditTitle => 'Edit facility';

  @override
  String get fmEditHint =>
      'Trading name and opening hours. Every change is kept in the history.';

  @override
  String get fmOpens => 'Opens';

  @override
  String get fmCloses => 'Closes';

  @override
  String get fmHoursOrder => 'Closing time must be after opening time.';

  @override
  String get fmSaved => 'Changes saved.';

  @override
  String get fmRule =>
      'The facility cannot take this change now (a rejected facility cannot be changed).';

  @override
  String get fmLicencesSection => 'Licences';

  @override
  String get fmLicenceNone => 'No licences.';

  @override
  String fmLicenceValidTo(String date) {
    return 'Valid to $date';
  }

  @override
  String get fmLicenceSubmitted => 'Awaiting review';

  @override
  String get fmLicenceVerified => 'Verified';

  @override
  String get fmLicenceRejected => 'Rejected';

  @override
  String get fmLicenceExpired => 'Expired';

  @override
  String get fmLicenceAdd => 'Add a licence';

  @override
  String get fmLicenceIntro =>
      'An officer reviews the licence before it counts. The limit is 10 licences.';

  @override
  String get fmLicenceAuthority => 'Issuing authority';

  @override
  String get fmLicenceType => 'Licence type';

  @override
  String get fmLicenceNumber => 'Licence number';

  @override
  String get fmLicenceEnd => 'Valid until';

  @override
  String get fmLicenceDone => 'The licence was sent for review.';

  @override
  String get fmLicenceConflict =>
      'This licence already exists or the limit was reached.';

  @override
  String get fmManageSection => 'Manage';

  @override
  String get fmServicesTitle => 'Services';

  @override
  String get fmServicesHint => 'What the facility says it offers';

  @override
  String get fmServicesIntro =>
      'This is the facility\'s own claim. A service must fit the type of facility.';

  @override
  String get fmServicesSave => 'Save services';

  @override
  String get fmServicesRule =>
      'The server refused: the service does not fit this type of facility, or the delivery way is not allowed.';

  @override
  String get fmServicesNone => 'No services listed.';

  @override
  String get fmBranchesTitle => 'Branches';

  @override
  String get fmBranchesHint => 'The facility\'s branches';

  @override
  String get fmBranchesEmpty => 'No branches';

  @override
  String get fmBranchActive => 'Active';

  @override
  String get fmBranchClosed => 'Closed';

  @override
  String get fmBranchAdd => 'Add a branch';

  @override
  String get fmBranchName => 'Branch name';

  @override
  String get fmBranchAddress => 'Branch address';

  @override
  String get fmBranchLatitude => 'Latitude';

  @override
  String get fmBranchLongitude => 'Longitude';

  @override
  String get fmBranchPlace => 'The location must be inside Tanzania.';

  @override
  String get fmBranchDone => 'The branch was added.';

  @override
  String get fmBranchConflict =>
      'A branch with this name exists, or the limit of 50 branches was reached.';

  @override
  String get fmBranchCloseTitle => 'Close this branch?';

  @override
  String get fmBranchCloseBody =>
      'A branch is closed, never deleted. This cannot be undone.';

  @override
  String get fmBranchCloseYes => 'Close branch';

  @override
  String get fmStaffTitle => 'Staff requests';

  @override
  String get fmStaffHint => 'Professionals asking to work here';

  @override
  String get fmStaffEmptyTitle => 'No requests waiting';

  @override
  String get fmStaffEmptyBody =>
      'When a professional asks to work here, the request appears here.';

  @override
  String fmStaffRequested(String date) {
    return 'Asked $date';
  }

  @override
  String fmStaffSince(String date) {
    return 'From $date';
  }

  @override
  String fmStaffSinceUntil(String start, String end) {
    return '$start to $end';
  }

  @override
  String get fmStaffApprove => 'Approve';

  @override
  String get fmStaffReject => 'Reject';

  @override
  String get fmStaffRejectTitle => 'Reject this request?';

  @override
  String get fmStaffRejectBody =>
      'The professional will not be able to work here.';

  @override
  String get fmStaffOwn => 'You cannot approve your own request.';

  @override
  String get fmStaffConflict =>
      'This request was already decided, or the facility is not verified yet.';

  @override
  String get fmArrPending => 'Waiting';

  @override
  String get fmArrApproved => 'Approved';

  @override
  String get fmArrRejected => 'Rejected';

  @override
  String get fmArrEnded => 'Ended';

  @override
  String get fmWorkEmployee => 'Employee';

  @override
  String get fmWorkContractor => 'Contractor';

  @override
  String get fmWorkVisiting => 'Visiting';

  @override
  String get fmWorkLocum => 'Locum';

  @override
  String get fmHistoryTitle => 'Change history';

  @override
  String get fmHistoryHint => 'What changed and when';

  @override
  String get fmHistoryEmpty => 'No changes yet';

  @override
  String get fmFieldAddress => 'Address';

  @override
  String get fmFieldLocation => 'Location';

  @override
  String get fmFieldTradingName => 'Trading name';

  @override
  String get fmFieldHours => 'Opening hours';

  @override
  String get fmFieldLicenceAdded => 'Licence added';

  @override
  String get fmFieldBranchAdded => 'Branch added';

  @override
  String get fmFieldBranchClosed => 'Branch closed';

  @override
  String get fmFacilityNotFound => 'The facility was not found.';

  @override
  String get fmJoinTitle => 'Work at a facility';

  @override
  String get fmJoinHint => 'Find a verified facility and send a request';

  @override
  String get fmJoinSearch => 'Facility name (3 or more letters)';

  @override
  String get fmJoinSearchAction => 'Search';

  @override
  String get fmJoinShort => 'Type at least 3 letters.';

  @override
  String get fmJoinNone => 'No verified facility matches.';

  @override
  String get fmJoinFormTitle => 'Request to work here';

  @override
  String get fmJoinRole => 'Your role there (e.g. Nurse)';

  @override
  String get fmJoinDepartment => 'Department (optional)';

  @override
  String get fmJoinStart => 'Start date';

  @override
  String get fmJoinArrangement => 'Work arrangement';

  @override
  String get fmJoinCurrent => 'I still work here';

  @override
  String get fmJoinEnd => 'End date';

  @override
  String get fmJoinSubmit => 'Send request';

  @override
  String get fmJoinDone =>
      'Request sent. A facility administrator will decide.';

  @override
  String get fmJoinConflict =>
      'You already have an open or approved request at this facility.';

  @override
  String get fmJoinRule =>
      'The request is not accepted: check the dates and that you have a professional application.';

  @override
  String get fmJoinNotFound => 'This facility does not take requests.';

  @override
  String get poTitle => 'Earnings and payouts';

  @override
  String get poHint => 'Balance, payout number and withdrawals';

  @override
  String get poAvailable => 'Available to withdraw';

  @override
  String poAvailableNote(String days) {
    return 'From visits completed more than $days days ago, with no open dispute.';
  }

  @override
  String poInHold(String days) {
    return 'Waiting period of $days days after the visit';
  }

  @override
  String get poNotCompleted => 'Paid, visit not done yet';

  @override
  String get poDisputed => 'Held by a dispute';

  @override
  String get poCommitted => 'In a payout request';

  @override
  String poShortfall(String amount) {
    return 'Refunds after earlier payouts left $amount paid out above what you earned. It comes off your next earnings.';
  }

  @override
  String get poNumberTitle => 'Payout number';

  @override
  String get poNumberNone => 'No payout number yet.';

  @override
  String poNumberActive(String number) {
    return 'Active: $number';
  }

  @override
  String poNumberPending(String number, String time) {
    return 'Waiting: $number, active from $time';
  }

  @override
  String get poNumberSet => 'Set payout number';

  @override
  String get poNumberChange => 'Change number';

  @override
  String get poNumberCancelChange => 'Cancel this change';

  @override
  String get poNumberCancelled => 'The waiting change was cancelled.';

  @override
  String get poNumberFieldLabel => 'Mobile-money number';

  @override
  String get poNumberFieldHint => '0712 345 678';

  @override
  String get poNumberInvalid =>
      'Enter a Tanzanian mobile number, for example 0712 345 678.';

  @override
  String get poNumberWarn =>
      'The number becomes active after a waiting period of about 48 hours, and you can cancel it until then. You will be told when it changes. Use your own number.';

  @override
  String get poNumberConfirmTitle => 'Use this number?';

  @override
  String poNumberConfirmBody(String number) {
    return '$number\n\nCheck every digit. Money is sent to this number once it is active.';
  }

  @override
  String get poNumberConfirmYes => 'Yes, save it';

  @override
  String poNumberSaved(String time) {
    return 'Saved. The number will be active from $time.';
  }

  @override
  String get poNumberRefused =>
      'This number cannot be used. Try another number that is yours.';

  @override
  String get poAsk => 'Ask for a payout';

  @override
  String get poAskOpen =>
      'A payout request is already open. You can ask again when it is finished.';

  @override
  String get poAskNeedNumber =>
      'Set a payout number first. It becomes active after the waiting period.';

  @override
  String poAskTooLow(String min) {
    return 'You can ask for a payout once at least $min is available.';
  }

  @override
  String get poAmountLabel => 'Amount (TSh)';

  @override
  String poAmountHelp(String min, String max) {
    return 'Between $min and $max. Whole shillings only.';
  }

  @override
  String poAmountInvalid(String min, String max) {
    return 'Enter a whole amount between $min and $max.';
  }

  @override
  String poAmountTooMuch(String max) {
    return 'You can ask for up to $max now.';
  }

  @override
  String get poAskConfirmTitle => 'Send this request?';

  @override
  String poAskConfirmBody(String amount, String number) {
    return 'Amount: $amount\nTo: $number\n\nTwo members of staff must approve it before any money is sent. You can withdraw the request until it is approved.';
  }

  @override
  String get poAskSend => 'Send request';

  @override
  String get poAskSent => 'Request sent. Staff will review it.';

  @override
  String get poRuleNow =>
      'This cannot be done now. Check your balance, your payout number and any open request.';

  @override
  String get poHistory => 'Your payout requests';

  @override
  String get poHistoryEmpty => 'No payout requests yet.';

  @override
  String get poWithdraw => 'Withdraw request';

  @override
  String get poWithdrawn => 'Request withdrawn.';

  @override
  String poPaidOn(String time) {
    return 'Paid $time';
  }

  @override
  String get poStatusRequested => 'Waiting for review';

  @override
  String get poStatusReviewed => 'Reviewed, waiting for approval';

  @override
  String get poStatusApproved => 'Approved, being sent';

  @override
  String get poStatusSubmitted => 'Sent to the payment provider';

  @override
  String get poStatusSucceeded => 'Paid';

  @override
  String get poStatusFailed => 'Failed, the money stays with you';

  @override
  String get poStatusRejected => 'Rejected';

  @override
  String get poStatusCancelled => 'Withdrawn';

  @override
  String get poStatusUnknown => 'In progress';

  @override
  String get signInTabPhone => 'Mobile number';

  @override
  String get signInTabId => 'Afya Hub ID';

  @override
  String get otpPhoneLabel => '9-digit mobile number';

  @override
  String get otpPhoneHint => 'Phone number';

  @override
  String get otpPhoneEmpty => 'Enter your mobile number.';

  @override
  String get otpPhoneDigits =>
      'Use digits only. Letters and symbols are not allowed.';

  @override
  String get otpPhoneLength =>
      'A Tanzanian mobile number has 9 digits after +255.';

  @override
  String get otpPhonePrefix =>
      'A Tanzanian mobile number starts with 6 or 7 after +255.';

  @override
  String get otpRequest => 'Request OTP';

  @override
  String get otpSmsNote => 'We will send a 6-digit code to this number by SMS.';

  @override
  String get otpTitle => 'Start by verifying your number';

  @override
  String get otpSentTo => 'We sent a 6-digit code to';

  @override
  String get otpEditNumber => 'Edit number';

  @override
  String otpDigitLabel(String n) {
    return 'Digit $n of 6';
  }

  @override
  String get otpSubmit => 'Submit';

  @override
  String otpExpiresIn(String time) {
    return 'The code expires in $time';
  }

  @override
  String get otpExpired => 'This code has expired. Request a new one.';

  @override
  String get otpDidntGet => 'Didn\'t get the code?';

  @override
  String get otpResend => 'Resend OTP';

  @override
  String otpResendIn(String time) {
    return 'Resend in $time';
  }

  @override
  String get otpResent => 'A new code was sent';

  @override
  String get otpWrong =>
      'That code is not right, or it has expired. Check it and try again.';

  @override
  String get otpLocked => 'Too many wrong codes. Request a new code.';

  @override
  String otpRateLimited(String seconds) {
    return 'Too many attempts. Try again later, in about $seconds seconds.';
  }

  @override
  String get otpRateLimitedShort => 'Too many attempts. Try again later.';

  @override
  String get otpUnavailable =>
      'Phone sign-in is not available right now. Try again later.';

  @override
  String get otpInvalidCode => 'Enter the 6-digit code.';

  @override
  String get fuTitle => 'Follow-ups';

  @override
  String get fuHint => 'Questions from your clinician after a visit';

  @override
  String get fuEmptyTitle => 'No follow-ups';

  @override
  String get fuEmptyBody =>
      'When a clinician plans a follow-up, you will see it here.';

  @override
  String get fuStatusScheduled => 'Planned';

  @override
  String get fuStatusDue => 'Answer now';

  @override
  String get fuStatusResponded => 'Answered';

  @override
  String get fuStatusNeedsReview => 'Needs review';

  @override
  String get fuStatusReviewed => 'Reviewed';

  @override
  String get fuStatusMissed => 'Missed';

  @override
  String get fuStatusCancelled => 'Cancelled';

  @override
  String fuDueOn(String when) {
    return 'Questions open $when';
  }

  @override
  String fuAnswerBy(String when) {
    return 'Answer before $when';
  }

  @override
  String fuNotYet(String when) {
    return 'It is not time yet. The questions appear $when.';
  }

  @override
  String get fuMissedBody =>
      'The time to answer has passed. If something is wrong, contact your facility.';

  @override
  String get fuCancelledBody => 'This follow-up was withdrawn.';

  @override
  String get fuUrgentLine =>
      'If this is an emergency, do not wait for these questions.';

  @override
  String get fuEmergencyButton => 'Emergency guidance';

  @override
  String get fuEmergencyTitle => 'Get help now';

  @override
  String get fuEmergencyBody =>
      'Your answer suggests you may need care quickly. Do not wait for a call; follow the emergency guidance.';

  @override
  String get fuYes => 'Yes';

  @override
  String get fuNo => 'No';

  @override
  String get fuScaleHint => '0 none at all · 10 the worst';

  @override
  String get fuTextLabel => 'Your answer';

  @override
  String get fuAnswerAll => 'Answer every question.';

  @override
  String get fuSend => 'Send answers';

  @override
  String get fuSendTitle => 'Send your answers?';

  @override
  String get fuSendBody =>
      'You can answer only once. You cannot change them afterwards.';

  @override
  String get fuSent => 'Your answers were sent.';

  @override
  String fuSentOn(String when) {
    return 'Answered $when';
  }

  @override
  String fuReviewedByClinician(String action) {
    return 'A clinician has reviewed your answers: $action';
  }

  @override
  String get fuAwaitingReview =>
      'A clinician has not reviewed the answers yet.';

  @override
  String get fuYourAnswers => 'Answers';

  @override
  String get fuActionNone => 'No further action';

  @override
  String get fuActionBook => 'Book a visit';

  @override
  String get fuActionCalled => 'Phone call made';

  @override
  String get fuActionEmergency => 'Sent to emergency care';

  @override
  String get fuRuleNow => 'This follow-up can no longer be changed.';

  @override
  String get fuPlanSection => 'Follow-up after the visit';

  @override
  String get fuPlanOpen => 'Follow-up plan';

  @override
  String get fuPlanStartBody =>
      'Start a plan to follow this patient after the visit.';

  @override
  String get fuEpisodeTitleLabel => 'What are you following?';

  @override
  String get fuEpisodeTitleHelp =>
      '3 to 100 characters. Do not write the patient’s name.';

  @override
  String get fuEpisodeStart => 'Start plan';

  @override
  String get fuEpisodeTooShort => 'Write at least 3 characters.';

  @override
  String get fuEpisodeConflict => 'This consultation already has a plan.';

  @override
  String get fuEpisodeClosed => 'Closed';

  @override
  String get fuEpisodeOpen => 'Open';

  @override
  String get fuClose => 'Close plan';

  @override
  String get fuCloseTitle => 'Close this plan?';

  @override
  String get fuCloseBody => 'No more follow-ups can be planned under it.';

  @override
  String get fuCancelFollowUp => 'Cancel follow-up';

  @override
  String get fuCancelTitle => 'Cancel this follow-up?';

  @override
  String get fuCancelBody => 'The patient will not be asked to answer.';

  @override
  String get fuScheduleAction => 'Plan a follow-up';

  @override
  String get fuScheduleTitle => 'New follow-up';

  @override
  String get fuWhen => 'Ask after';

  @override
  String fuDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get fuQuestions => 'Questions';

  @override
  String get fuAddQuestion => 'Add question';

  @override
  String fuQuestionN(String n) {
    return 'Question $n';
  }

  @override
  String get fuQuestionText => 'Question text';

  @override
  String get fuQuestionType => 'Kind of answer';

  @override
  String get fuTypeYesNo => 'Yes / No';

  @override
  String get fuTypeScale => 'Scale 0–10';

  @override
  String get fuTypeText => 'In words';

  @override
  String get fuFlagOn => 'Warn when the answer is';

  @override
  String get fuFlagAtLeast => 'Warn when it is at least';

  @override
  String get fuFlagNone => 'No warning';

  @override
  String get fuFlagHint => 'Answers in words are not analysed.';

  @override
  String get fuRemoveQuestion => 'Remove question';

  @override
  String get fuQuestionsInvalid => 'Each question needs 3 to 200 characters.';

  @override
  String get fuScheduled => 'Follow-up planned.';

  @override
  String get fuScheduleRule => 'The plan is closed or has reached its limit.';

  @override
  String get fuNoneInPlan => 'No follow-ups in this plan yet.';

  @override
  String get fuAssignedTitle => 'Patient follow-ups';

  @override
  String get fuAssignedHint => 'Answers waiting for your review';

  @override
  String get fuFilterAll => 'All';

  @override
  String get fuWarningBanner => 'An answer crossed the warning level you set.';

  @override
  String fuFlagLineValue(String value) {
    return 'Warns at: $value';
  }

  @override
  String get fuReviewTitle => 'Your review';

  @override
  String get fuReviewNote => 'Note (optional)';

  @override
  String get fuReviewNoteHelp => 'The patient does not see this note.';

  @override
  String get fuReviewSave => 'Save review';

  @override
  String fuReviewConfirm(String action) {
    return 'Save “$action”? A review cannot be changed.';
  }

  @override
  String get fuReviewSaved => 'Review saved.';

  @override
  String get phTitle => 'Pharmacy prescriptions';

  @override
  String get phHint => 'What you sent and what was handed over';

  @override
  String get phEmptyTitle => 'Nothing sent yet';

  @override
  String get phEmptyBody =>
      'Open a prescription and choose “Send to a pharmacy”.';

  @override
  String get phSend => 'Send to a pharmacy';

  @override
  String get phPickTitle => 'Choose a pharmacy';

  @override
  String get phNearMe => 'Pharmacies near me';

  @override
  String get phSearchLabel => 'Search by name';

  @override
  String get phSearchHelp => 'At least 3 characters';

  @override
  String get phNoneFound => 'No pharmacy found.';

  @override
  String phShareTitle(String name) {
    return 'Send to $name?';
  }

  @override
  String get phShareBody =>
      'Its pharmacists will see the medicines, doses, the prescriber’s name and your Patient ID — not your name. You can take it back until everything is dispensed.';

  @override
  String get phShareYes => 'Send';

  @override
  String get phShared => 'Prescription sent.';

  @override
  String get phShareConflict =>
      'This prescription is already at a pharmacy. Take it back first.';

  @override
  String get phShareRule => 'This prescription cannot be sent there.';

  @override
  String get phStatusWaiting => 'Waiting';

  @override
  String get phStatusPartly => 'Partly dispensed';

  @override
  String get phStatusDispensed => 'Dispensed';

  @override
  String get phStatusRevoked => 'Taken back';

  @override
  String get phStatusRejected => 'Turned away';

  @override
  String get phStatusExpired => 'Expired';

  @override
  String get phStatusEnded => 'Prescription ended';

  @override
  String phSentOn(String when) {
    return 'Sent $when';
  }

  @override
  String phOpenUntil(String when) {
    return 'Open until $when';
  }

  @override
  String get phRevoke => 'Take back';

  @override
  String get phRevokeTitle => 'Take the prescription back?';

  @override
  String get phRevokeBody =>
      'This pharmacy will no longer see it, apart from what it handed over.';

  @override
  String get phReasonStock => 'Out of stock';

  @override
  String get phReasonClarify => 'Needs the prescriber to clarify';

  @override
  String get phReasonSafety => 'Safety concern';

  @override
  String get phReasonOther => 'Another reason';

  @override
  String get phHandedOver => 'Handed over';

  @override
  String phLineSummary(
    String line,
    String quantity,
    String batch,
    String expiry,
  ) {
    return 'Item $line: $quantity · batch $batch · expires $expiry';
  }

  @override
  String phByPharmacist(String name, String when) {
    return '$name · $when';
  }

  @override
  String get phCounselled => 'Counselling given';

  @override
  String get phCounterTitle => 'Pharmacy counter';

  @override
  String get phCounterHint => 'Prescriptions patients sent';

  @override
  String get phNoPharmacy =>
      'No pharmacy has approved you yet. Ask to join a facility that runs one.';

  @override
  String get phChoosePharmacy => 'Pharmacy';

  @override
  String get phQueueEmpty => 'No prescription is waiting.';

  @override
  String phQueueItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get phDispenseTitle => 'Dispense';

  @override
  String phRemaining(String remaining, String total, String unit) {
    return '$remaining of $total $unit left';
  }

  @override
  String get phQuantityNow => 'Quantity now';

  @override
  String get phBatch => 'Batch number';

  @override
  String get phExpiry => 'Expiry date';

  @override
  String get phPickExpiry => 'Choose date';

  @override
  String get phCounselledLabel => 'I counselled the patient';

  @override
  String get phReviewedLabel => 'I have reviewed this prescription';

  @override
  String phLineInvalid(String line) {
    return 'Check item $line: quantity, batch and expiry.';
  }

  @override
  String get phNothingEntered => 'Enter a quantity for at least one item.';

  @override
  String get phMustReview => 'Confirm that you have reviewed the prescription.';

  @override
  String get phRecord => 'Record dispensing';

  @override
  String get phRecordTitle => 'Record this dispensing?';

  @override
  String phRecordBody(String lines) {
    return 'It cannot be changed.\n$lines';
  }

  @override
  String get phRecorded => 'Dispensing recorded.';

  @override
  String get phDispenseRule =>
      'The quantity or the prescription no longer allows this. Open it again.';

  @override
  String get phReject => 'Turn away';

  @override
  String get phRejectTitle => 'Why are you turning it away?';

  @override
  String get phRejected => 'Prescription turned away.';

  @override
  String get msTitle => 'Find a medicine';

  @override
  String get msHint => 'Pharmacies that say they have it';

  @override
  String get msSearchLabel => 'Medicine name';

  @override
  String get msNoMatch => 'No medicine found.';

  @override
  String get msRx => 'Prescription needed';

  @override
  String get msNearMe => 'Show pharmacies near me';

  @override
  String get msNoneNear => 'No pharmacy nearby says it has it.';

  @override
  String get msConfirmNote =>
      'This comes from the pharmacies. Confirm before you travel.';

  @override
  String msConfirmedAt(String when) {
    return 'Confirmed $when';
  }

  @override
  String get msStale => 'Old information — ask first';

  @override
  String msPriceFrom(String price) {
    return 'From $price a pack';
  }

  @override
  String msPack(String size, String unit) {
    return 'Pack of $size $unit';
  }

  @override
  String get videoVisitTitle => 'Video visit';

  @override
  String get videoVisitOpen => 'Open video visit';

  @override
  String get videoLimits =>
      'A video visit cannot examine you by hand. Your clinician may ask you to come in. If you have severe pain, trouble breathing, heavy bleeding or other danger signs, do not wait: go to the nearest health facility or contact emergency services.';

  @override
  String get videoRequirements =>
      'You need a camera, a microphone and a good connection. Sit somewhere private. The visit is not recorded.';

  @override
  String get videoEmergencyHelp => 'Emergency help';

  @override
  String get videoUnderstand => 'I understand what a video visit cannot do';

  @override
  String get videoInTanzania => 'I am in Tanzania right now';

  @override
  String get videoEnterWaitingRoom => 'Enter the waiting room';

  @override
  String videoWaiting(String name) {
    return 'Waiting for $name to let you in.';
  }

  @override
  String get videoAdmitted => 'Your clinician is ready for you.';

  @override
  String get videoJoin => 'Join the video';

  @override
  String get videoUnavailable =>
      'This version of the app cannot make video calls yet.';

  @override
  String get videoFallback =>
      'If the connection drops, open this screen again. If you still cannot connect, contact the facility.';

  @override
  String get videoClinician => 'Clinician';

  @override
  String get videoDependant => 'The patient is a dependant';

  @override
  String get videoGuardianJoins => 'The guardian joins';

  @override
  String get videoPatientWaiting => 'The patient is in the waiting room.';

  @override
  String get videoPatientAdmitted => 'The patient has been let in.';

  @override
  String get videoPatientAbsent =>
      'The patient is not in the waiting room yet.';

  @override
  String get videoAdmit => 'Let the patient in';

  @override
  String get videoRemove => 'Remove the patient';

  @override
  String get videoNotes => 'Consultation notes';

  @override
  String get videoEndVisit => 'End the visit';

  @override
  String get videoIdentityChecked => 'I checked the patient\'s identity';

  @override
  String get videoOutcomeCompleted => 'Consultation completed';

  @override
  String get videoOutcomeInPerson => 'Needs to be seen in person';

  @override
  String get videoOutcomeTechnical => 'Technical problem';

  @override
  String get videoOutcomeNotHeld => 'The visit did not take place';

  @override
  String get videoEnded => 'This video visit has ended.';

  @override
  String get videoNextRecords =>
      'See your visit record, prescriptions and follow-ups in the app.';

  @override
  String get videoNextInPerson =>
      'You need to be seen in person. Book a visit or go to a health facility.';

  @override
  String get videoNextNotHeld =>
      'The consultation did not happen. Your clinician can open the visit again, or book a new appointment.';

  @override
  String get videoNextTimeOver =>
      'The time for this video visit is over. If the consultation did not take place, a new appointment is needed.';

  @override
  String get videoNextClosed =>
      'This video visit was closed. Check the appointment to see what happens next.';

  @override
  String get videoEndNeedsPatient =>
      'A visit can only end this way if the patient was let in. Otherwise choose “Technical problem” or “The visit did not take place”.';

  @override
  String get videoNoRecording => 'This visit is not recorded.';

  @override
  String get videoMicOff => 'Turn microphone off';

  @override
  String get videoMicOn => 'Turn microphone on';

  @override
  String get videoCameraOff => 'Turn camera off';

  @override
  String get videoCameraOn => 'Turn camera on';

  @override
  String get videoLeave => 'Leave the video';

  @override
  String get videoOtherNotHere => 'The other person is not connected yet.';

  @override
  String get videoReconnecting => 'Reconnecting…';

  @override
  String get videoDisconnected => 'You were disconnected from the video.';

  @override
  String get videoPermissionNeeded =>
      'Allow the camera and microphone to join.';

  @override
  String get videoJoinFailed => 'We could not connect the video. Try again.';

  @override
  String get videoNotNow =>
      'The video visit is not possible right now. It opens 15 minutes before a confirmed appointment.';

  @override
  String get videoChanged => 'The visit changed. Try again.';

  @override
  String get videoEndedReopen =>
      'This video visit has ended. Your clinician can open it again.';

  @override
  String get odOrder => 'Order';

  @override
  String get odPlaceTitle => 'Order medicine';

  @override
  String get odPlace => 'Send order';

  @override
  String odPlaceBody(String pharmacy) {
    return '$pharmacy will see your order and your Patient ID. If you choose delivery, they also see the address and phone.';
  }

  @override
  String get odPayNote =>
      'You pay the pharmacy when you receive the medicine. Nothing is paid in the app.';

  @override
  String get odQuantity => 'Number of packs';

  @override
  String get odQuantityInvalid => 'Enter a number from 1 to 20.';

  @override
  String get odPickup => 'Pick up';

  @override
  String get odDelivery => 'Delivery';

  @override
  String get odAddress => 'Delivery address';

  @override
  String get odPhone => 'Phone number';

  @override
  String get odAddressInvalid => 'Enter an address of 10 to 200 characters.';

  @override
  String get odPhoneInvalid => 'Enter a valid phone number.';

  @override
  String get odPrescription => 'Prescription';

  @override
  String odSharedAt(String time) {
    return 'Sent $time';
  }

  @override
  String get odNeedShare =>
      'This medicine needs a prescription. First send yours to this pharmacy from Prescriptions.';

  @override
  String get odRefused =>
      'The order was not accepted. You may have too many open orders, or the prescription can no longer be used.';

  @override
  String get odRefusedDelivery =>
      'The order was not accepted. This pharmacy may not deliver. Try pick-up.';

  @override
  String get odMineTitle => 'My medicine orders';

  @override
  String get odMineHint => 'Follow and confirm them';

  @override
  String get odNone => 'No orders yet';

  @override
  String get odPharmacy => 'Pharmacy';

  @override
  String get odDetailTitle => 'Order';

  @override
  String odAsked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packs asked for',
      one: '1 pack asked for',
    );
    return '$_temp0';
  }

  @override
  String odAccepted(int count, String price) {
    return 'Can supply $count, $price each';
  }

  @override
  String odTotal(String total) {
    return 'Total $total';
  }

  @override
  String odRespondBy(String time) {
    return 'This step ends $time';
  }

  @override
  String get odCodeTitle => 'Collection code';

  @override
  String get odCodeWarning =>
      'Give this code only when you receive the medicine. Do not send it to anyone.';

  @override
  String get odConfirm => 'Confirm order';

  @override
  String odConfirmBody(String total) {
    return 'You will pay $total when you receive it. The pharmacy will hold the medicine for you.';
  }

  @override
  String get odCancel => 'Cancel order';

  @override
  String get odCancelBody =>
      'The order is cancelled and any held medicine is released.';

  @override
  String get odChanged =>
      'The order changed or this step is no longer possible. Check its status.';

  @override
  String get odStatusSubmitted => 'Waiting for pharmacy';

  @override
  String get odStatusAccepted => 'Needs your confirmation';

  @override
  String get odStatusAwaitingPatient => 'Waiting for the patient';

  @override
  String get odStatusConfirmed => 'Confirmed';

  @override
  String get odStatusReady => 'Ready';

  @override
  String get odStatusCompleted => 'Completed';

  @override
  String get odStatusRejected => 'Refused';

  @override
  String get odStatusCancelled => 'Cancelled';

  @override
  String get odStatusLapsed => 'Not answered in time';

  @override
  String get odStatusExpired => 'Expired';

  @override
  String get odStatusUnknown => 'Status unknown';

  @override
  String get odReasonPrescription => 'Prescription not sufficient';

  @override
  String get odReasonDelivery => 'Cannot deliver';

  @override
  String get odQueueTitle => 'Pharmacy orders';

  @override
  String get odQueueHint => 'Answer, prepare and hand over';

  @override
  String get odQueueEmpty => 'No order is waiting.';

  @override
  String odCanSupply(String medicine) {
    return 'Packs you can supply: $medicine';
  }

  @override
  String get odAccept => 'Accept order';

  @override
  String get odAcceptBody =>
      'The price is taken from your stock. The patient confirms before anything is held.';

  @override
  String get odAcceptRefused =>
      'Not accepted. Your stock figures may not cover it; update them first.';

  @override
  String get odAnswerInvalid => 'A quantity cannot be more than was asked for.';

  @override
  String get odAnswerNothing => 'To supply nothing, reject the order.';

  @override
  String get odRejectReason => 'Reason for refusing';

  @override
  String get odChooseReason => 'Choose a reason.';

  @override
  String get odReject => 'Refuse order';

  @override
  String get odDispenseFirst =>
      'Prescription medicine: record the dispensing before handing over.';

  @override
  String get odOpenPrescription => 'Open prescription';

  @override
  String get odMarkReady => 'Mark as ready';

  @override
  String get odEnterCode => 'Collection code (6 digits)';

  @override
  String get odCodeFormat => 'The code has 6 digits.';

  @override
  String get odHandOver => 'Hand over';

  @override
  String get odHandoverRefused =>
      'Not handed over. Check the code, the dispensing record and the stock. The code locks after 5 wrong tries.';

  @override
  String get dxLabOrdered => 'Requested';

  @override
  String get dxLabCollected => 'Specimen taken';

  @override
  String get dxLabRecollectionNeeded => 'New specimen needed';

  @override
  String get dxLabInProgress => 'At the laboratory';

  @override
  String get dxLabCompleted => 'Results ready';

  @override
  String get dxLabCancelled => 'Cancelled';

  @override
  String get dxImgOrdered => 'Requested';

  @override
  String get dxImgScheduled => 'Scheduled';

  @override
  String get dxImgPerformed => 'Done, awaiting report';

  @override
  String get dxImgReported => 'Report ready';

  @override
  String get dxImgCancelled => 'Cancelled';

  @override
  String get dxStatusUnknown => 'Unknown status';

  @override
  String get dxLaboratory => 'Laboratory';

  @override
  String get dxCentre => 'Radiology centre';

  @override
  String get dxNoResult => 'No result yet';

  @override
  String get dxCritical => 'Critical';

  @override
  String get dxAwaitingAuthorisation => 'Entered, not yet authorised';

  @override
  String dxReference(String range) {
    return 'Reference: $range';
  }

  @override
  String get dxCorrected => 'Corrected result';

  @override
  String dxScheduledFor(String time) {
    return 'Time: $time';
  }

  @override
  String dxPreparation(String text) {
    return 'Preparation: $text';
  }

  @override
  String get dxFindings => 'Findings';

  @override
  String get dxConclusion => 'Conclusion';

  @override
  String get dxMyLab => 'Lab tests';

  @override
  String get dxMyLabHint => 'Your referrals and results';

  @override
  String get dxNoLab => 'No lab tests yet';

  @override
  String get dxMyImaging => 'Imaging';

  @override
  String get dxMyImagingHint => 'X-ray, ultrasound and reports';

  @override
  String get dxNoImaging => 'No imaging yet';

  @override
  String get dxReferrals => 'Tests and imaging';

  @override
  String get dxReferralsOpen => 'Request or view referrals';

  @override
  String get dxRequestLab => 'Request lab tests';

  @override
  String get dxRequestImaging => 'Request imaging';

  @override
  String get dxAcknowledge => 'Acknowledge critical result';

  @override
  String get dxAcknowledgeBody =>
      'This records that you have seen it. The patient can read it after this.';

  @override
  String get dxCancel => 'Cancel referral';

  @override
  String get dxCancelBody => 'The referral will be cancelled.';

  @override
  String get dxChanged => 'This has changed or is not allowed. Check it again.';

  @override
  String get dxLabSearch => 'Find a laboratory by name';

  @override
  String get dxCentreSearch => 'Find a radiology centre by name';

  @override
  String get dxSearch => 'Search';

  @override
  String get dxNotOffered => 'Nothing is offered there';

  @override
  String get dxChooseOne => 'Choose at least one';

  @override
  String dxSendTitle(String place) {
    return 'Send to $place?';
  }

  @override
  String get dxSend => 'Send referral';

  @override
  String get dxRequestRefused =>
      'The referral was not accepted. Check the choice and that the consultation is still open.';

  @override
  String get dxLabWork => 'Laboratory work';

  @override
  String get dxImagingWork => 'Radiology work';

  @override
  String get dxLabWorkHint => 'Specimens and results';

  @override
  String get dxImagingWorkHint => 'Examinations and reports';

  @override
  String get dxNoWorkplace =>
      'You are not approved at any facility for this work';

  @override
  String get dxWorkplace => 'Workplace';

  @override
  String get dxQueueEmpty => 'Nothing is waiting';

  @override
  String get dxCollect => 'Collect specimen';

  @override
  String get dxReceive => 'Receive specimen';

  @override
  String dxAccession(String code) {
    return 'Specimen label: $code';
  }

  @override
  String get dxRejectSpecimen => 'Reject specimen';

  @override
  String get dxSpecimenHaemolysed => 'Haemolysed';

  @override
  String get dxSpecimenClotted => 'Clotted';

  @override
  String get dxSpecimenInsufficient => 'Not enough';

  @override
  String get dxSpecimenContainer => 'Wrong container';

  @override
  String get dxSpecimenMislabelled => 'Mislabelled';

  @override
  String get dxSpecimenOld => 'Too old';

  @override
  String get dxOther => 'Other';

  @override
  String get dxEnterResult => 'Enter result';

  @override
  String get dxReplaceResult => 'Replace result';

  @override
  String get dxSaveResult => 'Save result';

  @override
  String get dxResultRefused =>
      'The result was not accepted. Check the values.';

  @override
  String get dxAnalyte => 'What was measured';

  @override
  String get dxValue => 'Value';

  @override
  String get dxUnit => 'Unit (optional)';

  @override
  String get dxRange => 'Reference range (optional)';

  @override
  String get dxAddValue => 'Add another value';

  @override
  String get dxValueRequired => 'Fill in what was measured and its value';

  @override
  String get dxCorrectionReason => 'Reason for the correction';

  @override
  String get dxReasonRequired => 'Choose a reason';

  @override
  String get dxCorrectionEntry => 'Entry error';

  @override
  String get dxCorrectionRepeat => 'Test repeated';

  @override
  String get dxCorrectionAnalyser => 'Analyser fault';

  @override
  String get dxCorrectionSpecimen => 'Specimen problem';

  @override
  String get dxCorrectionReview => 'Further review';

  @override
  String get dxCorrectionImages => 'Wrong images';

  @override
  String get dxCorrectionNew => 'New information';

  @override
  String get dxAuthorise => 'Authorise';

  @override
  String get dxAuthoriseBody =>
      'Is this a critical result? A critical one is held from the patient until the clinician has seen it.';

  @override
  String get dxAuthoriseCritical => 'Critical';

  @override
  String get dxAuthoriseNormal => 'Not critical';

  @override
  String get dxSchedule => 'Set the time';

  @override
  String get dxPerformed => 'Record as performed';

  @override
  String get dxSafetyBody =>
      'Confirm only if the safety screening was done for this patient before the examination.';

  @override
  String get dxSafetyConfirm => 'Screening was done';

  @override
  String get dxWriteReport => 'Write report';

  @override
  String get dxReplaceReport => 'Replace report';

  @override
  String get dxStudyId => 'Study identifier';

  @override
  String get dxStudyInvalid =>
      'Study identifier: use letters, digits, dot, underscore or hyphen';

  @override
  String get dxReportRequired => 'Write the findings and the conclusion';

  @override
  String get dxReportRefused =>
      'The report was not accepted. Someone who requested an examination cannot report on it.';

  @override
  String get dxSign => 'Sign report';

  @override
  String get dxSignBody =>
      'Signing releases the report. Is it critical? A critical one is held from the patient until the clinician has seen it.';

  @override
  String get dxSignCritical => 'Sign as critical';

  @override
  String get dxSignNormal => 'Sign, not critical';

  @override
  String get ntfLabResultReady => 'Lab results are ready';

  @override
  String get ntfLabResultCritical => 'Critical lab result: acknowledge it';

  @override
  String get ntfLabCriticalUnacknowledged =>
      'Critical result not acknowledged: phone the clinician';

  @override
  String get ntfImagingResultReady => 'Imaging report is ready';

  @override
  String get ntfImagingResultCritical =>
      'Critical imaging report: acknowledge it';

  @override
  String get ntfImagingCriticalUnacknowledged =>
      'Critical report not acknowledged: phone the clinician';

  @override
  String get dxCriticalTitle => 'Critical results';

  @override
  String get dxCriticalHint => 'Waiting for you to acknowledge';

  @override
  String get dxNoCritical => 'Nothing waiting';

  @override
  String get dxNotAcknowledged => 'Not yet acknowledged';

  @override
  String get ntfOpenFromVisit => 'Open the visit to read it';
}
