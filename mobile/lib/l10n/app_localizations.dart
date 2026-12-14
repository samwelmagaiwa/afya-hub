import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_sw.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('sw'),
  ];

  /// No description provided for @appName.
  ///
  /// In sw, this message translates to:
  /// **'Afya Hub'**
  String get appName;

  /// No description provided for @languageToggle.
  ///
  /// In sw, this message translates to:
  /// **'Lugha'**
  String get languageToggle;

  /// No description provided for @retry.
  ///
  /// In sw, this message translates to:
  /// **'Jaribu tena'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In sw, this message translates to:
  /// **'Funga'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi'**
  String get save;

  /// No description provided for @back.
  ///
  /// In sw, this message translates to:
  /// **'Rudi'**
  String get back;

  /// No description provided for @next.
  ///
  /// In sw, this message translates to:
  /// **'Endelea'**
  String get next;

  /// No description provided for @done.
  ///
  /// In sw, this message translates to:
  /// **'Imekamilika'**
  String get done;

  /// No description provided for @yes.
  ///
  /// In sw, this message translates to:
  /// **'Ndiyo'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In sw, this message translates to:
  /// **'Hapana'**
  String get no;

  /// No description provided for @loading.
  ///
  /// In sw, this message translates to:
  /// **'Inapakia…'**
  String get loading;

  /// No description provided for @emptyGenericTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna cha kuonyesha'**
  String get emptyGenericTitle;

  /// No description provided for @errNetwork.
  ///
  /// In sw, this message translates to:
  /// **'Hatuwezi kufikia huduma sasa. Angalia mtandao wako kisha ujaribu tena.'**
  String get errNetwork;

  /// No description provided for @errTimeout.
  ///
  /// In sw, this message translates to:
  /// **'Jibu limechelewa. Tafadhali jaribu tena.'**
  String get errTimeout;

  /// No description provided for @errUnauthorized.
  ///
  /// In sw, this message translates to:
  /// **'Kipindi chako kimeisha. Tafadhali ingia tena.'**
  String get errUnauthorized;

  /// No description provided for @errForbidden.
  ///
  /// In sw, this message translates to:
  /// **'Huna ruhusa ya kufanya hili.'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In sw, this message translates to:
  /// **'Hatukupata ulichotafuta. Huenda kimeondolewa.'**
  String get errNotFound;

  /// No description provided for @errConflict.
  ///
  /// In sw, this message translates to:
  /// **'Hili haliwezi kufanyika kwa hali ilivyo sasa. Pakia upya kisha ujaribu tena.'**
  String get errConflict;

  /// No description provided for @errInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Baadhi ya taarifa si sahihi. Zikague kisha ujaribu tena.'**
  String get errInvalid;

  /// No description provided for @errRule.
  ///
  /// In sw, this message translates to:
  /// **'Ombi hili halikidhi masharti. Zikague taarifa ulizoweka.'**
  String get errRule;

  /// No description provided for @errRateLimited.
  ///
  /// In sw, this message translates to:
  /// **'Maombi ni mengi mno. Subiri sekunde {seconds} kisha ujaribu tena.'**
  String errRateLimited(String seconds);

  /// No description provided for @errRateLimitedShort.
  ///
  /// In sw, this message translates to:
  /// **'Maombi ni mengi mno. Subiri kidogo kisha ujaribu tena.'**
  String get errRateLimitedShort;

  /// No description provided for @errServer.
  ///
  /// In sw, this message translates to:
  /// **'Kuna hitilafu upande wetu. Jaribu tena baadaye.'**
  String get errServer;

  /// No description provided for @errServerRef.
  ///
  /// In sw, this message translates to:
  /// **'Kuna hitilafu upande wetu. Ukiwasiliana na msaada, taja kumbukumbu {reference}.'**
  String errServerRef(String reference);

  /// No description provided for @errUnexpected.
  ///
  /// In sw, this message translates to:
  /// **'Tumepokea jibu lisilotarajiwa. Jaribu tena baadaye.'**
  String get errUnexpected;

  /// No description provided for @errNotConfigured.
  ///
  /// In sw, this message translates to:
  /// **'Programu hii haijawekewa anwani ya huduma. Wasiliana na msimamizi.'**
  String get errNotConfigured;

  /// No description provided for @errCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Uingiaji ulighairiwa.'**
  String get errCancelled;

  /// No description provided for @notAvailableTitle.
  ///
  /// In sw, this message translates to:
  /// **'Bado haipatikani'**
  String get notAvailableTitle;

  /// No description provided for @notAvailableBody.
  ///
  /// In sw, this message translates to:
  /// **'Huduma hii bado haijaunganishwa. Skrini hii inaonyesha mpangilio wake pekee; hakuna taarifa inayotumwa wala kupokelewa.'**
  String get notAvailableBody;

  /// No description provided for @skeletonNote.
  ///
  /// In sw, this message translates to:
  /// **'Mfano wa mpangilio'**
  String get skeletonNote;

  /// No description provided for @familyConsultation.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri wa daktari'**
  String get familyConsultation;

  /// No description provided for @familyNursing.
  ///
  /// In sw, this message translates to:
  /// **'Huduma za uuguzi'**
  String get familyNursing;

  /// No description provided for @familyPhysiotherapy.
  ///
  /// In sw, this message translates to:
  /// **'Tiba ya mazoezi'**
  String get familyPhysiotherapy;

  /// No description provided for @familyPharmacy.
  ///
  /// In sw, this message translates to:
  /// **'Duka la dawa'**
  String get familyPharmacy;

  /// No description provided for @familyLaboratory.
  ///
  /// In sw, this message translates to:
  /// **'Maabara'**
  String get familyLaboratory;

  /// No description provided for @familyRadiology.
  ///
  /// In sw, this message translates to:
  /// **'Picha za kitabibu'**
  String get familyRadiology;

  /// No description provided for @modeFacility.
  ///
  /// In sw, this message translates to:
  /// **'Kituoni'**
  String get modeFacility;

  /// No description provided for @modeHomeVisit.
  ///
  /// In sw, this message translates to:
  /// **'Ziara ya nyumbani'**
  String get modeHomeVisit;

  /// No description provided for @modeTeleConsult.
  ///
  /// In sw, this message translates to:
  /// **'Kwa simu au video'**
  String get modeTeleConsult;

  /// No description provided for @equipmentProvider.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma analeta vifaa'**
  String get equipmentProvider;

  /// No description provided for @equipmentPatient.
  ///
  /// In sw, this message translates to:
  /// **'Wewe unatoa vifaa'**
  String get equipmentPatient;

  /// No description provided for @equipmentFacility.
  ///
  /// In sw, this message translates to:
  /// **'Kituo kinatoa vifaa'**
  String get equipmentFacility;

  /// No description provided for @profMedicalPractitioner.
  ///
  /// In sw, this message translates to:
  /// **'Daktari'**
  String get profMedicalPractitioner;

  /// No description provided for @profDentist.
  ///
  /// In sw, this message translates to:
  /// **'Daktari wa meno'**
  String get profDentist;

  /// No description provided for @profNurse.
  ///
  /// In sw, this message translates to:
  /// **'Muuguzi'**
  String get profNurse;

  /// No description provided for @profMidwife.
  ///
  /// In sw, this message translates to:
  /// **'Mkunga'**
  String get profMidwife;

  /// No description provided for @profPharmacist.
  ///
  /// In sw, this message translates to:
  /// **'Mfamasia'**
  String get profPharmacist;

  /// No description provided for @profLabPractitioner.
  ///
  /// In sw, this message translates to:
  /// **'Mtaalamu wa maabara'**
  String get profLabPractitioner;

  /// No description provided for @profLabTechnician.
  ///
  /// In sw, this message translates to:
  /// **'Fundi sanifu wa maabara'**
  String get profLabTechnician;

  /// No description provided for @profRadiographer.
  ///
  /// In sw, this message translates to:
  /// **'Mpiga picha za kitabibu'**
  String get profRadiographer;

  /// No description provided for @profPhysiotherapist.
  ///
  /// In sw, this message translates to:
  /// **'Mtaalamu wa tiba ya mazoezi'**
  String get profPhysiotherapist;

  /// No description provided for @jurisdictionMainland.
  ///
  /// In sw, this message translates to:
  /// **'Tanzania Bara'**
  String get jurisdictionMainland;

  /// No description provided for @jurisdictionZanzibar.
  ///
  /// In sw, this message translates to:
  /// **'Zanzibar'**
  String get jurisdictionZanzibar;

  /// No description provided for @facilityHospital.
  ///
  /// In sw, this message translates to:
  /// **'Hospitali'**
  String get facilityHospital;

  /// No description provided for @facilityClinic.
  ///
  /// In sw, this message translates to:
  /// **'Kliniki'**
  String get facilityClinic;

  /// No description provided for @facilityDispensary.
  ///
  /// In sw, this message translates to:
  /// **'Zahanati'**
  String get facilityDispensary;

  /// No description provided for @facilityPharmacy.
  ///
  /// In sw, this message translates to:
  /// **'Duka la dawa'**
  String get facilityPharmacy;

  /// No description provided for @facilityLaboratory.
  ///
  /// In sw, this message translates to:
  /// **'Maabara'**
  String get facilityLaboratory;

  /// No description provided for @facilityDiagnostic.
  ///
  /// In sw, this message translates to:
  /// **'Kituo cha uchunguzi'**
  String get facilityDiagnostic;

  /// No description provided for @facilityStatusSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri uhakiki'**
  String get facilityStatusSubmitted;

  /// No description provided for @facilityStatusVerified.
  ///
  /// In sw, this message translates to:
  /// **'Imehakikiwa'**
  String get facilityStatusVerified;

  /// No description provided for @facilityStatusRejected.
  ///
  /// In sw, this message translates to:
  /// **'Imekataliwa'**
  String get facilityStatusRejected;

  /// No description provided for @facilityStatusSuspended.
  ///
  /// In sw, this message translates to:
  /// **'Imesimamishwa'**
  String get facilityStatusSuspended;

  /// No description provided for @proStatusSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Uhakiki unasubiriwa'**
  String get proStatusSubmitted;

  /// No description provided for @proStatusInfoRequested.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa zaidi zinahitajika'**
  String get proStatusInfoRequested;

  /// No description provided for @proStatusVerified.
  ///
  /// In sw, this message translates to:
  /// **'Imehakikiwa na jukwaa'**
  String get proStatusVerified;

  /// No description provided for @proStatusRejected.
  ///
  /// In sw, this message translates to:
  /// **'Haistahili kuhifadhiwa miadi'**
  String get proStatusRejected;

  /// No description provided for @proStatusSuspended.
  ///
  /// In sw, this message translates to:
  /// **'Imesimamishwa'**
  String get proStatusSuspended;

  /// No description provided for @apptPending.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri mtoa huduma'**
  String get apptPending;

  /// No description provided for @apptConfirmed.
  ///
  /// In sw, this message translates to:
  /// **'Imethibitishwa'**
  String get apptConfirmed;

  /// No description provided for @apptCheckedIn.
  ///
  /// In sw, this message translates to:
  /// **'Umesajiliwa kuwasili'**
  String get apptCheckedIn;

  /// No description provided for @apptRescheduleRequested.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma ameomba muda mwingine'**
  String get apptRescheduleRequested;

  /// No description provided for @apptCompleted.
  ///
  /// In sw, this message translates to:
  /// **'Imekamilika'**
  String get apptCompleted;

  /// No description provided for @apptNoShow.
  ///
  /// In sw, this message translates to:
  /// **'Hukuhudhuria'**
  String get apptNoShow;

  /// No description provided for @apptCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Imeghairiwa'**
  String get apptCancelled;

  /// No description provided for @apptExpired.
  ///
  /// In sw, this message translates to:
  /// **'Muda umeisha'**
  String get apptExpired;

  /// No description provided for @reasonPatientRequest.
  ///
  /// In sw, this message translates to:
  /// **'Uliiomba kughairi'**
  String get reasonPatientRequest;

  /// No description provided for @reasonLateCancel.
  ///
  /// In sw, this message translates to:
  /// **'Ulighairi chini ya dakika 120 kabla ya muda'**
  String get reasonLateCancel;

  /// No description provided for @reasonPatientReschedule.
  ///
  /// In sw, this message translates to:
  /// **'Ilihamishiwa muda mwingine'**
  String get reasonPatientReschedule;

  /// No description provided for @reasonProviderRequest.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma ameghairi'**
  String get reasonProviderRequest;

  /// No description provided for @reasonProviderDeclined.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma amekataa ombi'**
  String get reasonProviderDeclined;

  /// No description provided for @reasonNoResponse.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma hakujibu kwa wakati'**
  String get reasonNoResponse;

  /// No description provided for @notifRequested.
  ///
  /// In sw, this message translates to:
  /// **'Ombi la miadi limetumwa'**
  String get notifRequested;

  /// No description provided for @notifConfirmed.
  ///
  /// In sw, this message translates to:
  /// **'Miadi imethibitishwa'**
  String get notifConfirmed;

  /// No description provided for @notifDeclined.
  ///
  /// In sw, this message translates to:
  /// **'Ombi la miadi limekataliwa'**
  String get notifDeclined;

  /// No description provided for @notifCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Miadi imeghairiwa'**
  String get notifCancelled;

  /// No description provided for @notifExpired.
  ///
  /// In sw, this message translates to:
  /// **'Ombi la miadi limeisha muda'**
  String get notifExpired;

  /// No description provided for @notifRescheduleRequested.
  ///
  /// In sw, this message translates to:
  /// **'Unaombwa kuchagua muda mwingine'**
  String get notifRescheduleRequested;

  /// No description provided for @notifRescheduled.
  ///
  /// In sw, this message translates to:
  /// **'Miadi imehamishwa'**
  String get notifRescheduled;

  /// No description provided for @notifCheckedIn.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa amesajiliwa kuwasili'**
  String get notifCheckedIn;

  /// No description provided for @notifReminder.
  ///
  /// In sw, this message translates to:
  /// **'Ukumbusho wa miadi'**
  String get notifReminder;

  /// No description provided for @notifUnknown.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa mpya kuhusu miadi'**
  String get notifUnknown;

  /// No description provided for @recordNote.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo'**
  String get recordNote;

  /// No description provided for @recordAssessment.
  ///
  /// In sw, this message translates to:
  /// **'Tathmini'**
  String get recordAssessment;

  /// No description provided for @recordAdvice.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri'**
  String get recordAdvice;

  /// No description provided for @recordReferral.
  ///
  /// In sw, this message translates to:
  /// **'Rufaa'**
  String get recordReferral;

  /// No description provided for @recordFollowUp.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji'**
  String get recordFollowUp;

  /// No description provided for @outcomePerformed.
  ///
  /// In sw, this message translates to:
  /// **'Imefanyika'**
  String get outcomePerformed;

  /// No description provided for @outcomeDeclined.
  ///
  /// In sw, this message translates to:
  /// **'Haikufanyika'**
  String get outcomeDeclined;

  /// No description provided for @outcomeEscalated.
  ///
  /// In sw, this message translates to:
  /// **'Imepelekwa juu'**
  String get outcomeEscalated;

  /// No description provided for @encounterInProgress.
  ///
  /// In sw, this message translates to:
  /// **'Inaendelea'**
  String get encounterInProgress;

  /// No description provided for @encounterCompleted.
  ///
  /// In sw, this message translates to:
  /// **'Imekamilika'**
  String get encounterCompleted;

  /// No description provided for @relChild.
  ///
  /// In sw, this message translates to:
  /// **'Mtoto'**
  String get relChild;

  /// No description provided for @relWard.
  ///
  /// In sw, this message translates to:
  /// **'Mtoto chini ya uangalizi'**
  String get relWard;

  /// No description provided for @consentNotifications.
  ///
  /// In sw, this message translates to:
  /// **'Arifa za miadi'**
  String get consentNotifications;

  /// No description provided for @consentServiceImprovement.
  ///
  /// In sw, this message translates to:
  /// **'Kuboresha huduma'**
  String get consentServiceImprovement;

  /// No description provided for @consentGranted.
  ///
  /// In sw, this message translates to:
  /// **'Imeruhusiwa'**
  String get consentGranted;

  /// No description provided for @consentWithdrawn.
  ///
  /// In sw, this message translates to:
  /// **'Imeondolewa'**
  String get consentWithdrawn;

  /// No description provided for @consentNotSet.
  ///
  /// In sw, this message translates to:
  /// **'Haijajibiwa'**
  String get consentNotSet;

  /// No description provided for @kindEquipment.
  ///
  /// In sw, this message translates to:
  /// **'Kifaa'**
  String get kindEquipment;

  /// No description provided for @kindConsumable.
  ///
  /// In sw, this message translates to:
  /// **'Kitumizi'**
  String get kindConsumable;

  /// No description provided for @kindMedication.
  ///
  /// In sw, this message translates to:
  /// **'Dawa'**
  String get kindMedication;

  /// No description provided for @responsibleProvider.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma'**
  String get responsibleProvider;

  /// No description provided for @responsiblePatient.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa'**
  String get responsiblePatient;

  /// No description provided for @responsibleFacility.
  ///
  /// In sw, this message translates to:
  /// **'Kituo'**
  String get responsibleFacility;

  /// No description provided for @welcomeTitle.
  ///
  /// In sw, this message translates to:
  /// **'Afya yako ni kipaumbele chetu'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In sw, this message translates to:
  /// **'Weka miadi, tafuta huduma za afya karibu nawe na ufuatilie ziara zako mahali pamoja.'**
  String get welcomeBody;

  /// No description provided for @getStarted.
  ///
  /// In sw, this message translates to:
  /// **'Anza'**
  String get getStarted;

  /// No description provided for @learnMore.
  ///
  /// In sw, this message translates to:
  /// **'Jifunze zaidi'**
  String get learnMore;

  /// No description provided for @emergencyHelp.
  ///
  /// In sw, this message translates to:
  /// **'Msaada wa dharura'**
  String get emergencyHelp;

  /// No description provided for @signInTitle.
  ///
  /// In sw, this message translates to:
  /// **'Karibu tena'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In sw, this message translates to:
  /// **'Ingia ili uendelee'**
  String get signInSubtitle;

  /// No description provided for @signInButton.
  ///
  /// In sw, this message translates to:
  /// **'Ingia'**
  String get signInButton;

  /// No description provided for @signInExplain.
  ///
  /// In sw, this message translates to:
  /// **'Utaingia kwenye ukurasa salama wa mtoa huduma wa utambulisho. Programu hii haioni nenosiri lako wala misimbo ya uthibitisho.'**
  String get signInExplain;

  /// No description provided for @signInFailed.
  ///
  /// In sw, this message translates to:
  /// **'Hatukuweza kukuingiza. Jaribu tena.'**
  String get signInFailed;

  /// No description provided for @onboardTitle1.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta huduma karibu nawe'**
  String get onboardTitle1;

  /// No description provided for @onboardBody1.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta wataalamu na vituo vilivyohakikiwa karibu na mahali ulipo.'**
  String get onboardBody1;

  /// No description provided for @onboardTitle2.
  ///
  /// In sw, this message translates to:
  /// **'Weka na simamia miadi'**
  String get onboardTitle2;

  /// No description provided for @onboardBody2.
  ///
  /// In sw, this message translates to:
  /// **'Chagua muda, omba miadi, ihamishe au ighairi wakati wowote kabla ya kuanza.'**
  String get onboardBody2;

  /// No description provided for @onboardTitle3.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi za ziara zako ni siri yako'**
  String get onboardTitle3;

  /// No description provided for @onboardBody3.
  ///
  /// In sw, this message translates to:
  /// **'Ni wewe na mtaalamu wako tu mnaoweza kuona rekodi za ziara; kila ufikiaji unarekodiwa.'**
  String get onboardBody3;

  /// No description provided for @start.
  ///
  /// In sw, this message translates to:
  /// **'Anza'**
  String get start;

  /// No description provided for @skip.
  ///
  /// In sw, this message translates to:
  /// **'Ruka'**
  String get skip;

  /// No description provided for @roleTitle.
  ///
  /// In sw, this message translates to:
  /// **'Karibu Afya Hub'**
  String get roleTitle;

  /// No description provided for @roleSubtitle.
  ///
  /// In sw, this message translates to:
  /// **'Chagua jinsi unavyotaka kuendelea.'**
  String get roleSubtitle;

  /// No description provided for @roleAsPatient.
  ///
  /// In sw, this message translates to:
  /// **'Nijisajili kama mgonjwa'**
  String get roleAsPatient;

  /// No description provided for @roleAsPatientHint.
  ///
  /// In sw, this message translates to:
  /// **'Weka miadi na uone rekodi zako za ziara.'**
  String get roleAsPatientHint;

  /// No description provided for @roleAsProfessional.
  ///
  /// In sw, this message translates to:
  /// **'Mimi ni mtaalamu wa afya'**
  String get roleAsProfessional;

  /// No description provided for @roleAsProfessionalHint.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi la uhakiki wa usajili wako.'**
  String get roleAsProfessionalHint;

  /// No description provided for @roleAsFacility.
  ///
  /// In sw, this message translates to:
  /// **'Sajili kituo cha afya'**
  String get roleAsFacility;

  /// No description provided for @roleAsFacilityHint.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi la uhakiki wa kituo chako.'**
  String get roleAsFacilityHint;

  /// No description provided for @signOut.
  ///
  /// In sw, this message translates to:
  /// **'Toka'**
  String get signOut;

  /// No description provided for @gateLoadFailed.
  ///
  /// In sw, this message translates to:
  /// **'Hatukuweza kupakia akaunti yako.'**
  String get gateLoadFailed;

  /// No description provided for @emergencyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Msaada wa dharura'**
  String get emergencyTitle;

  /// No description provided for @emergencyPending.
  ///
  /// In sw, this message translates to:
  /// **'Maneno haya bado yanasubiri idhini ya wataalamu wa kliniki.'**
  String get emergencyPending;

  /// No description provided for @emergencyNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya dharura: {number}'**
  String emergencyNumber(String number);

  /// No description provided for @emergencyOfflineFallback.
  ///
  /// In sw, this message translates to:
  /// **'Ikiwa hali ni ya hatari, nenda kituo cha afya kilicho karibu nawe mara moja.'**
  String get emergencyOfflineFallback;

  /// No description provided for @registerPatientTitle.
  ///
  /// In sw, this message translates to:
  /// **'Jisajili kama mgonjwa'**
  String get registerPatientTitle;

  /// No description provided for @registerPatientIntro.
  ///
  /// In sw, this message translates to:
  /// **'Tunahitaji taarifa chache ili kuunda rekodi yako ya mgonjwa na Namba yako ya Mgonjwa.'**
  String get registerPatientIntro;

  /// No description provided for @fieldLegalName.
  ///
  /// In sw, this message translates to:
  /// **'Jina kamili'**
  String get fieldLegalName;

  /// No description provided for @fieldDateOfBirth.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe ya kuzaliwa'**
  String get fieldDateOfBirth;

  /// No description provided for @fieldPhone.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu'**
  String get fieldPhone;

  /// No description provided for @fieldLanguage.
  ///
  /// In sw, this message translates to:
  /// **'Lugha'**
  String get fieldLanguage;

  /// No description provided for @languageSwahili.
  ///
  /// In sw, this message translates to:
  /// **'Kiswahili'**
  String get languageSwahili;

  /// No description provided for @languageEnglish.
  ///
  /// In sw, this message translates to:
  /// **'Kiingereza'**
  String get languageEnglish;

  /// No description provided for @invalidName.
  ///
  /// In sw, this message translates to:
  /// **'Weka jina sahihi (herufi, nafasi, nukta, kistari au kikomo).'**
  String get invalidName;

  /// No description provided for @invalidBirthDate.
  ///
  /// In sw, this message translates to:
  /// **'Weka tarehe ya kuzaliwa iliyo sahihi.'**
  String get invalidBirthDate;

  /// No description provided for @invalidPhone.
  ///
  /// In sw, this message translates to:
  /// **'Tumia muundo wa kimataifa, mfano +255712345678.'**
  String get invalidPhone;

  /// No description provided for @invalidLength.
  ///
  /// In sw, this message translates to:
  /// **'Urefu wa maandishi si sahihi.'**
  String get invalidLength;

  /// No description provided for @registerPatientPrivacyExplain.
  ///
  /// In sw, this message translates to:
  /// **'Jina, tarehe ya kuzaliwa na simu yako huhifadhiwa kwa usimbaji fiche na wewe pekee ndiye unayeweza kuviona.'**
  String get registerPatientPrivacyExplain;

  /// No description provided for @acceptPrivacyNotice.
  ///
  /// In sw, this message translates to:
  /// **'Nakubali taarifa ya faragha (toleo {version})'**
  String acceptPrivacyNotice(String version);

  /// No description provided for @mustAcceptPrivacy.
  ///
  /// In sw, this message translates to:
  /// **'Lazima ukubali taarifa ya faragha ili uendelee.'**
  String get mustAcceptPrivacy;

  /// No description provided for @registerPatientSubmit.
  ///
  /// In sw, this message translates to:
  /// **'Jisajili'**
  String get registerPatientSubmit;

  /// No description provided for @registerPatientAlready.
  ///
  /// In sw, this message translates to:
  /// **'Tayari umesajiliwa kama mgonjwa.'**
  String get registerPatientAlready;

  /// No description provided for @registerPatientRule.
  ///
  /// In sw, this message translates to:
  /// **'Toleo la taarifa ya faragha halilingani na lile linalotumika. Sasisha programu kisha ujaribu tena.'**
  String get registerPatientRule;

  /// No description provided for @professionalTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi kama mtaalamu'**
  String get professionalTitle;

  /// No description provided for @professionalStep1.
  ///
  /// In sw, this message translates to:
  /// **'Hatua ya 1: namba ya usajili'**
  String get professionalStep1;

  /// No description provided for @professionalStep2.
  ///
  /// In sw, this message translates to:
  /// **'Hatua ya 2: taarifa zako'**
  String get professionalStep2;

  /// No description provided for @professionalIntro.
  ///
  /// In sw, this message translates to:
  /// **'Seva yetu ndiyo inayoangalia usajili wako; programu haiwasiliani na mamlaka ya usajili.'**
  String get professionalIntro;

  /// No description provided for @professionalLookupDone.
  ///
  /// In sw, this message translates to:
  /// **'Namba imepokelewa. Mtu atahakiki usajili wako kwa mkono; hakuna kinachothibitishwa kiotomatiki bado.'**
  String get professionalLookupDone;

  /// No description provided for @fieldProfession.
  ///
  /// In sw, this message translates to:
  /// **'Taaluma'**
  String get fieldProfession;

  /// No description provided for @fieldJurisdiction.
  ///
  /// In sw, this message translates to:
  /// **'Eneo la usajili'**
  String get fieldJurisdiction;

  /// No description provided for @fieldRegistrationNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya usajili'**
  String get fieldRegistrationNumber;

  /// No description provided for @invalidRegistrationNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba ina herufi 3 hadi 30: herufi, tarakimu, / . _ au -.'**
  String get invalidRegistrationNumber;

  /// No description provided for @registrationNumberPrivacy.
  ///
  /// In sw, this message translates to:
  /// **'Namba yako haionyeshwi kamili baadaye; ni tarakimu tatu za mwisho tu.'**
  String get registrationNumberPrivacy;

  /// No description provided for @fieldDisplayName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la kuonyeshwa kwa wagonjwa'**
  String get fieldDisplayName;

  /// No description provided for @fieldQualification.
  ///
  /// In sw, this message translates to:
  /// **'Muhtasari wa sifa zako (si lazima)'**
  String get fieldQualification;

  /// No description provided for @professionalCheckNumber.
  ///
  /// In sw, this message translates to:
  /// **'Wasilisha namba'**
  String get professionalCheckNumber;

  /// No description provided for @professionalSubmit.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi'**
  String get professionalSubmit;

  /// No description provided for @professionalLookupExpired.
  ///
  /// In sw, this message translates to:
  /// **'Ukaguzi wa namba umeisha muda au umetumika. Anza tena.'**
  String get professionalLookupExpired;

  /// No description provided for @professionalAlreadyApplied.
  ///
  /// In sw, this message translates to:
  /// **'Tayari umetuma ombi.'**
  String get professionalAlreadyApplied;

  /// No description provided for @proStatusTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hali ya ombi lako'**
  String get proStatusTitle;

  /// No description provided for @proNoApplicationTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hujatuma ombi la utaalamu'**
  String get proNoApplicationTitle;

  /// No description provided for @proExplainSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Ombi lako limepokelewa na linasubiri mhakiki. Utaarifiwa likishaamuliwa.'**
  String get proExplainSubmitted;

  /// No description provided for @proExplainInfo.
  ///
  /// In sw, this message translates to:
  /// **'Mhakiki anahitaji taarifa zaidi. Ongeza maelezo hapa chini kisha utume tena.'**
  String get proExplainInfo;

  /// No description provided for @proExplainVerified.
  ///
  /// In sw, this message translates to:
  /// **'Usajili wako umehakikiwa. Unaweza kutumia eneo la mtoa huduma.'**
  String get proExplainVerified;

  /// No description provided for @proExplainNotBookable.
  ///
  /// In sw, this message translates to:
  /// **'Umehakikiwa, lakini leseni yako haiko tena kwenye muda. Huwezi kupokea miadi hadi isasishwe.'**
  String get proExplainNotBookable;

  /// No description provided for @proExplainRejected.
  ///
  /// In sw, this message translates to:
  /// **'Ombi lako halikukubaliwa.'**
  String get proExplainRejected;

  /// No description provided for @proExplainSuspended.
  ///
  /// In sw, this message translates to:
  /// **'Akaunti yako ya mtaalamu imesimamishwa.'**
  String get proExplainSuspended;

  /// No description provided for @proResubmit.
  ///
  /// In sw, this message translates to:
  /// **'Tuma tena'**
  String get proResubmit;

  /// No description provided for @facilityRegisterTitle.
  ///
  /// In sw, this message translates to:
  /// **'Sajili kituo'**
  String get facilityRegisterTitle;

  /// No description provided for @facilityRegisterIntro.
  ///
  /// In sw, this message translates to:
  /// **'Wewe utakuwa mmiliki wa kituo. Kituo hakiwezi kupokea miadi hadi mhakiki akihakiki.'**
  String get facilityRegisterIntro;

  /// No description provided for @fieldTradingName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la biashara (si lazima)'**
  String get fieldTradingName;

  /// No description provided for @fieldFacilityType.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya kituo'**
  String get fieldFacilityType;

  /// No description provided for @fieldHfr.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya Msajili wa Vituo vya Afya (si lazima)'**
  String get fieldHfr;

  /// No description provided for @fieldAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani'**
  String get fieldAddress;

  /// No description provided for @fieldLatitude.
  ///
  /// In sw, this message translates to:
  /// **'Latitudo'**
  String get fieldLatitude;

  /// No description provided for @fieldLongitude.
  ///
  /// In sw, this message translates to:
  /// **'Longitudo'**
  String get fieldLongitude;

  /// No description provided for @invalidCoordinates.
  ///
  /// In sw, this message translates to:
  /// **'Mahali lazima liwe ndani ya Tanzania.'**
  String get invalidCoordinates;

  /// No description provided for @useMyLocation.
  ///
  /// In sw, this message translates to:
  /// **'Tumia mahali nilipo'**
  String get useMyLocation;

  /// No description provided for @locationUnavailable.
  ///
  /// In sw, this message translates to:
  /// **'Hatukuweza kupata mahali ulipo. Ruhusu eneo kwenye mipangilio au weka kwa mkono.'**
  String get locationUnavailable;

  /// No description provided for @facilityLicenceSection.
  ///
  /// In sw, this message translates to:
  /// **'Leseni'**
  String get facilityLicenceSection;

  /// No description provided for @fieldLicenceAuthority.
  ///
  /// In sw, this message translates to:
  /// **'Mamlaka iliyotoa leseni'**
  String get fieldLicenceAuthority;

  /// No description provided for @fieldLicenceType.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya leseni'**
  String get fieldLicenceType;

  /// No description provided for @fieldLicenceNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya leseni'**
  String get fieldLicenceNumber;

  /// No description provided for @fieldLicenceValidTo.
  ///
  /// In sw, this message translates to:
  /// **'Leseni inaisha tarehe'**
  String get fieldLicenceValidTo;

  /// No description provided for @invalidLicenceDate.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe lazima iwe ya baadaye.'**
  String get invalidLicenceDate;

  /// No description provided for @facilitySubmit.
  ///
  /// In sw, this message translates to:
  /// **'Tuma kituo kihakikiwe'**
  String get facilitySubmit;

  /// No description provided for @facilitySubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Kituo kimetumwa kuhakikiwa.'**
  String get facilitySubmitted;

  /// No description provided for @facilityConflict.
  ///
  /// In sw, this message translates to:
  /// **'Kituo hiki kimesajiliwa tayari au una maombi mengi yanayosubiri.'**
  String get facilityConflict;

  /// No description provided for @myFacilitiesTitle.
  ///
  /// In sw, this message translates to:
  /// **'Vituo vyangu'**
  String get myFacilitiesTitle;

  /// No description provided for @myFacilitiesEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Huna kituo'**
  String get myFacilitiesEmptyTitle;

  /// No description provided for @myFacilitiesEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Vituo unavyomiliki au unavyofanyia kazi vitaonekana hapa.'**
  String get myFacilitiesEmptyBody;

  /// No description provided for @checkInTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kusajili wagonjwa wanaowasili'**
  String get checkInTitle;

  /// No description provided for @checkInEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna miadi kwa sasa'**
  String get checkInEmptyTitle;

  /// No description provided for @checkInEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Miadi ya saa 6 zilizopita hadi saa 24 zijazo itaonekana hapa.'**
  String get checkInEmptyBody;

  /// No description provided for @checkInAction.
  ///
  /// In sw, this message translates to:
  /// **'Msajili amewasili'**
  String get checkInAction;

  /// No description provided for @checkInDone.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa amesajiliwa kuwasili.'**
  String get checkInDone;

  /// No description provided for @checkInNotNow.
  ///
  /// In sw, this message translates to:
  /// **'Kusajili kunawezekana kuanzia dakika 60 kabla ya muda hadi miadi iishe.'**
  String get checkInNotNow;

  /// No description provided for @patientReference.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya mgonjwa: {id}'**
  String patientReference(String id);

  /// No description provided for @tabHome.
  ///
  /// In sw, this message translates to:
  /// **'Nyumbani'**
  String get tabHome;

  /// No description provided for @tabAppointments.
  ///
  /// In sw, this message translates to:
  /// **'Miadi'**
  String get tabAppointments;

  /// No description provided for @tabFind.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta'**
  String get tabFind;

  /// No description provided for @tabNotifications.
  ///
  /// In sw, this message translates to:
  /// **'Arifa'**
  String get tabNotifications;

  /// No description provided for @tabProfile.
  ///
  /// In sw, this message translates to:
  /// **'Wasifu'**
  String get tabProfile;

  /// No description provided for @tabConsultations.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano'**
  String get tabConsultations;

  /// No description provided for @tabProcedures.
  ///
  /// In sw, this message translates to:
  /// **'Huduma za uuguzi'**
  String get tabProcedures;

  /// No description provided for @switchToProviderArea.
  ///
  /// In sw, this message translates to:
  /// **'Nenda eneo la mtoa huduma'**
  String get switchToProviderArea;

  /// No description provided for @switchToPatientArea.
  ///
  /// In sw, this message translates to:
  /// **'Nenda eneo la mgonjwa'**
  String get switchToPatientArea;

  /// No description provided for @viewAll.
  ///
  /// In sw, this message translates to:
  /// **'Tazama zote'**
  String get viewAll;

  /// No description provided for @accept.
  ///
  /// In sw, this message translates to:
  /// **'Kubali'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In sw, this message translates to:
  /// **'Kataa'**
  String get decline;

  /// No description provided for @copy.
  ///
  /// In sw, this message translates to:
  /// **'Nakili'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In sw, this message translates to:
  /// **'Imenakiliwa'**
  String get copied;

  /// No description provided for @continueLabel.
  ///
  /// In sw, this message translates to:
  /// **'Endelea'**
  String get continueLabel;

  /// No description provided for @soon.
  ///
  /// In sw, this message translates to:
  /// **'Hivi karibuni'**
  String get soon;

  /// No description provided for @unread.
  ///
  /// In sw, this message translates to:
  /// **'Haijasomwa'**
  String get unread;

  /// No description provided for @homeGreeting.
  ///
  /// In sw, this message translates to:
  /// **'Habari'**
  String get homeGreeting;

  /// No description provided for @homeQuestion.
  ///
  /// In sw, this message translates to:
  /// **'Unahitaji msaada gani leo?'**
  String get homeQuestion;

  /// No description provided for @actionFindProvider.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta daktari'**
  String get actionFindProvider;

  /// No description provided for @actionAppointments.
  ///
  /// In sw, this message translates to:
  /// **'Miadi yangu'**
  String get actionAppointments;

  /// No description provided for @actionNursing.
  ///
  /// In sw, this message translates to:
  /// **'Huduma za uuguzi'**
  String get actionNursing;

  /// No description provided for @actionEmergency.
  ///
  /// In sw, this message translates to:
  /// **'Dharura'**
  String get actionEmergency;

  /// No description provided for @actionVisits.
  ///
  /// In sw, this message translates to:
  /// **'Historia ya ziara'**
  String get actionVisits;

  /// No description provided for @homeNextAppointment.
  ///
  /// In sw, this message translates to:
  /// **'Miadi ijayo'**
  String get homeNextAppointment;

  /// No description provided for @homeNoAppointment.
  ///
  /// In sw, this message translates to:
  /// **'Huna miadi inayokuja.'**
  String get homeNoAppointment;

  /// No description provided for @homeLoadFailed.
  ///
  /// In sw, this message translates to:
  /// **'Hatukuweza kupakia miadi yako.'**
  String get homeLoadFailed;

  /// No description provided for @patientIdLabel.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya Mgonjwa'**
  String get patientIdLabel;

  /// No description provided for @labelDate.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe'**
  String get labelDate;

  /// No description provided for @labelTime.
  ///
  /// In sw, this message translates to:
  /// **'Saa'**
  String get labelTime;

  /// No description provided for @labelWhen.
  ///
  /// In sw, this message translates to:
  /// **'Lini'**
  String get labelWhen;

  /// No description provided for @labelService.
  ///
  /// In sw, this message translates to:
  /// **'Huduma'**
  String get labelService;

  /// No description provided for @labelFacility.
  ///
  /// In sw, this message translates to:
  /// **'Kituo'**
  String get labelFacility;

  /// No description provided for @labelAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani'**
  String get labelAddress;

  /// No description provided for @labelVisitAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani ya ziara'**
  String get labelVisitAddress;

  /// No description provided for @labelEquipment.
  ///
  /// In sw, this message translates to:
  /// **'Vifaa'**
  String get labelEquipment;

  /// No description provided for @labelPatientRef.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya mgonjwa'**
  String get labelPatientRef;

  /// No description provided for @labelReason.
  ///
  /// In sw, this message translates to:
  /// **'Sababu'**
  String get labelReason;

  /// No description provided for @labelDistance.
  ///
  /// In sw, this message translates to:
  /// **'Umbali'**
  String get labelDistance;

  /// No description provided for @notificationsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Arifa'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna arifa'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa kuhusu miadi yako zitaonekana hapa.'**
  String get notificationsEmptyBody;

  /// No description provided for @markAllRead.
  ///
  /// In sw, this message translates to:
  /// **'Weka zote zimesomwa'**
  String get markAllRead;

  /// No description provided for @profileTitle.
  ///
  /// In sw, this message translates to:
  /// **'Wasifu'**
  String get profileTitle;

  /// No description provided for @identityTitle.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa zangu binafsi'**
  String get identityTitle;

  /// No description provided for @identityHint.
  ///
  /// In sw, this message translates to:
  /// **'Jina, tarehe ya kuzaliwa na simu. Kila kuangalia kunarekodiwa.'**
  String get identityHint;

  /// No description provided for @settingsSection.
  ///
  /// In sw, this message translates to:
  /// **'Mipangilio'**
  String get settingsSection;

  /// No description provided for @professionalSection.
  ///
  /// In sw, this message translates to:
  /// **'Mtaalamu na vituo'**
  String get professionalSection;

  /// No description provided for @signOutTitle.
  ///
  /// In sw, this message translates to:
  /// **'Toka kwenye akaunti?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In sw, this message translates to:
  /// **'Utahitaji kuingia tena ili kuendelea.'**
  String get signOutBody;

  /// No description provided for @dependantsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Wategemezi'**
  String get dependantsTitle;

  /// No description provided for @dependantsEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna wategemezi'**
  String get dependantsEmptyTitle;

  /// No description provided for @dependantsEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza mtoto au mtu unayemhudumia ili uweze kumwekea miadi.'**
  String get dependantsEmptyBody;

  /// No description provided for @dependantAdd.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza mtegemezi'**
  String get dependantAdd;

  /// No description provided for @dependantAddIntro.
  ///
  /// In sw, this message translates to:
  /// **'Unaweza kuongeza mtoto aliye chini ya miaka 18. Jina na tarehe ya kuzaliwa huhifadhiwa kwa usimbaji fiche.'**
  String get dependantAddIntro;

  /// No description provided for @dependantAddSubmit.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza'**
  String get dependantAddSubmit;

  /// No description provided for @fieldDependantName.
  ///
  /// In sw, this message translates to:
  /// **'Jina kamili la mtegemezi'**
  String get fieldDependantName;

  /// No description provided for @fieldRelationship.
  ///
  /// In sw, this message translates to:
  /// **'Uhusiano'**
  String get fieldRelationship;

  /// No description provided for @invalidDependantBirthDate.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe lazima iwe ya zamani na mtoto awe chini ya miaka 18.'**
  String get invalidDependantBirthDate;

  /// No description provided for @dependantValidUntil.
  ///
  /// In sw, this message translates to:
  /// **'Inatumika hadi {date}'**
  String dependantValidUntil(String date);

  /// No description provided for @dependantInForce.
  ///
  /// In sw, this message translates to:
  /// **'Inatumika'**
  String get dependantInForce;

  /// No description provided for @dependantExpired.
  ///
  /// In sw, this message translates to:
  /// **'Imeisha'**
  String get dependantExpired;

  /// No description provided for @dependantRemoveTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa mtegemezi?'**
  String get dependantRemoveTitle;

  /// No description provided for @dependantRemoveBody.
  ///
  /// In sw, this message translates to:
  /// **'Hutaweza tena kuweka miadi kwa niaba yake. Miadi iliyopo haifutwi.'**
  String get dependantRemoveBody;

  /// No description provided for @dependantRemoveYes.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa'**
  String get dependantRemoveYes;

  /// No description provided for @dependantConflict.
  ///
  /// In sw, this message translates to:
  /// **'Mtegemezi huyu ameshaongezwa.'**
  String get dependantConflict;

  /// No description provided for @dependantRule.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa hazikubaliwi. Angalia umri na uhusiano.'**
  String get dependantRule;

  /// No description provided for @consentsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Faragha na ridhaa'**
  String get consentsTitle;

  /// No description provided for @consentsIntro.
  ///
  /// In sw, this message translates to:
  /// **'Chagua unachoruhusu. Unaweza kubadilisha wakati wowote; historia huhifadhiwa.'**
  String get consentsIntro;

  /// No description provided for @recordsSection.
  ///
  /// In sw, this message translates to:
  /// **'Kumbukumbu za matibabu'**
  String get recordsSection;

  /// No description provided for @recordsEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna kumbukumbu bado.'**
  String get recordsEmpty;

  /// No description provided for @proceduresSection.
  ///
  /// In sw, this message translates to:
  /// **'Taratibu za uuguzi'**
  String get proceduresSection;

  /// No description provided for @proceduresEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna taratibu zilizorekodiwa.'**
  String get proceduresEmpty;

  /// No description provided for @recordAmends.
  ///
  /// In sw, this message translates to:
  /// **'Inasahihisha'**
  String get recordAmends;

  /// No description provided for @signedBy.
  ///
  /// In sw, this message translates to:
  /// **'Imetiwa saini na {name}, {when}'**
  String signedBy(String name, String when);

  /// No description provided for @minutes.
  ///
  /// In sw, this message translates to:
  /// **'Dakika {count}'**
  String minutes(String count);

  /// No description provided for @findTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta huduma'**
  String get findTitle;

  /// No description provided for @tabProviders.
  ///
  /// In sw, this message translates to:
  /// **'Watoa huduma'**
  String get tabProviders;

  /// No description provided for @tabFacilities.
  ///
  /// In sw, this message translates to:
  /// **'Vituo'**
  String get tabFacilities;

  /// No description provided for @choosePlace.
  ///
  /// In sw, this message translates to:
  /// **'Chagua mahali'**
  String get choosePlace;

  /// No description provided for @choosePlaceTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta karibu na wapi?'**
  String get choosePlaceTitle;

  /// No description provided for @locationPrivacy.
  ///
  /// In sw, this message translates to:
  /// **'Mahali ulipo hutumika kwa utafutaji huu tu. Hakihifadhiwi wala hakitumwi mahali pengine.'**
  String get locationPrivacy;

  /// No description provided for @myLocation.
  ///
  /// In sw, this message translates to:
  /// **'Mahali nilipo'**
  String get myLocation;

  /// No description provided for @orPickCity.
  ///
  /// In sw, this message translates to:
  /// **'Au chagua jiji'**
  String get orPickCity;

  /// No description provided for @locationDenied.
  ///
  /// In sw, this message translates to:
  /// **'Ruhusa ya mahali imekataliwa. Chagua jiji, au ruhusu mahali kwenye mipangilio ya simu.'**
  String get locationDenied;

  /// No description provided for @locationOff.
  ///
  /// In sw, this message translates to:
  /// **'Huduma ya mahali imezimwa kwenye simu. Iwashe au chagua jiji.'**
  String get locationOff;

  /// No description provided for @cityDar.
  ///
  /// In sw, this message translates to:
  /// **'Dar es Salaam'**
  String get cityDar;

  /// No description provided for @cityDodoma.
  ///
  /// In sw, this message translates to:
  /// **'Dodoma'**
  String get cityDodoma;

  /// No description provided for @cityArusha.
  ///
  /// In sw, this message translates to:
  /// **'Arusha'**
  String get cityArusha;

  /// No description provided for @cityMwanza.
  ///
  /// In sw, this message translates to:
  /// **'Mwanza'**
  String get cityMwanza;

  /// No description provided for @cityMbeya.
  ///
  /// In sw, this message translates to:
  /// **'Mbeya'**
  String get cityMbeya;

  /// No description provided for @cityZanzibar.
  ///
  /// In sw, this message translates to:
  /// **'Zanzibar'**
  String get cityZanzibar;

  /// No description provided for @filtersTitle.
  ///
  /// In sw, this message translates to:
  /// **'Vichujio'**
  String get filtersTitle;

  /// No description provided for @filterService.
  ///
  /// In sw, this message translates to:
  /// **'Huduma'**
  String get filterService;

  /// No description provided for @filterMode.
  ///
  /// In sw, this message translates to:
  /// **'Njia ya huduma'**
  String get filterMode;

  /// No description provided for @filterProfession.
  ///
  /// In sw, this message translates to:
  /// **'Taaluma'**
  String get filterProfession;

  /// No description provided for @filterRadius.
  ///
  /// In sw, this message translates to:
  /// **'Umbali wa kuanzia'**
  String get filterRadius;

  /// No description provided for @filterOpenNow.
  ///
  /// In sw, this message translates to:
  /// **'Zilizo wazi sasa'**
  String get filterOpenNow;

  /// No description provided for @filterAny.
  ///
  /// In sw, this message translates to:
  /// **'Yoyote'**
  String get filterAny;

  /// No description provided for @filtersReset.
  ///
  /// In sw, this message translates to:
  /// **'Futa vichujio'**
  String get filtersReset;

  /// No description provided for @filtersApply.
  ///
  /// In sw, this message translates to:
  /// **'Tumia'**
  String get filtersApply;

  /// No description provided for @searchFacilityHint.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta kwa jina la kituo (herufi 3 au zaidi)'**
  String get searchFacilityHint;

  /// No description provided for @noResultsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna matokeo'**
  String get noResultsTitle;

  /// No description provided for @noResultsBody.
  ///
  /// In sw, this message translates to:
  /// **'Hatukupata chochote ndani ya km {km}. Jaribu kuondoa vichujio au chagua mahali pengine.'**
  String noResultsBody(String km);

  /// No description provided for @searchWidened.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna matokeo karibu zaidi, kwa hiyo tumetafuta hadi km {km}.'**
  String searchWidened(String km);

  /// No description provided for @openNow.
  ///
  /// In sw, this message translates to:
  /// **'Wazi sasa'**
  String get openNow;

  /// No description provided for @closedNow.
  ///
  /// In sw, this message translates to:
  /// **'Imefungwa'**
  String get closedNow;

  /// No description provided for @facilityDetailTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kituo'**
  String get facilityDetailTitle;

  /// No description provided for @facilityServices.
  ///
  /// In sw, this message translates to:
  /// **'Huduma zinazotolewa'**
  String get facilityServices;

  /// No description provided for @facilityNoServices.
  ///
  /// In sw, this message translates to:
  /// **'Kituo hakijaorodhesha huduma.'**
  String get facilityNoServices;

  /// No description provided for @facilityClaimsNote.
  ///
  /// In sw, this message translates to:
  /// **'Huduma zimeorodheshwa na kituo chenyewe. Ili kuweka miadi, chagua mtoa huduma.'**
  String get facilityClaimsNote;

  /// No description provided for @providerProfileTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma'**
  String get providerProfileTitle;

  /// No description provided for @verifiedProfessional.
  ///
  /// In sw, this message translates to:
  /// **'Usajili umehakikiwa'**
  String get verifiedProfessional;

  /// No description provided for @providerWorksAt.
  ///
  /// In sw, this message translates to:
  /// **'Anafanya kazi'**
  String get providerWorksAt;

  /// No description provided for @bookAppointment.
  ///
  /// In sw, this message translates to:
  /// **'Weka miadi'**
  String get bookAppointment;

  /// No description provided for @bookingTitle.
  ///
  /// In sw, this message translates to:
  /// **'Weka miadi'**
  String get bookingTitle;

  /// No description provided for @availableTimes.
  ///
  /// In sw, this message translates to:
  /// **'Saa zilizo wazi'**
  String get availableTimes;

  /// No description provided for @noSlotsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna nafasi wazi'**
  String get noSlotsTitle;

  /// No description provided for @noSlotsBody.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma huyu hana nafasi wazi siku 14 zijazo. Jaribu tena baadaye.'**
  String get noSlotsBody;

  /// No description provided for @bookingFor.
  ///
  /// In sw, this message translates to:
  /// **'Miadi ni ya nani?'**
  String get bookingFor;

  /// No description provided for @bookingForMyself.
  ///
  /// In sw, this message translates to:
  /// **'Mimi mwenyewe'**
  String get bookingForMyself;

  /// No description provided for @homeVisitNotice.
  ///
  /// In sw, this message translates to:
  /// **'Huduma hii inatolewa nyumbani kwako. Anwani yako itaonekana kwa mtoa huduma pekee na hufutwa baada ya ziara.'**
  String get homeVisitNotice;

  /// No description provided for @fieldVisitAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani ya ziara'**
  String get fieldVisitAddress;

  /// No description provided for @visitAddressHelp.
  ///
  /// In sw, this message translates to:
  /// **'Herufi 10 hadi 200: mtaa, jengo, alama muhimu.'**
  String get visitAddressHelp;

  /// No description provided for @invalidVisitAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani iwe na herufi 10 hadi 200.'**
  String get invalidVisitAddress;

  /// No description provided for @equipmentAcknowledge.
  ///
  /// In sw, this message translates to:
  /// **'Nimeelewa kuhusu vifaa: {equipment}'**
  String equipmentAcknowledge(String equipment);

  /// No description provided for @mustAcknowledgeEquipment.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha kwamba umeelewa kuhusu vifaa kabla ya kuendelea.'**
  String get mustAcknowledgeEquipment;

  /// No description provided for @bookingNoPayment.
  ///
  /// In sw, this message translates to:
  /// **'Malipo hayajaunganishwa bado. Hakuna kinachotozwa unapoweka miadi.'**
  String get bookingNoPayment;

  /// No description provided for @bookingConfirm.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi la miadi'**
  String get bookingConfirm;

  /// No description provided for @slotTaken.
  ///
  /// In sw, this message translates to:
  /// **'Nafasi hii imechukuliwa na mtu mwingine. Chagua saa nyingine.'**
  String get slotTaken;

  /// No description provided for @bookingRule.
  ///
  /// In sw, this message translates to:
  /// **'Miadi hii haiwezi kuwekwa. Angalia mtegemezi, anwani au muda.'**
  String get bookingRule;

  /// No description provided for @bookedTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ombi limetumwa'**
  String get bookedTitle;

  /// No description provided for @bookedHeadline.
  ///
  /// In sw, this message translates to:
  /// **'Ombi lako limetumwa'**
  String get bookedHeadline;

  /// No description provided for @bookedExplain.
  ///
  /// In sw, this message translates to:
  /// **'Miadi inathibitishwa mtoa huduma anapokubali. Ana saa 12 kujibu; usipojibiwa, nafasi inarudi wazi na utaarifiwa.'**
  String get bookedExplain;

  /// No description provided for @viewAppointment.
  ///
  /// In sw, this message translates to:
  /// **'Tazama miadi'**
  String get viewAppointment;

  /// No description provided for @backToHome.
  ///
  /// In sw, this message translates to:
  /// **'Rudi nyumbani'**
  String get backToHome;

  /// No description provided for @myAppointmentsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Miadi yangu'**
  String get myAppointmentsTitle;

  /// No description provided for @providerAppointmentsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Miadi niliyopangiwa'**
  String get providerAppointmentsTitle;

  /// No description provided for @tabUpcoming.
  ///
  /// In sw, this message translates to:
  /// **'Ijayo'**
  String get tabUpcoming;

  /// No description provided for @tabPast.
  ///
  /// In sw, this message translates to:
  /// **'Iliyopita'**
  String get tabPast;

  /// No description provided for @tabCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Iliyoghairiwa'**
  String get tabCancelled;

  /// No description provided for @noAppointmentsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna miadi'**
  String get noAppointmentsTitle;

  /// No description provided for @noAppointmentsBody.
  ///
  /// In sw, this message translates to:
  /// **'Miadi itaonekana hapa.'**
  String get noAppointmentsBody;

  /// No description provided for @appointmentDetailsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo ya miadi'**
  String get appointmentDetailsTitle;

  /// No description provided for @waitingForProvider.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri mtoa huduma akubali. Ana saa 12 kujibu.'**
  String get waitingForProvider;

  /// No description provided for @rescheduledNote.
  ///
  /// In sw, this message translates to:
  /// **'Miadi hii ilihamishwa kutoka miadi ya awali.'**
  String get rescheduledNote;

  /// No description provided for @cancelAppointmentTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi miadi'**
  String get cancelAppointmentTitle;

  /// No description provided for @cancelAppointmentBody.
  ///
  /// In sw, this message translates to:
  /// **'Nafasi itarudi wazi na mtoa huduma ataarifiwa.'**
  String get cancelAppointmentBody;

  /// No description provided for @cancelLateWarning.
  ///
  /// In sw, this message translates to:
  /// **'Miadi inaanza chini ya dakika 120. Kughairi sasa kunarekodiwa kama kuchelewa. Hakuna faini kwa sasa.'**
  String get cancelLateWarning;

  /// No description provided for @cancelAppointmentYes.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi miadi'**
  String get cancelAppointmentYes;

  /// No description provided for @reschedule.
  ///
  /// In sw, this message translates to:
  /// **'Hamisha miadi'**
  String get reschedule;

  /// No description provided for @checkInByStaff.
  ///
  /// In sw, this message translates to:
  /// **'Ukifika kituoni, wafanyakazi wa kituo watakusajili. Huwezi kujisajili mwenyewe kwenye programu.'**
  String get checkInByStaff;

  /// No description provided for @rescheduleTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hamisha miadi'**
  String get rescheduleTitle;

  /// No description provided for @rescheduleCurrent.
  ///
  /// In sw, this message translates to:
  /// **'Sasa: {when}'**
  String rescheduleCurrent(String when);

  /// No description provided for @rescheduleExplain.
  ///
  /// In sw, this message translates to:
  /// **'Miadi ya sasa itaghairiwa na ombi jipya litatumwa kwa mtoa huduma yuleyule akubali.'**
  String get rescheduleExplain;

  /// No description provided for @rescheduleConfirm.
  ///
  /// In sw, this message translates to:
  /// **'Hamisha'**
  String get rescheduleConfirm;

  /// No description provided for @rescheduleRule.
  ///
  /// In sw, this message translates to:
  /// **'Miadi hii haiwezi kuhamishwa. Huenda imeshaanza au nafasi si ya mtoa huduma huyu.'**
  String get rescheduleRule;

  /// No description provided for @declineTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kataa ombi?'**
  String get declineTitle;

  /// No description provided for @declineBody.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa ataarifiwa na nafasi itarudi wazi.'**
  String get declineBody;

  /// No description provided for @declineYes.
  ///
  /// In sw, this message translates to:
  /// **'Kataa'**
  String get declineYes;

  /// No description provided for @decisionConflict.
  ///
  /// In sw, this message translates to:
  /// **'Ombi hili limeshaamuliwa au muda wake umeisha.'**
  String get decisionConflict;

  /// No description provided for @decisionRule.
  ///
  /// In sw, this message translates to:
  /// **'Huwezi kukubali sasa. Angalia hali ya usajili wako.'**
  String get decisionRule;

  /// No description provided for @startConsultation.
  ///
  /// In sw, this message translates to:
  /// **'Anza mashauriano'**
  String get startConsultation;

  /// No description provided for @askToReschedule.
  ///
  /// In sw, this message translates to:
  /// **'Omba miadi ihamishwe'**
  String get askToReschedule;

  /// No description provided for @markNoShow.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa hakufika'**
  String get markNoShow;

  /// No description provided for @outcomeConflict.
  ///
  /// In sw, this message translates to:
  /// **'Matokeo hayawezi kurekodiwa kwa miadi hii sasa.'**
  String get outcomeConflict;

  /// No description provided for @encounterStartConflict.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano ya miadi hii yameshaanza.'**
  String get encounterStartConflict;

  /// No description provided for @encounterStartRule.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano hayawezi kuanza sasa. Miadi lazima iwe imekubaliwa.'**
  String get encounterStartRule;

  /// No description provided for @visitHistoryTitle.
  ///
  /// In sw, this message translates to:
  /// **'Historia ya ziara'**
  String get visitHistoryTitle;

  /// No description provided for @visitHistoryHint.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano uliyoyapata na kumbukumbu zake.'**
  String get visitHistoryHint;

  /// No description provided for @visitDetailTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo ya ziara'**
  String get visitDetailTitle;

  /// No description provided for @visitsEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna ziara'**
  String get visitsEmptyTitle;

  /// No description provided for @visitsEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano yaliyokamilika au yanayoendelea yataonekana hapa.'**
  String get visitsEmptyBody;

  /// No description provided for @providerConsultationsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano yangu'**
  String get providerConsultationsTitle;

  /// No description provided for @consultationTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano'**
  String get consultationTitle;

  /// No description provided for @recordWrite.
  ///
  /// In sw, this message translates to:
  /// **'Andika kumbukumbu'**
  String get recordWrite;

  /// No description provided for @recordAmend.
  ///
  /// In sw, this message translates to:
  /// **'Sahihisha'**
  String get recordAmend;

  /// No description provided for @recordSign.
  ///
  /// In sw, this message translates to:
  /// **'Weka saini'**
  String get recordSign;

  /// No description provided for @recordSignedWarning.
  ///
  /// In sw, this message translates to:
  /// **'Kumbukumbu iliyotiwa saini haibadilishwi wala kufutwa. Kosa hurekebishwa kwa kumbukumbu mpya inayoisahihisha.'**
  String get recordSignedWarning;

  /// No description provided for @fieldRecordType.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya kumbukumbu'**
  String get fieldRecordType;

  /// No description provided for @fieldRecordBody.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo (maandishi matupu)'**
  String get fieldRecordBody;

  /// No description provided for @recordBodyInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Andika maelezo ya herufi 1 hadi 4000.'**
  String get recordBodyInvalid;

  /// No description provided for @recordConflict.
  ///
  /// In sw, this message translates to:
  /// **'Kumbukumbu hii imeshaandikwa.'**
  String get recordConflict;

  /// No description provided for @recordRule.
  ///
  /// In sw, this message translates to:
  /// **'Kumbukumbu haikubaliwi. Epuka alama za HTML na herufi maalum; baada ya kukamilisha mashauriano unaweza kusahihisha tu.'**
  String get recordRule;

  /// No description provided for @completedOnlyAmend.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano yamekamilika. Unaweza kuongeza kumbukumbu za kusahihisha tu.'**
  String get completedOnlyAmend;

  /// No description provided for @completeConsultation.
  ///
  /// In sw, this message translates to:
  /// **'Kamilisha mashauriano'**
  String get completeConsultation;

  /// No description provided for @completeConsultationTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kamilisha mashauriano?'**
  String get completeConsultationTitle;

  /// No description provided for @completeConsultationBody.
  ///
  /// In sw, this message translates to:
  /// **'Baada ya hapo unaweza kuongeza kumbukumbu za kusahihisha tu.'**
  String get completeConsultationBody;

  /// No description provided for @completeConsultationYes.
  ///
  /// In sw, this message translates to:
  /// **'Kamilisha'**
  String get completeConsultationYes;

  /// No description provided for @completeConflict.
  ///
  /// In sw, this message translates to:
  /// **'Mashauriano haya yameshakamilika au huwezi kuyakamilisha.'**
  String get completeConflict;

  /// No description provided for @nursingTitle.
  ///
  /// In sw, this message translates to:
  /// **'Huduma za uuguzi'**
  String get nursingTitle;

  /// No description provided for @nursingHint.
  ///
  /// In sw, this message translates to:
  /// **'Taratibu za uuguzi zilizochapishwa.'**
  String get nursingHint;

  /// No description provided for @nursingProviderHint.
  ///
  /// In sw, this message translates to:
  /// **'Taratibu zilizochapishwa na maelekezo yake.'**
  String get nursingProviderHint;

  /// No description provided for @nursingEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna taratibu bado'**
  String get nursingEmptyTitle;

  /// No description provided for @nursingEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Taratibu huonekana hapa baada ya kuchapishwa na usimamizi wa kitabibu.'**
  String get nursingEmptyBody;

  /// No description provided for @nursingBookingNote.
  ///
  /// In sw, this message translates to:
  /// **'Bei hazionyeshwi kwa sasa. Ili kupata huduma, weka miadi ya uuguzi na mtoa huduma.'**
  String get nursingBookingNote;

  /// No description provided for @requiresPrescription.
  ///
  /// In sw, this message translates to:
  /// **'Inahitaji agizo la daktari'**
  String get requiresPrescription;

  /// No description provided for @requiresReferral.
  ///
  /// In sw, this message translates to:
  /// **'Inahitaji rufaa'**
  String get requiresReferral;

  /// No description provided for @bringOwnItems.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa alete vifaa vyake'**
  String get bringOwnItems;

  /// No description provided for @procPrerequisites.
  ///
  /// In sw, this message translates to:
  /// **'Mahitaji ya awali'**
  String get procPrerequisites;

  /// No description provided for @procExclusions.
  ///
  /// In sw, this message translates to:
  /// **'Wasiofaa kupata huduma hii'**
  String get procExclusions;

  /// No description provided for @procEscalation.
  ///
  /// In sw, this message translates to:
  /// **'Wakati wa kupeleka rufaa'**
  String get procEscalation;

  /// No description provided for @procInfectionPrevention.
  ///
  /// In sw, this message translates to:
  /// **'Kuzuia maambukizi'**
  String get procInfectionPrevention;

  /// No description provided for @procWaste.
  ///
  /// In sw, this message translates to:
  /// **'Utupaji wa taka'**
  String get procWaste;

  /// No description provided for @procAfterCare.
  ///
  /// In sw, this message translates to:
  /// **'Maelekezo baada ya huduma'**
  String get procAfterCare;

  /// No description provided for @procItems.
  ///
  /// In sw, this message translates to:
  /// **'Vifaa na vitu vinavyohitajika'**
  String get procItems;

  /// No description provided for @procedureRecord.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi utaratibu'**
  String get procedureRecord;

  /// No description provided for @fieldProcedure.
  ///
  /// In sw, this message translates to:
  /// **'Utaratibu'**
  String get fieldProcedure;

  /// No description provided for @fieldOutcome.
  ///
  /// In sw, this message translates to:
  /// **'Matokeo'**
  String get fieldOutcome;

  /// No description provided for @fieldReason.
  ///
  /// In sw, this message translates to:
  /// **'Sababu (inahitajika)'**
  String get fieldReason;

  /// No description provided for @fieldNoteOptional.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo (si lazima)'**
  String get fieldNoteOptional;

  /// No description provided for @procedureReasonHint.
  ///
  /// In sw, this message translates to:
  /// **'Andika sababu ya kutofanya au kupeleka rufaa.'**
  String get procedureReasonHint;

  /// No description provided for @procedureNoteRequired.
  ///
  /// In sw, this message translates to:
  /// **'Andika sababu.'**
  String get procedureNoteRequired;

  /// No description provided for @procedureChecksRequired.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha ukaguzi wote kabla ya kurekodi kuwa umefanyika.'**
  String get procedureChecksRequired;

  /// No description provided for @procedureConflict.
  ///
  /// In sw, this message translates to:
  /// **'Utaratibu huu umesharekodiwa kama umefanyika kwenye mashauriano haya.'**
  String get procedureConflict;

  /// No description provided for @procedureRule.
  ///
  /// In sw, this message translates to:
  /// **'Utaratibu haukubaliwi. Angalia ukaguzi, taaluma yako na aina ya mashauriano.'**
  String get procedureRule;

  /// No description provided for @checkSuitability.
  ///
  /// In sw, this message translates to:
  /// **'Nimethibitisha mgonjwa anafaa kupata huduma hii'**
  String get checkSuitability;

  /// No description provided for @checkEquipment.
  ///
  /// In sw, this message translates to:
  /// **'Vifaa na vitumizi vimekaguliwa'**
  String get checkEquipment;

  /// No description provided for @checkPrescription.
  ///
  /// In sw, this message translates to:
  /// **'Agizo au rufaa imethibitishwa'**
  String get checkPrescription;

  /// No description provided for @checkPatientItems.
  ///
  /// In sw, this message translates to:
  /// **'Vitu alivyoleta mgonjwa vimethibitishwa'**
  String get checkPatientItems;

  /// No description provided for @checkWaste.
  ///
  /// In sw, this message translates to:
  /// **'Taka zimetupwa ipasavyo'**
  String get checkWaste;

  /// No description provided for @checkInstructions.
  ///
  /// In sw, this message translates to:
  /// **'Maelekezo yametolewa kwa mgonjwa'**
  String get checkInstructions;

  /// No description provided for @moreTitle.
  ///
  /// In sw, this message translates to:
  /// **'Zaidi'**
  String get moreTitle;

  /// No description provided for @moreAvailable.
  ///
  /// In sw, this message translates to:
  /// **'Zinazopatikana'**
  String get moreAvailable;

  /// No description provided for @moreSoon.
  ///
  /// In sw, this message translates to:
  /// **'Hivi karibuni'**
  String get moreSoon;

  /// No description provided for @previewSurveyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Dodoso la afya'**
  String get previewSurveyTitle;

  /// No description provided for @previewSurveyHeight.
  ///
  /// In sw, this message translates to:
  /// **'Una urefu gani?'**
  String get previewSurveyHeight;

  /// No description provided for @previewSurveyPain.
  ///
  /// In sw, this message translates to:
  /// **'Una maumivu sehemu gani?'**
  String get previewSurveyPain;

  /// No description provided for @previewSurveyGoals.
  ///
  /// In sw, this message translates to:
  /// **'Malengo yako'**
  String get previewSurveyGoals;

  /// No description provided for @bodyHead.
  ///
  /// In sw, this message translates to:
  /// **'Kichwa'**
  String get bodyHead;

  /// No description provided for @bodyChest.
  ///
  /// In sw, this message translates to:
  /// **'Kifua'**
  String get bodyChest;

  /// No description provided for @bodyAbdomen.
  ///
  /// In sw, this message translates to:
  /// **'Tumbo'**
  String get bodyAbdomen;

  /// No description provided for @bodyBack.
  ///
  /// In sw, this message translates to:
  /// **'Mgongo'**
  String get bodyBack;

  /// No description provided for @bodyArms.
  ///
  /// In sw, this message translates to:
  /// **'Mikono'**
  String get bodyArms;

  /// No description provided for @bodyLegs.
  ///
  /// In sw, this message translates to:
  /// **'Miguu'**
  String get bodyLegs;

  /// No description provided for @previewHealthTitle.
  ///
  /// In sw, this message translates to:
  /// **'Muhtasari wa afya'**
  String get previewHealthTitle;

  /// No description provided for @catMedical.
  ///
  /// In sw, this message translates to:
  /// **'Matibabu'**
  String get catMedical;

  /// No description provided for @catPersonal.
  ///
  /// In sw, this message translates to:
  /// **'Binafsi'**
  String get catPersonal;

  /// No description provided for @catLifestyle.
  ///
  /// In sw, this message translates to:
  /// **'Mtindo wa maisha'**
  String get catLifestyle;

  /// No description provided for @catActivity.
  ///
  /// In sw, this message translates to:
  /// **'Mazoezi'**
  String get catActivity;

  /// No description provided for @medConditions.
  ///
  /// In sw, this message translates to:
  /// **'Magonjwa yaliyogunduliwa'**
  String get medConditions;

  /// No description provided for @medAllergies.
  ///
  /// In sw, this message translates to:
  /// **'Mzio'**
  String get medAllergies;

  /// No description provided for @medMedications.
  ///
  /// In sw, this message translates to:
  /// **'Dawa'**
  String get medMedications;

  /// No description provided for @medVaccinations.
  ///
  /// In sw, this message translates to:
  /// **'Chanjo'**
  String get medVaccinations;

  /// No description provided for @medFamily.
  ///
  /// In sw, this message translates to:
  /// **'Historia ya familia'**
  String get medFamily;

  /// No description provided for @medSurgery.
  ///
  /// In sw, this message translates to:
  /// **'Historia ya upasuaji'**
  String get medSurgery;

  /// No description provided for @previewLabTitle.
  ///
  /// In sw, this message translates to:
  /// **'Matokeo ya maabara'**
  String get previewLabTitle;

  /// No description provided for @previewLabResult.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo'**
  String get previewLabResult;

  /// No description provided for @previewStatus.
  ///
  /// In sw, this message translates to:
  /// **'Hali'**
  String get previewStatus;

  /// No description provided for @previewDownloadReport.
  ///
  /// In sw, this message translates to:
  /// **'Pakua ripoti'**
  String get previewDownloadReport;

  /// No description provided for @period1d.
  ///
  /// In sw, this message translates to:
  /// **'Siku 1'**
  String get period1d;

  /// No description provided for @period1w.
  ///
  /// In sw, this message translates to:
  /// **'Wiki 1'**
  String get period1w;

  /// No description provided for @period1m.
  ///
  /// In sw, this message translates to:
  /// **'Mwezi 1'**
  String get period1m;

  /// No description provided for @period1y.
  ///
  /// In sw, this message translates to:
  /// **'Mwaka 1'**
  String get period1y;

  /// No description provided for @previewMedicationTitle.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi ya dawa'**
  String get previewMedicationTitle;

  /// No description provided for @previewPrescriptionsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maagizo ya dawa'**
  String get previewPrescriptionsTitle;

  /// No description provided for @previewMedicine.
  ///
  /// In sw, this message translates to:
  /// **'Dawa'**
  String get previewMedicine;

  /// No description provided for @chipNew.
  ///
  /// In sw, this message translates to:
  /// **'Mapya'**
  String get chipNew;

  /// No description provided for @chipActive.
  ///
  /// In sw, this message translates to:
  /// **'Yanayoendelea'**
  String get chipActive;

  /// No description provided for @chipOffers.
  ///
  /// In sw, this message translates to:
  /// **'Ofa'**
  String get chipOffers;

  /// No description provided for @previewProgress.
  ///
  /// In sw, this message translates to:
  /// **'Hatua za agizo'**
  String get previewProgress;

  /// No description provided for @previewQrTitle.
  ///
  /// In sw, this message translates to:
  /// **'Msimbo wa QR wa kuchukulia dawa'**
  String get previewQrTitle;

  /// No description provided for @previewSendPharmacies.
  ///
  /// In sw, this message translates to:
  /// **'Tuma kwa maduka ya dawa'**
  String get previewSendPharmacies;

  /// No description provided for @previewRefill.
  ///
  /// In sw, this message translates to:
  /// **'Omba kujazwa tena'**
  String get previewRefill;

  /// No description provided for @previewTelehealthTitle.
  ///
  /// In sw, this message translates to:
  /// **'Simu ya video na ujumbe'**
  String get previewTelehealthTitle;

  /// No description provided for @previewChatTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ujumbe'**
  String get previewChatTitle;

  /// No description provided for @previewMessageHint.
  ///
  /// In sw, this message translates to:
  /// **'Andika ujumbe'**
  String get previewMessageHint;

  /// No description provided for @previewQueueTitle.
  ///
  /// In sw, this message translates to:
  /// **'Foleni'**
  String get previewQueueTitle;

  /// No description provided for @previewQueueNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba yako ya foleni'**
  String get previewQueueNumber;

  /// No description provided for @previewQueueNowServing.
  ///
  /// In sw, this message translates to:
  /// **'Sasa inahudumiwa'**
  String get previewQueueNowServing;

  /// No description provided for @previewYourTurn.
  ///
  /// In sw, this message translates to:
  /// **'Ni zamu yako'**
  String get previewYourTurn;

  /// No description provided for @previewCreatePrescriptionTitle.
  ///
  /// In sw, this message translates to:
  /// **'Andika agizo la dawa'**
  String get previewCreatePrescriptionTitle;

  /// No description provided for @previewMedicineName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la dawa'**
  String get previewMedicineName;

  /// No description provided for @previewDose.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo'**
  String get previewDose;

  /// No description provided for @timeMorning.
  ///
  /// In sw, this message translates to:
  /// **'Asubuhi'**
  String get timeMorning;

  /// No description provided for @timeNoon.
  ///
  /// In sw, this message translates to:
  /// **'Mchana'**
  String get timeNoon;

  /// No description provided for @timeEvening.
  ///
  /// In sw, this message translates to:
  /// **'Jioni'**
  String get timeEvening;

  /// No description provided for @foodBefore.
  ///
  /// In sw, this message translates to:
  /// **'Kabla ya chakula'**
  String get foodBefore;

  /// No description provided for @foodAfter.
  ///
  /// In sw, this message translates to:
  /// **'Baada ya chakula'**
  String get foodAfter;

  /// No description provided for @previewAnotherMedicine.
  ///
  /// In sw, this message translates to:
  /// **'Dawa nyingine'**
  String get previewAnotherMedicine;

  /// No description provided for @previewCreateAction.
  ///
  /// In sw, this message translates to:
  /// **'Unda agizo'**
  String get previewCreateAction;

  /// No description provided for @homeWelcomeBack.
  ///
  /// In sw, this message translates to:
  /// **'Karibu tena'**
  String get homeWelcomeBack;

  /// No description provided for @homeHeroTitle.
  ///
  /// In sw, this message translates to:
  /// **'Safari yako ya afya inaanzia hapa'**
  String get homeHeroTitle;

  /// No description provided for @homeHeroAction.
  ///
  /// In sw, this message translates to:
  /// **'Weka miadi leo'**
  String get homeHeroAction;

  /// No description provided for @actionBook.
  ///
  /// In sw, this message translates to:
  /// **'Weka miadi'**
  String get actionBook;

  /// No description provided for @actionLabResults.
  ///
  /// In sw, this message translates to:
  /// **'Matokeo ya maabara'**
  String get actionLabResults;

  /// No description provided for @actionRecords.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi za matibabu'**
  String get actionRecords;

  /// No description provided for @actionVirtual.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri (mtandaoni)'**
  String get actionVirtual;

  /// No description provided for @homeFeatured.
  ///
  /// In sw, this message translates to:
  /// **'Huduma zilizoangaziwa'**
  String get homeFeatured;

  /// No description provided for @homeSupportTitle.
  ///
  /// In sw, this message translates to:
  /// **'Msaada wa afya saa 24'**
  String get homeSupportTitle;

  /// No description provided for @homeSupportText.
  ///
  /// In sw, this message translates to:
  /// **'Tupo kukusaidia kila wakati'**
  String get homeSupportText;

  /// No description provided for @recordsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi za matibabu'**
  String get recordsTitle;

  /// No description provided for @recordsVisitsHint.
  ///
  /// In sw, this message translates to:
  /// **'Tazama ziara zilizopita'**
  String get recordsVisitsHint;

  /// No description provided for @recordsPrescriptionsHint.
  ///
  /// In sw, this message translates to:
  /// **'Maagizo yako ya dawa'**
  String get recordsPrescriptionsHint;

  /// No description provided for @recordsLabHint.
  ///
  /// In sw, this message translates to:
  /// **'Vipimo na ripoti'**
  String get recordsLabHint;

  /// No description provided for @recordsRadiology.
  ///
  /// In sw, this message translates to:
  /// **'Mionzi'**
  String get recordsRadiology;

  /// No description provided for @recordsRadiologyHint.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti za picha'**
  String get recordsRadiologyHint;

  /// No description provided for @labResultsSummary.
  ///
  /// In sw, this message translates to:
  /// **'Muhtasari wa matokeo'**
  String get labResultsSummary;

  /// No description provided for @queueLiveUpdate.
  ///
  /// In sw, this message translates to:
  /// **'Hali ya foleni, moja kwa moja'**
  String get queueLiveUpdate;

  /// No description provided for @filterAll.
  ///
  /// In sw, this message translates to:
  /// **'Wote'**
  String get filterAll;

  /// No description provided for @bookShort.
  ///
  /// In sw, this message translates to:
  /// **'Weka'**
  String get bookShort;

  /// No description provided for @stepTime.
  ///
  /// In sw, this message translates to:
  /// **'Chagua wakati'**
  String get stepTime;

  /// No description provided for @stepDetails.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo yako'**
  String get stepDetails;

  /// No description provided for @stepConfirm.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha'**
  String get stepConfirm;

  /// No description provided for @bookingNext.
  ///
  /// In sw, this message translates to:
  /// **'Hatua inayofuata'**
  String get bookingNext;

  /// No description provided for @cancelShort.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi'**
  String get cancelShort;

  /// No description provided for @brandTagline.
  ///
  /// In sw, this message translates to:
  /// **'Huduma bora, afya bora'**
  String get brandTagline;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'sw'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'sw':
      return AppLocalizationsSw();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
