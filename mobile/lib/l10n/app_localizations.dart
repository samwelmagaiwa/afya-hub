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
  /// **'Wataalamu na wafanyakazi wanaingia kwenye ukurasa salama wa mtoa huduma wa utambulisho. Programu hii haioni nenosiri lako.'**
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
  /// **'Weka namba ya simu kama 0712 345 678. Kwa nchi nyingine, anza na + na msimbo wa nchi.'**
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
  /// **'Taarifa'**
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
  /// **'Taarifa'**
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
  /// **'Panga miadi'**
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

  /// No description provided for @resumeConsultation.
  ///
  /// In sw, this message translates to:
  /// **'Endelea na mashauriano'**
  String get resumeConsultation;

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
  /// **'Safari yako ya afya inaanza hapa'**
  String get homeHeroTitle;

  /// No description provided for @homeHeroAction.
  ///
  /// In sw, this message translates to:
  /// **'Panga miadi leo'**
  String get homeHeroAction;

  /// No description provided for @actionBook.
  ///
  /// In sw, this message translates to:
  /// **'Panga miadi'**
  String get actionBook;

  /// No description provided for @actionLabResults.
  ///
  /// In sw, this message translates to:
  /// **'Maabara'**
  String get actionLabResults;

  /// No description provided for @actionRecords.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi'**
  String get actionRecords;

  /// No description provided for @actionVirtual.
  ///
  /// In sw, this message translates to:
  /// **'Mtandaoni'**
  String get actionVirtual;

  /// No description provided for @homeFeatured.
  ///
  /// In sw, this message translates to:
  /// **'Huduma maarufu'**
  String get homeFeatured;

  /// No description provided for @homeSupportTitle.
  ///
  /// In sw, this message translates to:
  /// **'Msaada wa afya 24/7'**
  String get homeSupportTitle;

  /// No description provided for @homeSupportText.
  ///
  /// In sw, this message translates to:
  /// **'Tuko hapa kukusaidia muda wote'**
  String get homeSupportText;

  /// No description provided for @recordsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Rekodi'**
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

  /// No description provided for @stepRegistration.
  ///
  /// In sw, this message translates to:
  /// **'Nambari ya usajili'**
  String get stepRegistration;

  /// No description provided for @patientIdTitle.
  ///
  /// In sw, this message translates to:
  /// **'Namba yako ya mgonjwa'**
  String get patientIdTitle;

  /// No description provided for @patientIdHeadline.
  ///
  /// In sw, this message translates to:
  /// **'Umesajiliwa'**
  String get patientIdHeadline;

  /// No description provided for @patientIdExplain.
  ///
  /// In sw, this message translates to:
  /// **'Hii ndiyo namba inayokutambulisha kwenye Afya Hub. Itumie unapohitaji kutambuliwa na kituo cha afya.'**
  String get patientIdExplain;

  /// No description provided for @patientIdNotPassword.
  ///
  /// In sw, this message translates to:
  /// **'Si nenosiri. Haikuruhusu kuingia kwenye akaunti yako.'**
  String get patientIdNotPassword;

  /// No description provided for @patientIdCaution.
  ///
  /// In sw, this message translates to:
  /// **'Itaonekana pia kwenye Wasifu. Shiriki kwa uangalifu: mtu mwenye namba hii anaweza kukutafuta.'**
  String get patientIdCaution;

  /// No description provided for @previewHealthStatusTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hali ya afya'**
  String get previewHealthStatusTitle;

  /// No description provided for @hsOverall.
  ///
  /// In sw, this message translates to:
  /// **'Hali ya jumla'**
  String get hsOverall;

  /// No description provided for @hsTabAnalytics.
  ///
  /// In sw, this message translates to:
  /// **'Uchambuzi'**
  String get hsTabAnalytics;

  /// No description provided for @hsTabCompare.
  ///
  /// In sw, this message translates to:
  /// **'Ulinganisho'**
  String get hsTabCompare;

  /// No description provided for @hsTrend.
  ///
  /// In sw, this message translates to:
  /// **'Mwenendo'**
  String get hsTrend;

  /// No description provided for @hsHighlights.
  ///
  /// In sw, this message translates to:
  /// **'Muhimu'**
  String get hsHighlights;

  /// No description provided for @hsPeriodDay.
  ///
  /// In sw, this message translates to:
  /// **'Siku 1'**
  String get hsPeriodDay;

  /// No description provided for @hsPeriodWeek.
  ///
  /// In sw, this message translates to:
  /// **'Wiki 1'**
  String get hsPeriodWeek;

  /// No description provided for @hsPeriodMonth.
  ///
  /// In sw, this message translates to:
  /// **'Mwezi 1'**
  String get hsPeriodMonth;

  /// No description provided for @hsPeriodYear.
  ///
  /// In sw, this message translates to:
  /// **'Mwaka 1'**
  String get hsPeriodYear;

  /// No description provided for @hsNormal.
  ///
  /// In sw, this message translates to:
  /// **'Kawaida'**
  String get hsNormal;

  /// No description provided for @hsAbnormal.
  ///
  /// In sw, this message translates to:
  /// **'Si kawaida'**
  String get hsAbnormal;

  /// No description provided for @hsReport.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti'**
  String get hsReport;

  /// No description provided for @previewActivityTitle.
  ///
  /// In sw, this message translates to:
  /// **'Shughuli'**
  String get previewActivityTitle;

  /// No description provided for @actBloodPressure.
  ///
  /// In sw, this message translates to:
  /// **'Shinikizo la damu'**
  String get actBloodPressure;

  /// No description provided for @actHeartRate.
  ///
  /// In sw, this message translates to:
  /// **'Mapigo ya moyo'**
  String get actHeartRate;

  /// No description provided for @actSteps.
  ///
  /// In sw, this message translates to:
  /// **'Hatua'**
  String get actSteps;

  /// No description provided for @actShared.
  ///
  /// In sw, this message translates to:
  /// **'Nyenzo zilizoshirikiwa'**
  String get actShared;

  /// No description provided for @previewRxDetailTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo ya dawa'**
  String get previewRxDetailTitle;

  /// No description provided for @rxPickUp.
  ///
  /// In sw, this message translates to:
  /// **'Kuchukua'**
  String get rxPickUp;

  /// No description provided for @rxDelivery.
  ///
  /// In sw, this message translates to:
  /// **'Kupelekewa'**
  String get rxDelivery;

  /// No description provided for @rxRefill.
  ///
  /// In sw, this message translates to:
  /// **'Kikumbusho cha kujaza'**
  String get rxRefill;

  /// No description provided for @rxHelp.
  ///
  /// In sw, this message translates to:
  /// **'Msaada kuhusu dawa hii'**
  String get rxHelp;

  /// No description provided for @rxDetails.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo'**
  String get rxDetails;

  /// No description provided for @rxDose.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo'**
  String get rxDose;

  /// No description provided for @rxDuration.
  ///
  /// In sw, this message translates to:
  /// **'Muda'**
  String get rxDuration;

  /// No description provided for @previewCheckInTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kuingia kituoni'**
  String get previewCheckInTitle;

  /// No description provided for @ciWelcome.
  ///
  /// In sw, this message translates to:
  /// **'Karibu kwenye kuingia kwa simu'**
  String get ciWelcome;

  /// No description provided for @ciWelcomeBody.
  ///
  /// In sw, this message translates to:
  /// **'Ukifika, wafanyakazi wa kituo watakuingiza. Huwezi kujiingiza mwenyewe kutoka kwenye app.'**
  String get ciWelcomeBody;

  /// No description provided for @ciYourTurn.
  ///
  /// In sw, this message translates to:
  /// **'Sasa ni zamu yako'**
  String get ciYourTurn;

  /// No description provided for @ciRoom.
  ///
  /// In sw, this message translates to:
  /// **'Chumba'**
  String get ciRoom;

  /// No description provided for @ciQueue.
  ///
  /// In sw, this message translates to:
  /// **'Namba yako ya foleni'**
  String get ciQueue;

  /// No description provided for @previewEmergencyContactTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mawasiliano ya dharura'**
  String get previewEmergencyContactTitle;

  /// No description provided for @ecIntro.
  ///
  /// In sw, this message translates to:
  /// **'Hiari. Mtu tunayeweza kumpigia ikiwa kuna dharura. Tunaeleza kwa nini tunauliza kabla ya kuhifadhi.'**
  String get ecIntro;

  /// No description provided for @ecName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la mtu huyo'**
  String get ecName;

  /// No description provided for @ecPhone.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu'**
  String get ecPhone;

  /// No description provided for @ecRelationship.
  ///
  /// In sw, this message translates to:
  /// **'Uhusiano'**
  String get ecRelationship;

  /// No description provided for @ecSave.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi mawasiliano'**
  String get ecSave;

  /// No description provided for @previewPrivacyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kituo cha faragha'**
  String get previewPrivacyTitle;

  /// No description provided for @pcNotice.
  ///
  /// In sw, this message translates to:
  /// **'Notisi ya faragha'**
  String get pcNotice;

  /// No description provided for @pcNoticeBody.
  ///
  /// In sw, this message translates to:
  /// **'Soma jinsi taarifa zako zinavyotumika na kulindwa.'**
  String get pcNoticeBody;

  /// No description provided for @pcConsents.
  ///
  /// In sw, this message translates to:
  /// **'Idhini zako'**
  String get pcConsents;

  /// No description provided for @pcConsentsBody.
  ///
  /// In sw, this message translates to:
  /// **'Angalia na ubadilishe idhini ulizotoa.'**
  String get pcConsentsBody;

  /// No description provided for @pcRequest.
  ///
  /// In sw, this message translates to:
  /// **'Omba nakala ya taarifa zako'**
  String get pcRequest;

  /// No description provided for @pcRequestBody.
  ///
  /// In sw, this message translates to:
  /// **'Utajulishwa ombi lako likishughulikiwa.'**
  String get pcRequestBody;

  /// No description provided for @previewPharmacyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Duka la dawa'**
  String get previewPharmacyTitle;

  /// No description provided for @phSearchHint.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta kwa jina la dawa au kiambato'**
  String get phSearchHint;

  /// No description provided for @phStrength.
  ///
  /// In sw, this message translates to:
  /// **'Nguvu'**
  String get phStrength;

  /// No description provided for @phForm.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya dawa'**
  String get phForm;

  /// No description provided for @phPack.
  ///
  /// In sw, this message translates to:
  /// **'Ukubwa wa pakiti'**
  String get phPack;

  /// No description provided for @phRxRequired.
  ///
  /// In sw, this message translates to:
  /// **'Inahitaji dawa ya daktari'**
  String get phRxRequired;

  /// No description provided for @phStock.
  ///
  /// In sw, this message translates to:
  /// **'Hisa ilisasishwa'**
  String get phStock;

  /// No description provided for @phStatusAwaiting.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri mfamasia'**
  String get phStatusAwaiting;

  /// No description provided for @phStatusAccepted.
  ///
  /// In sw, this message translates to:
  /// **'Imekubaliwa'**
  String get phStatusAccepted;

  /// No description provided for @phStatusAlternative.
  ///
  /// In sw, this message translates to:
  /// **'Mbadala umependekezwa'**
  String get phStatusAlternative;

  /// No description provided for @phStatusUnavailable.
  ///
  /// In sw, this message translates to:
  /// **'Haipatikani'**
  String get phStatusUnavailable;

  /// No description provided for @phReviewState.
  ///
  /// In sw, this message translates to:
  /// **'Hali ya mapitio ya mfamasia'**
  String get phReviewState;

  /// No description provided for @previewFollowUpTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji'**
  String get previewFollowUpTitle;

  /// No description provided for @fuNotice.
  ///
  /// In sw, this message translates to:
  /// **'Una ufuatiliaji wa huduma wa kukamilisha'**
  String get fuNotice;

  /// No description provided for @fuQuestion.
  ///
  /// In sw, this message translates to:
  /// **'Unajisikiaje leo ikilinganishwa na ziara yako?'**
  String get fuQuestion;

  /// No description provided for @fuBetter.
  ///
  /// In sw, this message translates to:
  /// **'Vizuri zaidi'**
  String get fuBetter;

  /// No description provided for @fuSame.
  ///
  /// In sw, this message translates to:
  /// **'Vile vile'**
  String get fuSame;

  /// No description provided for @fuWorse.
  ///
  /// In sw, this message translates to:
  /// **'Vibaya zaidi'**
  String get fuWorse;

  /// No description provided for @fuRedFlag.
  ///
  /// In sw, this message translates to:
  /// **'Ukiona dalili za hatari, piga simu ya dharura mara moja. Usisubiri jibu la app.'**
  String get fuRedFlag;

  /// No description provided for @fuReviewed.
  ///
  /// In sw, this message translates to:
  /// **'Bado haijakaguliwa na mtaalamu'**
  String get fuReviewed;

  /// No description provided for @fuNoMonitoring.
  ///
  /// In sw, this message translates to:
  /// **'Huu si ufuatiliaji wa kila wakati. Mtaalamu hukagua majibu yako.'**
  String get fuNoMonitoring;

  /// No description provided for @previewTeleCheckTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kabla ya kikao'**
  String get previewTeleCheckTitle;

  /// No description provided for @tcCamera.
  ///
  /// In sw, this message translates to:
  /// **'Kamera'**
  String get tcCamera;

  /// No description provided for @tcMic.
  ///
  /// In sw, this message translates to:
  /// **'Maikrofoni'**
  String get tcMic;

  /// No description provided for @tcNetwork.
  ///
  /// In sw, this message translates to:
  /// **'Mtandao'**
  String get tcNetwork;

  /// No description provided for @tcPrivacy.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta mahali tulivu na penye faragha.'**
  String get tcPrivacy;

  /// No description provided for @tcWaiting.
  ///
  /// In sw, this message translates to:
  /// **'Chumba cha kusubiri'**
  String get tcWaiting;

  /// No description provided for @tcWaitingBody.
  ///
  /// In sw, this message translates to:
  /// **'Mtaalamu atakuingiza atakapokuwa tayari. Kikao hakina kiungo cha kudumu.'**
  String get tcWaitingBody;

  /// No description provided for @tcFallback.
  ///
  /// In sw, this message translates to:
  /// **'Muunganisho ukikatika, mtaalamu atakupigia simu.'**
  String get tcFallback;

  /// No description provided for @tcEnded.
  ///
  /// In sw, this message translates to:
  /// **'Kikao kimeisha'**
  String get tcEnded;

  /// No description provided for @tcNextSteps.
  ///
  /// In sw, this message translates to:
  /// **'Hatua zinazofuata'**
  String get tcNextSteps;

  /// No description provided for @availTitle.
  ///
  /// In sw, this message translates to:
  /// **'Muda wangu wa kupokea wagonjwa'**
  String get availTitle;

  /// No description provided for @availHint.
  ///
  /// In sw, this message translates to:
  /// **'Weka na uondoe muda ambao wagonjwa wanaweza kuweka miadi'**
  String get availHint;

  /// No description provided for @availIntro.
  ///
  /// In sw, this message translates to:
  /// **'Wagonjwa huona muda ulio wazi tu. Muda uliowekwa nafasi hauwezi kuondolewa; ghairi miadi kwanza.'**
  String get availIntro;

  /// No description provided for @availPublish.
  ///
  /// In sw, this message translates to:
  /// **'Weka muda'**
  String get availPublish;

  /// No description provided for @availPublishTitle.
  ///
  /// In sw, this message translates to:
  /// **'Weka muda wa kupokea wagonjwa'**
  String get availPublishTitle;

  /// No description provided for @availEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Bado hujaweka muda wowote ujao.'**
  String get availEmpty;

  /// No description provided for @availStateOpen.
  ///
  /// In sw, this message translates to:
  /// **'Wazi'**
  String get availStateOpen;

  /// No description provided for @availStateBooked.
  ///
  /// In sw, this message translates to:
  /// **'Imewekwa nafasi'**
  String get availStateBooked;

  /// No description provided for @availStateWithdrawn.
  ///
  /// In sw, this message translates to:
  /// **'Imeondolewa'**
  String get availStateWithdrawn;

  /// No description provided for @availWithdraw.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa'**
  String get availWithdraw;

  /// No description provided for @availWithdrawTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kuondoa muda huu?'**
  String get availWithdrawTitle;

  /// No description provided for @availWithdrawBody.
  ///
  /// In sw, this message translates to:
  /// **'Wagonjwa hawataweza tena kuuweka nafasi.'**
  String get availWithdrawBody;

  /// No description provided for @availWithdrawDone.
  ///
  /// In sw, this message translates to:
  /// **'Muda umeondolewa.'**
  String get availWithdrawDone;

  /// No description provided for @availWithdrawBooked.
  ///
  /// In sw, this message translates to:
  /// **'Muda uliowekwa nafasi hauwezi kuondolewa. Ghairi miadi kwanza.'**
  String get availWithdrawBooked;

  /// No description provided for @availFacility.
  ///
  /// In sw, this message translates to:
  /// **'Kituo'**
  String get availFacility;

  /// No description provided for @availFamily.
  ///
  /// In sw, this message translates to:
  /// **'Huduma'**
  String get availFamily;

  /// No description provided for @availMode.
  ///
  /// In sw, this message translates to:
  /// **'Njia ya huduma'**
  String get availMode;

  /// No description provided for @availEquipment.
  ///
  /// In sw, this message translates to:
  /// **'Nani analeta vifaa?'**
  String get availEquipment;

  /// No description provided for @availEquipmentHint.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa ataona hili kabla ya kuweka nafasi na lazima akubali.'**
  String get availEquipmentHint;

  /// No description provided for @availDate.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe'**
  String get availDate;

  /// No description provided for @availFrom.
  ///
  /// In sw, this message translates to:
  /// **'Kuanzia'**
  String get availFrom;

  /// No description provided for @availTo.
  ///
  /// In sw, this message translates to:
  /// **'Hadi'**
  String get availTo;

  /// No description provided for @availSlotLength.
  ///
  /// In sw, this message translates to:
  /// **'Urefu wa kila kipindi'**
  String get availSlotLength;

  /// No description provided for @availMinutes.
  ///
  /// In sw, this message translates to:
  /// **'Dakika {n}'**
  String availMinutes(String n);

  /// No description provided for @availSlotCount.
  ///
  /// In sw, this message translates to:
  /// **'Vipindi vitakavyotengenezwa: {n}'**
  String availSlotCount(String n);

  /// No description provided for @availPublished.
  ///
  /// In sw, this message translates to:
  /// **'Vipindi {n} vimewekwa.'**
  String availPublished(String n);

  /// No description provided for @availNoFacility.
  ///
  /// In sw, this message translates to:
  /// **'Huna kituo kilichothibitishwa unachoweza kuweka muda kwake. Ombi la ushirika lazima likubaliwe kwanza.'**
  String get availNoFacility;

  /// No description provided for @availErrSoon.
  ///
  /// In sw, this message translates to:
  /// **'Muda lazima uanze angalau dakika 30 kutoka sasa.'**
  String get availErrSoon;

  /// No description provided for @availErrFar.
  ///
  /// In sw, this message translates to:
  /// **'Muda lazima uwe ndani ya siku 60.'**
  String get availErrFar;

  /// No description provided for @availErrOrder.
  ///
  /// In sw, this message translates to:
  /// **'Muda wa kuisha lazima uwe baada ya wa kuanza.'**
  String get availErrOrder;

  /// No description provided for @availErrFit.
  ///
  /// In sw, this message translates to:
  /// **'Dirisha lazima ligawanywe kwa vipindi vizima vya urefu uliochagua.'**
  String get availErrFit;

  /// No description provided for @availErrMax.
  ///
  /// In sw, this message translates to:
  /// **'Dirisha lisizidi vipindi 60.'**
  String get availErrMax;

  /// No description provided for @availErrRule.
  ///
  /// In sw, this message translates to:
  /// **'Seva imekataa muda huu: kituo hakitoi huduma hii kwa njia hii, au huna ushirika uliokubaliwa, au umefikia kikomo cha vipindi.'**
  String get availErrRule;

  /// No description provided for @availErrOverlap.
  ///
  /// In sw, this message translates to:
  /// **'Muda huu unaingiliana na muda mwingine ulio wazi ulio nao.'**
  String get availErrOverlap;

  /// No description provided for @labPast12.
  ///
  /// In sw, this message translates to:
  /// **'Miezi 12 iliyopita'**
  String get labPast12;

  /// No description provided for @trendTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mwenendo wa matokeo'**
  String get trendTitle;

  /// No description provided for @trendRange.
  ///
  /// In sw, this message translates to:
  /// **'Kiwango'**
  String get trendRange;

  /// No description provided for @periodAll.
  ///
  /// In sw, this message translates to:
  /// **'Yote'**
  String get periodAll;

  /// No description provided for @medAntibiotics.
  ///
  /// In sw, this message translates to:
  /// **'Dawa za bakteria'**
  String get medAntibiotics;

  /// No description provided for @medAntacids.
  ///
  /// In sw, this message translates to:
  /// **'Dawa za asidi'**
  String get medAntacids;

  /// No description provided for @medInhalers.
  ///
  /// In sw, this message translates to:
  /// **'Vipulizi'**
  String get medInhalers;

  /// No description provided for @rangeIn.
  ///
  /// In sw, this message translates to:
  /// **'Ndani ya kiwango'**
  String get rangeIn;

  /// No description provided for @rangeBelow.
  ///
  /// In sw, this message translates to:
  /// **'Chini ya kiwango'**
  String get rangeBelow;

  /// No description provided for @rangeAbove.
  ///
  /// In sw, this message translates to:
  /// **'Juu ya kiwango'**
  String get rangeAbove;

  /// No description provided for @hsOverallCaps.
  ///
  /// In sw, this message translates to:
  /// **'HALI YA JUMLA YA AFYA'**
  String get hsOverallCaps;

  /// No description provided for @hsBasedOn.
  ///
  /// In sw, this message translates to:
  /// **'Kulingana na ripoti'**
  String get hsBasedOn;

  /// No description provided for @hsLatest.
  ///
  /// In sw, this message translates to:
  /// **'Uchambuzi wa ripoti ya hivi karibuni'**
  String get hsLatest;

  /// No description provided for @hsLatestCard.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo cha hivi karibuni'**
  String get hsLatestCard;

  /// No description provided for @previewEPrescriptionTitle.
  ///
  /// In sw, this message translates to:
  /// **'E-dawa'**
  String get previewEPrescriptionTitle;

  /// No description provided for @rxMedication.
  ///
  /// In sw, this message translates to:
  /// **'Dawa'**
  String get rxMedication;

  /// No description provided for @rxFrequency.
  ///
  /// In sw, this message translates to:
  /// **'Mara ngapi / Kipimo'**
  String get rxFrequency;

  /// No description provided for @rxComments.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo ya ziada'**
  String get rxComments;

  /// No description provided for @rxDetailsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo ya e-dawa'**
  String get rxDetailsTitle;

  /// No description provided for @rxId.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya e-dawa'**
  String get rxId;

  /// No description provided for @rxIssued.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe ya kutolewa'**
  String get rxIssued;

  /// No description provided for @rxOverview.
  ///
  /// In sw, this message translates to:
  /// **'Muhtasari'**
  String get rxOverview;

  /// No description provided for @rxBrand.
  ///
  /// In sw, this message translates to:
  /// **'Jina la biashara'**
  String get rxBrand;

  /// No description provided for @rxPrice.
  ///
  /// In sw, this message translates to:
  /// **'Bei'**
  String get rxPrice;

  /// No description provided for @rxDeliveryMethod.
  ///
  /// In sw, this message translates to:
  /// **'Njia ya kupata'**
  String get rxDeliveryMethod;

  /// No description provided for @rxPrescribedBy.
  ///
  /// In sw, this message translates to:
  /// **'Aliyeandika'**
  String get rxPrescribedBy;

  /// No description provided for @previewRefillTitle.
  ///
  /// In sw, this message translates to:
  /// **'Weka kikumbusho cha kujaza'**
  String get previewRefillTitle;

  /// No description provided for @refillIntro.
  ///
  /// In sw, this message translates to:
  /// **'Fuata dawa zako. Pata taarifa ukifika wakati wa kujaza.'**
  String get refillIntro;

  /// No description provided for @refillAll.
  ///
  /// In sw, this message translates to:
  /// **'Vikumbusho vyote'**
  String get refillAll;

  /// No description provided for @refillLeft.
  ///
  /// In sw, this message translates to:
  /// **'Kujaza kulichobaki'**
  String get refillLeft;

  /// No description provided for @refillLast.
  ///
  /// In sw, this message translates to:
  /// **'Mara ya mwisho kujaza'**
  String get refillLast;

  /// No description provided for @refillDue.
  ///
  /// In sw, this message translates to:
  /// **'Inastahili'**
  String get refillDue;

  /// No description provided for @previewHelpTitle.
  ///
  /// In sw, this message translates to:
  /// **'Msaada wa dawa'**
  String get previewHelpTitle;

  /// No description provided for @helpTitle.
  ///
  /// In sw, this message translates to:
  /// **'Nahitaji msaada na dawa yangu'**
  String get helpTitle;

  /// No description provided for @helpBody.
  ///
  /// In sw, this message translates to:
  /// **'Una tatizo na dawa yako? Tuwasiliane.'**
  String get helpBody;

  /// No description provided for @helpChat.
  ///
  /// In sw, this message translates to:
  /// **'Ongea na msaada wa moja kwa moja'**
  String get helpChat;

  /// No description provided for @helpAssistant.
  ///
  /// In sw, this message translates to:
  /// **'Uliza msaidizi'**
  String get helpAssistant;

  /// No description provided for @qrExpires.
  ///
  /// In sw, this message translates to:
  /// **'Inakwisha karibuni'**
  String get qrExpires;

  /// No description provided for @qrCollected.
  ///
  /// In sw, this message translates to:
  /// **'Weka kama imechukuliwa'**
  String get qrCollected;

  /// No description provided for @qrOptions.
  ///
  /// In sw, this message translates to:
  /// **'Chaguo'**
  String get qrOptions;

  /// No description provided for @qrValidity.
  ///
  /// In sw, this message translates to:
  /// **'Inatumika hadi'**
  String get qrValidity;

  /// No description provided for @qrIssuedBy.
  ///
  /// In sw, this message translates to:
  /// **'Aliyetoa'**
  String get qrIssuedBy;

  /// No description provided for @ciHi.
  ///
  /// In sw, this message translates to:
  /// **'Habari'**
  String get ciHi;

  /// No description provided for @ciProgram.
  ///
  /// In sw, this message translates to:
  /// **'Ratiba yako ya leo.'**
  String get ciProgram;

  /// No description provided for @ciNextUp.
  ///
  /// In sw, this message translates to:
  /// **'Anayefuata leo'**
  String get ciNextUp;

  /// No description provided for @ciSeeDetails.
  ///
  /// In sw, this message translates to:
  /// **'Ona maelezo'**
  String get ciSeeDetails;

  /// No description provided for @ciArrived.
  ///
  /// In sw, this message translates to:
  /// **'Nimefika'**
  String get ciArrived;

  /// No description provided for @ciOther.
  ///
  /// In sw, this message translates to:
  /// **'Miadi mingine'**
  String get ciOther;

  /// No description provided for @ciSeeAll.
  ///
  /// In sw, this message translates to:
  /// **'Ona yote'**
  String get ciSeeAll;

  /// No description provided for @ciUpcoming.
  ///
  /// In sw, this message translates to:
  /// **'Inakuja'**
  String get ciUpcoming;

  /// No description provided for @ciCheckedIn.
  ///
  /// In sw, this message translates to:
  /// **'Umeingizwa'**
  String get ciCheckedIn;

  /// No description provided for @ciNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba'**
  String get ciNumber;

  /// No description provided for @ciLobby.
  ///
  /// In sw, this message translates to:
  /// **'Uko kwenye ukumbi sahihi'**
  String get ciLobby;

  /// No description provided for @ciWait.
  ///
  /// In sw, this message translates to:
  /// **'Tafadhali kaa chini na usubiri kuitwa.'**
  String get ciWait;

  /// No description provided for @ciCalledIn.
  ///
  /// In sw, this message translates to:
  /// **'Umeitwa'**
  String get ciCalledIn;

  /// No description provided for @ciArrivedLbl.
  ///
  /// In sw, this message translates to:
  /// **'Umefika'**
  String get ciArrivedLbl;

  /// No description provided for @ciInfo.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa'**
  String get ciInfo;

  /// No description provided for @ciCalledBody.
  ///
  /// In sw, this message translates to:
  /// **'Umeitwa kwa miadi yako.'**
  String get ciCalledBody;

  /// No description provided for @ciVerify.
  ///
  /// In sw, this message translates to:
  /// **'Kwanza, tuthibitishe utambulisho wako'**
  String get ciVerify;

  /// No description provided for @ciStart.
  ///
  /// In sw, this message translates to:
  /// **'Anza utambulisho'**
  String get ciStart;

  /// No description provided for @surveyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo binafsi'**
  String get surveyTitle;

  /// No description provided for @surveyHeight.
  ///
  /// In sw, this message translates to:
  /// **'Una urefu gani?'**
  String get surveyHeight;

  /// No description provided for @surveyBmi.
  ///
  /// In sw, this message translates to:
  /// **'Kukokotoa BMI yako'**
  String get surveyBmi;

  /// No description provided for @surveyBmiBody.
  ///
  /// In sw, this message translates to:
  /// **'BMI ni njia ya haraka kuona kama uzito wako unafaa kwa urefu wako.'**
  String get surveyBmiBody;

  /// No description provided for @surveyPain.
  ///
  /// In sw, this message translates to:
  /// **'Una maumivu au usumbufu katika sehemu hizi?'**
  String get surveyPain;

  /// No description provided for @surveyPainHint.
  ///
  /// In sw, this message translates to:
  /// **'Chagua zote zinazofaa'**
  String get surveyPainHint;

  /// No description provided for @surveyNoIssues.
  ///
  /// In sw, this message translates to:
  /// **'Sina tatizo'**
  String get surveyNoIssues;

  /// No description provided for @bodyKnees.
  ///
  /// In sw, this message translates to:
  /// **'Magoti'**
  String get bodyKnees;

  /// No description provided for @bodyElbows.
  ///
  /// In sw, this message translates to:
  /// **'Viwiko'**
  String get bodyElbows;

  /// No description provided for @bodyNeck.
  ///
  /// In sw, this message translates to:
  /// **'Shingo'**
  String get bodyNeck;

  /// No description provided for @myHealth.
  ///
  /// In sw, this message translates to:
  /// **'Afya yangu'**
  String get myHealth;

  /// No description provided for @hubMedical.
  ///
  /// In sw, this message translates to:
  /// **'Matibabu'**
  String get hubMedical;

  /// No description provided for @hubPersonal.
  ///
  /// In sw, this message translates to:
  /// **'Binafsi'**
  String get hubPersonal;

  /// No description provided for @hubLifestyle.
  ///
  /// In sw, this message translates to:
  /// **'Mtindo wa maisha'**
  String get hubLifestyle;

  /// No description provided for @hubDiscover.
  ///
  /// In sw, this message translates to:
  /// **'Gundua'**
  String get hubDiscover;

  /// No description provided for @hubYourAppointments.
  ///
  /// In sw, this message translates to:
  /// **'Miadi yako'**
  String get hubYourAppointments;

  /// No description provided for @hubNextAppointment.
  ///
  /// In sw, this message translates to:
  /// **'Miadi inayofuata'**
  String get hubNextAppointment;

  /// No description provided for @medDiagnosed.
  ///
  /// In sw, this message translates to:
  /// **'Magonjwa yaliyogunduliwa'**
  String get medDiagnosed;

  /// No description provided for @medIllness.
  ///
  /// In sw, this message translates to:
  /// **'Magonjwa'**
  String get medIllness;

  /// No description provided for @medSurgical.
  ///
  /// In sw, this message translates to:
  /// **'Historia ya upasuaji'**
  String get medSurgical;

  /// No description provided for @callEnd.
  ///
  /// In sw, this message translates to:
  /// **'Maliza simu'**
  String get callEnd;

  /// No description provided for @chatToday.
  ///
  /// In sw, this message translates to:
  /// **'Leo'**
  String get chatToday;

  /// No description provided for @chatVoice.
  ///
  /// In sw, this message translates to:
  /// **'Ujumbe wa sauti'**
  String get chatVoice;

  /// No description provided for @chatType.
  ///
  /// In sw, this message translates to:
  /// **'Andika ujumbe ...'**
  String get chatType;

  /// No description provided for @rxRecent.
  ///
  /// In sw, this message translates to:
  /// **'Dawa zako za hivi karibuni'**
  String get rxRecent;

  /// No description provided for @rxViewAll.
  ///
  /// In sw, this message translates to:
  /// **'Ona dawa zote'**
  String get rxViewAll;

  /// No description provided for @rxStepCollect.
  ///
  /// In sw, this message translates to:
  /// **'Kuchukua'**
  String get rxStepCollect;

  /// No description provided for @rxStepDispensed.
  ///
  /// In sw, this message translates to:
  /// **'Imetolewa'**
  String get rxStepDispensed;

  /// No description provided for @rxWaiting.
  ///
  /// In sw, this message translates to:
  /// **'Tunasubiri ofa kutoka kwa maduka ya dawa'**
  String get rxWaiting;

  /// No description provided for @rxSendMore.
  ///
  /// In sw, this message translates to:
  /// **'Tuma kwa maduka zaidi'**
  String get rxSendMore;

  /// No description provided for @rxMedicines.
  ///
  /// In sw, this message translates to:
  /// **'Dawa'**
  String get rxMedicines;

  /// No description provided for @rxNote.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo muhimu'**
  String get rxNote;

  /// No description provided for @rxTypeHere.
  ///
  /// In sw, this message translates to:
  /// **'Andika hapa'**
  String get rxTypeHere;

  /// No description provided for @rxToBeTaken.
  ///
  /// In sw, this message translates to:
  /// **'Wakati wa kutumia'**
  String get rxToBeTaken;

  /// No description provided for @rxMedicationTime.
  ///
  /// In sw, this message translates to:
  /// **'Muda wa kutumia dawa'**
  String get rxMedicationTime;

  /// No description provided for @timeNight.
  ///
  /// In sw, this message translates to:
  /// **'Usiku'**
  String get timeNight;

  /// No description provided for @unitWeek.
  ///
  /// In sw, this message translates to:
  /// **'Wiki 1'**
  String get unitWeek;

  /// No description provided for @homeFeaturedVirtual.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri wa daktari mtandaoni'**
  String get homeFeaturedVirtual;

  /// No description provided for @homeFeaturedVirtualText.
  ///
  /// In sw, this message translates to:
  /// **'Ongea na daktari kwa video au ujumbe'**
  String get homeFeaturedVirtualText;

  /// No description provided for @profileTabAbout.
  ///
  /// In sw, this message translates to:
  /// **'Kuhusu'**
  String get profileTabAbout;

  /// No description provided for @profileTabAvailability.
  ///
  /// In sw, this message translates to:
  /// **'Upatikanaji'**
  String get profileTabAvailability;

  /// No description provided for @providerOpenDaysHint.
  ///
  /// In sw, this message translates to:
  /// **'Siku na saa zilizo wazi katika siku 14 zijazo. Chagua wakati unapoweka miadi.'**
  String get providerOpenDaysHint;

  /// No description provided for @apptAwaitingPayment.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri malipo'**
  String get apptAwaitingPayment;

  /// No description provided for @apptInProgress.
  ///
  /// In sw, this message translates to:
  /// **'Inaendelea'**
  String get apptInProgress;

  /// No description provided for @reasonPaymentNotMade.
  ///
  /// In sw, this message translates to:
  /// **'Malipo hayakufanyika kwa wakati'**
  String get reasonPaymentNotMade;

  /// No description provided for @notifProviderArrived.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma amefika'**
  String get notifProviderArrived;

  /// No description provided for @notifPaymentRequired.
  ///
  /// In sw, this message translates to:
  /// **'Malipo yanahitajika'**
  String get notifPaymentRequired;

  /// No description provided for @notifPaid.
  ///
  /// In sw, this message translates to:
  /// **'Malipo yamepokelewa'**
  String get notifPaid;

  /// No description provided for @payTitle.
  ///
  /// In sw, this message translates to:
  /// **'Malipo'**
  String get payTitle;

  /// No description provided for @payCta.
  ///
  /// In sw, this message translates to:
  /// **'Lipa sasa'**
  String get payCta;

  /// No description provided for @payDueBy.
  ///
  /// In sw, this message translates to:
  /// **'Lipa kabla ya {time}'**
  String payDueBy(String time);

  /// No description provided for @payNeededNote.
  ///
  /// In sw, this message translates to:
  /// **'Malipo yanahitajika ili miadi hii ithibitishwe.'**
  String get payNeededNote;

  /// No description provided for @payPriceSection.
  ///
  /// In sw, this message translates to:
  /// **'Bei'**
  String get payPriceSection;

  /// No description provided for @payService.
  ///
  /// In sw, this message translates to:
  /// **'Huduma'**
  String get payService;

  /// No description provided for @payTravel.
  ///
  /// In sw, this message translates to:
  /// **'Usafiri'**
  String get payTravel;

  /// No description provided for @payConsumables.
  ///
  /// In sw, this message translates to:
  /// **'Vifaa'**
  String get payConsumables;

  /// No description provided for @payFee.
  ///
  /// In sw, this message translates to:
  /// **'Ada ya jukwaa'**
  String get payFee;

  /// No description provided for @payTax.
  ///
  /// In sw, this message translates to:
  /// **'Kodi'**
  String get payTax;

  /// No description provided for @payTotal.
  ///
  /// In sw, this message translates to:
  /// **'Jumla'**
  String get payTotal;

  /// No description provided for @payInvoice.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya kumbukumbu'**
  String get payInvoice;

  /// No description provided for @payRecordNote.
  ///
  /// In sw, this message translates to:
  /// **'Hii ni kumbukumbu ya malipo, si risiti ya kodi.'**
  String get payRecordNote;

  /// No description provided for @payStatusInitiated.
  ///
  /// In sw, this message translates to:
  /// **'Malipo yanaanzishwa.'**
  String get payStatusInitiated;

  /// No description provided for @payStatusPending.
  ///
  /// In sw, this message translates to:
  /// **'Tunasubiri mtoa huduma wa malipo athibitishe. Kamilisha malipo kama atakavyokuelekeza, kisha angalia hali hapa.'**
  String get payStatusPending;

  /// No description provided for @payStatusSucceeded.
  ///
  /// In sw, this message translates to:
  /// **'Malipo yamepokelewa. Asante.'**
  String get payStatusSucceeded;

  /// No description provided for @payStatusFailed.
  ///
  /// In sw, this message translates to:
  /// **'Malipo hayakufanikiwa. Unaweza kujaribu tena.'**
  String get payStatusFailed;

  /// No description provided for @payStatusExpired.
  ///
  /// In sw, this message translates to:
  /// **'Muda wa malipo umeisha. Unaweza kuanza upya.'**
  String get payStatusExpired;

  /// No description provided for @payCheck.
  ///
  /// In sw, this message translates to:
  /// **'Angalia hali'**
  String get payCheck;

  /// No description provided for @payNotAvailable.
  ///
  /// In sw, this message translates to:
  /// **'Malipo ya mtandaoni hayajawashwa bado, au miadi hii haihitaji malipo sasa.'**
  String get payNotAvailable;

  /// No description provided for @payFreeNote.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna malipo kwa miadi hii.'**
  String get payFreeNote;

  /// No description provided for @payRefunds.
  ///
  /// In sw, this message translates to:
  /// **'Marejesho ya pesa'**
  String get payRefunds;

  /// No description provided for @payRefundFull.
  ///
  /// In sw, this message translates to:
  /// **'Pesa zote zimerudishwa.'**
  String get payRefundFull;

  /// No description provided for @payRefundPartial.
  ///
  /// In sw, this message translates to:
  /// **'Sehemu ya pesa imerudishwa.'**
  String get payRefundPartial;

  /// No description provided for @payRefundRequired.
  ///
  /// In sw, this message translates to:
  /// **'Pesa zilifika lakini miadi haiwezi kuzitumia. Zitarudishwa.'**
  String get payRefundRequired;

  /// No description provided for @payDisputed.
  ///
  /// In sw, this message translates to:
  /// **'Mtoa huduma wa malipo ana mgogoro wazi kuhusu malipo haya.'**
  String get payDisputed;

  /// No description provided for @refundRequested.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri uamuzi'**
  String get refundRequested;

  /// No description provided for @refundApproved.
  ///
  /// In sw, this message translates to:
  /// **'Imeidhinishwa'**
  String get refundApproved;

  /// No description provided for @refundSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Imetumwa kwa mtoa huduma wa malipo'**
  String get refundSubmitted;

  /// No description provided for @refundSucceeded.
  ///
  /// In sw, this message translates to:
  /// **'Imerudishwa'**
  String get refundSucceeded;

  /// No description provided for @refundFailed.
  ///
  /// In sw, this message translates to:
  /// **'Haikufanikiwa'**
  String get refundFailed;

  /// No description provided for @refundRejected.
  ///
  /// In sw, this message translates to:
  /// **'Imekataliwa'**
  String get refundRejected;

  /// No description provided for @refundReasonCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Miadi ilighairiwa'**
  String get refundReasonCancelled;

  /// No description provided for @refundReasonNotPayable.
  ///
  /// In sw, this message translates to:
  /// **'Miadi haikuweza kulipiwa'**
  String get refundReasonNotPayable;

  /// No description provided for @refundReasonService.
  ///
  /// In sw, this message translates to:
  /// **'Tatizo la huduma'**
  String get refundReasonService;

  /// No description provided for @refundReasonDuplicate.
  ///
  /// In sw, this message translates to:
  /// **'Malipo yaliyorudiwa'**
  String get refundReasonDuplicate;

  /// No description provided for @refundReasonGoodwill.
  ///
  /// In sw, this message translates to:
  /// **'Nia njema'**
  String get refundReasonGoodwill;

  /// No description provided for @refundReasonOther.
  ///
  /// In sw, this message translates to:
  /// **'Sababu nyingine'**
  String get refundReasonOther;

  /// No description provided for @prescriptionsTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maagizo ya dawa'**
  String get prescriptionsTitle;

  /// No description provided for @prescriptionsEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna maagizo ya dawa bado'**
  String get prescriptionsEmptyTitle;

  /// No description provided for @prescriptionsEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Daktari akikuandikia dawa baada ya ziara, agizo litaonekana hapa.'**
  String get prescriptionsEmptyBody;

  /// No description provided for @prescStatusActive.
  ///
  /// In sw, this message translates to:
  /// **'Linatumika'**
  String get prescStatusActive;

  /// No description provided for @prescStatusCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Limefutwa'**
  String get prescStatusCancelled;

  /// No description provided for @prescStatusExpired.
  ///
  /// In sw, this message translates to:
  /// **'Limeisha muda'**
  String get prescStatusExpired;

  /// No description provided for @prescDetailTitle.
  ///
  /// In sw, this message translates to:
  /// **'Agizo la dawa'**
  String get prescDetailTitle;

  /// No description provided for @prescIssuedOn.
  ///
  /// In sw, this message translates to:
  /// **'Liliandikwa {date}'**
  String prescIssuedOn(String date);

  /// No description provided for @prescValidUntil.
  ///
  /// In sw, this message translates to:
  /// **'Linatumika hadi {date}'**
  String prescValidUntil(String date);

  /// No description provided for @prescBy.
  ///
  /// In sw, this message translates to:
  /// **'Na {name}'**
  String prescBy(String name);

  /// No description provided for @prescMedicineCount.
  ///
  /// In sw, this message translates to:
  /// **'Dawa: {count}'**
  String prescMedicineCount(String count);

  /// No description provided for @prescRoute.
  ///
  /// In sw, this message translates to:
  /// **'Njia ya matumizi'**
  String get prescRoute;

  /// No description provided for @prescDose.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo'**
  String get prescDose;

  /// No description provided for @prescFrequency.
  ///
  /// In sw, this message translates to:
  /// **'Mara ngapi'**
  String get prescFrequency;

  /// No description provided for @prescDuration.
  ///
  /// In sw, this message translates to:
  /// **'Muda'**
  String get prescDuration;

  /// No description provided for @prescDays.
  ///
  /// In sw, this message translates to:
  /// **'Siku {days}'**
  String prescDays(String days);

  /// No description provided for @prescQuantity.
  ///
  /// In sw, this message translates to:
  /// **'Idadi'**
  String get prescQuantity;

  /// No description provided for @prescInstructions.
  ///
  /// In sw, this message translates to:
  /// **'Maelekezo'**
  String get prescInstructions;

  /// No description provided for @prescPatientRef.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya mgonjwa'**
  String get prescPatientRef;

  /// No description provided for @prescSignedNote.
  ///
  /// In sw, this message translates to:
  /// **'Limesainiwa na mwandikaji wake na haliwezi kubadilishwa.'**
  String get prescSignedNote;

  /// No description provided for @prescCancelledOn.
  ///
  /// In sw, this message translates to:
  /// **'Lilifutwa {date}'**
  String prescCancelledOn(String date);

  /// No description provided for @prescReasonEnteredInError.
  ///
  /// In sw, this message translates to:
  /// **'Liliandikwa kwa makosa'**
  String get prescReasonEnteredInError;

  /// No description provided for @prescReasonClinicalChange.
  ///
  /// In sw, this message translates to:
  /// **'Mabadiliko ya kitabibu'**
  String get prescReasonClinicalChange;

  /// No description provided for @prescReasonPatientRequest.
  ///
  /// In sw, this message translates to:
  /// **'Ombi la mgonjwa'**
  String get prescReasonPatientRequest;

  /// No description provided for @prescReasonReplaced.
  ///
  /// In sw, this message translates to:
  /// **'Limebadilishwa na jipya'**
  String get prescReasonReplaced;

  /// No description provided for @routeOral.
  ///
  /// In sw, this message translates to:
  /// **'Kinywani'**
  String get routeOral;

  /// No description provided for @routeTopical.
  ///
  /// In sw, this message translates to:
  /// **'Kupaka ngozini'**
  String get routeTopical;

  /// No description provided for @routeInhaled.
  ///
  /// In sw, this message translates to:
  /// **'Kuvuta puani au mdomoni'**
  String get routeInhaled;

  /// No description provided for @routeOphthalmic.
  ///
  /// In sw, this message translates to:
  /// **'Machoni'**
  String get routeOphthalmic;

  /// No description provided for @routeOtic.
  ///
  /// In sw, this message translates to:
  /// **'Masikioni'**
  String get routeOtic;

  /// No description provided for @routeNasal.
  ///
  /// In sw, this message translates to:
  /// **'Puani'**
  String get routeNasal;

  /// No description provided for @routeRectal.
  ///
  /// In sw, this message translates to:
  /// **'Kupitia haja kubwa'**
  String get routeRectal;

  /// No description provided for @routeVaginal.
  ///
  /// In sw, this message translates to:
  /// **'Kupitia uke'**
  String get routeVaginal;

  /// No description provided for @routeSublingual.
  ///
  /// In sw, this message translates to:
  /// **'Chini ya ulimi'**
  String get routeSublingual;

  /// No description provided for @routeInjection.
  ///
  /// In sw, this message translates to:
  /// **'Sindano'**
  String get routeInjection;

  /// No description provided for @routeOther.
  ///
  /// In sw, this message translates to:
  /// **'Nyingine'**
  String get routeOther;

  /// No description provided for @prescribeAction.
  ///
  /// In sw, this message translates to:
  /// **'Andika agizo la dawa'**
  String get prescribeAction;

  /// No description provided for @prescribeTitle.
  ///
  /// In sw, this message translates to:
  /// **'Agizo jipya la dawa'**
  String get prescribeTitle;

  /// No description provided for @prescribeMedicineHeading.
  ///
  /// In sw, this message translates to:
  /// **'Dawa {n}'**
  String prescribeMedicineHeading(String n);

  /// No description provided for @prescribeAddMedicine.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza dawa'**
  String get prescribeAddMedicine;

  /// No description provided for @prescribeRemoveMedicine.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa dawa hii'**
  String get prescribeRemoveMedicine;

  /// No description provided for @prescribeMedicine.
  ///
  /// In sw, this message translates to:
  /// **'Jina la dawa'**
  String get prescribeMedicine;

  /// No description provided for @prescribeStrength.
  ///
  /// In sw, this message translates to:
  /// **'Nguvu (si lazima, mf. 500 mg)'**
  String get prescribeStrength;

  /// No description provided for @prescribeForm.
  ///
  /// In sw, this message translates to:
  /// **'Aina (si lazima, mf. kidonge)'**
  String get prescribeForm;

  /// No description provided for @prescribeDose.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo (mf. kidonge 1)'**
  String get prescribeDose;

  /// No description provided for @prescribeFrequency.
  ///
  /// In sw, this message translates to:
  /// **'Mara ngapi (mf. mara tatu kwa siku)'**
  String get prescribeFrequency;

  /// No description provided for @prescribeDurationDays.
  ///
  /// In sw, this message translates to:
  /// **'Siku za matumizi (1 hadi 90)'**
  String get prescribeDurationDays;

  /// No description provided for @prescribeQuantity.
  ///
  /// In sw, this message translates to:
  /// **'Idadi (1 hadi 1000)'**
  String get prescribeQuantity;

  /// No description provided for @prescribeQuantityUnit.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo cha idadi (mf. vidonge)'**
  String get prescribeQuantityUnit;

  /// No description provided for @prescribeInstructions.
  ///
  /// In sw, this message translates to:
  /// **'Maelekezo (si lazima)'**
  String get prescribeInstructions;

  /// No description provided for @prescribeValidFor.
  ///
  /// In sw, this message translates to:
  /// **'Linatumika kwa siku (1 hadi 90)'**
  String get prescribeValidFor;

  /// No description provided for @prescribeAttest.
  ///
  /// In sw, this message translates to:
  /// **'Nathibitisha kwamba hakuna dawa inayodhibitiwa katika agizo hili.'**
  String get prescribeAttest;

  /// No description provided for @prescribeSubmit.
  ///
  /// In sw, this message translates to:
  /// **'Saini na utume agizo'**
  String get prescribeSubmit;

  /// No description provided for @prescribeRequired.
  ///
  /// In sw, this message translates to:
  /// **'Sehemu hii inahitajika'**
  String get prescribeRequired;

  /// No description provided for @prescribeNumber.
  ///
  /// In sw, this message translates to:
  /// **'Weka namba katika kiwango kinachoruhusiwa'**
  String get prescribeNumber;

  /// No description provided for @prescribeText.
  ///
  /// In sw, this message translates to:
  /// **'Maandishi tu, bila alama kama < au >'**
  String get prescribeText;

  /// No description provided for @prescribeDuplicate.
  ///
  /// In sw, this message translates to:
  /// **'Dawa moja inaweza kuonekana mara moja tu'**
  String get prescribeDuplicate;

  /// No description provided for @prescribeAttestRequired.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha kabla ya kutuma'**
  String get prescribeAttestRequired;

  /// No description provided for @prescribeRule.
  ///
  /// In sw, this message translates to:
  /// **'Agizo halikukubaliwa. Ziara lazima iwe inaendelea, wewe ndiye mwenye jukumu, na kikomo cha maagizo kisiwe kimefikiwa.'**
  String get prescribeRule;

  /// No description provided for @prescribeDone.
  ///
  /// In sw, this message translates to:
  /// **'Agizo limesainiwa na kutumwa'**
  String get prescribeDone;

  /// No description provided for @prescribeRulesNote.
  ///
  /// In sw, this message translates to:
  /// **'Agizo likishatumwa haliwezi kubadilishwa, ila kufutwa na wewe.'**
  String get prescribeRulesNote;

  /// No description provided for @prescCancelAction.
  ///
  /// In sw, this message translates to:
  /// **'Futa agizo'**
  String get prescCancelAction;

  /// No description provided for @prescCancelTitle.
  ///
  /// In sw, this message translates to:
  /// **'Futa agizo hili?'**
  String get prescCancelTitle;

  /// No description provided for @prescCancelBody.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa hataweza kulitumia. Hatua hii haiwezi kutenguliwa. Chagua sababu:'**
  String get prescCancelBody;

  /// No description provided for @prescCancelRule.
  ///
  /// In sw, this message translates to:
  /// **'Agizo hili haliwezi kufutwa sasa (si lako, au halitumiki tena).'**
  String get prescCancelRule;

  /// No description provided for @depIdentityAction.
  ///
  /// In sw, this message translates to:
  /// **'Angalia jina na tarehe ya kuzaliwa'**
  String get depIdentityAction;

  /// No description provided for @depIdentityTitle.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa za mtegemezi'**
  String get depIdentityTitle;

  /// No description provided for @arrivalAction.
  ///
  /// In sw, this message translates to:
  /// **'Nimefika kwa mgonjwa'**
  String get arrivalAction;

  /// No description provided for @arrivalNotNow.
  ///
  /// In sw, this message translates to:
  /// **'Kufika kunaweza kurekodiwa kuanzia saa 1 kabla ya miadi hadi saa 1 baada ya kuisha, kwa ziara ya nyumbani iliyothibitishwa.'**
  String get arrivalNotNow;

  /// No description provided for @arrivalDone.
  ///
  /// In sw, this message translates to:
  /// **'Kufika kumerekodiwa. Mgonjwa amearifiwa.'**
  String get arrivalDone;

  /// No description provided for @payExpires.
  ///
  /// In sw, this message translates to:
  /// **'Inaisha'**
  String get payExpires;

  /// No description provided for @fmDetailsSection.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa za kituo'**
  String get fmDetailsSection;

  /// No description provided for @fmLegalName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la kisheria'**
  String get fmLegalName;

  /// No description provided for @fmTradingName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la biashara'**
  String get fmTradingName;

  /// No description provided for @fmHfr.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya HFR'**
  String get fmHfr;

  /// No description provided for @fmAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani'**
  String get fmAddress;

  /// No description provided for @fmJurisdiction.
  ///
  /// In sw, this message translates to:
  /// **'Eneo la mamlaka'**
  String get fmJurisdiction;

  /// No description provided for @fmYourRole.
  ///
  /// In sw, this message translates to:
  /// **'Nafasi yako'**
  String get fmYourRole;

  /// No description provided for @fmRoleOwner.
  ///
  /// In sw, this message translates to:
  /// **'Mmiliki'**
  String get fmRoleOwner;

  /// No description provided for @fmRoleAdmin.
  ///
  /// In sw, this message translates to:
  /// **'Msimamizi'**
  String get fmRoleAdmin;

  /// No description provided for @fmRoleStaff.
  ///
  /// In sw, this message translates to:
  /// **'Mfanyakazi'**
  String get fmRoleStaff;

  /// No description provided for @fmOperational.
  ///
  /// In sw, this message translates to:
  /// **'Kituo kinafanya kazi na kinaweza kupokea miadi.'**
  String get fmOperational;

  /// No description provided for @fmNotOperational.
  ///
  /// In sw, this message translates to:
  /// **'Kituo hakiwezi kupokea miadi bado: lazima kithibitishwe na kiwe na leseni iliyothibitishwa isiyokwisha muda.'**
  String get fmNotOperational;

  /// No description provided for @fmHoursSection.
  ///
  /// In sw, this message translates to:
  /// **'Saa za kazi'**
  String get fmHoursSection;

  /// No description provided for @fmHoursNone.
  ///
  /// In sw, this message translates to:
  /// **'Saa za kazi hazijawekwa.'**
  String get fmHoursNone;

  /// No description provided for @fmClosed.
  ///
  /// In sw, this message translates to:
  /// **'Imefungwa'**
  String get fmClosed;

  /// No description provided for @fmEdit.
  ///
  /// In sw, this message translates to:
  /// **'Hariri'**
  String get fmEdit;

  /// No description provided for @fmEditTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hariri kituo'**
  String get fmEditTitle;

  /// No description provided for @fmEditHint.
  ///
  /// In sw, this message translates to:
  /// **'Jina la biashara na saa za kazi. Kila badiliko linahifadhiwa kwenye historia.'**
  String get fmEditHint;

  /// No description provided for @fmOpens.
  ///
  /// In sw, this message translates to:
  /// **'Inafunguka'**
  String get fmOpens;

  /// No description provided for @fmCloses.
  ///
  /// In sw, this message translates to:
  /// **'Inafungwa'**
  String get fmCloses;

  /// No description provided for @fmHoursOrder.
  ///
  /// In sw, this message translates to:
  /// **'Saa ya kufunga lazima iwe baada ya ya kufungua.'**
  String get fmHoursOrder;

  /// No description provided for @fmSaved.
  ///
  /// In sw, this message translates to:
  /// **'Mabadiliko yamehifadhiwa.'**
  String get fmSaved;

  /// No description provided for @fmRule.
  ///
  /// In sw, this message translates to:
  /// **'Kituo hakikubali mabadiliko haya sasa (kituo kilichokataliwa hakibadilishwi).'**
  String get fmRule;

  /// No description provided for @fmLicencesSection.
  ///
  /// In sw, this message translates to:
  /// **'Leseni'**
  String get fmLicencesSection;

  /// No description provided for @fmLicenceNone.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna leseni.'**
  String get fmLicenceNone;

  /// No description provided for @fmLicenceValidTo.
  ///
  /// In sw, this message translates to:
  /// **'Inaisha {date}'**
  String fmLicenceValidTo(String date);

  /// No description provided for @fmLicenceSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri uhakiki'**
  String get fmLicenceSubmitted;

  /// No description provided for @fmLicenceVerified.
  ///
  /// In sw, this message translates to:
  /// **'Imethibitishwa'**
  String get fmLicenceVerified;

  /// No description provided for @fmLicenceRejected.
  ///
  /// In sw, this message translates to:
  /// **'Imekataliwa'**
  String get fmLicenceRejected;

  /// No description provided for @fmLicenceExpired.
  ///
  /// In sw, this message translates to:
  /// **'Imeisha muda'**
  String get fmLicenceExpired;

  /// No description provided for @fmLicenceAdd.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza leseni'**
  String get fmLicenceAdd;

  /// No description provided for @fmLicenceIntro.
  ///
  /// In sw, this message translates to:
  /// **'Leseni itahakikiwa na afisa kabla ya kuhesabiwa. Kiwango cha juu ni leseni 10.'**
  String get fmLicenceIntro;

  /// No description provided for @fmLicenceAuthority.
  ///
  /// In sw, this message translates to:
  /// **'Mamlaka iliyotoa'**
  String get fmLicenceAuthority;

  /// No description provided for @fmLicenceType.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya leseni'**
  String get fmLicenceType;

  /// No description provided for @fmLicenceNumber.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya leseni'**
  String get fmLicenceNumber;

  /// No description provided for @fmLicenceEnd.
  ///
  /// In sw, this message translates to:
  /// **'Inaisha tarehe'**
  String get fmLicenceEnd;

  /// No description provided for @fmLicenceDone.
  ///
  /// In sw, this message translates to:
  /// **'Leseni imetumwa kuhakikiwa.'**
  String get fmLicenceDone;

  /// No description provided for @fmLicenceConflict.
  ///
  /// In sw, this message translates to:
  /// **'Leseni hii tayari ipo, au umefikia kikomo.'**
  String get fmLicenceConflict;

  /// No description provided for @fmManageSection.
  ///
  /// In sw, this message translates to:
  /// **'Simamia'**
  String get fmManageSection;

  /// No description provided for @fmServicesTitle.
  ///
  /// In sw, this message translates to:
  /// **'Huduma'**
  String get fmServicesTitle;

  /// No description provided for @fmServicesHint.
  ///
  /// In sw, this message translates to:
  /// **'Huduma kituo kinasema kinatoa'**
  String get fmServicesHint;

  /// No description provided for @fmServicesIntro.
  ///
  /// In sw, this message translates to:
  /// **'Hii ni orodha ambayo kituo chenyewe kinadai. Huduma lazima ilingane na aina ya kituo.'**
  String get fmServicesIntro;

  /// No description provided for @fmServicesSave.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi huduma'**
  String get fmServicesSave;

  /// No description provided for @fmServicesRule.
  ///
  /// In sw, this message translates to:
  /// **'Seva imekataa: huduma haifai aina ya kituo, au njia ya utoaji hairuhusiwi.'**
  String get fmServicesRule;

  /// No description provided for @fmServicesNone.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna huduma zilizoorodheshwa.'**
  String get fmServicesNone;

  /// No description provided for @fmBranchesTitle.
  ///
  /// In sw, this message translates to:
  /// **'Matawi'**
  String get fmBranchesTitle;

  /// No description provided for @fmBranchesHint.
  ///
  /// In sw, this message translates to:
  /// **'Matawi ya kituo'**
  String get fmBranchesHint;

  /// No description provided for @fmBranchesEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna matawi'**
  String get fmBranchesEmpty;

  /// No description provided for @fmBranchActive.
  ///
  /// In sw, this message translates to:
  /// **'Linafanya kazi'**
  String get fmBranchActive;

  /// No description provided for @fmBranchClosed.
  ///
  /// In sw, this message translates to:
  /// **'Limefungwa'**
  String get fmBranchClosed;

  /// No description provided for @fmBranchAdd.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza tawi'**
  String get fmBranchAdd;

  /// No description provided for @fmBranchName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la tawi'**
  String get fmBranchName;

  /// No description provided for @fmBranchAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani ya tawi'**
  String get fmBranchAddress;

  /// No description provided for @fmBranchLatitude.
  ///
  /// In sw, this message translates to:
  /// **'Latitudo'**
  String get fmBranchLatitude;

  /// No description provided for @fmBranchLongitude.
  ///
  /// In sw, this message translates to:
  /// **'Longitudo'**
  String get fmBranchLongitude;

  /// No description provided for @fmBranchPlace.
  ///
  /// In sw, this message translates to:
  /// **'Mahali lazima pawe ndani ya Tanzania.'**
  String get fmBranchPlace;

  /// No description provided for @fmBranchDone.
  ///
  /// In sw, this message translates to:
  /// **'Tawi limeongezwa.'**
  String get fmBranchDone;

  /// No description provided for @fmBranchConflict.
  ///
  /// In sw, this message translates to:
  /// **'Jina hili la tawi tayari lipo, au umefikia kikomo cha matawi 50.'**
  String get fmBranchConflict;

  /// No description provided for @fmBranchCloseTitle.
  ///
  /// In sw, this message translates to:
  /// **'Funga tawi hili?'**
  String get fmBranchCloseTitle;

  /// No description provided for @fmBranchCloseBody.
  ///
  /// In sw, this message translates to:
  /// **'Tawi halifutwi, linafungwa tu. Hatua hii haiwezi kutenguliwa.'**
  String get fmBranchCloseBody;

  /// No description provided for @fmBranchCloseYes.
  ///
  /// In sw, this message translates to:
  /// **'Funga tawi'**
  String get fmBranchCloseYes;

  /// No description provided for @fmStaffTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maombi ya kufanya kazi'**
  String get fmStaffTitle;

  /// No description provided for @fmStaffHint.
  ///
  /// In sw, this message translates to:
  /// **'Wataalamu wanaoomba kufanya kazi hapa'**
  String get fmStaffHint;

  /// No description provided for @fmStaffEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna maombi yanayosubiri'**
  String get fmStaffEmptyTitle;

  /// No description provided for @fmStaffEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Mtaalamu akiomba kufanya kazi hapa, ombi litaonekana hapa.'**
  String get fmStaffEmptyBody;

  /// No description provided for @fmStaffRequested.
  ///
  /// In sw, this message translates to:
  /// **'Aliomba {date}'**
  String fmStaffRequested(String date);

  /// No description provided for @fmStaffSince.
  ///
  /// In sw, this message translates to:
  /// **'Tangu {date}'**
  String fmStaffSince(String date);

  /// No description provided for @fmStaffSinceUntil.
  ///
  /// In sw, this message translates to:
  /// **'{start} hadi {end}'**
  String fmStaffSinceUntil(String start, String end);

  /// No description provided for @fmStaffApprove.
  ///
  /// In sw, this message translates to:
  /// **'Kubali'**
  String get fmStaffApprove;

  /// No description provided for @fmStaffReject.
  ///
  /// In sw, this message translates to:
  /// **'Kataa'**
  String get fmStaffReject;

  /// No description provided for @fmStaffRejectTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kataa ombi hili?'**
  String get fmStaffRejectTitle;

  /// No description provided for @fmStaffRejectBody.
  ///
  /// In sw, this message translates to:
  /// **'Mtaalamu hataweza kutoa huduma hapa.'**
  String get fmStaffRejectBody;

  /// No description provided for @fmStaffOwn.
  ///
  /// In sw, this message translates to:
  /// **'Huwezi kukubali ombi lako mwenyewe.'**
  String get fmStaffOwn;

  /// No description provided for @fmStaffConflict.
  ///
  /// In sw, this message translates to:
  /// **'Ombi hili tayari limeshughulikiwa, au kituo bado hakijathibitishwa.'**
  String get fmStaffConflict;

  /// No description provided for @fmArrPending.
  ///
  /// In sw, this message translates to:
  /// **'Linasubiri'**
  String get fmArrPending;

  /// No description provided for @fmArrApproved.
  ///
  /// In sw, this message translates to:
  /// **'Limekubaliwa'**
  String get fmArrApproved;

  /// No description provided for @fmArrRejected.
  ///
  /// In sw, this message translates to:
  /// **'Limekataliwa'**
  String get fmArrRejected;

  /// No description provided for @fmArrEnded.
  ///
  /// In sw, this message translates to:
  /// **'Limeisha'**
  String get fmArrEnded;

  /// No description provided for @fmWorkEmployee.
  ///
  /// In sw, this message translates to:
  /// **'Mwajiriwa'**
  String get fmWorkEmployee;

  /// No description provided for @fmWorkContractor.
  ///
  /// In sw, this message translates to:
  /// **'Mkandarasi'**
  String get fmWorkContractor;

  /// No description provided for @fmWorkVisiting.
  ///
  /// In sw, this message translates to:
  /// **'Mgeni'**
  String get fmWorkVisiting;

  /// No description provided for @fmWorkLocum.
  ///
  /// In sw, this message translates to:
  /// **'Mbadala wa muda'**
  String get fmWorkLocum;

  /// No description provided for @fmHistoryTitle.
  ///
  /// In sw, this message translates to:
  /// **'Historia ya mabadiliko'**
  String get fmHistoryTitle;

  /// No description provided for @fmHistoryHint.
  ///
  /// In sw, this message translates to:
  /// **'Nani alibadilisha nini na lini'**
  String get fmHistoryHint;

  /// No description provided for @fmHistoryEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna mabadiliko bado'**
  String get fmHistoryEmpty;

  /// No description provided for @fmFieldAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani'**
  String get fmFieldAddress;

  /// No description provided for @fmFieldLocation.
  ///
  /// In sw, this message translates to:
  /// **'Mahali'**
  String get fmFieldLocation;

  /// No description provided for @fmFieldTradingName.
  ///
  /// In sw, this message translates to:
  /// **'Jina la biashara'**
  String get fmFieldTradingName;

  /// No description provided for @fmFieldHours.
  ///
  /// In sw, this message translates to:
  /// **'Saa za kazi'**
  String get fmFieldHours;

  /// No description provided for @fmFieldLicenceAdded.
  ///
  /// In sw, this message translates to:
  /// **'Leseni imeongezwa'**
  String get fmFieldLicenceAdded;

  /// No description provided for @fmFieldBranchAdded.
  ///
  /// In sw, this message translates to:
  /// **'Tawi limeongezwa'**
  String get fmFieldBranchAdded;

  /// No description provided for @fmFieldBranchClosed.
  ///
  /// In sw, this message translates to:
  /// **'Tawi limefungwa'**
  String get fmFieldBranchClosed;

  /// No description provided for @fmFacilityNotFound.
  ///
  /// In sw, this message translates to:
  /// **'Kituo hakipatikani.'**
  String get fmFacilityNotFound;

  /// No description provided for @fmJoinTitle.
  ///
  /// In sw, this message translates to:
  /// **'Omba kufanya kazi kituoni'**
  String get fmJoinTitle;

  /// No description provided for @fmJoinHint.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta kituo kilichothibitishwa na utume ombi'**
  String get fmJoinHint;

  /// No description provided for @fmJoinSearch.
  ///
  /// In sw, this message translates to:
  /// **'Jina la kituo (herufi 3 au zaidi)'**
  String get fmJoinSearch;

  /// No description provided for @fmJoinSearchAction.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta'**
  String get fmJoinSearchAction;

  /// No description provided for @fmJoinShort.
  ///
  /// In sw, this message translates to:
  /// **'Andika angalau herufi 3.'**
  String get fmJoinShort;

  /// No description provided for @fmJoinNone.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna kituo kilichothibitishwa kinachofanana.'**
  String get fmJoinNone;

  /// No description provided for @fmJoinFormTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ombi la kufanya kazi'**
  String get fmJoinFormTitle;

  /// No description provided for @fmJoinRole.
  ///
  /// In sw, this message translates to:
  /// **'Nafasi yako kituoni (mf. Nesi)'**
  String get fmJoinRole;

  /// No description provided for @fmJoinDepartment.
  ///
  /// In sw, this message translates to:
  /// **'Idara (si lazima)'**
  String get fmJoinDepartment;

  /// No description provided for @fmJoinStart.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe ya kuanza'**
  String get fmJoinStart;

  /// No description provided for @fmJoinArrangement.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya ajira'**
  String get fmJoinArrangement;

  /// No description provided for @fmJoinCurrent.
  ///
  /// In sw, this message translates to:
  /// **'Bado ninafanya kazi hapa'**
  String get fmJoinCurrent;

  /// No description provided for @fmJoinEnd.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe ya kuacha'**
  String get fmJoinEnd;

  /// No description provided for @fmJoinSubmit.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi'**
  String get fmJoinSubmit;

  /// No description provided for @fmJoinDone.
  ///
  /// In sw, this message translates to:
  /// **'Ombi limetumwa. Msimamizi wa kituo ataamua.'**
  String get fmJoinDone;

  /// No description provided for @fmJoinConflict.
  ///
  /// In sw, this message translates to:
  /// **'Tayari una ombi lililo wazi au lililokubaliwa kwenye kituo hiki.'**
  String get fmJoinConflict;

  /// No description provided for @fmJoinRule.
  ///
  /// In sw, this message translates to:
  /// **'Ombi halikubaliwi: hakikisha tarehe ni sahihi na kwamba una maombi ya taaluma.'**
  String get fmJoinRule;

  /// No description provided for @fmJoinNotFound.
  ///
  /// In sw, this message translates to:
  /// **'Kituo hiki hakikubali maombi.'**
  String get fmJoinNotFound;

  /// No description provided for @poTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mapato na malipo'**
  String get poTitle;

  /// No description provided for @poHint.
  ///
  /// In sw, this message translates to:
  /// **'Salio, namba ya malipo na kutoa pesa'**
  String get poHint;

  /// No description provided for @poAvailable.
  ///
  /// In sw, this message translates to:
  /// **'Kinachoweza kutolewa'**
  String get poAvailable;

  /// No description provided for @poAvailableNote.
  ///
  /// In sw, this message translates to:
  /// **'Kutoka kwa ziara zilizokamilika zaidi ya siku {days} zilizopita, bila mgogoro wazi.'**
  String poAvailableNote(String days);

  /// No description provided for @poInHold.
  ///
  /// In sw, this message translates to:
  /// **'Kipindi cha kusubiri cha siku {days} baada ya ziara'**
  String poInHold(String days);

  /// No description provided for @poNotCompleted.
  ///
  /// In sw, this message translates to:
  /// **'Imelipwa, ziara bado haijafanyika'**
  String get poNotCompleted;

  /// No description provided for @poDisputed.
  ///
  /// In sw, this message translates to:
  /// **'Imezuiwa na mgogoro'**
  String get poDisputed;

  /// No description provided for @poCommitted.
  ///
  /// In sw, this message translates to:
  /// **'Ipo kwenye ombi la malipo'**
  String get poCommitted;

  /// No description provided for @poShortfall.
  ///
  /// In sw, this message translates to:
  /// **'Marejesho baada ya malipo ya awali yameacha {amount} zaidi ya ulichopata. Itapunguzwa kwenye mapato yajayo.'**
  String poShortfall(String amount);

  /// No description provided for @poNumberTitle.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya malipo'**
  String get poNumberTitle;

  /// No description provided for @poNumberNone.
  ///
  /// In sw, this message translates to:
  /// **'Bado hakuna namba ya malipo.'**
  String get poNumberNone;

  /// No description provided for @poNumberActive.
  ///
  /// In sw, this message translates to:
  /// **'Inatumika: {number}'**
  String poNumberActive(String number);

  /// No description provided for @poNumberPending.
  ///
  /// In sw, this message translates to:
  /// **'Inasubiri: {number}, itatumika kuanzia {time}'**
  String poNumberPending(String number, String time);

  /// No description provided for @poNumberSet.
  ///
  /// In sw, this message translates to:
  /// **'Weka namba ya malipo'**
  String get poNumberSet;

  /// No description provided for @poNumberChange.
  ///
  /// In sw, this message translates to:
  /// **'Badilisha namba'**
  String get poNumberChange;

  /// No description provided for @poNumberCancelChange.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi mabadiliko haya'**
  String get poNumberCancelChange;

  /// No description provided for @poNumberCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Mabadiliko yaliyokuwa yanasubiri yameghairiwa.'**
  String get poNumberCancelled;

  /// No description provided for @poNumberFieldLabel.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya pesa mtandaoni'**
  String get poNumberFieldLabel;

  /// No description provided for @poNumberFieldHint.
  ///
  /// In sw, this message translates to:
  /// **'0712 345 678'**
  String get poNumberFieldHint;

  /// No description provided for @poNumberInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Weka namba ya simu ya Tanzania, mfano 0712 345 678.'**
  String get poNumberInvalid;

  /// No description provided for @poNumberWarn.
  ///
  /// In sw, this message translates to:
  /// **'Namba itaanza kutumika baada ya kusubiri takriban saa 48, na unaweza kuighairi hadi wakati huo. Utaarifiwa inapobadilika. Tumia namba yako mwenyewe.'**
  String get poNumberWarn;

  /// No description provided for @poNumberConfirmTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tumia namba hii?'**
  String get poNumberConfirmTitle;

  /// No description provided for @poNumberConfirmBody.
  ///
  /// In sw, this message translates to:
  /// **'{number}\n\nAngalia kila tarakimu. Pesa zitatumwa kwenye namba hii itakapoanza kutumika.'**
  String poNumberConfirmBody(String number);

  /// No description provided for @poNumberConfirmYes.
  ///
  /// In sw, this message translates to:
  /// **'Ndiyo, ihifadhi'**
  String get poNumberConfirmYes;

  /// No description provided for @poNumberSaved.
  ///
  /// In sw, this message translates to:
  /// **'Imehifadhiwa. Namba itatumika kuanzia {time}.'**
  String poNumberSaved(String time);

  /// No description provided for @poNumberRefused.
  ///
  /// In sw, this message translates to:
  /// **'Namba hii haiwezi kutumika. Jaribu namba nyingine ambayo ni yako.'**
  String get poNumberRefused;

  /// No description provided for @poAsk.
  ///
  /// In sw, this message translates to:
  /// **'Omba malipo'**
  String get poAsk;

  /// No description provided for @poAskOpen.
  ///
  /// In sw, this message translates to:
  /// **'Tayari kuna ombi la malipo lililo wazi. Unaweza kuomba tena likiisha.'**
  String get poAskOpen;

  /// No description provided for @poAskNeedNumber.
  ///
  /// In sw, this message translates to:
  /// **'Weka namba ya malipo kwanza. Itaanza kutumika baada ya kipindi cha kusubiri.'**
  String get poAskNeedNumber;

  /// No description provided for @poAskTooLow.
  ///
  /// In sw, this message translates to:
  /// **'Unaweza kuomba malipo pindi angalau {min} zitakapopatikana.'**
  String poAskTooLow(String min);

  /// No description provided for @poAmountLabel.
  ///
  /// In sw, this message translates to:
  /// **'Kiasi (TSh)'**
  String get poAmountLabel;

  /// No description provided for @poAmountHelp.
  ///
  /// In sw, this message translates to:
  /// **'Kati ya {min} na {max}. Shilingi kamili tu.'**
  String poAmountHelp(String min, String max);

  /// No description provided for @poAmountInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Weka kiasi kamili kati ya {min} na {max}.'**
  String poAmountInvalid(String min, String max);

  /// No description provided for @poAmountTooMuch.
  ///
  /// In sw, this message translates to:
  /// **'Unaweza kuomba hadi {max} kwa sasa.'**
  String poAmountTooMuch(String max);

  /// No description provided for @poAskConfirmTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi hili?'**
  String get poAskConfirmTitle;

  /// No description provided for @poAskConfirmBody.
  ///
  /// In sw, this message translates to:
  /// **'Kiasi: {amount}\nKwenda: {number}\n\nWafanyakazi wawili lazima waliidhinishe kabla pesa yoyote kutumwa. Unaweza kuliondoa ombi hadi liidhinishwe.'**
  String poAskConfirmBody(String amount, String number);

  /// No description provided for @poAskSend.
  ///
  /// In sw, this message translates to:
  /// **'Tuma ombi'**
  String get poAskSend;

  /// No description provided for @poAskSent.
  ///
  /// In sw, this message translates to:
  /// **'Ombi limetumwa. Wafanyakazi wataliangalia.'**
  String get poAskSent;

  /// No description provided for @poRuleNow.
  ///
  /// In sw, this message translates to:
  /// **'Hili haliwezekani sasa. Angalia salio lako, namba yako ya malipo na ombi lolote lililo wazi.'**
  String get poRuleNow;

  /// No description provided for @poHistory.
  ///
  /// In sw, this message translates to:
  /// **'Maombi yako ya malipo'**
  String get poHistory;

  /// No description provided for @poHistoryEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Bado hakuna maombi ya malipo.'**
  String get poHistoryEmpty;

  /// No description provided for @poWithdraw.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa ombi'**
  String get poWithdraw;

  /// No description provided for @poWithdrawn.
  ///
  /// In sw, this message translates to:
  /// **'Ombi limeondolewa.'**
  String get poWithdrawn;

  /// No description provided for @poPaidOn.
  ///
  /// In sw, this message translates to:
  /// **'Imelipwa {time}'**
  String poPaidOn(String time);

  /// No description provided for @poStatusRequested.
  ///
  /// In sw, this message translates to:
  /// **'Linasubiri ukaguzi'**
  String get poStatusRequested;

  /// No description provided for @poStatusReviewed.
  ///
  /// In sw, this message translates to:
  /// **'Limekaguliwa, linasubiri idhini'**
  String get poStatusReviewed;

  /// No description provided for @poStatusApproved.
  ///
  /// In sw, this message translates to:
  /// **'Limeidhinishwa, linatumwa'**
  String get poStatusApproved;

  /// No description provided for @poStatusSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Limetumwa kwa mtoa huduma wa malipo'**
  String get poStatusSubmitted;

  /// No description provided for @poStatusSucceeded.
  ///
  /// In sw, this message translates to:
  /// **'Imelipwa'**
  String get poStatusSucceeded;

  /// No description provided for @poStatusFailed.
  ///
  /// In sw, this message translates to:
  /// **'Imeshindikana, pesa inabaki kwako'**
  String get poStatusFailed;

  /// No description provided for @poStatusRejected.
  ///
  /// In sw, this message translates to:
  /// **'Limekataliwa'**
  String get poStatusRejected;

  /// No description provided for @poStatusCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Limeondolewa'**
  String get poStatusCancelled;

  /// No description provided for @poStatusUnknown.
  ///
  /// In sw, this message translates to:
  /// **'Linaendelea'**
  String get poStatusUnknown;

  /// No description provided for @signInTabPhone.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu'**
  String get signInTabPhone;

  /// No description provided for @signInTabId.
  ///
  /// In sw, this message translates to:
  /// **'Afya Hub ID'**
  String get signInTabId;

  /// No description provided for @otpPhoneLabel.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu yenye tarakimu 9'**
  String get otpPhoneLabel;

  /// No description provided for @otpPhoneHint.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu'**
  String get otpPhoneHint;

  /// No description provided for @otpPhoneEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Weka namba yako ya simu.'**
  String get otpPhoneEmpty;

  /// No description provided for @otpPhoneDigits.
  ///
  /// In sw, this message translates to:
  /// **'Tumia tarakimu tu. Herufi na alama haziruhusiwi.'**
  String get otpPhoneDigits;

  /// No description provided for @otpPhoneLength.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu ya Tanzania ina tarakimu 9 baada ya +255.'**
  String get otpPhoneLength;

  /// No description provided for @otpPhonePrefix.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu ya Tanzania huanza na 6 au 7 baada ya +255.'**
  String get otpPhonePrefix;

  /// No description provided for @otpRequest.
  ///
  /// In sw, this message translates to:
  /// **'Omba OTP'**
  String get otpRequest;

  /// No description provided for @otpSmsNote.
  ///
  /// In sw, this message translates to:
  /// **'Tutatuma msimbo wa tarakimu 6 kwenda namba hii kwa SMS.'**
  String get otpSmsNote;

  /// No description provided for @otpTitle.
  ///
  /// In sw, this message translates to:
  /// **'Anza kwa kuthibitisha namba yako'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In sw, this message translates to:
  /// **'Tumetuma msimbo wa tarakimu 6 kwenda'**
  String get otpSentTo;

  /// No description provided for @otpEditNumber.
  ///
  /// In sw, this message translates to:
  /// **'Hariri namba'**
  String get otpEditNumber;

  /// No description provided for @otpDigitLabel.
  ///
  /// In sw, this message translates to:
  /// **'Tarakimu ya {n} kati ya 6'**
  String otpDigitLabel(String n);

  /// No description provided for @otpSubmit.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha'**
  String get otpSubmit;

  /// No description provided for @otpExpiresIn.
  ///
  /// In sw, this message translates to:
  /// **'Msimbo utaisha baada ya {time}'**
  String otpExpiresIn(String time);

  /// No description provided for @otpExpired.
  ///
  /// In sw, this message translates to:
  /// **'Msimbo huu umeisha muda. Omba mwingine.'**
  String get otpExpired;

  /// No description provided for @otpDidntGet.
  ///
  /// In sw, this message translates to:
  /// **'Hukupata msimbo?'**
  String get otpDidntGet;

  /// No description provided for @otpResend.
  ///
  /// In sw, this message translates to:
  /// **'Tuma tena OTP'**
  String get otpResend;

  /// No description provided for @otpResendIn.
  ///
  /// In sw, this message translates to:
  /// **'Tuma tena baada ya {time}'**
  String otpResendIn(String time);

  /// No description provided for @otpResent.
  ///
  /// In sw, this message translates to:
  /// **'Msimbo mpya umetumwa'**
  String get otpResent;

  /// No description provided for @otpWrong.
  ///
  /// In sw, this message translates to:
  /// **'Msimbo huo si sahihi, au umeisha muda. Uhakiki kisha ujaribu tena.'**
  String get otpWrong;

  /// No description provided for @otpLocked.
  ///
  /// In sw, this message translates to:
  /// **'Umekosea msimbo mara nyingi. Omba msimbo mpya.'**
  String get otpLocked;

  /// No description provided for @otpRateLimited.
  ///
  /// In sw, this message translates to:
  /// **'Majaribio ni mengi mno. Jaribu tena baadaye, baada ya takriban sekunde {seconds}.'**
  String otpRateLimited(String seconds);

  /// No description provided for @otpRateLimitedShort.
  ///
  /// In sw, this message translates to:
  /// **'Majaribio ni mengi mno. Jaribu tena baadaye.'**
  String get otpRateLimitedShort;

  /// No description provided for @otpUnavailable.
  ///
  /// In sw, this message translates to:
  /// **'Kuingia kwa namba ya simu hakupatikani sasa. Jaribu tena baadaye.'**
  String get otpUnavailable;

  /// No description provided for @otpInvalidCode.
  ///
  /// In sw, this message translates to:
  /// **'Weka msimbo wa tarakimu 6.'**
  String get otpInvalidCode;

  /// No description provided for @fuTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji'**
  String get fuTitle;

  /// No description provided for @fuHint.
  ///
  /// In sw, this message translates to:
  /// **'Maswali ya daktari baada ya kutembelewa'**
  String get fuHint;

  /// No description provided for @fuEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna ufuatiliaji'**
  String get fuEmptyTitle;

  /// No description provided for @fuEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Daktari akipanga ufuatiliaji, utauona hapa.'**
  String get fuEmptyBody;

  /// No description provided for @fuStatusScheduled.
  ///
  /// In sw, this message translates to:
  /// **'Imepangwa'**
  String get fuStatusScheduled;

  /// No description provided for @fuStatusDue.
  ///
  /// In sw, this message translates to:
  /// **'Jibu sasa'**
  String get fuStatusDue;

  /// No description provided for @fuStatusResponded.
  ///
  /// In sw, this message translates to:
  /// **'Imejibiwa'**
  String get fuStatusResponded;

  /// No description provided for @fuStatusNeedsReview.
  ///
  /// In sw, this message translates to:
  /// **'Inahitaji mapitio'**
  String get fuStatusNeedsReview;

  /// No description provided for @fuStatusReviewed.
  ///
  /// In sw, this message translates to:
  /// **'Imepitiwa'**
  String get fuStatusReviewed;

  /// No description provided for @fuStatusMissed.
  ///
  /// In sw, this message translates to:
  /// **'Muda umepita'**
  String get fuStatusMissed;

  /// No description provided for @fuStatusCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Imeghairiwa'**
  String get fuStatusCancelled;

  /// No description provided for @fuDueOn.
  ///
  /// In sw, this message translates to:
  /// **'Maswali yanafunguka {when}'**
  String fuDueOn(String when);

  /// No description provided for @fuAnswerBy.
  ///
  /// In sw, this message translates to:
  /// **'Jibu kabla ya {when}'**
  String fuAnswerBy(String when);

  /// No description provided for @fuNotYet.
  ///
  /// In sw, this message translates to:
  /// **'Bado si wakati wa kujibu. Maswali yataonekana {when}.'**
  String fuNotYet(String when);

  /// No description provided for @fuMissedBody.
  ///
  /// In sw, this message translates to:
  /// **'Muda wa kujibu umepita. Ukiwa na tatizo, wasiliana na kituo chako.'**
  String get fuMissedBody;

  /// No description provided for @fuCancelledBody.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji huu umeghairiwa.'**
  String get fuCancelledBody;

  /// No description provided for @fuUrgentLine.
  ///
  /// In sw, this message translates to:
  /// **'Kama ni dharura, usisubiri jibu la maswali haya.'**
  String get fuUrgentLine;

  /// No description provided for @fuEmergencyButton.
  ///
  /// In sw, this message translates to:
  /// **'Mwongozo wa dharura'**
  String get fuEmergencyButton;

  /// No description provided for @fuEmergencyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta msaada sasa'**
  String get fuEmergencyTitle;

  /// No description provided for @fuEmergencyBody.
  ///
  /// In sw, this message translates to:
  /// **'Jibu lako linaonyesha unaweza kuhitaji huduma haraka. Usisubiri simu; fuata mwongozo wa dharura.'**
  String get fuEmergencyBody;

  /// No description provided for @fuYes.
  ///
  /// In sw, this message translates to:
  /// **'Ndiyo'**
  String get fuYes;

  /// No description provided for @fuNo.
  ///
  /// In sw, this message translates to:
  /// **'Hapana'**
  String get fuNo;

  /// No description provided for @fuScaleHint.
  ///
  /// In sw, this message translates to:
  /// **'0 hakuna kabisa · 10 kali mno'**
  String get fuScaleHint;

  /// No description provided for @fuTextLabel.
  ///
  /// In sw, this message translates to:
  /// **'Jibu lako'**
  String get fuTextLabel;

  /// No description provided for @fuAnswerAll.
  ///
  /// In sw, this message translates to:
  /// **'Jibu maswali yote.'**
  String get fuAnswerAll;

  /// No description provided for @fuSend.
  ///
  /// In sw, this message translates to:
  /// **'Tuma majibu'**
  String get fuSend;

  /// No description provided for @fuSendTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tuma majibu?'**
  String get fuSendTitle;

  /// No description provided for @fuSendBody.
  ///
  /// In sw, this message translates to:
  /// **'Unaweza kujibu mara moja tu. Hutaweza kubadilisha.'**
  String get fuSendBody;

  /// No description provided for @fuSent.
  ///
  /// In sw, this message translates to:
  /// **'Majibu yametumwa.'**
  String get fuSent;

  /// No description provided for @fuSentOn.
  ///
  /// In sw, this message translates to:
  /// **'Ulijibu {when}'**
  String fuSentOn(String when);

  /// No description provided for @fuReviewedByClinician.
  ///
  /// In sw, this message translates to:
  /// **'Daktari amepitia majibu yako: {action}'**
  String fuReviewedByClinician(String action);

  /// No description provided for @fuAwaitingReview.
  ///
  /// In sw, this message translates to:
  /// **'Daktari bado hajapitia majibu.'**
  String get fuAwaitingReview;

  /// No description provided for @fuYourAnswers.
  ///
  /// In sw, this message translates to:
  /// **'Majibu'**
  String get fuYourAnswers;

  /// No description provided for @fuActionNone.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna hatua zaidi'**
  String get fuActionNone;

  /// No description provided for @fuActionBook.
  ///
  /// In sw, this message translates to:
  /// **'Panga miadi'**
  String get fuActionBook;

  /// No description provided for @fuActionCalled.
  ///
  /// In sw, this message translates to:
  /// **'Simu imepigwa'**
  String get fuActionCalled;

  /// No description provided for @fuActionEmergency.
  ///
  /// In sw, this message translates to:
  /// **'Ametumwa huduma ya dharura'**
  String get fuActionEmergency;

  /// No description provided for @fuRuleNow.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji huu hauwezi kubadilishwa sasa.'**
  String get fuRuleNow;

  /// No description provided for @fuPlanSection.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji baada ya ziara'**
  String get fuPlanSection;

  /// No description provided for @fuPlanOpen.
  ///
  /// In sw, this message translates to:
  /// **'Mpango wa ufuatiliaji'**
  String get fuPlanOpen;

  /// No description provided for @fuPlanStartBody.
  ///
  /// In sw, this message translates to:
  /// **'Anzisha mpango wa kumfuatilia mgonjwa baada ya ziara hii.'**
  String get fuPlanStartBody;

  /// No description provided for @fuEpisodeTitleLabel.
  ///
  /// In sw, this message translates to:
  /// **'Unafuatilia nini?'**
  String get fuEpisodeTitleLabel;

  /// No description provided for @fuEpisodeTitleHelp.
  ///
  /// In sw, this message translates to:
  /// **'Herufi 3 hadi 100. Usiandike jina la mgonjwa.'**
  String get fuEpisodeTitleHelp;

  /// No description provided for @fuEpisodeStart.
  ///
  /// In sw, this message translates to:
  /// **'Anzisha mpango'**
  String get fuEpisodeStart;

  /// No description provided for @fuEpisodeTooShort.
  ///
  /// In sw, this message translates to:
  /// **'Andika angalau herufi 3.'**
  String get fuEpisodeTooShort;

  /// No description provided for @fuEpisodeConflict.
  ///
  /// In sw, this message translates to:
  /// **'Ziara hii tayari ina mpango.'**
  String get fuEpisodeConflict;

  /// No description provided for @fuEpisodeClosed.
  ///
  /// In sw, this message translates to:
  /// **'Umefungwa'**
  String get fuEpisodeClosed;

  /// No description provided for @fuEpisodeOpen.
  ///
  /// In sw, this message translates to:
  /// **'Unaendelea'**
  String get fuEpisodeOpen;

  /// No description provided for @fuClose.
  ///
  /// In sw, this message translates to:
  /// **'Funga mpango'**
  String get fuClose;

  /// No description provided for @fuCloseTitle.
  ///
  /// In sw, this message translates to:
  /// **'Funga mpango?'**
  String get fuCloseTitle;

  /// No description provided for @fuCloseBody.
  ///
  /// In sw, this message translates to:
  /// **'Hutaweza kupanga ufuatiliaji mwingine chini yake.'**
  String get fuCloseBody;

  /// No description provided for @fuCancelFollowUp.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi ufuatiliaji'**
  String get fuCancelFollowUp;

  /// No description provided for @fuCancelTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ghairi ufuatiliaji huu?'**
  String get fuCancelTitle;

  /// No description provided for @fuCancelBody.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa hataombwa kujibu.'**
  String get fuCancelBody;

  /// No description provided for @fuScheduleAction.
  ///
  /// In sw, this message translates to:
  /// **'Panga ufuatiliaji'**
  String get fuScheduleAction;

  /// No description provided for @fuScheduleTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji mpya'**
  String get fuScheduleTitle;

  /// No description provided for @fuWhen.
  ///
  /// In sw, this message translates to:
  /// **'Uliza baada ya'**
  String get fuWhen;

  /// No description provided for @fuDays.
  ///
  /// In sw, this message translates to:
  /// **'{count, plural, =1{Siku 1} other{Siku {count}}}'**
  String fuDays(int count);

  /// No description provided for @fuQuestions.
  ///
  /// In sw, this message translates to:
  /// **'Maswali'**
  String get fuQuestions;

  /// No description provided for @fuAddQuestion.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza swali'**
  String get fuAddQuestion;

  /// No description provided for @fuQuestionN.
  ///
  /// In sw, this message translates to:
  /// **'Swali {n}'**
  String fuQuestionN(String n);

  /// No description provided for @fuQuestionText.
  ///
  /// In sw, this message translates to:
  /// **'Swali'**
  String get fuQuestionText;

  /// No description provided for @fuQuestionType.
  ///
  /// In sw, this message translates to:
  /// **'Aina ya jibu'**
  String get fuQuestionType;

  /// No description provided for @fuTypeYesNo.
  ///
  /// In sw, this message translates to:
  /// **'Ndiyo / Hapana'**
  String get fuTypeYesNo;

  /// No description provided for @fuTypeScale.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo 0–10'**
  String get fuTypeScale;

  /// No description provided for @fuTypeText.
  ///
  /// In sw, this message translates to:
  /// **'Maneno'**
  String get fuTypeText;

  /// No description provided for @fuFlagOn.
  ///
  /// In sw, this message translates to:
  /// **'Tahadhari ikiwa jibu ni'**
  String get fuFlagOn;

  /// No description provided for @fuFlagAtLeast.
  ///
  /// In sw, this message translates to:
  /// **'Tahadhari ikiwa ni angalau'**
  String get fuFlagAtLeast;

  /// No description provided for @fuFlagNone.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna tahadhari'**
  String get fuFlagNone;

  /// No description provided for @fuFlagHint.
  ///
  /// In sw, this message translates to:
  /// **'Majibu ya maneno hayachambuliwi.'**
  String get fuFlagHint;

  /// No description provided for @fuRemoveQuestion.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa swali'**
  String get fuRemoveQuestion;

  /// No description provided for @fuQuestionsInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Kila swali liwe na herufi 3 hadi 200.'**
  String get fuQuestionsInvalid;

  /// No description provided for @fuScheduled.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji umepangwa.'**
  String get fuScheduled;

  /// No description provided for @fuScheduleRule.
  ///
  /// In sw, this message translates to:
  /// **'Mpango umefungwa au umefikia kikomo.'**
  String get fuScheduleRule;

  /// No description provided for @fuNoneInPlan.
  ///
  /// In sw, this message translates to:
  /// **'Bado hakuna ufuatiliaji katika mpango huu.'**
  String get fuNoneInPlan;

  /// No description provided for @fuAssignedTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ufuatiliaji wa wagonjwa'**
  String get fuAssignedTitle;

  /// No description provided for @fuAssignedHint.
  ///
  /// In sw, this message translates to:
  /// **'Majibu yanayosubiri mapitio yako'**
  String get fuAssignedHint;

  /// No description provided for @fuFilterAll.
  ///
  /// In sw, this message translates to:
  /// **'Yote'**
  String get fuFilterAll;

  /// No description provided for @fuWarningBanner.
  ///
  /// In sw, this message translates to:
  /// **'Jibu limevuka kiwango cha tahadhari ulichoweka.'**
  String get fuWarningBanner;

  /// No description provided for @fuFlagLineValue.
  ///
  /// In sw, this message translates to:
  /// **'Tahadhari: {value}'**
  String fuFlagLineValue(String value);

  /// No description provided for @fuReviewTitle.
  ///
  /// In sw, this message translates to:
  /// **'Mapitio yako'**
  String get fuReviewTitle;

  /// No description provided for @fuReviewNote.
  ///
  /// In sw, this message translates to:
  /// **'Maelezo (hiari)'**
  String get fuReviewNote;

  /// No description provided for @fuReviewNoteHelp.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa hayaoni maelezo haya.'**
  String get fuReviewNoteHelp;

  /// No description provided for @fuReviewSave.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi mapitio'**
  String get fuReviewSave;

  /// No description provided for @fuReviewConfirm.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi “{action}”? Mapitio hayabadilishwi.'**
  String fuReviewConfirm(String action);

  /// No description provided for @fuReviewSaved.
  ///
  /// In sw, this message translates to:
  /// **'Mapitio yamehifadhiwa.'**
  String get fuReviewSaved;

  /// No description provided for @phTitle.
  ///
  /// In sw, this message translates to:
  /// **'Dawa zilizotumwa famasi'**
  String get phTitle;

  /// No description provided for @phHint.
  ///
  /// In sw, this message translates to:
  /// **'Ulichotuma na kilichotolewa'**
  String get phHint;

  /// No description provided for @phEmptyTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hujatuma cheti chochote'**
  String get phEmptyTitle;

  /// No description provided for @phEmptyBody.
  ///
  /// In sw, this message translates to:
  /// **'Fungua cheti cha dawa kisha uchague “Tuma famasi”.'**
  String get phEmptyBody;

  /// No description provided for @phSend.
  ///
  /// In sw, this message translates to:
  /// **'Tuma famasi'**
  String get phSend;

  /// No description provided for @phPickTitle.
  ///
  /// In sw, this message translates to:
  /// **'Chagua famasi'**
  String get phPickTitle;

  /// No description provided for @phNearMe.
  ///
  /// In sw, this message translates to:
  /// **'Famasi zilizo karibu'**
  String get phNearMe;

  /// No description provided for @phSearchLabel.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta kwa jina'**
  String get phSearchLabel;

  /// No description provided for @phSearchHelp.
  ///
  /// In sw, this message translates to:
  /// **'Angalau herufi 3'**
  String get phSearchHelp;

  /// No description provided for @phNoneFound.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna famasi iliyopatikana.'**
  String get phNoneFound;

  /// No description provided for @phShareTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tuma kwa {name}?'**
  String phShareTitle(String name);

  /// No description provided for @phShareBody.
  ///
  /// In sw, this message translates to:
  /// **'Wafamasia wake wataona dawa, dozi, jina la mwandishi na namba yako ya mgonjwa — si jina lako. Unaweza kuiondoa kabla dawa zote hazijatolewa.'**
  String get phShareBody;

  /// No description provided for @phShareYes.
  ///
  /// In sw, this message translates to:
  /// **'Tuma'**
  String get phShareYes;

  /// No description provided for @phShared.
  ///
  /// In sw, this message translates to:
  /// **'Cheti kimetumwa.'**
  String get phShared;

  /// No description provided for @phShareConflict.
  ///
  /// In sw, this message translates to:
  /// **'Cheti hiki tayari kimetumwa famasi. Kiondoe kwanza.'**
  String get phShareConflict;

  /// No description provided for @phShareRule.
  ///
  /// In sw, this message translates to:
  /// **'Haiwezekani kutuma cheti hiki hapa.'**
  String get phShareRule;

  /// No description provided for @phStatusWaiting.
  ///
  /// In sw, this message translates to:
  /// **'Kinasubiri'**
  String get phStatusWaiting;

  /// No description provided for @phStatusPartly.
  ///
  /// In sw, this message translates to:
  /// **'Zimetolewa baadhi'**
  String get phStatusPartly;

  /// No description provided for @phStatusDispensed.
  ///
  /// In sw, this message translates to:
  /// **'Zimetolewa'**
  String get phStatusDispensed;

  /// No description provided for @phStatusRevoked.
  ///
  /// In sw, this message translates to:
  /// **'Uliondoa'**
  String get phStatusRevoked;

  /// No description provided for @phStatusRejected.
  ///
  /// In sw, this message translates to:
  /// **'Kimekataliwa'**
  String get phStatusRejected;

  /// No description provided for @phStatusExpired.
  ///
  /// In sw, this message translates to:
  /// **'Muda umeisha'**
  String get phStatusExpired;

  /// No description provided for @phStatusEnded.
  ///
  /// In sw, this message translates to:
  /// **'Cheti kimekwisha'**
  String get phStatusEnded;

  /// No description provided for @phSentOn.
  ///
  /// In sw, this message translates to:
  /// **'Kilitumwa {when}'**
  String phSentOn(String when);

  /// No description provided for @phOpenUntil.
  ///
  /// In sw, this message translates to:
  /// **'Kinabaki wazi hadi {when}'**
  String phOpenUntil(String when);

  /// No description provided for @phRevoke.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa famasi'**
  String get phRevoke;

  /// No description provided for @phRevokeTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ondoa cheti?'**
  String get phRevokeTitle;

  /// No description provided for @phRevokeBody.
  ///
  /// In sw, this message translates to:
  /// **'Famasi hii haitakiona tena, isipokuwa kile ilichotoa.'**
  String get phRevokeBody;

  /// No description provided for @phReasonStock.
  ///
  /// In sw, this message translates to:
  /// **'Dawa haipo'**
  String get phReasonStock;

  /// No description provided for @phReasonClarify.
  ///
  /// In sw, this message translates to:
  /// **'Inahitaji ufafanuzi wa mwandishi'**
  String get phReasonClarify;

  /// No description provided for @phReasonSafety.
  ///
  /// In sw, this message translates to:
  /// **'Wasiwasi wa usalama'**
  String get phReasonSafety;

  /// No description provided for @phReasonOther.
  ///
  /// In sw, this message translates to:
  /// **'Sababu nyingine'**
  String get phReasonOther;

  /// No description provided for @phHandedOver.
  ///
  /// In sw, this message translates to:
  /// **'Zilizotolewa'**
  String get phHandedOver;

  /// No description provided for @phLineSummary.
  ///
  /// In sw, this message translates to:
  /// **'Dawa {line}: {quantity} · toleo {batch} · mwisho {expiry}'**
  String phLineSummary(
    String line,
    String quantity,
    String batch,
    String expiry,
  );

  /// No description provided for @phByPharmacist.
  ///
  /// In sw, this message translates to:
  /// **'{name} · {when}'**
  String phByPharmacist(String name, String when);

  /// No description provided for @phCounselled.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri ulitolewa'**
  String get phCounselled;

  /// No description provided for @phCounterTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kaunta ya famasi'**
  String get phCounterTitle;

  /// No description provided for @phCounterHint.
  ///
  /// In sw, this message translates to:
  /// **'Vyeti vilivyotumwa na wagonjwa'**
  String get phCounterHint;

  /// No description provided for @phNoPharmacy.
  ///
  /// In sw, this message translates to:
  /// **'Huna famasi iliyokuidhinisha. Omba uhusiano na kituo chenye famasi.'**
  String get phNoPharmacy;

  /// No description provided for @phChoosePharmacy.
  ///
  /// In sw, this message translates to:
  /// **'Famasi'**
  String get phChoosePharmacy;

  /// No description provided for @phQueueEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna cheti kinachosubiri.'**
  String get phQueueEmpty;

  /// No description provided for @phQueueItems.
  ///
  /// In sw, this message translates to:
  /// **'{count, plural, =1{Dawa 1} other{Dawa {count}}}'**
  String phQueueItems(int count);

  /// No description provided for @phDispenseTitle.
  ///
  /// In sw, this message translates to:
  /// **'Toa dawa'**
  String get phDispenseTitle;

  /// No description provided for @phRemaining.
  ///
  /// In sw, this message translates to:
  /// **'Zilizobaki {remaining} kati ya {total} {unit}'**
  String phRemaining(String remaining, String total, String unit);

  /// No description provided for @phQuantityNow.
  ///
  /// In sw, this message translates to:
  /// **'Kiasi unachotoa'**
  String get phQuantityNow;

  /// No description provided for @phBatch.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya toleo'**
  String get phBatch;

  /// No description provided for @phExpiry.
  ///
  /// In sw, this message translates to:
  /// **'Tarehe ya mwisho'**
  String get phExpiry;

  /// No description provided for @phPickExpiry.
  ///
  /// In sw, this message translates to:
  /// **'Chagua tarehe'**
  String get phPickExpiry;

  /// No description provided for @phCounselledLabel.
  ///
  /// In sw, this message translates to:
  /// **'Nimemshauri mgonjwa'**
  String get phCounselledLabel;

  /// No description provided for @phReviewedLabel.
  ///
  /// In sw, this message translates to:
  /// **'Nimekikagua cheti hiki'**
  String get phReviewedLabel;

  /// No description provided for @phLineInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Kagua dawa {line}: kiasi, namba ya toleo na tarehe.'**
  String phLineInvalid(String line);

  /// No description provided for @phNothingEntered.
  ///
  /// In sw, this message translates to:
  /// **'Weka kiasi kwa angalau dawa moja.'**
  String get phNothingEntered;

  /// No description provided for @phMustReview.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha kwamba umekikagua cheti.'**
  String get phMustReview;

  /// No description provided for @phRecord.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi utoaji'**
  String get phRecord;

  /// No description provided for @phRecordTitle.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi utoaji huu?'**
  String get phRecordTitle;

  /// No description provided for @phRecordBody.
  ///
  /// In sw, this message translates to:
  /// **'Hautaweza kubadilishwa.\n{lines}'**
  String phRecordBody(String lines);

  /// No description provided for @phRecorded.
  ///
  /// In sw, this message translates to:
  /// **'Utoaji umehifadhiwa.'**
  String get phRecorded;

  /// No description provided for @phDispenseRule.
  ///
  /// In sw, this message translates to:
  /// **'Kiasi au hali ya cheti haikubali tena. Fungua upya.'**
  String get phDispenseRule;

  /// No description provided for @phReject.
  ///
  /// In sw, this message translates to:
  /// **'Kataa cheti'**
  String get phReject;

  /// No description provided for @phRejectTitle.
  ///
  /// In sw, this message translates to:
  /// **'Kwa nini unakikataa?'**
  String get phRejectTitle;

  /// No description provided for @phRejected.
  ///
  /// In sw, this message translates to:
  /// **'Cheti kimekataliwa.'**
  String get phRejected;

  /// No description provided for @msTitle.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta dawa'**
  String get msTitle;

  /// No description provided for @msHint.
  ///
  /// In sw, this message translates to:
  /// **'Famasi zinazosema zinayo'**
  String get msHint;

  /// No description provided for @msSearchLabel.
  ///
  /// In sw, this message translates to:
  /// **'Jina la dawa'**
  String get msSearchLabel;

  /// No description provided for @msNoMatch.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna dawa iliyopatikana.'**
  String get msNoMatch;

  /// No description provided for @msRx.
  ///
  /// In sw, this message translates to:
  /// **'Inahitaji cheti cha daktari'**
  String get msRx;

  /// No description provided for @msNearMe.
  ///
  /// In sw, this message translates to:
  /// **'Onyesha famasi zilizo karibu'**
  String get msNearMe;

  /// No description provided for @msNoneNear.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna famasi karibu iliyosema inayo.'**
  String get msNoneNear;

  /// No description provided for @msConfirmNote.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa hizi zinatoka kwa famasi. Thibitisha kabla ya kwenda.'**
  String get msConfirmNote;

  /// No description provided for @msConfirmedAt.
  ///
  /// In sw, this message translates to:
  /// **'Ilithibitishwa {when}'**
  String msConfirmedAt(String when);

  /// No description provided for @msStale.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa ya zamani — uliza kwanza'**
  String get msStale;

  /// No description provided for @msPriceFrom.
  ///
  /// In sw, this message translates to:
  /// **'Kuanzia {price} kwa pakiti'**
  String msPriceFrom(String price);

  /// No description provided for @msPack.
  ///
  /// In sw, this message translates to:
  /// **'Pakiti ya {size} {unit}'**
  String msPack(String size, String unit);

  /// No description provided for @videoVisitTitle.
  ///
  /// In sw, this message translates to:
  /// **'Ziara ya video'**
  String get videoVisitTitle;

  /// No description provided for @videoVisitOpen.
  ///
  /// In sw, this message translates to:
  /// **'Fungua ziara ya video'**
  String get videoVisitOpen;

  /// No description provided for @videoLimits.
  ///
  /// In sw, this message translates to:
  /// **'Daktari hawezi kukuchunguza kwa mikono kupitia video. Anaweza kukuomba ufike kituoni. Ukiwa na maumivu makali, shida ya kupumua, damu nyingi inayotoka au dalili nyingine za hatari, usisubiri: nenda kituo cha afya kilicho karibu au wasiliana na huduma za dharura.'**
  String get videoLimits;

  /// No description provided for @videoRequirements.
  ///
  /// In sw, this message translates to:
  /// **'Unahitaji kamera, maikrofoni na intaneti nzuri. Kaa mahali penye faragha. Ziara hairekodiwi.'**
  String get videoRequirements;

  /// No description provided for @videoEmergencyHelp.
  ///
  /// In sw, this message translates to:
  /// **'Msaada wa dharura'**
  String get videoEmergencyHelp;

  /// No description provided for @videoUnderstand.
  ///
  /// In sw, this message translates to:
  /// **'Ninaelewa mipaka ya huduma kwa video'**
  String get videoUnderstand;

  /// No description provided for @videoInTanzania.
  ///
  /// In sw, this message translates to:
  /// **'Niko Tanzania sasa hivi'**
  String get videoInTanzania;

  /// No description provided for @videoEnterWaitingRoom.
  ///
  /// In sw, this message translates to:
  /// **'Ingia chumba cha kusubiri'**
  String get videoEnterWaitingRoom;

  /// No description provided for @videoWaiting.
  ///
  /// In sw, this message translates to:
  /// **'Unamsubiri {name} akuruhusu kuingia.'**
  String videoWaiting(String name);

  /// No description provided for @videoAdmitted.
  ///
  /// In sw, this message translates to:
  /// **'Daktari yuko tayari kukupokea.'**
  String get videoAdmitted;

  /// No description provided for @videoJoin.
  ///
  /// In sw, this message translates to:
  /// **'Jiunge na video'**
  String get videoJoin;

  /// No description provided for @videoUnavailable.
  ///
  /// In sw, this message translates to:
  /// **'Toleo hili la programu bado haliwezi kupiga video.'**
  String get videoUnavailable;

  /// No description provided for @videoFallback.
  ///
  /// In sw, this message translates to:
  /// **'Muunganisho ukikatika, fungua ukurasa huu tena. Ukishindwa, wasiliana na kituo cha afya.'**
  String get videoFallback;

  /// No description provided for @videoClinician.
  ///
  /// In sw, this message translates to:
  /// **'Daktari'**
  String get videoClinician;

  /// No description provided for @videoDependant.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa ni mtegemezi'**
  String get videoDependant;

  /// No description provided for @videoGuardianJoins.
  ///
  /// In sw, this message translates to:
  /// **'Mlezi ndiye anayejiunga'**
  String get videoGuardianJoins;

  /// No description provided for @videoPatientWaiting.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa yuko kwenye chumba cha kusubiri.'**
  String get videoPatientWaiting;

  /// No description provided for @videoPatientAdmitted.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa ameruhusiwa kuingia.'**
  String get videoPatientAdmitted;

  /// No description provided for @videoPatientAbsent.
  ///
  /// In sw, this message translates to:
  /// **'Mgonjwa bado hajafika kwenye chumba cha kusubiri.'**
  String get videoPatientAbsent;

  /// No description provided for @videoAdmit.
  ///
  /// In sw, this message translates to:
  /// **'Mruhusu mgonjwa'**
  String get videoAdmit;

  /// No description provided for @videoRemove.
  ///
  /// In sw, this message translates to:
  /// **'Mtoe mgonjwa'**
  String get videoRemove;

  /// No description provided for @videoNotes.
  ///
  /// In sw, this message translates to:
  /// **'Andika kumbukumbu za ushauri'**
  String get videoNotes;

  /// No description provided for @videoEndVisit.
  ///
  /// In sw, this message translates to:
  /// **'Maliza ziara'**
  String get videoEndVisit;

  /// No description provided for @videoIdentityChecked.
  ///
  /// In sw, this message translates to:
  /// **'Nimethibitisha utambulisho wa mgonjwa'**
  String get videoIdentityChecked;

  /// No description provided for @videoOutcomeCompleted.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri umekamilika'**
  String get videoOutcomeCompleted;

  /// No description provided for @videoOutcomeInPerson.
  ///
  /// In sw, this message translates to:
  /// **'Anahitaji kuonwa ana kwa ana'**
  String get videoOutcomeInPerson;

  /// No description provided for @videoOutcomeTechnical.
  ///
  /// In sw, this message translates to:
  /// **'Tatizo la kiufundi'**
  String get videoOutcomeTechnical;

  /// No description provided for @videoOutcomeNotHeld.
  ///
  /// In sw, this message translates to:
  /// **'Ziara haikufanyika'**
  String get videoOutcomeNotHeld;

  /// No description provided for @videoEnded.
  ///
  /// In sw, this message translates to:
  /// **'Ziara ya video imemalizika.'**
  String get videoEnded;

  /// No description provided for @videoNextRecords.
  ///
  /// In sw, this message translates to:
  /// **'Angalia kumbukumbu zako za matibabu, dawa ulizoandikiwa na ufuatiliaji katika programu.'**
  String get videoNextRecords;

  /// No description provided for @videoNextInPerson.
  ///
  /// In sw, this message translates to:
  /// **'Unahitaji kuonwa ana kwa ana. Weka miadi ya kituoni au nenda kituo cha afya.'**
  String get videoNextInPerson;

  /// No description provided for @videoNextNotHeld.
  ///
  /// In sw, this message translates to:
  /// **'Ushauri haukufanyika. Daktari anaweza kufungua ziara tena, au weka miadi mpya.'**
  String get videoNextNotHeld;

  /// No description provided for @videoNextTimeOver.
  ///
  /// In sw, this message translates to:
  /// **'Muda wa ziara hii ya video umeisha. Ikiwa ushauri haukufanyika, miadi mpya inahitajika.'**
  String get videoNextTimeOver;

  /// No description provided for @videoNextClosed.
  ///
  /// In sw, this message translates to:
  /// **'Ziara hii ya video imefungwa. Angalia miadi kuona kinachofuata.'**
  String get videoNextClosed;

  /// No description provided for @videoEndNeedsPatient.
  ///
  /// In sw, this message translates to:
  /// **'Ziara inaweza kumalizwa hivi tu ikiwa mgonjwa aliruhusiwa kuingia. Vinginevyo chagua “Tatizo la kiufundi” au “Ziara haikufanyika”.'**
  String get videoEndNeedsPatient;

  /// No description provided for @videoNoRecording.
  ///
  /// In sw, this message translates to:
  /// **'Ziara hii hairekodiwi.'**
  String get videoNoRecording;

  /// No description provided for @videoMicOff.
  ///
  /// In sw, this message translates to:
  /// **'Zima maikrofoni'**
  String get videoMicOff;

  /// No description provided for @videoMicOn.
  ///
  /// In sw, this message translates to:
  /// **'Washa maikrofoni'**
  String get videoMicOn;

  /// No description provided for @videoCameraOff.
  ///
  /// In sw, this message translates to:
  /// **'Zima kamera'**
  String get videoCameraOff;

  /// No description provided for @videoCameraOn.
  ///
  /// In sw, this message translates to:
  /// **'Washa kamera'**
  String get videoCameraOn;

  /// No description provided for @videoLeave.
  ///
  /// In sw, this message translates to:
  /// **'Ondoka kwenye video'**
  String get videoLeave;

  /// No description provided for @videoOtherNotHere.
  ///
  /// In sw, this message translates to:
  /// **'Mwenzako bado hajaunganishwa.'**
  String get videoOtherNotHere;

  /// No description provided for @videoReconnecting.
  ///
  /// In sw, this message translates to:
  /// **'Tunaunganisha tena…'**
  String get videoReconnecting;

  /// No description provided for @videoDisconnected.
  ///
  /// In sw, this message translates to:
  /// **'Umetolewa kwenye video.'**
  String get videoDisconnected;

  /// No description provided for @videoPermissionNeeded.
  ///
  /// In sw, this message translates to:
  /// **'Ruhusu kamera na maikrofoni ili ujiunge.'**
  String get videoPermissionNeeded;

  /// No description provided for @videoJoinFailed.
  ///
  /// In sw, this message translates to:
  /// **'Hatukuweza kuunganisha video. Jaribu tena.'**
  String get videoJoinFailed;

  /// No description provided for @videoNotNow.
  ///
  /// In sw, this message translates to:
  /// **'Ziara ya video haiwezekani kwa sasa. Inafunguliwa dakika 15 kabla ya miadi iliyothibitishwa.'**
  String get videoNotNow;

  /// No description provided for @videoChanged.
  ///
  /// In sw, this message translates to:
  /// **'Hali ya ziara imebadilika. Jaribu tena.'**
  String get videoChanged;

  /// No description provided for @videoEndedReopen.
  ///
  /// In sw, this message translates to:
  /// **'Ziara hii ya video imemalizika. Daktari anaweza kuifungua tena.'**
  String get videoEndedReopen;

  /// No description provided for @odOrder.
  ///
  /// In sw, this message translates to:
  /// **'Agiza'**
  String get odOrder;

  /// No description provided for @odPlaceTitle.
  ///
  /// In sw, this message translates to:
  /// **'Agiza dawa'**
  String get odPlaceTitle;

  /// No description provided for @odPlace.
  ///
  /// In sw, this message translates to:
  /// **'Tuma agizo'**
  String get odPlace;

  /// No description provided for @odPlaceBody.
  ///
  /// In sw, this message translates to:
  /// **'{pharmacy} wataona agizo lako na namba yako ya mgonjwa. Ukichagua kuletewa, wataona pia anwani na simu.'**
  String odPlaceBody(String pharmacy);

  /// No description provided for @odPayNote.
  ///
  /// In sw, this message translates to:
  /// **'Unalipa kwa famasi unapopokea dawa. Hakuna malipo ndani ya programu.'**
  String get odPayNote;

  /// No description provided for @odQuantity.
  ///
  /// In sw, this message translates to:
  /// **'Idadi ya pakiti'**
  String get odQuantity;

  /// No description provided for @odQuantityInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Andika idadi kuanzia 1 hadi 20.'**
  String get odQuantityInvalid;

  /// No description provided for @odPickup.
  ///
  /// In sw, this message translates to:
  /// **'Nitachukua'**
  String get odPickup;

  /// No description provided for @odDelivery.
  ///
  /// In sw, this message translates to:
  /// **'Niletewe'**
  String get odDelivery;

  /// No description provided for @odAddress.
  ///
  /// In sw, this message translates to:
  /// **'Anwani ya kuletewa'**
  String get odAddress;

  /// No description provided for @odPhone.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya simu'**
  String get odPhone;

  /// No description provided for @odAddressInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Andika anwani yenye herufi 10 hadi 200.'**
  String get odAddressInvalid;

  /// No description provided for @odPhoneInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Andika namba sahihi ya simu.'**
  String get odPhoneInvalid;

  /// No description provided for @odPrescription.
  ///
  /// In sw, this message translates to:
  /// **'Cheti cha dawa'**
  String get odPrescription;

  /// No description provided for @odSharedAt.
  ///
  /// In sw, this message translates to:
  /// **'Kilichotumwa {time}'**
  String odSharedAt(String time);

  /// No description provided for @odNeedShare.
  ///
  /// In sw, this message translates to:
  /// **'Dawa hii inahitaji cheti. Kwanza tuma cheti chako kwa famasi hii kutoka kwenye Vyeti vya dawa.'**
  String get odNeedShare;

  /// No description provided for @odRefused.
  ///
  /// In sw, this message translates to:
  /// **'Agizo halikukubaliwa. Huenda una maagizo mengi yaliyo wazi, au cheti hakifai tena.'**
  String get odRefused;

  /// No description provided for @odRefusedDelivery.
  ///
  /// In sw, this message translates to:
  /// **'Agizo halikukubaliwa. Huenda famasi hii haileti dawa. Jaribu kuchukua mwenyewe.'**
  String get odRefusedDelivery;

  /// No description provided for @odMineTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maagizo yangu ya dawa'**
  String get odMineTitle;

  /// No description provided for @odMineHint.
  ///
  /// In sw, this message translates to:
  /// **'Fuatilia na uthibitishe'**
  String get odMineHint;

  /// No description provided for @odNone.
  ///
  /// In sw, this message translates to:
  /// **'Bado hujaagiza dawa'**
  String get odNone;

  /// No description provided for @odPharmacy.
  ///
  /// In sw, this message translates to:
  /// **'Famasi'**
  String get odPharmacy;

  /// No description provided for @odDetailTitle.
  ///
  /// In sw, this message translates to:
  /// **'Agizo'**
  String get odDetailTitle;

  /// No description provided for @odAsked.
  ///
  /// In sw, this message translates to:
  /// **'Pakiti zilizoombwa: {count}'**
  String odAsked(int count);

  /// No description provided for @odAccepted.
  ///
  /// In sw, this message translates to:
  /// **'Zinazopatikana: {count}, {price} kwa pakiti'**
  String odAccepted(int count, String price);

  /// No description provided for @odTotal.
  ///
  /// In sw, this message translates to:
  /// **'Jumla {total}'**
  String odTotal(String total);

  /// No description provided for @odRespondBy.
  ///
  /// In sw, this message translates to:
  /// **'Hatua hii inaisha {time}'**
  String odRespondBy(String time);

  /// No description provided for @odCodeTitle.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya kupokea'**
  String get odCodeTitle;

  /// No description provided for @odCodeWarning.
  ///
  /// In sw, this message translates to:
  /// **'Mpe mfamasia namba hii pale tu unapopokea dawa. Usiitume kwa mtu.'**
  String get odCodeWarning;

  /// No description provided for @odConfirm.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha agizo'**
  String get odConfirm;

  /// No description provided for @odConfirmBody.
  ///
  /// In sw, this message translates to:
  /// **'Utalipa {total} unapopokea. Famasi itakuwekea dawa.'**
  String odConfirmBody(String total);

  /// No description provided for @odCancel.
  ///
  /// In sw, this message translates to:
  /// **'Futa agizo'**
  String get odCancel;

  /// No description provided for @odCancelBody.
  ///
  /// In sw, this message translates to:
  /// **'Agizo litafutwa na dawa iliyowekwa itaachiwa.'**
  String get odCancelBody;

  /// No description provided for @odChanged.
  ///
  /// In sw, this message translates to:
  /// **'Agizo limebadilika au hatua hii haiwezekani tena. Angalia hali yake.'**
  String get odChanged;

  /// No description provided for @odStatusSubmitted.
  ///
  /// In sw, this message translates to:
  /// **'Linasubiri famasi'**
  String get odStatusSubmitted;

  /// No description provided for @odStatusAccepted.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha'**
  String get odStatusAccepted;

  /// No description provided for @odStatusAwaitingPatient.
  ///
  /// In sw, this message translates to:
  /// **'Linasubiri mgonjwa'**
  String get odStatusAwaitingPatient;

  /// No description provided for @odStatusConfirmed.
  ///
  /// In sw, this message translates to:
  /// **'Limethibitishwa'**
  String get odStatusConfirmed;

  /// No description provided for @odStatusReady.
  ///
  /// In sw, this message translates to:
  /// **'Liko tayari'**
  String get odStatusReady;

  /// No description provided for @odStatusCompleted.
  ///
  /// In sw, this message translates to:
  /// **'Limekamilika'**
  String get odStatusCompleted;

  /// No description provided for @odStatusRejected.
  ///
  /// In sw, this message translates to:
  /// **'Limekataliwa'**
  String get odStatusRejected;

  /// No description provided for @odStatusCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Limefutwa'**
  String get odStatusCancelled;

  /// No description provided for @odStatusLapsed.
  ///
  /// In sw, this message translates to:
  /// **'Halikujibiwa'**
  String get odStatusLapsed;

  /// No description provided for @odStatusExpired.
  ///
  /// In sw, this message translates to:
  /// **'Muda umeisha'**
  String get odStatusExpired;

  /// No description provided for @odStatusUnknown.
  ///
  /// In sw, this message translates to:
  /// **'Hali haijulikani'**
  String get odStatusUnknown;

  /// No description provided for @odReasonPrescription.
  ///
  /// In sw, this message translates to:
  /// **'Cheti hakitoshi'**
  String get odReasonPrescription;

  /// No description provided for @odReasonDelivery.
  ///
  /// In sw, this message translates to:
  /// **'Hatuwezi kuleta'**
  String get odReasonDelivery;

  /// No description provided for @odQueueTitle.
  ///
  /// In sw, this message translates to:
  /// **'Maagizo ya famasi'**
  String get odQueueTitle;

  /// No description provided for @odQueueHint.
  ///
  /// In sw, this message translates to:
  /// **'Jibu, andaa na kabidhi'**
  String get odQueueHint;

  /// No description provided for @odQueueEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna agizo linalosubiri.'**
  String get odQueueEmpty;

  /// No description provided for @odCanSupply.
  ///
  /// In sw, this message translates to:
  /// **'Pakiti unazoweza kutoa: {medicine}'**
  String odCanSupply(String medicine);

  /// No description provided for @odAccept.
  ///
  /// In sw, this message translates to:
  /// **'Kubali agizo'**
  String get odAccept;

  /// No description provided for @odAcceptBody.
  ///
  /// In sw, this message translates to:
  /// **'Bei itawekwa kutoka kwenye akiba yako. Mgonjwa atathibitisha kabla dawa haijawekwa.'**
  String get odAcceptBody;

  /// No description provided for @odAcceptRefused.
  ///
  /// In sw, this message translates to:
  /// **'Haikubaliki. Huenda takwimu za akiba hazitoshi; zisasishe kwanza.'**
  String get odAcceptRefused;

  /// No description provided for @odAnswerInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Kiasi kisizidi kile kilichoombwa.'**
  String get odAnswerInvalid;

  /// No description provided for @odAnswerNothing.
  ///
  /// In sw, this message translates to:
  /// **'Kama huwezi kutoa chochote, kataa agizo.'**
  String get odAnswerNothing;

  /// No description provided for @odRejectReason.
  ///
  /// In sw, this message translates to:
  /// **'Sababu ya kukataa'**
  String get odRejectReason;

  /// No description provided for @odChooseReason.
  ///
  /// In sw, this message translates to:
  /// **'Chagua sababu.'**
  String get odChooseReason;

  /// No description provided for @odReject.
  ///
  /// In sw, this message translates to:
  /// **'Kataa agizo'**
  String get odReject;

  /// No description provided for @odDispenseFirst.
  ///
  /// In sw, this message translates to:
  /// **'Dawa za cheti: rekodi utoaji kwenye cheti kabla ya kukabidhi.'**
  String get odDispenseFirst;

  /// No description provided for @odOpenPrescription.
  ///
  /// In sw, this message translates to:
  /// **'Fungua cheti'**
  String get odOpenPrescription;

  /// No description provided for @odMarkReady.
  ///
  /// In sw, this message translates to:
  /// **'Weka alama kuwa tayari'**
  String get odMarkReady;

  /// No description provided for @odEnterCode.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya kupokea (tarakimu 6)'**
  String get odEnterCode;

  /// No description provided for @odCodeFormat.
  ///
  /// In sw, this message translates to:
  /// **'Namba ina tarakimu 6.'**
  String get odCodeFormat;

  /// No description provided for @odHandOver.
  ///
  /// In sw, this message translates to:
  /// **'Kabidhi dawa'**
  String get odHandOver;

  /// No description provided for @odHandoverRefused.
  ///
  /// In sw, this message translates to:
  /// **'Haikukabidhiwa. Angalia namba, utoaji wa cheti na hali ya akiba. Baada ya majaribio 5 namba hufungwa.'**
  String get odHandoverRefused;

  /// No description provided for @dxLabOrdered.
  ///
  /// In sw, this message translates to:
  /// **'Imeombwa'**
  String get dxLabOrdered;

  /// No description provided for @dxLabCollected.
  ///
  /// In sw, this message translates to:
  /// **'Sampuli imechukuliwa'**
  String get dxLabCollected;

  /// No description provided for @dxLabRecollectionNeeded.
  ///
  /// In sw, this message translates to:
  /// **'Sampuli mpya inahitajika'**
  String get dxLabRecollectionNeeded;

  /// No description provided for @dxLabInProgress.
  ///
  /// In sw, this message translates to:
  /// **'Iko maabara'**
  String get dxLabInProgress;

  /// No description provided for @dxLabCompleted.
  ///
  /// In sw, this message translates to:
  /// **'Majibu tayari'**
  String get dxLabCompleted;

  /// No description provided for @dxLabCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Imefutwa'**
  String get dxLabCancelled;

  /// No description provided for @dxImgOrdered.
  ///
  /// In sw, this message translates to:
  /// **'Imeombwa'**
  String get dxImgOrdered;

  /// No description provided for @dxImgScheduled.
  ///
  /// In sw, this message translates to:
  /// **'Imepangiwa muda'**
  String get dxImgScheduled;

  /// No description provided for @dxImgPerformed.
  ///
  /// In sw, this message translates to:
  /// **'Imefanyika, inasubiri ripoti'**
  String get dxImgPerformed;

  /// No description provided for @dxImgReported.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti tayari'**
  String get dxImgReported;

  /// No description provided for @dxImgCancelled.
  ///
  /// In sw, this message translates to:
  /// **'Imefutwa'**
  String get dxImgCancelled;

  /// No description provided for @dxStatusUnknown.
  ///
  /// In sw, this message translates to:
  /// **'Hali haijulikani'**
  String get dxStatusUnknown;

  /// No description provided for @dxLaboratory.
  ///
  /// In sw, this message translates to:
  /// **'Maabara'**
  String get dxLaboratory;

  /// No description provided for @dxCentre.
  ///
  /// In sw, this message translates to:
  /// **'Kituo cha picha'**
  String get dxCentre;

  /// No description provided for @dxNoResult.
  ///
  /// In sw, this message translates to:
  /// **'Bado hakuna majibu'**
  String get dxNoResult;

  /// No description provided for @dxCritical.
  ///
  /// In sw, this message translates to:
  /// **'Hatari'**
  String get dxCritical;

  /// No description provided for @dxAwaitingAuthorisation.
  ///
  /// In sw, this message translates to:
  /// **'Yameandikwa, bado hayajaidhinishwa'**
  String get dxAwaitingAuthorisation;

  /// No description provided for @dxReference.
  ///
  /// In sw, this message translates to:
  /// **'Kiwango cha kawaida: {range}'**
  String dxReference(String range);

  /// No description provided for @dxCorrected.
  ///
  /// In sw, this message translates to:
  /// **'Majibu yaliyosahihishwa'**
  String get dxCorrected;

  /// No description provided for @dxScheduledFor.
  ///
  /// In sw, this message translates to:
  /// **'Muda: {time}'**
  String dxScheduledFor(String time);

  /// No description provided for @dxPreparation.
  ///
  /// In sw, this message translates to:
  /// **'Maandalizi: {text}'**
  String dxPreparation(String text);

  /// No description provided for @dxFindings.
  ///
  /// In sw, this message translates to:
  /// **'Kilichoonekana'**
  String get dxFindings;

  /// No description provided for @dxConclusion.
  ///
  /// In sw, this message translates to:
  /// **'Hitimisho'**
  String get dxConclusion;

  /// No description provided for @dxMyLab.
  ///
  /// In sw, this message translates to:
  /// **'Vipimo vya maabara'**
  String get dxMyLab;

  /// No description provided for @dxMyLabHint.
  ///
  /// In sw, this message translates to:
  /// **'Rufaa na majibu yako'**
  String get dxMyLabHint;

  /// No description provided for @dxNoLab.
  ///
  /// In sw, this message translates to:
  /// **'Bado hakuna vipimo'**
  String get dxNoLab;

  /// No description provided for @dxMyImaging.
  ///
  /// In sw, this message translates to:
  /// **'Vipimo vya picha'**
  String get dxMyImaging;

  /// No description provided for @dxMyImagingHint.
  ///
  /// In sw, this message translates to:
  /// **'X-ray, ultrasound na ripoti'**
  String get dxMyImagingHint;

  /// No description provided for @dxNoImaging.
  ///
  /// In sw, this message translates to:
  /// **'Bado hakuna vipimo vya picha'**
  String get dxNoImaging;

  /// No description provided for @dxReferrals.
  ///
  /// In sw, this message translates to:
  /// **'Vipimo na picha'**
  String get dxReferrals;

  /// No description provided for @dxReferralsOpen.
  ///
  /// In sw, this message translates to:
  /// **'Omba au angalia rufaa'**
  String get dxReferralsOpen;

  /// No description provided for @dxRequestLab.
  ///
  /// In sw, this message translates to:
  /// **'Omba vipimo vya maabara'**
  String get dxRequestLab;

  /// No description provided for @dxRequestImaging.
  ///
  /// In sw, this message translates to:
  /// **'Omba kipimo cha picha'**
  String get dxRequestImaging;

  /// No description provided for @dxAcknowledge.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha umeona majibu ya hatari'**
  String get dxAcknowledge;

  /// No description provided for @dxAcknowledgeBody.
  ///
  /// In sw, this message translates to:
  /// **'Hii inaandika kwamba umeyaona. Mgonjwa anaweza kuyasoma baada ya hapa.'**
  String get dxAcknowledgeBody;

  /// No description provided for @dxCancel.
  ///
  /// In sw, this message translates to:
  /// **'Futa rufaa'**
  String get dxCancel;

  /// No description provided for @dxCancelBody.
  ///
  /// In sw, this message translates to:
  /// **'Rufaa itafutwa.'**
  String get dxCancelBody;

  /// No description provided for @dxChanged.
  ///
  /// In sw, this message translates to:
  /// **'Hii imebadilika au hairuhusiwi. Angalia tena.'**
  String get dxChanged;

  /// No description provided for @dxLabSearch.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta maabara kwa jina'**
  String get dxLabSearch;

  /// No description provided for @dxCentreSearch.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta kituo cha picha kwa jina'**
  String get dxCentreSearch;

  /// No description provided for @dxSearch.
  ///
  /// In sw, this message translates to:
  /// **'Tafuta'**
  String get dxSearch;

  /// No description provided for @dxNotOffered.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna kinachotolewa hapo'**
  String get dxNotOffered;

  /// No description provided for @dxChooseOne.
  ///
  /// In sw, this message translates to:
  /// **'Chagua angalau kimoja'**
  String get dxChooseOne;

  /// No description provided for @dxSendTitle.
  ///
  /// In sw, this message translates to:
  /// **'Utume kwa {place}?'**
  String dxSendTitle(String place);

  /// No description provided for @dxSend.
  ///
  /// In sw, this message translates to:
  /// **'Tuma rufaa'**
  String get dxSend;

  /// No description provided for @dxRequestRefused.
  ///
  /// In sw, this message translates to:
  /// **'Rufaa haikukubaliwa. Angalia ulichochagua na kama ushauri bado uko wazi.'**
  String get dxRequestRefused;

  /// No description provided for @dxLabWork.
  ///
  /// In sw, this message translates to:
  /// **'Kazi za maabara'**
  String get dxLabWork;

  /// No description provided for @dxImagingWork.
  ///
  /// In sw, this message translates to:
  /// **'Kazi za picha'**
  String get dxImagingWork;

  /// No description provided for @dxLabWorkHint.
  ///
  /// In sw, this message translates to:
  /// **'Sampuli na majibu'**
  String get dxLabWorkHint;

  /// No description provided for @dxImagingWorkHint.
  ///
  /// In sw, this message translates to:
  /// **'Vipimo na ripoti'**
  String get dxImagingWorkHint;

  /// No description provided for @dxNoWorkplace.
  ///
  /// In sw, this message translates to:
  /// **'Hujaidhinishwa kwenye kituo chochote kwa kazi hii'**
  String get dxNoWorkplace;

  /// No description provided for @dxWorkplace.
  ///
  /// In sw, this message translates to:
  /// **'Kituo cha kazi'**
  String get dxWorkplace;

  /// No description provided for @dxQueueEmpty.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna kinachosubiri'**
  String get dxQueueEmpty;

  /// No description provided for @dxCollect.
  ///
  /// In sw, this message translates to:
  /// **'Chukua sampuli'**
  String get dxCollect;

  /// No description provided for @dxReceive.
  ///
  /// In sw, this message translates to:
  /// **'Pokea sampuli'**
  String get dxReceive;

  /// No description provided for @dxAccession.
  ///
  /// In sw, this message translates to:
  /// **'Lebo ya sampuli: {code}'**
  String dxAccession(String code);

  /// No description provided for @dxRejectSpecimen.
  ///
  /// In sw, this message translates to:
  /// **'Kataa sampuli'**
  String get dxRejectSpecimen;

  /// No description provided for @dxSpecimenHaemolysed.
  ///
  /// In sw, this message translates to:
  /// **'Imevunjika chembe (haemolysed)'**
  String get dxSpecimenHaemolysed;

  /// No description provided for @dxSpecimenClotted.
  ///
  /// In sw, this message translates to:
  /// **'Imeganda'**
  String get dxSpecimenClotted;

  /// No description provided for @dxSpecimenInsufficient.
  ///
  /// In sw, this message translates to:
  /// **'Haitoshi'**
  String get dxSpecimenInsufficient;

  /// No description provided for @dxSpecimenContainer.
  ///
  /// In sw, this message translates to:
  /// **'Chombo si sahihi'**
  String get dxSpecimenContainer;

  /// No description provided for @dxSpecimenMislabelled.
  ///
  /// In sw, this message translates to:
  /// **'Lebo si sahihi'**
  String get dxSpecimenMislabelled;

  /// No description provided for @dxSpecimenOld.
  ///
  /// In sw, this message translates to:
  /// **'Imekaa muda mrefu'**
  String get dxSpecimenOld;

  /// No description provided for @dxOther.
  ///
  /// In sw, this message translates to:
  /// **'Nyingine'**
  String get dxOther;

  /// No description provided for @dxEnterResult.
  ///
  /// In sw, this message translates to:
  /// **'Andika majibu'**
  String get dxEnterResult;

  /// No description provided for @dxReplaceResult.
  ///
  /// In sw, this message translates to:
  /// **'Badilisha majibu'**
  String get dxReplaceResult;

  /// No description provided for @dxSaveResult.
  ///
  /// In sw, this message translates to:
  /// **'Hifadhi majibu'**
  String get dxSaveResult;

  /// No description provided for @dxResultRefused.
  ///
  /// In sw, this message translates to:
  /// **'Majibu hayakukubaliwa. Angalia thamani.'**
  String get dxResultRefused;

  /// No description provided for @dxAnalyte.
  ///
  /// In sw, this message translates to:
  /// **'Kilichopimwa'**
  String get dxAnalyte;

  /// No description provided for @dxValue.
  ///
  /// In sw, this message translates to:
  /// **'Thamani'**
  String get dxValue;

  /// No description provided for @dxUnit.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo (si lazima)'**
  String get dxUnit;

  /// No description provided for @dxRange.
  ///
  /// In sw, this message translates to:
  /// **'Kiwango cha kawaida (si lazima)'**
  String get dxRange;

  /// No description provided for @dxAddValue.
  ///
  /// In sw, this message translates to:
  /// **'Ongeza thamani nyingine'**
  String get dxAddValue;

  /// No description provided for @dxValueRequired.
  ///
  /// In sw, this message translates to:
  /// **'Jaza kilichopimwa na thamani yake'**
  String get dxValueRequired;

  /// No description provided for @dxCorrectionReason.
  ///
  /// In sw, this message translates to:
  /// **'Sababu ya kusahihisha'**
  String get dxCorrectionReason;

  /// No description provided for @dxReasonRequired.
  ///
  /// In sw, this message translates to:
  /// **'Chagua sababu'**
  String get dxReasonRequired;

  /// No description provided for @dxCorrectionEntry.
  ///
  /// In sw, this message translates to:
  /// **'Kosa la uandishi'**
  String get dxCorrectionEntry;

  /// No description provided for @dxCorrectionRepeat.
  ///
  /// In sw, this message translates to:
  /// **'Kipimo kimerudiwa'**
  String get dxCorrectionRepeat;

  /// No description provided for @dxCorrectionAnalyser.
  ///
  /// In sw, this message translates to:
  /// **'Hitilafu ya mashine'**
  String get dxCorrectionAnalyser;

  /// No description provided for @dxCorrectionSpecimen.
  ///
  /// In sw, this message translates to:
  /// **'Tatizo la sampuli'**
  String get dxCorrectionSpecimen;

  /// No description provided for @dxCorrectionReview.
  ///
  /// In sw, this message translates to:
  /// **'Mapitio zaidi'**
  String get dxCorrectionReview;

  /// No description provided for @dxCorrectionImages.
  ///
  /// In sw, this message translates to:
  /// **'Picha si sahihi'**
  String get dxCorrectionImages;

  /// No description provided for @dxCorrectionNew.
  ///
  /// In sw, this message translates to:
  /// **'Taarifa mpya'**
  String get dxCorrectionNew;

  /// No description provided for @dxAuthorise.
  ///
  /// In sw, this message translates to:
  /// **'Idhinisha'**
  String get dxAuthorise;

  /// No description provided for @dxAuthoriseBody.
  ///
  /// In sw, this message translates to:
  /// **'Je, ni majibu ya hatari? Majibu ya hatari hayaonyeshwi kwa mgonjwa hadi daktari ayaone.'**
  String get dxAuthoriseBody;

  /// No description provided for @dxAuthoriseCritical.
  ///
  /// In sw, this message translates to:
  /// **'Ni ya hatari'**
  String get dxAuthoriseCritical;

  /// No description provided for @dxAuthoriseNormal.
  ///
  /// In sw, this message translates to:
  /// **'Si ya hatari'**
  String get dxAuthoriseNormal;

  /// No description provided for @dxSchedule.
  ///
  /// In sw, this message translates to:
  /// **'Panga muda'**
  String get dxSchedule;

  /// No description provided for @dxPerformed.
  ///
  /// In sw, this message translates to:
  /// **'Andika kimefanyika'**
  String get dxPerformed;

  /// No description provided for @dxSafetyBody.
  ///
  /// In sw, this message translates to:
  /// **'Thibitisha tu kama uchunguzi wa usalama ulifanyika kwa mgonjwa huyu kabla ya kipimo.'**
  String get dxSafetyBody;

  /// No description provided for @dxSafetyConfirm.
  ///
  /// In sw, this message translates to:
  /// **'Uchunguzi ulifanyika'**
  String get dxSafetyConfirm;

  /// No description provided for @dxWriteReport.
  ///
  /// In sw, this message translates to:
  /// **'Andika ripoti'**
  String get dxWriteReport;

  /// No description provided for @dxReplaceReport.
  ///
  /// In sw, this message translates to:
  /// **'Badilisha ripoti'**
  String get dxReplaceReport;

  /// No description provided for @dxStudyId.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya picha'**
  String get dxStudyId;

  /// No description provided for @dxStudyInvalid.
  ///
  /// In sw, this message translates to:
  /// **'Namba ya picha: tumia herufi, tarakimu, nukta, _ au -'**
  String get dxStudyInvalid;

  /// No description provided for @dxReportRequired.
  ///
  /// In sw, this message translates to:
  /// **'Andika kilichoonekana na hitimisho'**
  String get dxReportRequired;

  /// No description provided for @dxReportRefused.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti haikukubaliwa. Aliyeomba kipimo hawezi kuandika ripoti yake.'**
  String get dxReportRefused;

  /// No description provided for @dxSign.
  ///
  /// In sw, this message translates to:
  /// **'Saini ripoti'**
  String get dxSign;

  /// No description provided for @dxSignBody.
  ///
  /// In sw, this message translates to:
  /// **'Kusaini kunatoa ripoti. Je, ni ya hatari? Ripoti ya hatari haionyeshwi kwa mgonjwa hadi daktari aione.'**
  String get dxSignBody;

  /// No description provided for @dxSignCritical.
  ///
  /// In sw, this message translates to:
  /// **'Saini kama ya hatari'**
  String get dxSignCritical;

  /// No description provided for @dxSignNormal.
  ///
  /// In sw, this message translates to:
  /// **'Saini, si ya hatari'**
  String get dxSignNormal;

  /// No description provided for @ntfLabResultReady.
  ///
  /// In sw, this message translates to:
  /// **'Majibu ya maabara yako tayari'**
  String get ntfLabResultReady;

  /// No description provided for @ntfLabResultCritical.
  ///
  /// In sw, this message translates to:
  /// **'Majibu ya hatari ya maabara: thibitisha'**
  String get ntfLabResultCritical;

  /// No description provided for @ntfLabCriticalUnacknowledged.
  ///
  /// In sw, this message translates to:
  /// **'Majibu ya hatari hayajathibitishwa: mpigie daktari'**
  String get ntfLabCriticalUnacknowledged;

  /// No description provided for @ntfImagingResultReady.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti ya picha iko tayari'**
  String get ntfImagingResultReady;

  /// No description provided for @ntfImagingResultCritical.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti ya hatari ya picha: thibitisha'**
  String get ntfImagingResultCritical;

  /// No description provided for @ntfImagingCriticalUnacknowledged.
  ///
  /// In sw, this message translates to:
  /// **'Ripoti ya hatari haijathibitishwa: mpigie daktari'**
  String get ntfImagingCriticalUnacknowledged;

  /// No description provided for @dxCriticalTitle.
  ///
  /// In sw, this message translates to:
  /// **'Majibu ya hatari'**
  String get dxCriticalTitle;

  /// No description provided for @dxCriticalHint.
  ///
  /// In sw, this message translates to:
  /// **'Yanasubiri uthibitishe'**
  String get dxCriticalHint;

  /// No description provided for @dxNoCritical.
  ///
  /// In sw, this message translates to:
  /// **'Hakuna kinachosubiri'**
  String get dxNoCritical;

  /// No description provided for @dxNotAcknowledged.
  ///
  /// In sw, this message translates to:
  /// **'Bado haijathibitishwa'**
  String get dxNotAcknowledged;

  /// No description provided for @ntfOpenFromVisit.
  ///
  /// In sw, this message translates to:
  /// **'Fungua ziara ili kusoma'**
  String get ntfOpenFromVisit;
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
