// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swahili (`sw`).
class AppLocalizationsSw extends AppLocalizations {
  AppLocalizationsSw([String locale = 'sw']) : super(locale);

  @override
  String get appName => 'Afya Hub';

  @override
  String get languageToggle => 'Lugha';

  @override
  String get retry => 'Jaribu tena';

  @override
  String get close => 'Funga';

  @override
  String get cancel => 'Ghairi';

  @override
  String get confirm => 'Thibitisha';

  @override
  String get save => 'Hifadhi';

  @override
  String get back => 'Rudi';

  @override
  String get next => 'Endelea';

  @override
  String get done => 'Imekamilika';

  @override
  String get yes => 'Ndiyo';

  @override
  String get no => 'Hapana';

  @override
  String get loading => 'Inapakia…';

  @override
  String get emptyGenericTitle => 'Hakuna cha kuonyesha';

  @override
  String get errNetwork =>
      'Hatuwezi kufikia huduma sasa. Angalia mtandao wako kisha ujaribu tena.';

  @override
  String get errTimeout => 'Jibu limechelewa. Tafadhali jaribu tena.';

  @override
  String get errUnauthorized => 'Kipindi chako kimeisha. Tafadhali ingia tena.';

  @override
  String get errForbidden => 'Huna ruhusa ya kufanya hili.';

  @override
  String get errNotFound => 'Hatukupata ulichotafuta. Huenda kimeondolewa.';

  @override
  String get errConflict =>
      'Hili haliwezi kufanyika kwa hali ilivyo sasa. Pakia upya kisha ujaribu tena.';

  @override
  String get errInvalid =>
      'Baadhi ya taarifa si sahihi. Zikague kisha ujaribu tena.';

  @override
  String get errRule =>
      'Ombi hili halikidhi masharti. Zikague taarifa ulizoweka.';

  @override
  String errRateLimited(String seconds) {
    return 'Maombi ni mengi mno. Subiri sekunde $seconds kisha ujaribu tena.';
  }

  @override
  String get errRateLimitedShort =>
      'Maombi ni mengi mno. Subiri kidogo kisha ujaribu tena.';

  @override
  String get errServer => 'Kuna hitilafu upande wetu. Jaribu tena baadaye.';

  @override
  String errServerRef(String reference) {
    return 'Kuna hitilafu upande wetu. Ukiwasiliana na msaada, taja kumbukumbu $reference.';
  }

  @override
  String get errUnexpected =>
      'Tumepokea jibu lisilotarajiwa. Jaribu tena baadaye.';

  @override
  String get errNotConfigured =>
      'Programu hii haijawekewa anwani ya huduma. Wasiliana na msimamizi.';

  @override
  String get errCancelled => 'Uingiaji ulighairiwa.';

  @override
  String get notAvailableTitle => 'Bado haipatikani';

  @override
  String get notAvailableBody =>
      'Huduma hii bado haijaunganishwa. Skrini hii inaonyesha mpangilio wake pekee; hakuna taarifa inayotumwa wala kupokelewa.';

  @override
  String get skeletonNote => 'Mfano wa mpangilio';

  @override
  String get familyConsultation => 'Ushauri wa daktari';

  @override
  String get familyNursing => 'Huduma za uuguzi';

  @override
  String get familyPhysiotherapy => 'Tiba ya mazoezi';

  @override
  String get familyPharmacy => 'Duka la dawa';

  @override
  String get familyLaboratory => 'Maabara';

  @override
  String get familyRadiology => 'Picha za kitabibu';

  @override
  String get modeFacility => 'Kituoni';

  @override
  String get modeHomeVisit => 'Ziara ya nyumbani';

  @override
  String get modeTeleConsult => 'Kwa simu au video';

  @override
  String get equipmentProvider => 'Mtoa huduma analeta vifaa';

  @override
  String get equipmentPatient => 'Wewe unatoa vifaa';

  @override
  String get equipmentFacility => 'Kituo kinatoa vifaa';

  @override
  String get profMedicalPractitioner => 'Daktari';

  @override
  String get profDentist => 'Daktari wa meno';

  @override
  String get profNurse => 'Muuguzi';

  @override
  String get profMidwife => 'Mkunga';

  @override
  String get profPharmacist => 'Mfamasia';

  @override
  String get profLabPractitioner => 'Mtaalamu wa maabara';

  @override
  String get profLabTechnician => 'Fundi sanifu wa maabara';

  @override
  String get profRadiographer => 'Mpiga picha za kitabibu';

  @override
  String get profPhysiotherapist => 'Mtaalamu wa tiba ya mazoezi';

  @override
  String get jurisdictionMainland => 'Tanzania Bara';

  @override
  String get jurisdictionZanzibar => 'Zanzibar';

  @override
  String get facilityHospital => 'Hospitali';

  @override
  String get facilityClinic => 'Kliniki';

  @override
  String get facilityDispensary => 'Zahanati';

  @override
  String get facilityPharmacy => 'Duka la dawa';

  @override
  String get facilityLaboratory => 'Maabara';

  @override
  String get facilityDiagnostic => 'Kituo cha uchunguzi';

  @override
  String get facilityStatusSubmitted => 'Inasubiri uhakiki';

  @override
  String get facilityStatusVerified => 'Imehakikiwa';

  @override
  String get facilityStatusRejected => 'Imekataliwa';

  @override
  String get facilityStatusSuspended => 'Imesimamishwa';

  @override
  String get proStatusSubmitted => 'Uhakiki unasubiriwa';

  @override
  String get proStatusInfoRequested => 'Taarifa zaidi zinahitajika';

  @override
  String get proStatusVerified => 'Imehakikiwa na jukwaa';

  @override
  String get proStatusRejected => 'Haistahili kuhifadhiwa miadi';

  @override
  String get proStatusSuspended => 'Imesimamishwa';

  @override
  String get apptPending => 'Inasubiri mtoa huduma';

  @override
  String get apptConfirmed => 'Imethibitishwa';

  @override
  String get apptCheckedIn => 'Umesajiliwa kuwasili';

  @override
  String get apptRescheduleRequested => 'Mtoa huduma ameomba muda mwingine';

  @override
  String get apptCompleted => 'Imekamilika';

  @override
  String get apptNoShow => 'Hukuhudhuria';

  @override
  String get apptCancelled => 'Imeghairiwa';

  @override
  String get apptExpired => 'Muda umeisha';

  @override
  String get reasonPatientRequest => 'Uliiomba kughairi';

  @override
  String get reasonLateCancel => 'Ulighairi chini ya dakika 120 kabla ya muda';

  @override
  String get reasonPatientReschedule => 'Ilihamishiwa muda mwingine';

  @override
  String get reasonProviderRequest => 'Mtoa huduma ameghairi';

  @override
  String get reasonProviderDeclined => 'Mtoa huduma amekataa ombi';

  @override
  String get reasonNoResponse => 'Mtoa huduma hakujibu kwa wakati';

  @override
  String get notifRequested => 'Ombi la miadi limetumwa';

  @override
  String get notifConfirmed => 'Miadi imethibitishwa';

  @override
  String get notifDeclined => 'Ombi la miadi limekataliwa';

  @override
  String get notifCancelled => 'Miadi imeghairiwa';

  @override
  String get notifExpired => 'Ombi la miadi limeisha muda';

  @override
  String get notifRescheduleRequested => 'Unaombwa kuchagua muda mwingine';

  @override
  String get notifRescheduled => 'Miadi imehamishwa';

  @override
  String get notifCheckedIn => 'Mgonjwa amesajiliwa kuwasili';

  @override
  String get notifReminder => 'Ukumbusho wa miadi';

  @override
  String get notifUnknown => 'Taarifa mpya kuhusu miadi';

  @override
  String get recordNote => 'Maelezo';

  @override
  String get recordAssessment => 'Tathmini';

  @override
  String get recordAdvice => 'Ushauri';

  @override
  String get recordReferral => 'Rufaa';

  @override
  String get recordFollowUp => 'Ufuatiliaji';

  @override
  String get outcomePerformed => 'Imefanyika';

  @override
  String get outcomeDeclined => 'Haikufanyika';

  @override
  String get outcomeEscalated => 'Imepelekwa juu';

  @override
  String get encounterInProgress => 'Inaendelea';

  @override
  String get encounterCompleted => 'Imekamilika';

  @override
  String get relChild => 'Mtoto';

  @override
  String get relWard => 'Mtoto chini ya uangalizi';

  @override
  String get consentNotifications => 'Arifa za miadi';

  @override
  String get consentServiceImprovement => 'Kuboresha huduma';

  @override
  String get consentGranted => 'Imeruhusiwa';

  @override
  String get consentWithdrawn => 'Imeondolewa';

  @override
  String get consentNotSet => 'Haijajibiwa';

  @override
  String get kindEquipment => 'Kifaa';

  @override
  String get kindConsumable => 'Kitumizi';

  @override
  String get kindMedication => 'Dawa';

  @override
  String get responsibleProvider => 'Mtoa huduma';

  @override
  String get responsiblePatient => 'Mgonjwa';

  @override
  String get responsibleFacility => 'Kituo';

  @override
  String get welcomeTitle => 'Afya yako ni kipaumbele chetu';

  @override
  String get welcomeBody =>
      'Weka miadi, tafuta huduma za afya karibu nawe na ufuatilie ziara zako mahali pamoja.';

  @override
  String get getStarted => 'Anza';

  @override
  String get learnMore => 'Jifunze zaidi';

  @override
  String get emergencyHelp => 'Msaada wa dharura';

  @override
  String get signInTitle => 'Karibu tena';

  @override
  String get signInSubtitle => 'Ingia ili uendelee';

  @override
  String get signInButton => 'Ingia';

  @override
  String get signInExplain =>
      'Wataalamu na wafanyakazi wanaingia kwenye ukurasa salama wa mtoa huduma wa utambulisho. Programu hii haioni nenosiri lako.';

  @override
  String get signInFailed => 'Hatukuweza kukuingiza. Jaribu tena.';

  @override
  String get onboardTitle1 => 'Tafuta huduma karibu nawe';

  @override
  String get onboardBody1 =>
      'Tafuta wataalamu na vituo vilivyohakikiwa karibu na mahali ulipo.';

  @override
  String get onboardTitle2 => 'Weka na simamia miadi';

  @override
  String get onboardBody2 =>
      'Chagua muda, omba miadi, ihamishe au ighairi wakati wowote kabla ya kuanza.';

  @override
  String get onboardTitle3 => 'Rekodi za ziara zako ni siri yako';

  @override
  String get onboardBody3 =>
      'Ni wewe na mtaalamu wako tu mnaoweza kuona rekodi za ziara; kila ufikiaji unarekodiwa.';

  @override
  String get start => 'Anza';

  @override
  String get skip => 'Ruka';

  @override
  String get roleTitle => 'Karibu Afya Hub';

  @override
  String get roleSubtitle => 'Chagua jinsi unavyotaka kuendelea.';

  @override
  String get roleAsPatient => 'Nijisajili kama mgonjwa';

  @override
  String get roleAsPatientHint => 'Weka miadi na uone rekodi zako za ziara.';

  @override
  String get roleAsProfessional => 'Mimi ni mtaalamu wa afya';

  @override
  String get roleAsProfessionalHint => 'Tuma ombi la uhakiki wa usajili wako.';

  @override
  String get roleAsFacility => 'Sajili kituo cha afya';

  @override
  String get roleAsFacilityHint => 'Tuma ombi la uhakiki wa kituo chako.';

  @override
  String get signOut => 'Toka';

  @override
  String get gateLoadFailed => 'Hatukuweza kupakia akaunti yako.';

  @override
  String get emergencyTitle => 'Msaada wa dharura';

  @override
  String get emergencyPending =>
      'Maneno haya bado yanasubiri idhini ya wataalamu wa kliniki.';

  @override
  String emergencyNumber(String number) {
    return 'Namba ya dharura: $number';
  }

  @override
  String get emergencyOfflineFallback =>
      'Ikiwa hali ni ya hatari, nenda kituo cha afya kilicho karibu nawe mara moja.';

  @override
  String get registerPatientTitle => 'Jisajili kama mgonjwa';

  @override
  String get registerPatientIntro =>
      'Tunahitaji taarifa chache ili kuunda rekodi yako ya mgonjwa na Namba yako ya Mgonjwa.';

  @override
  String get fieldLegalName => 'Jina kamili';

  @override
  String get fieldDateOfBirth => 'Tarehe ya kuzaliwa';

  @override
  String get fieldPhone => 'Namba ya simu';

  @override
  String get fieldLanguage => 'Lugha';

  @override
  String get languageSwahili => 'Kiswahili';

  @override
  String get languageEnglish => 'Kiingereza';

  @override
  String get invalidName =>
      'Weka jina sahihi (herufi, nafasi, nukta, kistari au kikomo).';

  @override
  String get invalidBirthDate => 'Weka tarehe ya kuzaliwa iliyo sahihi.';

  @override
  String get invalidPhone =>
      'Weka namba ya simu kama 0712 345 678. Kwa nchi nyingine, anza na + na msimbo wa nchi.';

  @override
  String get invalidLength => 'Urefu wa maandishi si sahihi.';

  @override
  String get registerPatientPrivacyExplain =>
      'Jina, tarehe ya kuzaliwa na simu yako huhifadhiwa kwa usimbaji fiche na wewe pekee ndiye unayeweza kuviona.';

  @override
  String acceptPrivacyNotice(String version) {
    return 'Nakubali taarifa ya faragha (toleo $version)';
  }

  @override
  String get mustAcceptPrivacy =>
      'Lazima ukubali taarifa ya faragha ili uendelee.';

  @override
  String get registerPatientSubmit => 'Jisajili';

  @override
  String get registerPatientAlready => 'Tayari umesajiliwa kama mgonjwa.';

  @override
  String get registerPatientRule =>
      'Toleo la taarifa ya faragha halilingani na lile linalotumika. Sasisha programu kisha ujaribu tena.';

  @override
  String get professionalTitle => 'Tuma ombi kama mtaalamu';

  @override
  String get professionalStep1 => 'Hatua ya 1: namba ya usajili';

  @override
  String get professionalStep2 => 'Hatua ya 2: taarifa zako';

  @override
  String get professionalIntro =>
      'Seva yetu ndiyo inayoangalia usajili wako; programu haiwasiliani na mamlaka ya usajili.';

  @override
  String get professionalLookupDone =>
      'Namba imepokelewa. Mtu atahakiki usajili wako kwa mkono; hakuna kinachothibitishwa kiotomatiki bado.';

  @override
  String get fieldProfession => 'Taaluma';

  @override
  String get fieldJurisdiction => 'Eneo la usajili';

  @override
  String get fieldRegistrationNumber => 'Namba ya usajili';

  @override
  String get invalidRegistrationNumber =>
      'Namba ina herufi 3 hadi 30: herufi, tarakimu, / . _ au -.';

  @override
  String get registrationNumberPrivacy =>
      'Namba yako haionyeshwi kamili baadaye; ni tarakimu tatu za mwisho tu.';

  @override
  String get fieldDisplayName => 'Jina la kuonyeshwa kwa wagonjwa';

  @override
  String get fieldQualification => 'Muhtasari wa sifa zako (si lazima)';

  @override
  String get professionalCheckNumber => 'Wasilisha namba';

  @override
  String get professionalSubmit => 'Tuma ombi';

  @override
  String get professionalLookupExpired =>
      'Ukaguzi wa namba umeisha muda au umetumika. Anza tena.';

  @override
  String get professionalAlreadyApplied => 'Tayari umetuma ombi.';

  @override
  String get proStatusTitle => 'Hali ya ombi lako';

  @override
  String get proNoApplicationTitle => 'Hujatuma ombi la utaalamu';

  @override
  String get proExplainSubmitted =>
      'Ombi lako limepokelewa na linasubiri mhakiki. Utaarifiwa likishaamuliwa.';

  @override
  String get proExplainInfo =>
      'Mhakiki anahitaji taarifa zaidi. Ongeza maelezo hapa chini kisha utume tena.';

  @override
  String get proExplainVerified =>
      'Usajili wako umehakikiwa. Unaweza kutumia eneo la mtoa huduma.';

  @override
  String get proExplainNotBookable =>
      'Umehakikiwa, lakini leseni yako haiko tena kwenye muda. Huwezi kupokea miadi hadi isasishwe.';

  @override
  String get proExplainRejected => 'Ombi lako halikukubaliwa.';

  @override
  String get proExplainSuspended => 'Akaunti yako ya mtaalamu imesimamishwa.';

  @override
  String get proResubmit => 'Tuma tena';

  @override
  String get facilityRegisterTitle => 'Sajili kituo';

  @override
  String get facilityRegisterIntro =>
      'Wewe utakuwa mmiliki wa kituo. Kituo hakiwezi kupokea miadi hadi mhakiki akihakiki.';

  @override
  String get fieldTradingName => 'Jina la biashara (si lazima)';

  @override
  String get fieldFacilityType => 'Aina ya kituo';

  @override
  String get fieldHfr => 'Namba ya Msajili wa Vituo vya Afya (si lazima)';

  @override
  String get fieldAddress => 'Anwani';

  @override
  String get fieldLatitude => 'Latitudo';

  @override
  String get fieldLongitude => 'Longitudo';

  @override
  String get invalidCoordinates => 'Mahali lazima liwe ndani ya Tanzania.';

  @override
  String get useMyLocation => 'Tumia mahali nilipo';

  @override
  String get locationUnavailable =>
      'Hatukuweza kupata mahali ulipo. Ruhusu eneo kwenye mipangilio au weka kwa mkono.';

  @override
  String get facilityLicenceSection => 'Leseni';

  @override
  String get fieldLicenceAuthority => 'Mamlaka iliyotoa leseni';

  @override
  String get fieldLicenceType => 'Aina ya leseni';

  @override
  String get fieldLicenceNumber => 'Namba ya leseni';

  @override
  String get fieldLicenceValidTo => 'Leseni inaisha tarehe';

  @override
  String get invalidLicenceDate => 'Tarehe lazima iwe ya baadaye.';

  @override
  String get facilitySubmit => 'Tuma kituo kihakikiwe';

  @override
  String get facilitySubmitted => 'Kituo kimetumwa kuhakikiwa.';

  @override
  String get facilityConflict =>
      'Kituo hiki kimesajiliwa tayari au una maombi mengi yanayosubiri.';

  @override
  String get myFacilitiesTitle => 'Vituo vyangu';

  @override
  String get myFacilitiesEmptyTitle => 'Huna kituo';

  @override
  String get myFacilitiesEmptyBody =>
      'Vituo unavyomiliki au unavyofanyia kazi vitaonekana hapa.';

  @override
  String get checkInTitle => 'Kusajili wagonjwa wanaowasili';

  @override
  String get checkInEmptyTitle => 'Hakuna miadi kwa sasa';

  @override
  String get checkInEmptyBody =>
      'Miadi ya saa 6 zilizopita hadi saa 24 zijazo itaonekana hapa.';

  @override
  String get checkInAction => 'Msajili amewasili';

  @override
  String get checkInDone => 'Mgonjwa amesajiliwa kuwasili.';

  @override
  String get checkInNotNow =>
      'Kusajili kunawezekana kuanzia dakika 60 kabla ya muda hadi miadi iishe.';

  @override
  String patientReference(String id) {
    return 'Namba ya mgonjwa: $id';
  }

  @override
  String get tabHome => 'Nyumbani';

  @override
  String get tabAppointments => 'Miadi';

  @override
  String get tabFind => 'Tafuta';

  @override
  String get tabNotifications => 'Taarifa';

  @override
  String get tabProfile => 'Wasifu';

  @override
  String get tabConsultations => 'Mashauriano';

  @override
  String get tabProcedures => 'Huduma za uuguzi';

  @override
  String get switchToProviderArea => 'Nenda eneo la mtoa huduma';

  @override
  String get switchToPatientArea => 'Nenda eneo la mgonjwa';

  @override
  String get viewAll => 'Tazama zote';

  @override
  String get accept => 'Kubali';

  @override
  String get decline => 'Kataa';

  @override
  String get copy => 'Nakili';

  @override
  String get copied => 'Imenakiliwa';

  @override
  String get continueLabel => 'Endelea';

  @override
  String get soon => 'Hivi karibuni';

  @override
  String get unread => 'Haijasomwa';

  @override
  String get homeGreeting => 'Habari';

  @override
  String get homeQuestion => 'Unahitaji msaada gani leo?';

  @override
  String get actionFindProvider => 'Tafuta daktari';

  @override
  String get actionAppointments => 'Miadi yangu';

  @override
  String get actionNursing => 'Huduma za uuguzi';

  @override
  String get actionEmergency => 'Dharura';

  @override
  String get actionVisits => 'Historia ya ziara';

  @override
  String get homeNextAppointment => 'Miadi ijayo';

  @override
  String get homeNoAppointment => 'Huna miadi inayokuja.';

  @override
  String get homeLoadFailed => 'Hatukuweza kupakia miadi yako.';

  @override
  String get patientIdLabel => 'Namba ya Mgonjwa';

  @override
  String get labelDate => 'Tarehe';

  @override
  String get labelTime => 'Saa';

  @override
  String get labelWhen => 'Lini';

  @override
  String get labelService => 'Huduma';

  @override
  String get labelFacility => 'Kituo';

  @override
  String get labelAddress => 'Anwani';

  @override
  String get labelVisitAddress => 'Anwani ya ziara';

  @override
  String get labelEquipment => 'Vifaa';

  @override
  String get labelPatientRef => 'Namba ya mgonjwa';

  @override
  String get labelReason => 'Sababu';

  @override
  String get labelDistance => 'Umbali';

  @override
  String get notificationsTitle => 'Taarifa';

  @override
  String get notificationsEmptyTitle => 'Hakuna arifa';

  @override
  String get notificationsEmptyBody =>
      'Taarifa kuhusu miadi yako zitaonekana hapa.';

  @override
  String get markAllRead => 'Weka zote zimesomwa';

  @override
  String get profileTitle => 'Wasifu';

  @override
  String get identityTitle => 'Taarifa zangu binafsi';

  @override
  String get identityHint =>
      'Jina, tarehe ya kuzaliwa na simu. Kila kuangalia kunarekodiwa.';

  @override
  String get settingsSection => 'Mipangilio';

  @override
  String get professionalSection => 'Mtaalamu na vituo';

  @override
  String get signOutTitle => 'Toka kwenye akaunti?';

  @override
  String get signOutBody => 'Utahitaji kuingia tena ili kuendelea.';

  @override
  String get dependantsTitle => 'Wategemezi';

  @override
  String get dependantsEmptyTitle => 'Hakuna wategemezi';

  @override
  String get dependantsEmptyBody =>
      'Ongeza mtoto au mtu unayemhudumia ili uweze kumwekea miadi.';

  @override
  String get dependantAdd => 'Ongeza mtegemezi';

  @override
  String get dependantAddIntro =>
      'Unaweza kuongeza mtoto aliye chini ya miaka 18. Jina na tarehe ya kuzaliwa huhifadhiwa kwa usimbaji fiche.';

  @override
  String get dependantAddSubmit => 'Ongeza';

  @override
  String get fieldDependantName => 'Jina kamili la mtegemezi';

  @override
  String get fieldRelationship => 'Uhusiano';

  @override
  String get invalidDependantBirthDate =>
      'Tarehe lazima iwe ya zamani na mtoto awe chini ya miaka 18.';

  @override
  String dependantValidUntil(String date) {
    return 'Inatumika hadi $date';
  }

  @override
  String get dependantInForce => 'Inatumika';

  @override
  String get dependantExpired => 'Imeisha';

  @override
  String get dependantRemoveTitle => 'Ondoa mtegemezi?';

  @override
  String get dependantRemoveBody =>
      'Hutaweza tena kuweka miadi kwa niaba yake. Miadi iliyopo haifutwi.';

  @override
  String get dependantRemoveYes => 'Ondoa';

  @override
  String get dependantConflict => 'Mtegemezi huyu ameshaongezwa.';

  @override
  String get dependantRule => 'Taarifa hazikubaliwi. Angalia umri na uhusiano.';

  @override
  String get consentsTitle => 'Faragha na ridhaa';

  @override
  String get consentsIntro =>
      'Chagua unachoruhusu. Unaweza kubadilisha wakati wowote; historia huhifadhiwa.';

  @override
  String get recordsSection => 'Kumbukumbu za matibabu';

  @override
  String get recordsEmpty => 'Hakuna kumbukumbu bado.';

  @override
  String get proceduresSection => 'Taratibu za uuguzi';

  @override
  String get proceduresEmpty => 'Hakuna taratibu zilizorekodiwa.';

  @override
  String get recordAmends => 'Inasahihisha';

  @override
  String signedBy(String name, String when) {
    return 'Imetiwa saini na $name, $when';
  }

  @override
  String minutes(String count) {
    return 'Dakika $count';
  }

  @override
  String get findTitle => 'Tafuta huduma';

  @override
  String get tabProviders => 'Watoa huduma';

  @override
  String get tabFacilities => 'Vituo';

  @override
  String get choosePlace => 'Chagua mahali';

  @override
  String get choosePlaceTitle => 'Tafuta karibu na wapi?';

  @override
  String get locationPrivacy =>
      'Mahali ulipo hutumika kwa utafutaji huu tu. Hakihifadhiwi wala hakitumwi mahali pengine.';

  @override
  String get myLocation => 'Mahali nilipo';

  @override
  String get orPickCity => 'Au chagua jiji';

  @override
  String get locationDenied =>
      'Ruhusa ya mahali imekataliwa. Chagua jiji, au ruhusu mahali kwenye mipangilio ya simu.';

  @override
  String get locationOff =>
      'Huduma ya mahali imezimwa kwenye simu. Iwashe au chagua jiji.';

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
  String get filtersTitle => 'Vichujio';

  @override
  String get filterService => 'Huduma';

  @override
  String get filterMode => 'Njia ya huduma';

  @override
  String get filterProfession => 'Taaluma';

  @override
  String get filterRadius => 'Umbali wa kuanzia';

  @override
  String get filterOpenNow => 'Zilizo wazi sasa';

  @override
  String get filterAny => 'Yoyote';

  @override
  String get filtersReset => 'Futa vichujio';

  @override
  String get filtersApply => 'Tumia';

  @override
  String get searchFacilityHint =>
      'Tafuta kwa jina la kituo (herufi 3 au zaidi)';

  @override
  String get noResultsTitle => 'Hakuna matokeo';

  @override
  String noResultsBody(String km) {
    return 'Hatukupata chochote ndani ya km $km. Jaribu kuondoa vichujio au chagua mahali pengine.';
  }

  @override
  String searchWidened(String km) {
    return 'Hakuna matokeo karibu zaidi, kwa hiyo tumetafuta hadi km $km.';
  }

  @override
  String get openNow => 'Wazi sasa';

  @override
  String get closedNow => 'Imefungwa';

  @override
  String get facilityDetailTitle => 'Kituo';

  @override
  String get facilityServices => 'Huduma zinazotolewa';

  @override
  String get facilityNoServices => 'Kituo hakijaorodhesha huduma.';

  @override
  String get facilityClaimsNote =>
      'Huduma zimeorodheshwa na kituo chenyewe. Ili kuweka miadi, chagua mtoa huduma.';

  @override
  String get providerProfileTitle => 'Mtoa huduma';

  @override
  String get verifiedProfessional => 'Usajili umehakikiwa';

  @override
  String get providerWorksAt => 'Anafanya kazi';

  @override
  String get bookAppointment => 'Panga miadi';

  @override
  String get bookingTitle => 'Weka miadi';

  @override
  String get availableTimes => 'Saa zilizo wazi';

  @override
  String get noSlotsTitle => 'Hakuna nafasi wazi';

  @override
  String get noSlotsBody =>
      'Mtoa huduma huyu hana nafasi wazi siku 14 zijazo. Jaribu tena baadaye.';

  @override
  String get bookingFor => 'Miadi ni ya nani?';

  @override
  String get bookingForMyself => 'Mimi mwenyewe';

  @override
  String get homeVisitNotice =>
      'Huduma hii inatolewa nyumbani kwako. Anwani yako itaonekana kwa mtoa huduma pekee na hufutwa baada ya ziara.';

  @override
  String get fieldVisitAddress => 'Anwani ya ziara';

  @override
  String get visitAddressHelp =>
      'Herufi 10 hadi 200: mtaa, jengo, alama muhimu.';

  @override
  String get invalidVisitAddress => 'Anwani iwe na herufi 10 hadi 200.';

  @override
  String equipmentAcknowledge(String equipment) {
    return 'Nimeelewa kuhusu vifaa: $equipment';
  }

  @override
  String get mustAcknowledgeEquipment =>
      'Thibitisha kwamba umeelewa kuhusu vifaa kabla ya kuendelea.';

  @override
  String get bookingNoPayment =>
      'Malipo hayajaunganishwa bado. Hakuna kinachotozwa unapoweka miadi.';

  @override
  String get bookingConfirm => 'Tuma ombi la miadi';

  @override
  String get slotTaken =>
      'Nafasi hii imechukuliwa na mtu mwingine. Chagua saa nyingine.';

  @override
  String get bookingRule =>
      'Miadi hii haiwezi kuwekwa. Angalia mtegemezi, anwani au muda.';

  @override
  String get bookedTitle => 'Ombi limetumwa';

  @override
  String get bookedHeadline => 'Ombi lako limetumwa';

  @override
  String get bookedExplain =>
      'Miadi inathibitishwa mtoa huduma anapokubali. Ana saa 12 kujibu; usipojibiwa, nafasi inarudi wazi na utaarifiwa.';

  @override
  String get viewAppointment => 'Tazama miadi';

  @override
  String get backToHome => 'Rudi nyumbani';

  @override
  String get myAppointmentsTitle => 'Miadi yangu';

  @override
  String get providerAppointmentsTitle => 'Miadi niliyopangiwa';

  @override
  String get tabUpcoming => 'Ijayo';

  @override
  String get tabPast => 'Iliyopita';

  @override
  String get tabCancelled => 'Iliyoghairiwa';

  @override
  String get noAppointmentsTitle => 'Hakuna miadi';

  @override
  String get noAppointmentsBody => 'Miadi itaonekana hapa.';

  @override
  String get appointmentDetailsTitle => 'Maelezo ya miadi';

  @override
  String get waitingForProvider =>
      'Inasubiri mtoa huduma akubali. Ana saa 12 kujibu.';

  @override
  String get rescheduledNote => 'Miadi hii ilihamishwa kutoka miadi ya awali.';

  @override
  String get cancelAppointmentTitle => 'Ghairi miadi';

  @override
  String get cancelAppointmentBody =>
      'Nafasi itarudi wazi na mtoa huduma ataarifiwa.';

  @override
  String get cancelLateWarning =>
      'Miadi inaanza chini ya dakika 120. Kughairi sasa kunarekodiwa kama kuchelewa. Hakuna faini kwa sasa.';

  @override
  String get cancelAppointmentYes => 'Ghairi miadi';

  @override
  String get reschedule => 'Hamisha miadi';

  @override
  String get checkInByStaff =>
      'Ukifika kituoni, wafanyakazi wa kituo watakusajili. Huwezi kujisajili mwenyewe kwenye programu.';

  @override
  String get rescheduleTitle => 'Hamisha miadi';

  @override
  String rescheduleCurrent(String when) {
    return 'Sasa: $when';
  }

  @override
  String get rescheduleExplain =>
      'Miadi ya sasa itaghairiwa na ombi jipya litatumwa kwa mtoa huduma yuleyule akubali.';

  @override
  String get rescheduleConfirm => 'Hamisha';

  @override
  String get rescheduleRule =>
      'Miadi hii haiwezi kuhamishwa. Huenda imeshaanza au nafasi si ya mtoa huduma huyu.';

  @override
  String get declineTitle => 'Kataa ombi?';

  @override
  String get declineBody => 'Mgonjwa ataarifiwa na nafasi itarudi wazi.';

  @override
  String get declineYes => 'Kataa';

  @override
  String get decisionConflict =>
      'Ombi hili limeshaamuliwa au muda wake umeisha.';

  @override
  String get decisionRule =>
      'Huwezi kukubali sasa. Angalia hali ya usajili wako.';

  @override
  String get startConsultation => 'Anza mashauriano';

  @override
  String get resumeConsultation => 'Endelea na mashauriano';

  @override
  String get askToReschedule => 'Omba miadi ihamishwe';

  @override
  String get markNoShow => 'Mgonjwa hakufika';

  @override
  String get outcomeConflict =>
      'Matokeo hayawezi kurekodiwa kwa miadi hii sasa.';

  @override
  String get encounterStartConflict => 'Mashauriano ya miadi hii yameshaanza.';

  @override
  String get encounterStartRule =>
      'Mashauriano hayawezi kuanza sasa. Miadi lazima iwe imekubaliwa.';

  @override
  String get visitHistoryTitle => 'Historia ya ziara';

  @override
  String get visitHistoryHint => 'Mashauriano uliyoyapata na kumbukumbu zake.';

  @override
  String get visitDetailTitle => 'Maelezo ya ziara';

  @override
  String get visitsEmptyTitle => 'Hakuna ziara';

  @override
  String get visitsEmptyBody =>
      'Mashauriano yaliyokamilika au yanayoendelea yataonekana hapa.';

  @override
  String get providerConsultationsTitle => 'Mashauriano yangu';

  @override
  String get consultationTitle => 'Mashauriano';

  @override
  String get recordWrite => 'Andika kumbukumbu';

  @override
  String get recordAmend => 'Sahihisha';

  @override
  String get recordSign => 'Weka saini';

  @override
  String get recordSignedWarning =>
      'Kumbukumbu iliyotiwa saini haibadilishwi wala kufutwa. Kosa hurekebishwa kwa kumbukumbu mpya inayoisahihisha.';

  @override
  String get fieldRecordType => 'Aina ya kumbukumbu';

  @override
  String get fieldRecordBody => 'Maelezo (maandishi matupu)';

  @override
  String get recordBodyInvalid => 'Andika maelezo ya herufi 1 hadi 4000.';

  @override
  String get recordConflict => 'Kumbukumbu hii imeshaandikwa.';

  @override
  String get recordRule =>
      'Kumbukumbu haikubaliwi. Epuka alama za HTML na herufi maalum; baada ya kukamilisha mashauriano unaweza kusahihisha tu.';

  @override
  String get completedOnlyAmend =>
      'Mashauriano yamekamilika. Unaweza kuongeza kumbukumbu za kusahihisha tu.';

  @override
  String get completeConsultation => 'Kamilisha mashauriano';

  @override
  String get completeConsultationTitle => 'Kamilisha mashauriano?';

  @override
  String get completeConsultationBody =>
      'Baada ya hapo unaweza kuongeza kumbukumbu za kusahihisha tu.';

  @override
  String get completeConsultationYes => 'Kamilisha';

  @override
  String get completeConflict =>
      'Mashauriano haya yameshakamilika au huwezi kuyakamilisha.';

  @override
  String get nursingTitle => 'Huduma za uuguzi';

  @override
  String get nursingHint => 'Taratibu za uuguzi zilizochapishwa.';

  @override
  String get nursingProviderHint =>
      'Taratibu zilizochapishwa na maelekezo yake.';

  @override
  String get nursingEmptyTitle => 'Hakuna taratibu bado';

  @override
  String get nursingEmptyBody =>
      'Taratibu huonekana hapa baada ya kuchapishwa na usimamizi wa kitabibu.';

  @override
  String get nursingBookingNote =>
      'Bei hazionyeshwi kwa sasa. Ili kupata huduma, weka miadi ya uuguzi na mtoa huduma.';

  @override
  String get requiresPrescription => 'Inahitaji agizo la daktari';

  @override
  String get requiresReferral => 'Inahitaji rufaa';

  @override
  String get bringOwnItems => 'Mgonjwa alete vifaa vyake';

  @override
  String get procPrerequisites => 'Mahitaji ya awali';

  @override
  String get procExclusions => 'Wasiofaa kupata huduma hii';

  @override
  String get procEscalation => 'Wakati wa kupeleka rufaa';

  @override
  String get procInfectionPrevention => 'Kuzuia maambukizi';

  @override
  String get procWaste => 'Utupaji wa taka';

  @override
  String get procAfterCare => 'Maelekezo baada ya huduma';

  @override
  String get procItems => 'Vifaa na vitu vinavyohitajika';

  @override
  String get procedureRecord => 'Rekodi utaratibu';

  @override
  String get fieldProcedure => 'Utaratibu';

  @override
  String get fieldOutcome => 'Matokeo';

  @override
  String get fieldReason => 'Sababu (inahitajika)';

  @override
  String get fieldNoteOptional => 'Maelezo (si lazima)';

  @override
  String get procedureReasonHint =>
      'Andika sababu ya kutofanya au kupeleka rufaa.';

  @override
  String get procedureNoteRequired => 'Andika sababu.';

  @override
  String get procedureChecksRequired =>
      'Thibitisha ukaguzi wote kabla ya kurekodi kuwa umefanyika.';

  @override
  String get procedureConflict =>
      'Utaratibu huu umesharekodiwa kama umefanyika kwenye mashauriano haya.';

  @override
  String get procedureRule =>
      'Utaratibu haukubaliwi. Angalia ukaguzi, taaluma yako na aina ya mashauriano.';

  @override
  String get checkSuitability =>
      'Nimethibitisha mgonjwa anafaa kupata huduma hii';

  @override
  String get checkEquipment => 'Vifaa na vitumizi vimekaguliwa';

  @override
  String get checkPrescription => 'Agizo au rufaa imethibitishwa';

  @override
  String get checkPatientItems => 'Vitu alivyoleta mgonjwa vimethibitishwa';

  @override
  String get checkWaste => 'Taka zimetupwa ipasavyo';

  @override
  String get checkInstructions => 'Maelekezo yametolewa kwa mgonjwa';

  @override
  String get moreTitle => 'Zaidi';

  @override
  String get moreAvailable => 'Zinazopatikana';

  @override
  String get moreSoon => 'Hivi karibuni';

  @override
  String get previewSurveyTitle => 'Dodoso la afya';

  @override
  String get previewSurveyHeight => 'Una urefu gani?';

  @override
  String get previewSurveyPain => 'Una maumivu sehemu gani?';

  @override
  String get previewSurveyGoals => 'Malengo yako';

  @override
  String get bodyHead => 'Kichwa';

  @override
  String get bodyChest => 'Kifua';

  @override
  String get bodyAbdomen => 'Tumbo';

  @override
  String get bodyBack => 'Mgongo';

  @override
  String get bodyArms => 'Mikono';

  @override
  String get bodyLegs => 'Miguu';

  @override
  String get previewHealthTitle => 'Muhtasari wa afya';

  @override
  String get catMedical => 'Matibabu';

  @override
  String get catPersonal => 'Binafsi';

  @override
  String get catLifestyle => 'Mtindo wa maisha';

  @override
  String get catActivity => 'Mazoezi';

  @override
  String get medConditions => 'Magonjwa yaliyogunduliwa';

  @override
  String get medAllergies => 'Mzio';

  @override
  String get medMedications => 'Dawa';

  @override
  String get medVaccinations => 'Chanjo';

  @override
  String get medFamily => 'Historia ya familia';

  @override
  String get medSurgery => 'Historia ya upasuaji';

  @override
  String get previewLabTitle => 'Matokeo ya maabara';

  @override
  String get previewLabResult => 'Kipimo';

  @override
  String get previewStatus => 'Hali';

  @override
  String get previewDownloadReport => 'Pakua ripoti';

  @override
  String get period1d => 'Siku 1';

  @override
  String get period1w => 'Wiki 1';

  @override
  String get period1m => 'Mwezi 1';

  @override
  String get period1y => 'Mwaka 1';

  @override
  String get previewMedicationTitle => 'Rekodi ya dawa';

  @override
  String get previewPrescriptionsTitle => 'Maagizo ya dawa';

  @override
  String get previewMedicine => 'Dawa';

  @override
  String get chipNew => 'Mapya';

  @override
  String get chipActive => 'Yanayoendelea';

  @override
  String get chipOffers => 'Ofa';

  @override
  String get previewProgress => 'Hatua za agizo';

  @override
  String get previewQrTitle => 'Msimbo wa QR wa kuchukulia dawa';

  @override
  String get previewSendPharmacies => 'Tuma kwa maduka ya dawa';

  @override
  String get previewRefill => 'Omba kujazwa tena';

  @override
  String get previewTelehealthTitle => 'Simu ya video na ujumbe';

  @override
  String get previewChatTitle => 'Ujumbe';

  @override
  String get previewMessageHint => 'Andika ujumbe';

  @override
  String get previewQueueTitle => 'Foleni';

  @override
  String get previewQueueNumber => 'Namba yako ya foleni';

  @override
  String get previewQueueNowServing => 'Sasa inahudumiwa';

  @override
  String get previewYourTurn => 'Ni zamu yako';

  @override
  String get previewCreatePrescriptionTitle => 'Andika agizo la dawa';

  @override
  String get previewMedicineName => 'Jina la dawa';

  @override
  String get previewDose => 'Kipimo';

  @override
  String get timeMorning => 'Asubuhi';

  @override
  String get timeNoon => 'Mchana';

  @override
  String get timeEvening => 'Jioni';

  @override
  String get foodBefore => 'Kabla ya chakula';

  @override
  String get foodAfter => 'Baada ya chakula';

  @override
  String get previewAnotherMedicine => 'Dawa nyingine';

  @override
  String get previewCreateAction => 'Unda agizo';

  @override
  String get homeWelcomeBack => 'Karibu tena';

  @override
  String get homeHeroTitle => 'Safari yako ya afya inaanza hapa';

  @override
  String get homeHeroAction => 'Panga miadi leo';

  @override
  String get actionBook => 'Panga miadi';

  @override
  String get actionLabResults => 'Maabara';

  @override
  String get actionRecords => 'Rekodi';

  @override
  String get actionVirtual => 'Mtandaoni';

  @override
  String get homeFeatured => 'Huduma maarufu';

  @override
  String get homeSupportTitle => 'Msaada wa afya 24/7';

  @override
  String get homeSupportText => 'Tuko hapa kukusaidia muda wote';

  @override
  String get recordsTitle => 'Rekodi';

  @override
  String get recordsVisitsHint => 'Tazama ziara zilizopita';

  @override
  String get recordsPrescriptionsHint => 'Maagizo yako ya dawa';

  @override
  String get recordsLabHint => 'Vipimo na ripoti';

  @override
  String get recordsRadiology => 'Mionzi';

  @override
  String get recordsRadiologyHint => 'Ripoti za picha';

  @override
  String get labResultsSummary => 'Muhtasari wa matokeo';

  @override
  String get queueLiveUpdate => 'Hali ya foleni, moja kwa moja';

  @override
  String get filterAll => 'Wote';

  @override
  String get bookShort => 'Weka';

  @override
  String get stepTime => 'Chagua wakati';

  @override
  String get stepDetails => 'Maelezo yako';

  @override
  String get stepConfirm => 'Thibitisha';

  @override
  String get bookingNext => 'Hatua inayofuata';

  @override
  String get cancelShort => 'Ghairi';

  @override
  String get brandTagline => 'Huduma bora, afya bora';

  @override
  String get stepRegistration => 'Nambari ya usajili';

  @override
  String get patientIdTitle => 'Namba yako ya mgonjwa';

  @override
  String get patientIdHeadline => 'Umesajiliwa';

  @override
  String get patientIdExplain =>
      'Hii ndiyo namba inayokutambulisha kwenye Afya Hub. Itumie unapohitaji kutambuliwa na kituo cha afya.';

  @override
  String get patientIdNotPassword =>
      'Si nenosiri. Haikuruhusu kuingia kwenye akaunti yako.';

  @override
  String get patientIdCaution =>
      'Itaonekana pia kwenye Wasifu. Shiriki kwa uangalifu: mtu mwenye namba hii anaweza kukutafuta.';

  @override
  String get previewHealthStatusTitle => 'Hali ya afya';

  @override
  String get hsOverall => 'Hali ya jumla';

  @override
  String get hsTabAnalytics => 'Uchambuzi';

  @override
  String get hsTabCompare => 'Ulinganisho';

  @override
  String get hsTrend => 'Mwenendo';

  @override
  String get hsHighlights => 'Muhimu';

  @override
  String get hsPeriodDay => 'Siku 1';

  @override
  String get hsPeriodWeek => 'Wiki 1';

  @override
  String get hsPeriodMonth => 'Mwezi 1';

  @override
  String get hsPeriodYear => 'Mwaka 1';

  @override
  String get hsNormal => 'Kawaida';

  @override
  String get hsAbnormal => 'Si kawaida';

  @override
  String get hsReport => 'Ripoti';

  @override
  String get previewActivityTitle => 'Shughuli';

  @override
  String get actBloodPressure => 'Shinikizo la damu';

  @override
  String get actHeartRate => 'Mapigo ya moyo';

  @override
  String get actSteps => 'Hatua';

  @override
  String get actShared => 'Nyenzo zilizoshirikiwa';

  @override
  String get previewRxDetailTitle => 'Maelezo ya dawa';

  @override
  String get rxPickUp => 'Kuchukua';

  @override
  String get rxDelivery => 'Kupelekewa';

  @override
  String get rxRefill => 'Kikumbusho cha kujaza';

  @override
  String get rxHelp => 'Msaada kuhusu dawa hii';

  @override
  String get rxDetails => 'Maelezo';

  @override
  String get rxDose => 'Kipimo';

  @override
  String get rxDuration => 'Muda';

  @override
  String get previewCheckInTitle => 'Kuingia kituoni';

  @override
  String get ciWelcome => 'Karibu kwenye kuingia kwa simu';

  @override
  String get ciWelcomeBody =>
      'Ukifika, wafanyakazi wa kituo watakuingiza. Huwezi kujiingiza mwenyewe kutoka kwenye app.';

  @override
  String get ciYourTurn => 'Sasa ni zamu yako';

  @override
  String get ciRoom => 'Chumba';

  @override
  String get ciQueue => 'Namba yako ya foleni';

  @override
  String get previewEmergencyContactTitle => 'Mawasiliano ya dharura';

  @override
  String get ecIntro =>
      'Hiari. Mtu tunayeweza kumpigia ikiwa kuna dharura. Tunaeleza kwa nini tunauliza kabla ya kuhifadhi.';

  @override
  String get ecName => 'Jina la mtu huyo';

  @override
  String get ecPhone => 'Namba ya simu';

  @override
  String get ecRelationship => 'Uhusiano';

  @override
  String get ecSave => 'Hifadhi mawasiliano';

  @override
  String get previewPrivacyTitle => 'Kituo cha faragha';

  @override
  String get pcNotice => 'Notisi ya faragha';

  @override
  String get pcNoticeBody =>
      'Soma jinsi taarifa zako zinavyotumika na kulindwa.';

  @override
  String get pcConsents => 'Idhini zako';

  @override
  String get pcConsentsBody => 'Angalia na ubadilishe idhini ulizotoa.';

  @override
  String get pcRequest => 'Omba nakala ya taarifa zako';

  @override
  String get pcRequestBody => 'Utajulishwa ombi lako likishughulikiwa.';

  @override
  String get previewPharmacyTitle => 'Duka la dawa';

  @override
  String get phSearchHint => 'Tafuta kwa jina la dawa au kiambato';

  @override
  String get phStrength => 'Nguvu';

  @override
  String get phForm => 'Aina ya dawa';

  @override
  String get phPack => 'Ukubwa wa pakiti';

  @override
  String get phRxRequired => 'Inahitaji dawa ya daktari';

  @override
  String get phStock => 'Hisa ilisasishwa';

  @override
  String get phStatusAwaiting => 'Inasubiri mfamasia';

  @override
  String get phStatusAccepted => 'Imekubaliwa';

  @override
  String get phStatusAlternative => 'Mbadala umependekezwa';

  @override
  String get phStatusUnavailable => 'Haipatikani';

  @override
  String get phReviewState => 'Hali ya mapitio ya mfamasia';

  @override
  String get previewFollowUpTitle => 'Ufuatiliaji';

  @override
  String get fuNotice => 'Una ufuatiliaji wa huduma wa kukamilisha';

  @override
  String get fuQuestion => 'Unajisikiaje leo ikilinganishwa na ziara yako?';

  @override
  String get fuBetter => 'Vizuri zaidi';

  @override
  String get fuSame => 'Vile vile';

  @override
  String get fuWorse => 'Vibaya zaidi';

  @override
  String get fuRedFlag =>
      'Ukiona dalili za hatari, piga simu ya dharura mara moja. Usisubiri jibu la app.';

  @override
  String get fuReviewed => 'Bado haijakaguliwa na mtaalamu';

  @override
  String get fuNoMonitoring =>
      'Huu si ufuatiliaji wa kila wakati. Mtaalamu hukagua majibu yako.';

  @override
  String get previewTeleCheckTitle => 'Kabla ya kikao';

  @override
  String get tcCamera => 'Kamera';

  @override
  String get tcMic => 'Maikrofoni';

  @override
  String get tcNetwork => 'Mtandao';

  @override
  String get tcPrivacy => 'Tafuta mahali tulivu na penye faragha.';

  @override
  String get tcWaiting => 'Chumba cha kusubiri';

  @override
  String get tcWaitingBody =>
      'Mtaalamu atakuingiza atakapokuwa tayari. Kikao hakina kiungo cha kudumu.';

  @override
  String get tcFallback => 'Muunganisho ukikatika, mtaalamu atakupigia simu.';

  @override
  String get tcEnded => 'Kikao kimeisha';

  @override
  String get tcNextSteps => 'Hatua zinazofuata';

  @override
  String get availTitle => 'Muda wangu wa kupokea wagonjwa';

  @override
  String get availHint =>
      'Weka na uondoe muda ambao wagonjwa wanaweza kuweka miadi';

  @override
  String get availIntro =>
      'Wagonjwa huona muda ulio wazi tu. Muda uliowekwa nafasi hauwezi kuondolewa; ghairi miadi kwanza.';

  @override
  String get availPublish => 'Weka muda';

  @override
  String get availPublishTitle => 'Weka muda wa kupokea wagonjwa';

  @override
  String get availEmpty => 'Bado hujaweka muda wowote ujao.';

  @override
  String get availStateOpen => 'Wazi';

  @override
  String get availStateBooked => 'Imewekwa nafasi';

  @override
  String get availStateWithdrawn => 'Imeondolewa';

  @override
  String get availWithdraw => 'Ondoa';

  @override
  String get availWithdrawTitle => 'Kuondoa muda huu?';

  @override
  String get availWithdrawBody => 'Wagonjwa hawataweza tena kuuweka nafasi.';

  @override
  String get availWithdrawDone => 'Muda umeondolewa.';

  @override
  String get availWithdrawBooked =>
      'Muda uliowekwa nafasi hauwezi kuondolewa. Ghairi miadi kwanza.';

  @override
  String get availFacility => 'Kituo';

  @override
  String get availFamily => 'Huduma';

  @override
  String get availMode => 'Njia ya huduma';

  @override
  String get availEquipment => 'Nani analeta vifaa?';

  @override
  String get availEquipmentHint =>
      'Mgonjwa ataona hili kabla ya kuweka nafasi na lazima akubali.';

  @override
  String get availDate => 'Tarehe';

  @override
  String get availFrom => 'Kuanzia';

  @override
  String get availTo => 'Hadi';

  @override
  String get availSlotLength => 'Urefu wa kila kipindi';

  @override
  String availMinutes(String n) {
    return 'Dakika $n';
  }

  @override
  String availSlotCount(String n) {
    return 'Vipindi vitakavyotengenezwa: $n';
  }

  @override
  String availPublished(String n) {
    return 'Vipindi $n vimewekwa.';
  }

  @override
  String get availNoFacility =>
      'Huna kituo kilichothibitishwa unachoweza kuweka muda kwake. Ombi la ushirika lazima likubaliwe kwanza.';

  @override
  String get availErrSoon => 'Muda lazima uanze angalau dakika 30 kutoka sasa.';

  @override
  String get availErrFar => 'Muda lazima uwe ndani ya siku 60.';

  @override
  String get availErrOrder => 'Muda wa kuisha lazima uwe baada ya wa kuanza.';

  @override
  String get availErrFit =>
      'Dirisha lazima ligawanywe kwa vipindi vizima vya urefu uliochagua.';

  @override
  String get availErrMax => 'Dirisha lisizidi vipindi 60.';

  @override
  String get availErrRule =>
      'Seva imekataa muda huu: kituo hakitoi huduma hii kwa njia hii, au huna ushirika uliokubaliwa, au umefikia kikomo cha vipindi.';

  @override
  String get availErrOverlap =>
      'Muda huu unaingiliana na muda mwingine ulio wazi ulio nao.';

  @override
  String get labPast12 => 'Miezi 12 iliyopita';

  @override
  String get trendTitle => 'Mwenendo wa matokeo';

  @override
  String get trendRange => 'Kiwango';

  @override
  String get periodAll => 'Yote';

  @override
  String get medAntibiotics => 'Dawa za bakteria';

  @override
  String get medAntacids => 'Dawa za asidi';

  @override
  String get medInhalers => 'Vipulizi';

  @override
  String get rangeIn => 'Ndani ya kiwango';

  @override
  String get rangeBelow => 'Chini ya kiwango';

  @override
  String get rangeAbove => 'Juu ya kiwango';

  @override
  String get hsOverallCaps => 'HALI YA JUMLA YA AFYA';

  @override
  String get hsBasedOn => 'Kulingana na ripoti';

  @override
  String get hsLatest => 'Uchambuzi wa ripoti ya hivi karibuni';

  @override
  String get hsLatestCard => 'Kipimo cha hivi karibuni';

  @override
  String get previewEPrescriptionTitle => 'E-dawa';

  @override
  String get rxMedication => 'Dawa';

  @override
  String get rxFrequency => 'Mara ngapi / Kipimo';

  @override
  String get rxComments => 'Maelezo ya ziada';

  @override
  String get rxDetailsTitle => 'Maelezo ya e-dawa';

  @override
  String get rxId => 'Namba ya e-dawa';

  @override
  String get rxIssued => 'Tarehe ya kutolewa';

  @override
  String get rxOverview => 'Muhtasari';

  @override
  String get rxBrand => 'Jina la biashara';

  @override
  String get rxPrice => 'Bei';

  @override
  String get rxDeliveryMethod => 'Njia ya kupata';

  @override
  String get rxPrescribedBy => 'Aliyeandika';

  @override
  String get previewRefillTitle => 'Weka kikumbusho cha kujaza';

  @override
  String get refillIntro =>
      'Fuata dawa zako. Pata taarifa ukifika wakati wa kujaza.';

  @override
  String get refillAll => 'Vikumbusho vyote';

  @override
  String get refillLeft => 'Kujaza kulichobaki';

  @override
  String get refillLast => 'Mara ya mwisho kujaza';

  @override
  String get refillDue => 'Inastahili';

  @override
  String get previewHelpTitle => 'Msaada wa dawa';

  @override
  String get helpTitle => 'Nahitaji msaada na dawa yangu';

  @override
  String get helpBody => 'Una tatizo na dawa yako? Tuwasiliane.';

  @override
  String get helpChat => 'Ongea na msaada wa moja kwa moja';

  @override
  String get helpAssistant => 'Uliza msaidizi';

  @override
  String get qrExpires => 'Inakwisha karibuni';

  @override
  String get qrCollected => 'Weka kama imechukuliwa';

  @override
  String get qrOptions => 'Chaguo';

  @override
  String get qrValidity => 'Inatumika hadi';

  @override
  String get qrIssuedBy => 'Aliyetoa';

  @override
  String get ciHi => 'Habari';

  @override
  String get ciProgram => 'Ratiba yako ya leo.';

  @override
  String get ciNextUp => 'Anayefuata leo';

  @override
  String get ciSeeDetails => 'Ona maelezo';

  @override
  String get ciArrived => 'Nimefika';

  @override
  String get ciOther => 'Miadi mingine';

  @override
  String get ciSeeAll => 'Ona yote';

  @override
  String get ciUpcoming => 'Inakuja';

  @override
  String get ciCheckedIn => 'Umeingizwa';

  @override
  String get ciNumber => 'Namba';

  @override
  String get ciLobby => 'Uko kwenye ukumbi sahihi';

  @override
  String get ciWait => 'Tafadhali kaa chini na usubiri kuitwa.';

  @override
  String get ciCalledIn => 'Umeitwa';

  @override
  String get ciArrivedLbl => 'Umefika';

  @override
  String get ciInfo => 'Taarifa';

  @override
  String get ciCalledBody => 'Umeitwa kwa miadi yako.';

  @override
  String get ciVerify => 'Kwanza, tuthibitishe utambulisho wako';

  @override
  String get ciStart => 'Anza utambulisho';

  @override
  String get surveyTitle => 'Maelezo binafsi';

  @override
  String get surveyHeight => 'Una urefu gani?';

  @override
  String get surveyBmi => 'Kukokotoa BMI yako';

  @override
  String get surveyBmiBody =>
      'BMI ni njia ya haraka kuona kama uzito wako unafaa kwa urefu wako.';

  @override
  String get surveyPain => 'Una maumivu au usumbufu katika sehemu hizi?';

  @override
  String get surveyPainHint => 'Chagua zote zinazofaa';

  @override
  String get surveyNoIssues => 'Sina tatizo';

  @override
  String get bodyKnees => 'Magoti';

  @override
  String get bodyElbows => 'Viwiko';

  @override
  String get bodyNeck => 'Shingo';

  @override
  String get myHealth => 'Afya yangu';

  @override
  String get hubMedical => 'Matibabu';

  @override
  String get hubPersonal => 'Binafsi';

  @override
  String get hubLifestyle => 'Mtindo wa maisha';

  @override
  String get hubDiscover => 'Gundua';

  @override
  String get hubYourAppointments => 'Miadi yako';

  @override
  String get hubNextAppointment => 'Miadi inayofuata';

  @override
  String get medDiagnosed => 'Magonjwa yaliyogunduliwa';

  @override
  String get medIllness => 'Magonjwa';

  @override
  String get medSurgical => 'Historia ya upasuaji';

  @override
  String get callEnd => 'Maliza simu';

  @override
  String get chatToday => 'Leo';

  @override
  String get chatVoice => 'Ujumbe wa sauti';

  @override
  String get chatType => 'Andika ujumbe ...';

  @override
  String get rxRecent => 'Dawa zako za hivi karibuni';

  @override
  String get rxViewAll => 'Ona dawa zote';

  @override
  String get rxStepCollect => 'Kuchukua';

  @override
  String get rxStepDispensed => 'Imetolewa';

  @override
  String get rxWaiting => 'Tunasubiri ofa kutoka kwa maduka ya dawa';

  @override
  String get rxSendMore => 'Tuma kwa maduka zaidi';

  @override
  String get rxMedicines => 'Dawa';

  @override
  String get rxNote => 'Maelezo muhimu';

  @override
  String get rxTypeHere => 'Andika hapa';

  @override
  String get rxToBeTaken => 'Wakati wa kutumia';

  @override
  String get rxMedicationTime => 'Muda wa kutumia dawa';

  @override
  String get timeNight => 'Usiku';

  @override
  String get unitWeek => 'Wiki 1';

  @override
  String get homeFeaturedVirtual => 'Ushauri wa daktari mtandaoni';

  @override
  String get homeFeaturedVirtualText => 'Ongea na daktari kwa video au ujumbe';

  @override
  String get profileTabAbout => 'Kuhusu';

  @override
  String get profileTabAvailability => 'Upatikanaji';

  @override
  String get providerOpenDaysHint =>
      'Siku na saa zilizo wazi katika siku 14 zijazo. Chagua wakati unapoweka miadi.';

  @override
  String get apptAwaitingPayment => 'Inasubiri malipo';

  @override
  String get apptInProgress => 'Inaendelea';

  @override
  String get reasonPaymentNotMade => 'Malipo hayakufanyika kwa wakati';

  @override
  String get notifProviderArrived => 'Mtoa huduma amefika';

  @override
  String get notifPaymentRequired => 'Malipo yanahitajika';

  @override
  String get notifPaid => 'Malipo yamepokelewa';

  @override
  String get payTitle => 'Malipo';

  @override
  String get payCta => 'Lipa sasa';

  @override
  String payDueBy(String time) {
    return 'Lipa kabla ya $time';
  }

  @override
  String get payNeededNote => 'Malipo yanahitajika ili miadi hii ithibitishwe.';

  @override
  String get payPriceSection => 'Bei';

  @override
  String get payService => 'Huduma';

  @override
  String get payTravel => 'Usafiri';

  @override
  String get payConsumables => 'Vifaa';

  @override
  String get payFee => 'Ada ya jukwaa';

  @override
  String get payTax => 'Kodi';

  @override
  String get payTotal => 'Jumla';

  @override
  String get payInvoice => 'Namba ya kumbukumbu';

  @override
  String get payRecordNote => 'Hii ni kumbukumbu ya malipo, si risiti ya kodi.';

  @override
  String get payStatusInitiated => 'Malipo yanaanzishwa.';

  @override
  String get payStatusPending =>
      'Tunasubiri mtoa huduma wa malipo athibitishe. Kamilisha malipo kama atakavyokuelekeza, kisha angalia hali hapa.';

  @override
  String get payStatusSucceeded => 'Malipo yamepokelewa. Asante.';

  @override
  String get payStatusFailed => 'Malipo hayakufanikiwa. Unaweza kujaribu tena.';

  @override
  String get payStatusExpired => 'Muda wa malipo umeisha. Unaweza kuanza upya.';

  @override
  String get payCheck => 'Angalia hali';

  @override
  String get payNotAvailable =>
      'Malipo ya mtandaoni hayajawashwa bado, au miadi hii haihitaji malipo sasa.';

  @override
  String get payFreeNote => 'Hakuna malipo kwa miadi hii.';

  @override
  String get payRefunds => 'Marejesho ya pesa';

  @override
  String get payRefundFull => 'Pesa zote zimerudishwa.';

  @override
  String get payRefundPartial => 'Sehemu ya pesa imerudishwa.';

  @override
  String get payRefundRequired =>
      'Pesa zilifika lakini miadi haiwezi kuzitumia. Zitarudishwa.';

  @override
  String get payDisputed =>
      'Mtoa huduma wa malipo ana mgogoro wazi kuhusu malipo haya.';

  @override
  String get refundRequested => 'Inasubiri uamuzi';

  @override
  String get refundApproved => 'Imeidhinishwa';

  @override
  String get refundSubmitted => 'Imetumwa kwa mtoa huduma wa malipo';

  @override
  String get refundSucceeded => 'Imerudishwa';

  @override
  String get refundFailed => 'Haikufanikiwa';

  @override
  String get refundRejected => 'Imekataliwa';

  @override
  String get refundReasonCancelled => 'Miadi ilighairiwa';

  @override
  String get refundReasonNotPayable => 'Miadi haikuweza kulipiwa';

  @override
  String get refundReasonService => 'Tatizo la huduma';

  @override
  String get refundReasonDuplicate => 'Malipo yaliyorudiwa';

  @override
  String get refundReasonGoodwill => 'Nia njema';

  @override
  String get refundReasonOther => 'Sababu nyingine';

  @override
  String get prescriptionsTitle => 'Maagizo ya dawa';

  @override
  String get prescriptionsEmptyTitle => 'Hakuna maagizo ya dawa bado';

  @override
  String get prescriptionsEmptyBody =>
      'Daktari akikuandikia dawa baada ya ziara, agizo litaonekana hapa.';

  @override
  String get prescStatusActive => 'Linatumika';

  @override
  String get prescStatusCancelled => 'Limefutwa';

  @override
  String get prescStatusExpired => 'Limeisha muda';

  @override
  String get prescDetailTitle => 'Agizo la dawa';

  @override
  String prescIssuedOn(String date) {
    return 'Liliandikwa $date';
  }

  @override
  String prescValidUntil(String date) {
    return 'Linatumika hadi $date';
  }

  @override
  String prescBy(String name) {
    return 'Na $name';
  }

  @override
  String prescMedicineCount(String count) {
    return 'Dawa: $count';
  }

  @override
  String get prescRoute => 'Njia ya matumizi';

  @override
  String get prescDose => 'Kipimo';

  @override
  String get prescFrequency => 'Mara ngapi';

  @override
  String get prescDuration => 'Muda';

  @override
  String prescDays(String days) {
    return 'Siku $days';
  }

  @override
  String get prescQuantity => 'Idadi';

  @override
  String get prescInstructions => 'Maelekezo';

  @override
  String get prescPatientRef => 'Namba ya mgonjwa';

  @override
  String get prescSignedNote =>
      'Limesainiwa na mwandikaji wake na haliwezi kubadilishwa.';

  @override
  String prescCancelledOn(String date) {
    return 'Lilifutwa $date';
  }

  @override
  String get prescReasonEnteredInError => 'Liliandikwa kwa makosa';

  @override
  String get prescReasonClinicalChange => 'Mabadiliko ya kitabibu';

  @override
  String get prescReasonPatientRequest => 'Ombi la mgonjwa';

  @override
  String get prescReasonReplaced => 'Limebadilishwa na jipya';

  @override
  String get routeOral => 'Kinywani';

  @override
  String get routeTopical => 'Kupaka ngozini';

  @override
  String get routeInhaled => 'Kuvuta puani au mdomoni';

  @override
  String get routeOphthalmic => 'Machoni';

  @override
  String get routeOtic => 'Masikioni';

  @override
  String get routeNasal => 'Puani';

  @override
  String get routeRectal => 'Kupitia haja kubwa';

  @override
  String get routeVaginal => 'Kupitia uke';

  @override
  String get routeSublingual => 'Chini ya ulimi';

  @override
  String get routeInjection => 'Sindano';

  @override
  String get routeOther => 'Nyingine';

  @override
  String get prescribeAction => 'Andika agizo la dawa';

  @override
  String get prescribeTitle => 'Agizo jipya la dawa';

  @override
  String prescribeMedicineHeading(String n) {
    return 'Dawa $n';
  }

  @override
  String get prescribeAddMedicine => 'Ongeza dawa';

  @override
  String get prescribeRemoveMedicine => 'Ondoa dawa hii';

  @override
  String get prescribeMedicine => 'Jina la dawa';

  @override
  String get prescribeStrength => 'Nguvu (si lazima, mf. 500 mg)';

  @override
  String get prescribeForm => 'Aina (si lazima, mf. kidonge)';

  @override
  String get prescribeDose => 'Kipimo (mf. kidonge 1)';

  @override
  String get prescribeFrequency => 'Mara ngapi (mf. mara tatu kwa siku)';

  @override
  String get prescribeDurationDays => 'Siku za matumizi (1 hadi 90)';

  @override
  String get prescribeQuantity => 'Idadi (1 hadi 1000)';

  @override
  String get prescribeQuantityUnit => 'Kipimo cha idadi (mf. vidonge)';

  @override
  String get prescribeInstructions => 'Maelekezo (si lazima)';

  @override
  String get prescribeValidFor => 'Linatumika kwa siku (1 hadi 90)';

  @override
  String get prescribeAttest =>
      'Nathibitisha kwamba hakuna dawa inayodhibitiwa katika agizo hili.';

  @override
  String get prescribeSubmit => 'Saini na utume agizo';

  @override
  String get prescribeRequired => 'Sehemu hii inahitajika';

  @override
  String get prescribeNumber => 'Weka namba katika kiwango kinachoruhusiwa';

  @override
  String get prescribeText => 'Maandishi tu, bila alama kama < au >';

  @override
  String get prescribeDuplicate => 'Dawa moja inaweza kuonekana mara moja tu';

  @override
  String get prescribeAttestRequired => 'Thibitisha kabla ya kutuma';

  @override
  String get prescribeRule =>
      'Agizo halikukubaliwa. Ziara lazima iwe inaendelea, wewe ndiye mwenye jukumu, na kikomo cha maagizo kisiwe kimefikiwa.';

  @override
  String get prescribeDone => 'Agizo limesainiwa na kutumwa';

  @override
  String get prescribeRulesNote =>
      'Agizo likishatumwa haliwezi kubadilishwa, ila kufutwa na wewe.';

  @override
  String get prescCancelAction => 'Futa agizo';

  @override
  String get prescCancelTitle => 'Futa agizo hili?';

  @override
  String get prescCancelBody =>
      'Mgonjwa hataweza kulitumia. Hatua hii haiwezi kutenguliwa. Chagua sababu:';

  @override
  String get prescCancelRule =>
      'Agizo hili haliwezi kufutwa sasa (si lako, au halitumiki tena).';

  @override
  String get depIdentityAction => 'Angalia jina na tarehe ya kuzaliwa';

  @override
  String get depIdentityTitle => 'Taarifa za mtegemezi';

  @override
  String get arrivalAction => 'Nimefika kwa mgonjwa';

  @override
  String get arrivalNotNow =>
      'Kufika kunaweza kurekodiwa kuanzia saa 1 kabla ya miadi hadi saa 1 baada ya kuisha, kwa ziara ya nyumbani iliyothibitishwa.';

  @override
  String get arrivalDone => 'Kufika kumerekodiwa. Mgonjwa amearifiwa.';

  @override
  String get payExpires => 'Inaisha';

  @override
  String get fmDetailsSection => 'Taarifa za kituo';

  @override
  String get fmLegalName => 'Jina la kisheria';

  @override
  String get fmTradingName => 'Jina la biashara';

  @override
  String get fmHfr => 'Namba ya HFR';

  @override
  String get fmAddress => 'Anwani';

  @override
  String get fmJurisdiction => 'Eneo la mamlaka';

  @override
  String get fmYourRole => 'Nafasi yako';

  @override
  String get fmRoleOwner => 'Mmiliki';

  @override
  String get fmRoleAdmin => 'Msimamizi';

  @override
  String get fmRoleStaff => 'Mfanyakazi';

  @override
  String get fmOperational => 'Kituo kinafanya kazi na kinaweza kupokea miadi.';

  @override
  String get fmNotOperational =>
      'Kituo hakiwezi kupokea miadi bado: lazima kithibitishwe na kiwe na leseni iliyothibitishwa isiyokwisha muda.';

  @override
  String get fmHoursSection => 'Saa za kazi';

  @override
  String get fmHoursNone => 'Saa za kazi hazijawekwa.';

  @override
  String get fmClosed => 'Imefungwa';

  @override
  String get fmEdit => 'Hariri';

  @override
  String get fmEditTitle => 'Hariri kituo';

  @override
  String get fmEditHint =>
      'Jina la biashara na saa za kazi. Kila badiliko linahifadhiwa kwenye historia.';

  @override
  String get fmOpens => 'Inafunguka';

  @override
  String get fmCloses => 'Inafungwa';

  @override
  String get fmHoursOrder => 'Saa ya kufunga lazima iwe baada ya ya kufungua.';

  @override
  String get fmSaved => 'Mabadiliko yamehifadhiwa.';

  @override
  String get fmRule =>
      'Kituo hakikubali mabadiliko haya sasa (kituo kilichokataliwa hakibadilishwi).';

  @override
  String get fmLicencesSection => 'Leseni';

  @override
  String get fmLicenceNone => 'Hakuna leseni.';

  @override
  String fmLicenceValidTo(String date) {
    return 'Inaisha $date';
  }

  @override
  String get fmLicenceSubmitted => 'Inasubiri uhakiki';

  @override
  String get fmLicenceVerified => 'Imethibitishwa';

  @override
  String get fmLicenceRejected => 'Imekataliwa';

  @override
  String get fmLicenceExpired => 'Imeisha muda';

  @override
  String get fmLicenceAdd => 'Ongeza leseni';

  @override
  String get fmLicenceIntro =>
      'Leseni itahakikiwa na afisa kabla ya kuhesabiwa. Kiwango cha juu ni leseni 10.';

  @override
  String get fmLicenceAuthority => 'Mamlaka iliyotoa';

  @override
  String get fmLicenceType => 'Aina ya leseni';

  @override
  String get fmLicenceNumber => 'Namba ya leseni';

  @override
  String get fmLicenceEnd => 'Inaisha tarehe';

  @override
  String get fmLicenceDone => 'Leseni imetumwa kuhakikiwa.';

  @override
  String get fmLicenceConflict => 'Leseni hii tayari ipo, au umefikia kikomo.';

  @override
  String get fmManageSection => 'Simamia';

  @override
  String get fmServicesTitle => 'Huduma';

  @override
  String get fmServicesHint => 'Huduma kituo kinasema kinatoa';

  @override
  String get fmServicesIntro =>
      'Hii ni orodha ambayo kituo chenyewe kinadai. Huduma lazima ilingane na aina ya kituo.';

  @override
  String get fmServicesSave => 'Hifadhi huduma';

  @override
  String get fmServicesRule =>
      'Seva imekataa: huduma haifai aina ya kituo, au njia ya utoaji hairuhusiwi.';

  @override
  String get fmServicesNone => 'Hakuna huduma zilizoorodheshwa.';

  @override
  String get fmBranchesTitle => 'Matawi';

  @override
  String get fmBranchesHint => 'Matawi ya kituo';

  @override
  String get fmBranchesEmpty => 'Hakuna matawi';

  @override
  String get fmBranchActive => 'Linafanya kazi';

  @override
  String get fmBranchClosed => 'Limefungwa';

  @override
  String get fmBranchAdd => 'Ongeza tawi';

  @override
  String get fmBranchName => 'Jina la tawi';

  @override
  String get fmBranchAddress => 'Anwani ya tawi';

  @override
  String get fmBranchLatitude => 'Latitudo';

  @override
  String get fmBranchLongitude => 'Longitudo';

  @override
  String get fmBranchPlace => 'Mahali lazima pawe ndani ya Tanzania.';

  @override
  String get fmBranchDone => 'Tawi limeongezwa.';

  @override
  String get fmBranchConflict =>
      'Jina hili la tawi tayari lipo, au umefikia kikomo cha matawi 50.';

  @override
  String get fmBranchCloseTitle => 'Funga tawi hili?';

  @override
  String get fmBranchCloseBody =>
      'Tawi halifutwi, linafungwa tu. Hatua hii haiwezi kutenguliwa.';

  @override
  String get fmBranchCloseYes => 'Funga tawi';

  @override
  String get fmStaffTitle => 'Maombi ya kufanya kazi';

  @override
  String get fmStaffHint => 'Wataalamu wanaoomba kufanya kazi hapa';

  @override
  String get fmStaffEmptyTitle => 'Hakuna maombi yanayosubiri';

  @override
  String get fmStaffEmptyBody =>
      'Mtaalamu akiomba kufanya kazi hapa, ombi litaonekana hapa.';

  @override
  String fmStaffRequested(String date) {
    return 'Aliomba $date';
  }

  @override
  String fmStaffSince(String date) {
    return 'Tangu $date';
  }

  @override
  String fmStaffSinceUntil(String start, String end) {
    return '$start hadi $end';
  }

  @override
  String get fmStaffApprove => 'Kubali';

  @override
  String get fmStaffReject => 'Kataa';

  @override
  String get fmStaffRejectTitle => 'Kataa ombi hili?';

  @override
  String get fmStaffRejectBody => 'Mtaalamu hataweza kutoa huduma hapa.';

  @override
  String get fmStaffOwn => 'Huwezi kukubali ombi lako mwenyewe.';

  @override
  String get fmStaffConflict =>
      'Ombi hili tayari limeshughulikiwa, au kituo bado hakijathibitishwa.';

  @override
  String get fmArrPending => 'Linasubiri';

  @override
  String get fmArrApproved => 'Limekubaliwa';

  @override
  String get fmArrRejected => 'Limekataliwa';

  @override
  String get fmArrEnded => 'Limeisha';

  @override
  String get fmWorkEmployee => 'Mwajiriwa';

  @override
  String get fmWorkContractor => 'Mkandarasi';

  @override
  String get fmWorkVisiting => 'Mgeni';

  @override
  String get fmWorkLocum => 'Mbadala wa muda';

  @override
  String get fmHistoryTitle => 'Historia ya mabadiliko';

  @override
  String get fmHistoryHint => 'Nani alibadilisha nini na lini';

  @override
  String get fmHistoryEmpty => 'Hakuna mabadiliko bado';

  @override
  String get fmFieldAddress => 'Anwani';

  @override
  String get fmFieldLocation => 'Mahali';

  @override
  String get fmFieldTradingName => 'Jina la biashara';

  @override
  String get fmFieldHours => 'Saa za kazi';

  @override
  String get fmFieldLicenceAdded => 'Leseni imeongezwa';

  @override
  String get fmFieldBranchAdded => 'Tawi limeongezwa';

  @override
  String get fmFieldBranchClosed => 'Tawi limefungwa';

  @override
  String get fmFacilityNotFound => 'Kituo hakipatikani.';

  @override
  String get fmJoinTitle => 'Omba kufanya kazi kituoni';

  @override
  String get fmJoinHint => 'Tafuta kituo kilichothibitishwa na utume ombi';

  @override
  String get fmJoinSearch => 'Jina la kituo (herufi 3 au zaidi)';

  @override
  String get fmJoinSearchAction => 'Tafuta';

  @override
  String get fmJoinShort => 'Andika angalau herufi 3.';

  @override
  String get fmJoinNone => 'Hakuna kituo kilichothibitishwa kinachofanana.';

  @override
  String get fmJoinFormTitle => 'Ombi la kufanya kazi';

  @override
  String get fmJoinRole => 'Nafasi yako kituoni (mf. Nesi)';

  @override
  String get fmJoinDepartment => 'Idara (si lazima)';

  @override
  String get fmJoinStart => 'Tarehe ya kuanza';

  @override
  String get fmJoinArrangement => 'Aina ya ajira';

  @override
  String get fmJoinCurrent => 'Bado ninafanya kazi hapa';

  @override
  String get fmJoinEnd => 'Tarehe ya kuacha';

  @override
  String get fmJoinSubmit => 'Tuma ombi';

  @override
  String get fmJoinDone => 'Ombi limetumwa. Msimamizi wa kituo ataamua.';

  @override
  String get fmJoinConflict =>
      'Tayari una ombi lililo wazi au lililokubaliwa kwenye kituo hiki.';

  @override
  String get fmJoinRule =>
      'Ombi halikubaliwi: hakikisha tarehe ni sahihi na kwamba una maombi ya taaluma.';

  @override
  String get fmJoinNotFound => 'Kituo hiki hakikubali maombi.';

  @override
  String get poTitle => 'Mapato na malipo';

  @override
  String get poHint => 'Salio, namba ya malipo na kutoa pesa';

  @override
  String get poAvailable => 'Kinachoweza kutolewa';

  @override
  String poAvailableNote(String days) {
    return 'Kutoka kwa ziara zilizokamilika zaidi ya siku $days zilizopita, bila mgogoro wazi.';
  }

  @override
  String poInHold(String days) {
    return 'Kipindi cha kusubiri cha siku $days baada ya ziara';
  }

  @override
  String get poNotCompleted => 'Imelipwa, ziara bado haijafanyika';

  @override
  String get poDisputed => 'Imezuiwa na mgogoro';

  @override
  String get poCommitted => 'Ipo kwenye ombi la malipo';

  @override
  String poShortfall(String amount) {
    return 'Marejesho baada ya malipo ya awali yameacha $amount zaidi ya ulichopata. Itapunguzwa kwenye mapato yajayo.';
  }

  @override
  String get poNumberTitle => 'Namba ya malipo';

  @override
  String get poNumberNone => 'Bado hakuna namba ya malipo.';

  @override
  String poNumberActive(String number) {
    return 'Inatumika: $number';
  }

  @override
  String poNumberPending(String number, String time) {
    return 'Inasubiri: $number, itatumika kuanzia $time';
  }

  @override
  String get poNumberSet => 'Weka namba ya malipo';

  @override
  String get poNumberChange => 'Badilisha namba';

  @override
  String get poNumberCancelChange => 'Ghairi mabadiliko haya';

  @override
  String get poNumberCancelled =>
      'Mabadiliko yaliyokuwa yanasubiri yameghairiwa.';

  @override
  String get poNumberFieldLabel => 'Namba ya pesa mtandaoni';

  @override
  String get poNumberFieldHint => '0712 345 678';

  @override
  String get poNumberInvalid =>
      'Weka namba ya simu ya Tanzania, mfano 0712 345 678.';

  @override
  String get poNumberWarn =>
      'Namba itaanza kutumika baada ya kusubiri takriban saa 48, na unaweza kuighairi hadi wakati huo. Utaarifiwa inapobadilika. Tumia namba yako mwenyewe.';

  @override
  String get poNumberConfirmTitle => 'Tumia namba hii?';

  @override
  String poNumberConfirmBody(String number) {
    return '$number\n\nAngalia kila tarakimu. Pesa zitatumwa kwenye namba hii itakapoanza kutumika.';
  }

  @override
  String get poNumberConfirmYes => 'Ndiyo, ihifadhi';

  @override
  String poNumberSaved(String time) {
    return 'Imehifadhiwa. Namba itatumika kuanzia $time.';
  }

  @override
  String get poNumberRefused =>
      'Namba hii haiwezi kutumika. Jaribu namba nyingine ambayo ni yako.';

  @override
  String get poAsk => 'Omba malipo';

  @override
  String get poAskOpen =>
      'Tayari kuna ombi la malipo lililo wazi. Unaweza kuomba tena likiisha.';

  @override
  String get poAskNeedNumber =>
      'Weka namba ya malipo kwanza. Itaanza kutumika baada ya kipindi cha kusubiri.';

  @override
  String poAskTooLow(String min) {
    return 'Unaweza kuomba malipo pindi angalau $min zitakapopatikana.';
  }

  @override
  String get poAmountLabel => 'Kiasi (TSh)';

  @override
  String poAmountHelp(String min, String max) {
    return 'Kati ya $min na $max. Shilingi kamili tu.';
  }

  @override
  String poAmountInvalid(String min, String max) {
    return 'Weka kiasi kamili kati ya $min na $max.';
  }

  @override
  String poAmountTooMuch(String max) {
    return 'Unaweza kuomba hadi $max kwa sasa.';
  }

  @override
  String get poAskConfirmTitle => 'Tuma ombi hili?';

  @override
  String poAskConfirmBody(String amount, String number) {
    return 'Kiasi: $amount\nKwenda: $number\n\nWafanyakazi wawili lazima waliidhinishe kabla pesa yoyote kutumwa. Unaweza kuliondoa ombi hadi liidhinishwe.';
  }

  @override
  String get poAskSend => 'Tuma ombi';

  @override
  String get poAskSent => 'Ombi limetumwa. Wafanyakazi wataliangalia.';

  @override
  String get poRuleNow =>
      'Hili haliwezekani sasa. Angalia salio lako, namba yako ya malipo na ombi lolote lililo wazi.';

  @override
  String get poHistory => 'Maombi yako ya malipo';

  @override
  String get poHistoryEmpty => 'Bado hakuna maombi ya malipo.';

  @override
  String get poWithdraw => 'Ondoa ombi';

  @override
  String get poWithdrawn => 'Ombi limeondolewa.';

  @override
  String poPaidOn(String time) {
    return 'Imelipwa $time';
  }

  @override
  String get poStatusRequested => 'Linasubiri ukaguzi';

  @override
  String get poStatusReviewed => 'Limekaguliwa, linasubiri idhini';

  @override
  String get poStatusApproved => 'Limeidhinishwa, linatumwa';

  @override
  String get poStatusSubmitted => 'Limetumwa kwa mtoa huduma wa malipo';

  @override
  String get poStatusSucceeded => 'Imelipwa';

  @override
  String get poStatusFailed => 'Imeshindikana, pesa inabaki kwako';

  @override
  String get poStatusRejected => 'Limekataliwa';

  @override
  String get poStatusCancelled => 'Limeondolewa';

  @override
  String get poStatusUnknown => 'Linaendelea';

  @override
  String get signInTabPhone => 'Namba ya simu';

  @override
  String get signInTabId => 'Afya Hub ID';

  @override
  String get otpPhoneLabel => 'Namba ya simu yenye tarakimu 9';

  @override
  String get otpPhoneHint => 'Namba ya simu';

  @override
  String get otpPhoneEmpty => 'Weka namba yako ya simu.';

  @override
  String get otpPhoneDigits =>
      'Tumia tarakimu tu. Herufi na alama haziruhusiwi.';

  @override
  String get otpPhoneLength =>
      'Namba ya simu ya Tanzania ina tarakimu 9 baada ya +255.';

  @override
  String get otpPhonePrefix =>
      'Namba ya simu ya Tanzania huanza na 6 au 7 baada ya +255.';

  @override
  String get otpRequest => 'Omba OTP';

  @override
  String get otpSmsNote =>
      'Tutatuma msimbo wa tarakimu 6 kwenda namba hii kwa SMS.';

  @override
  String get otpTitle => 'Anza kwa kuthibitisha namba yako';

  @override
  String get otpSentTo => 'Tumetuma msimbo wa tarakimu 6 kwenda';

  @override
  String get otpEditNumber => 'Hariri namba';

  @override
  String otpDigitLabel(String n) {
    return 'Tarakimu ya $n kati ya 6';
  }

  @override
  String get otpSubmit => 'Thibitisha';

  @override
  String otpExpiresIn(String time) {
    return 'Msimbo utaisha baada ya $time';
  }

  @override
  String get otpExpired => 'Msimbo huu umeisha muda. Omba mwingine.';

  @override
  String get otpDidntGet => 'Hukupata msimbo?';

  @override
  String get otpResend => 'Tuma tena OTP';

  @override
  String otpResendIn(String time) {
    return 'Tuma tena baada ya $time';
  }

  @override
  String get otpResent => 'Msimbo mpya umetumwa';

  @override
  String get otpWrong =>
      'Msimbo huo si sahihi, au umeisha muda. Uhakiki kisha ujaribu tena.';

  @override
  String get otpLocked => 'Umekosea msimbo mara nyingi. Omba msimbo mpya.';

  @override
  String otpRateLimited(String seconds) {
    return 'Majaribio ni mengi mno. Jaribu tena baadaye, baada ya takriban sekunde $seconds.';
  }

  @override
  String get otpRateLimitedShort =>
      'Majaribio ni mengi mno. Jaribu tena baadaye.';

  @override
  String get otpUnavailable =>
      'Kuingia kwa namba ya simu hakupatikani sasa. Jaribu tena baadaye.';

  @override
  String get otpInvalidCode => 'Weka msimbo wa tarakimu 6.';

  @override
  String get fuTitle => 'Ufuatiliaji';

  @override
  String get fuHint => 'Maswali ya daktari baada ya kutembelewa';

  @override
  String get fuEmptyTitle => 'Hakuna ufuatiliaji';

  @override
  String get fuEmptyBody => 'Daktari akipanga ufuatiliaji, utauona hapa.';

  @override
  String get fuStatusScheduled => 'Imepangwa';

  @override
  String get fuStatusDue => 'Jibu sasa';

  @override
  String get fuStatusResponded => 'Imejibiwa';

  @override
  String get fuStatusNeedsReview => 'Inahitaji mapitio';

  @override
  String get fuStatusReviewed => 'Imepitiwa';

  @override
  String get fuStatusMissed => 'Muda umepita';

  @override
  String get fuStatusCancelled => 'Imeghairiwa';

  @override
  String fuDueOn(String when) {
    return 'Maswali yanafunguka $when';
  }

  @override
  String fuAnswerBy(String when) {
    return 'Jibu kabla ya $when';
  }

  @override
  String fuNotYet(String when) {
    return 'Bado si wakati wa kujibu. Maswali yataonekana $when.';
  }

  @override
  String get fuMissedBody =>
      'Muda wa kujibu umepita. Ukiwa na tatizo, wasiliana na kituo chako.';

  @override
  String get fuCancelledBody => 'Ufuatiliaji huu umeghairiwa.';

  @override
  String get fuUrgentLine => 'Kama ni dharura, usisubiri jibu la maswali haya.';

  @override
  String get fuEmergencyButton => 'Mwongozo wa dharura';

  @override
  String get fuEmergencyTitle => 'Tafuta msaada sasa';

  @override
  String get fuEmergencyBody =>
      'Jibu lako linaonyesha unaweza kuhitaji huduma haraka. Usisubiri simu; fuata mwongozo wa dharura.';

  @override
  String get fuYes => 'Ndiyo';

  @override
  String get fuNo => 'Hapana';

  @override
  String get fuScaleHint => '0 hakuna kabisa · 10 kali mno';

  @override
  String get fuTextLabel => 'Jibu lako';

  @override
  String get fuAnswerAll => 'Jibu maswali yote.';

  @override
  String get fuSend => 'Tuma majibu';

  @override
  String get fuSendTitle => 'Tuma majibu?';

  @override
  String get fuSendBody => 'Unaweza kujibu mara moja tu. Hutaweza kubadilisha.';

  @override
  String get fuSent => 'Majibu yametumwa.';

  @override
  String fuSentOn(String when) {
    return 'Ulijibu $when';
  }

  @override
  String fuReviewedByClinician(String action) {
    return 'Daktari amepitia majibu yako: $action';
  }

  @override
  String get fuAwaitingReview => 'Daktari bado hajapitia majibu.';

  @override
  String get fuYourAnswers => 'Majibu';

  @override
  String get fuActionNone => 'Hakuna hatua zaidi';

  @override
  String get fuActionBook => 'Panga miadi';

  @override
  String get fuActionCalled => 'Simu imepigwa';

  @override
  String get fuActionEmergency => 'Ametumwa huduma ya dharura';

  @override
  String get fuRuleNow => 'Ufuatiliaji huu hauwezi kubadilishwa sasa.';

  @override
  String get fuPlanSection => 'Ufuatiliaji baada ya ziara';

  @override
  String get fuPlanOpen => 'Mpango wa ufuatiliaji';

  @override
  String get fuPlanStartBody =>
      'Anzisha mpango wa kumfuatilia mgonjwa baada ya ziara hii.';

  @override
  String get fuEpisodeTitleLabel => 'Unafuatilia nini?';

  @override
  String get fuEpisodeTitleHelp =>
      'Herufi 3 hadi 100. Usiandike jina la mgonjwa.';

  @override
  String get fuEpisodeStart => 'Anzisha mpango';

  @override
  String get fuEpisodeTooShort => 'Andika angalau herufi 3.';

  @override
  String get fuEpisodeConflict => 'Ziara hii tayari ina mpango.';

  @override
  String get fuEpisodeClosed => 'Umefungwa';

  @override
  String get fuEpisodeOpen => 'Unaendelea';

  @override
  String get fuClose => 'Funga mpango';

  @override
  String get fuCloseTitle => 'Funga mpango?';

  @override
  String get fuCloseBody => 'Hutaweza kupanga ufuatiliaji mwingine chini yake.';

  @override
  String get fuCancelFollowUp => 'Ghairi ufuatiliaji';

  @override
  String get fuCancelTitle => 'Ghairi ufuatiliaji huu?';

  @override
  String get fuCancelBody => 'Mgonjwa hataombwa kujibu.';

  @override
  String get fuScheduleAction => 'Panga ufuatiliaji';

  @override
  String get fuScheduleTitle => 'Ufuatiliaji mpya';

  @override
  String get fuWhen => 'Uliza baada ya';

  @override
  String fuDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Siku $count',
      one: 'Siku 1',
    );
    return '$_temp0';
  }

  @override
  String get fuQuestions => 'Maswali';

  @override
  String get fuAddQuestion => 'Ongeza swali';

  @override
  String fuQuestionN(String n) {
    return 'Swali $n';
  }

  @override
  String get fuQuestionText => 'Swali';

  @override
  String get fuQuestionType => 'Aina ya jibu';

  @override
  String get fuTypeYesNo => 'Ndiyo / Hapana';

  @override
  String get fuTypeScale => 'Kipimo 0–10';

  @override
  String get fuTypeText => 'Maneno';

  @override
  String get fuFlagOn => 'Tahadhari ikiwa jibu ni';

  @override
  String get fuFlagAtLeast => 'Tahadhari ikiwa ni angalau';

  @override
  String get fuFlagNone => 'Hakuna tahadhari';

  @override
  String get fuFlagHint => 'Majibu ya maneno hayachambuliwi.';

  @override
  String get fuRemoveQuestion => 'Ondoa swali';

  @override
  String get fuQuestionsInvalid => 'Kila swali liwe na herufi 3 hadi 200.';

  @override
  String get fuScheduled => 'Ufuatiliaji umepangwa.';

  @override
  String get fuScheduleRule => 'Mpango umefungwa au umefikia kikomo.';

  @override
  String get fuNoneInPlan => 'Bado hakuna ufuatiliaji katika mpango huu.';

  @override
  String get fuAssignedTitle => 'Ufuatiliaji wa wagonjwa';

  @override
  String get fuAssignedHint => 'Majibu yanayosubiri mapitio yako';

  @override
  String get fuFilterAll => 'Yote';

  @override
  String get fuWarningBanner =>
      'Jibu limevuka kiwango cha tahadhari ulichoweka.';

  @override
  String fuFlagLineValue(String value) {
    return 'Tahadhari: $value';
  }

  @override
  String get fuReviewTitle => 'Mapitio yako';

  @override
  String get fuReviewNote => 'Maelezo (hiari)';

  @override
  String get fuReviewNoteHelp => 'Mgonjwa hayaoni maelezo haya.';

  @override
  String get fuReviewSave => 'Hifadhi mapitio';

  @override
  String fuReviewConfirm(String action) {
    return 'Hifadhi “$action”? Mapitio hayabadilishwi.';
  }

  @override
  String get fuReviewSaved => 'Mapitio yamehifadhiwa.';

  @override
  String get phTitle => 'Dawa zilizotumwa famasi';

  @override
  String get phHint => 'Ulichotuma na kilichotolewa';

  @override
  String get phEmptyTitle => 'Hujatuma cheti chochote';

  @override
  String get phEmptyBody =>
      'Fungua cheti cha dawa kisha uchague “Tuma famasi”.';

  @override
  String get phSend => 'Tuma famasi';

  @override
  String get phPickTitle => 'Chagua famasi';

  @override
  String get phNearMe => 'Famasi zilizo karibu';

  @override
  String get phSearchLabel => 'Tafuta kwa jina';

  @override
  String get phSearchHelp => 'Angalau herufi 3';

  @override
  String get phNoneFound => 'Hakuna famasi iliyopatikana.';

  @override
  String phShareTitle(String name) {
    return 'Tuma kwa $name?';
  }

  @override
  String get phShareBody =>
      'Wafamasia wake wataona dawa, dozi, jina la mwandishi na namba yako ya mgonjwa — si jina lako. Unaweza kuiondoa kabla dawa zote hazijatolewa.';

  @override
  String get phShareYes => 'Tuma';

  @override
  String get phShared => 'Cheti kimetumwa.';

  @override
  String get phShareConflict =>
      'Cheti hiki tayari kimetumwa famasi. Kiondoe kwanza.';

  @override
  String get phShareRule => 'Haiwezekani kutuma cheti hiki hapa.';

  @override
  String get phStatusWaiting => 'Kinasubiri';

  @override
  String get phStatusPartly => 'Zimetolewa baadhi';

  @override
  String get phStatusDispensed => 'Zimetolewa';

  @override
  String get phStatusRevoked => 'Uliondoa';

  @override
  String get phStatusRejected => 'Kimekataliwa';

  @override
  String get phStatusExpired => 'Muda umeisha';

  @override
  String get phStatusEnded => 'Cheti kimekwisha';

  @override
  String phSentOn(String when) {
    return 'Kilitumwa $when';
  }

  @override
  String phOpenUntil(String when) {
    return 'Kinabaki wazi hadi $when';
  }

  @override
  String get phRevoke => 'Ondoa famasi';

  @override
  String get phRevokeTitle => 'Ondoa cheti?';

  @override
  String get phRevokeBody =>
      'Famasi hii haitakiona tena, isipokuwa kile ilichotoa.';

  @override
  String get phReasonStock => 'Dawa haipo';

  @override
  String get phReasonClarify => 'Inahitaji ufafanuzi wa mwandishi';

  @override
  String get phReasonSafety => 'Wasiwasi wa usalama';

  @override
  String get phReasonOther => 'Sababu nyingine';

  @override
  String get phHandedOver => 'Zilizotolewa';

  @override
  String phLineSummary(
    String line,
    String quantity,
    String batch,
    String expiry,
  ) {
    return 'Dawa $line: $quantity · toleo $batch · mwisho $expiry';
  }

  @override
  String phByPharmacist(String name, String when) {
    return '$name · $when';
  }

  @override
  String get phCounselled => 'Ushauri ulitolewa';

  @override
  String get phCounterTitle => 'Kaunta ya famasi';

  @override
  String get phCounterHint => 'Vyeti vilivyotumwa na wagonjwa';

  @override
  String get phNoPharmacy =>
      'Huna famasi iliyokuidhinisha. Omba uhusiano na kituo chenye famasi.';

  @override
  String get phChoosePharmacy => 'Famasi';

  @override
  String get phQueueEmpty => 'Hakuna cheti kinachosubiri.';

  @override
  String phQueueItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dawa $count',
      one: 'Dawa 1',
    );
    return '$_temp0';
  }

  @override
  String get phDispenseTitle => 'Toa dawa';

  @override
  String phRemaining(String remaining, String total, String unit) {
    return 'Zilizobaki $remaining kati ya $total $unit';
  }

  @override
  String get phQuantityNow => 'Kiasi unachotoa';

  @override
  String get phBatch => 'Namba ya toleo';

  @override
  String get phExpiry => 'Tarehe ya mwisho';

  @override
  String get phPickExpiry => 'Chagua tarehe';

  @override
  String get phCounselledLabel => 'Nimemshauri mgonjwa';

  @override
  String get phReviewedLabel => 'Nimekikagua cheti hiki';

  @override
  String phLineInvalid(String line) {
    return 'Kagua dawa $line: kiasi, namba ya toleo na tarehe.';
  }

  @override
  String get phNothingEntered => 'Weka kiasi kwa angalau dawa moja.';

  @override
  String get phMustReview => 'Thibitisha kwamba umekikagua cheti.';

  @override
  String get phRecord => 'Hifadhi utoaji';

  @override
  String get phRecordTitle => 'Hifadhi utoaji huu?';

  @override
  String phRecordBody(String lines) {
    return 'Hautaweza kubadilishwa.\n$lines';
  }

  @override
  String get phRecorded => 'Utoaji umehifadhiwa.';

  @override
  String get phDispenseRule =>
      'Kiasi au hali ya cheti haikubali tena. Fungua upya.';

  @override
  String get phReject => 'Kataa cheti';

  @override
  String get phRejectTitle => 'Kwa nini unakikataa?';

  @override
  String get phRejected => 'Cheti kimekataliwa.';

  @override
  String get msTitle => 'Tafuta dawa';

  @override
  String get msHint => 'Famasi zinazosema zinayo';

  @override
  String get msSearchLabel => 'Jina la dawa';

  @override
  String get msNoMatch => 'Hakuna dawa iliyopatikana.';

  @override
  String get msRx => 'Inahitaji cheti cha daktari';

  @override
  String get msNearMe => 'Onyesha famasi zilizo karibu';

  @override
  String get msNoneNear => 'Hakuna famasi karibu iliyosema inayo.';

  @override
  String get msConfirmNote =>
      'Taarifa hizi zinatoka kwa famasi. Thibitisha kabla ya kwenda.';

  @override
  String msConfirmedAt(String when) {
    return 'Ilithibitishwa $when';
  }

  @override
  String get msStale => 'Taarifa ya zamani — uliza kwanza';

  @override
  String msPriceFrom(String price) {
    return 'Kuanzia $price kwa pakiti';
  }

  @override
  String msPack(String size, String unit) {
    return 'Pakiti ya $size $unit';
  }

  @override
  String get videoVisitTitle => 'Ziara ya video';

  @override
  String get videoVisitOpen => 'Fungua ziara ya video';

  @override
  String get videoLimits =>
      'Daktari hawezi kukuchunguza kwa mikono kupitia video. Anaweza kukuomba ufike kituoni. Ukiwa na maumivu makali, shida ya kupumua, damu nyingi inayotoka au dalili nyingine za hatari, usisubiri: nenda kituo cha afya kilicho karibu au wasiliana na huduma za dharura.';

  @override
  String get videoRequirements =>
      'Unahitaji kamera, maikrofoni na intaneti nzuri. Kaa mahali penye faragha. Ziara hairekodiwi.';

  @override
  String get videoEmergencyHelp => 'Msaada wa dharura';

  @override
  String get videoUnderstand => 'Ninaelewa mipaka ya huduma kwa video';

  @override
  String get videoInTanzania => 'Niko Tanzania sasa hivi';

  @override
  String get videoEnterWaitingRoom => 'Ingia chumba cha kusubiri';

  @override
  String videoWaiting(String name) {
    return 'Unamsubiri $name akuruhusu kuingia.';
  }

  @override
  String get videoAdmitted => 'Daktari yuko tayari kukupokea.';

  @override
  String get videoJoin => 'Jiunge na video';

  @override
  String get videoUnavailable =>
      'Toleo hili la programu bado haliwezi kupiga video.';

  @override
  String get videoFallback =>
      'Muunganisho ukikatika, fungua ukurasa huu tena. Ukishindwa, wasiliana na kituo cha afya.';

  @override
  String get videoClinician => 'Daktari';

  @override
  String get videoDependant => 'Mgonjwa ni mtegemezi';

  @override
  String get videoGuardianJoins => 'Mlezi ndiye anayejiunga';

  @override
  String get videoPatientWaiting => 'Mgonjwa yuko kwenye chumba cha kusubiri.';

  @override
  String get videoPatientAdmitted => 'Mgonjwa ameruhusiwa kuingia.';

  @override
  String get videoPatientAbsent =>
      'Mgonjwa bado hajafika kwenye chumba cha kusubiri.';

  @override
  String get videoAdmit => 'Mruhusu mgonjwa';

  @override
  String get videoRemove => 'Mtoe mgonjwa';

  @override
  String get videoNotes => 'Andika kumbukumbu za ushauri';

  @override
  String get videoEndVisit => 'Maliza ziara';

  @override
  String get videoIdentityChecked => 'Nimethibitisha utambulisho wa mgonjwa';

  @override
  String get videoOutcomeCompleted => 'Ushauri umekamilika';

  @override
  String get videoOutcomeInPerson => 'Anahitaji kuonwa ana kwa ana';

  @override
  String get videoOutcomeTechnical => 'Tatizo la kiufundi';

  @override
  String get videoOutcomeNotHeld => 'Ziara haikufanyika';

  @override
  String get videoEnded => 'Ziara ya video imemalizika.';

  @override
  String get videoNextRecords =>
      'Angalia kumbukumbu zako za matibabu, dawa ulizoandikiwa na ufuatiliaji katika programu.';

  @override
  String get videoNextInPerson =>
      'Unahitaji kuonwa ana kwa ana. Weka miadi ya kituoni au nenda kituo cha afya.';

  @override
  String get videoNextNotHeld =>
      'Ushauri haukufanyika. Daktari anaweza kufungua ziara tena, au weka miadi mpya.';

  @override
  String get videoNextTimeOver =>
      'Muda wa ziara hii ya video umeisha. Ikiwa ushauri haukufanyika, miadi mpya inahitajika.';

  @override
  String get videoNextClosed =>
      'Ziara hii ya video imefungwa. Angalia miadi kuona kinachofuata.';

  @override
  String get videoEndNeedsPatient =>
      'Ziara inaweza kumalizwa hivi tu ikiwa mgonjwa aliruhusiwa kuingia. Vinginevyo chagua “Tatizo la kiufundi” au “Ziara haikufanyika”.';

  @override
  String get videoNoRecording => 'Ziara hii hairekodiwi.';

  @override
  String get videoMicOff => 'Zima maikrofoni';

  @override
  String get videoMicOn => 'Washa maikrofoni';

  @override
  String get videoCameraOff => 'Zima kamera';

  @override
  String get videoCameraOn => 'Washa kamera';

  @override
  String get videoLeave => 'Ondoka kwenye video';

  @override
  String get videoOtherNotHere => 'Mwenzako bado hajaunganishwa.';

  @override
  String get videoReconnecting => 'Tunaunganisha tena…';

  @override
  String get videoDisconnected => 'Umetolewa kwenye video.';

  @override
  String get videoPermissionNeeded =>
      'Ruhusu kamera na maikrofoni ili ujiunge.';

  @override
  String get videoJoinFailed => 'Hatukuweza kuunganisha video. Jaribu tena.';

  @override
  String get videoNotNow =>
      'Ziara ya video haiwezekani kwa sasa. Inafunguliwa dakika 15 kabla ya miadi iliyothibitishwa.';

  @override
  String get videoChanged => 'Hali ya ziara imebadilika. Jaribu tena.';

  @override
  String get videoEndedReopen =>
      'Ziara hii ya video imemalizika. Daktari anaweza kuifungua tena.';

  @override
  String get odOrder => 'Agiza';

  @override
  String get odPlaceTitle => 'Agiza dawa';

  @override
  String get odPlace => 'Tuma agizo';

  @override
  String odPlaceBody(String pharmacy) {
    return '$pharmacy wataona agizo lako na namba yako ya mgonjwa. Ukichagua kuletewa, wataona pia anwani na simu.';
  }

  @override
  String get odPayNote =>
      'Unalipa kwa famasi unapopokea dawa. Hakuna malipo ndani ya programu.';

  @override
  String get odQuantity => 'Idadi ya pakiti';

  @override
  String get odQuantityInvalid => 'Andika idadi kuanzia 1 hadi 20.';

  @override
  String get odPickup => 'Nitachukua';

  @override
  String get odDelivery => 'Niletewe';

  @override
  String get odAddress => 'Anwani ya kuletewa';

  @override
  String get odPhone => 'Namba ya simu';

  @override
  String get odAddressInvalid => 'Andika anwani yenye herufi 10 hadi 200.';

  @override
  String get odPhoneInvalid => 'Andika namba sahihi ya simu.';

  @override
  String get odPrescription => 'Cheti cha dawa';

  @override
  String odSharedAt(String time) {
    return 'Kilichotumwa $time';
  }

  @override
  String get odNeedShare =>
      'Dawa hii inahitaji cheti. Kwanza tuma cheti chako kwa famasi hii kutoka kwenye Vyeti vya dawa.';

  @override
  String get odRefused =>
      'Agizo halikukubaliwa. Huenda una maagizo mengi yaliyo wazi, au cheti hakifai tena.';

  @override
  String get odRefusedDelivery =>
      'Agizo halikukubaliwa. Huenda famasi hii haileti dawa. Jaribu kuchukua mwenyewe.';

  @override
  String get odMineTitle => 'Maagizo yangu ya dawa';

  @override
  String get odMineHint => 'Fuatilia na uthibitishe';

  @override
  String get odNone => 'Bado hujaagiza dawa';

  @override
  String get odPharmacy => 'Famasi';

  @override
  String get odDetailTitle => 'Agizo';

  @override
  String odAsked(int count) {
    return 'Pakiti zilizoombwa: $count';
  }

  @override
  String odAccepted(int count, String price) {
    return 'Zinazopatikana: $count, $price kwa pakiti';
  }

  @override
  String odTotal(String total) {
    return 'Jumla $total';
  }

  @override
  String odRespondBy(String time) {
    return 'Hatua hii inaisha $time';
  }

  @override
  String get odCodeTitle => 'Namba ya kupokea';

  @override
  String get odCodeWarning =>
      'Mpe mfamasia namba hii pale tu unapopokea dawa. Usiitume kwa mtu.';

  @override
  String get odConfirm => 'Thibitisha agizo';

  @override
  String odConfirmBody(String total) {
    return 'Utalipa $total unapopokea. Famasi itakuwekea dawa.';
  }

  @override
  String get odCancel => 'Futa agizo';

  @override
  String get odCancelBody => 'Agizo litafutwa na dawa iliyowekwa itaachiwa.';

  @override
  String get odChanged =>
      'Agizo limebadilika au hatua hii haiwezekani tena. Angalia hali yake.';

  @override
  String get odStatusSubmitted => 'Linasubiri famasi';

  @override
  String get odStatusAccepted => 'Thibitisha';

  @override
  String get odStatusAwaitingPatient => 'Linasubiri mgonjwa';

  @override
  String get odStatusConfirmed => 'Limethibitishwa';

  @override
  String get odStatusReady => 'Liko tayari';

  @override
  String get odStatusCompleted => 'Limekamilika';

  @override
  String get odStatusRejected => 'Limekataliwa';

  @override
  String get odStatusCancelled => 'Limefutwa';

  @override
  String get odStatusLapsed => 'Halikujibiwa';

  @override
  String get odStatusExpired => 'Muda umeisha';

  @override
  String get odStatusUnknown => 'Hali haijulikani';

  @override
  String get odReasonPrescription => 'Cheti hakitoshi';

  @override
  String get odReasonDelivery => 'Hatuwezi kuleta';

  @override
  String get odQueueTitle => 'Maagizo ya famasi';

  @override
  String get odQueueHint => 'Jibu, andaa na kabidhi';

  @override
  String get odQueueEmpty => 'Hakuna agizo linalosubiri.';

  @override
  String odCanSupply(String medicine) {
    return 'Pakiti unazoweza kutoa: $medicine';
  }

  @override
  String get odAccept => 'Kubali agizo';

  @override
  String get odAcceptBody =>
      'Bei itawekwa kutoka kwenye akiba yako. Mgonjwa atathibitisha kabla dawa haijawekwa.';

  @override
  String get odAcceptRefused =>
      'Haikubaliki. Huenda takwimu za akiba hazitoshi; zisasishe kwanza.';

  @override
  String get odAnswerInvalid => 'Kiasi kisizidi kile kilichoombwa.';

  @override
  String get odAnswerNothing => 'Kama huwezi kutoa chochote, kataa agizo.';

  @override
  String get odRejectReason => 'Sababu ya kukataa';

  @override
  String get odChooseReason => 'Chagua sababu.';

  @override
  String get odReject => 'Kataa agizo';

  @override
  String get odDispenseFirst =>
      'Dawa za cheti: rekodi utoaji kwenye cheti kabla ya kukabidhi.';

  @override
  String get odOpenPrescription => 'Fungua cheti';

  @override
  String get odMarkReady => 'Weka alama kuwa tayari';

  @override
  String get odEnterCode => 'Namba ya kupokea (tarakimu 6)';

  @override
  String get odCodeFormat => 'Namba ina tarakimu 6.';

  @override
  String get odHandOver => 'Kabidhi dawa';

  @override
  String get odHandoverRefused =>
      'Haikukabidhiwa. Angalia namba, utoaji wa cheti na hali ya akiba. Baada ya majaribio 5 namba hufungwa.';

  @override
  String get dxLabOrdered => 'Imeombwa';

  @override
  String get dxLabCollected => 'Sampuli imechukuliwa';

  @override
  String get dxLabRecollectionNeeded => 'Sampuli mpya inahitajika';

  @override
  String get dxLabInProgress => 'Iko maabara';

  @override
  String get dxLabCompleted => 'Majibu tayari';

  @override
  String get dxLabCancelled => 'Imefutwa';

  @override
  String get dxImgOrdered => 'Imeombwa';

  @override
  String get dxImgScheduled => 'Imepangiwa muda';

  @override
  String get dxImgPerformed => 'Imefanyika, inasubiri ripoti';

  @override
  String get dxImgReported => 'Ripoti tayari';

  @override
  String get dxImgCancelled => 'Imefutwa';

  @override
  String get dxStatusUnknown => 'Hali haijulikani';

  @override
  String get dxLaboratory => 'Maabara';

  @override
  String get dxCentre => 'Kituo cha picha';

  @override
  String get dxNoResult => 'Bado hakuna majibu';

  @override
  String get dxCritical => 'Hatari';

  @override
  String get dxAwaitingAuthorisation => 'Yameandikwa, bado hayajaidhinishwa';

  @override
  String dxReference(String range) {
    return 'Kiwango cha kawaida: $range';
  }

  @override
  String get dxCorrected => 'Majibu yaliyosahihishwa';

  @override
  String dxScheduledFor(String time) {
    return 'Muda: $time';
  }

  @override
  String dxPreparation(String text) {
    return 'Maandalizi: $text';
  }

  @override
  String get dxFindings => 'Kilichoonekana';

  @override
  String get dxConclusion => 'Hitimisho';

  @override
  String get dxMyLab => 'Vipimo vya maabara';

  @override
  String get dxMyLabHint => 'Rufaa na majibu yako';

  @override
  String get dxNoLab => 'Bado hakuna vipimo';

  @override
  String get dxMyImaging => 'Vipimo vya picha';

  @override
  String get dxMyImagingHint => 'X-ray, ultrasound na ripoti';

  @override
  String get dxNoImaging => 'Bado hakuna vipimo vya picha';

  @override
  String get dxReferrals => 'Vipimo na picha';

  @override
  String get dxReferralsOpen => 'Omba au angalia rufaa';

  @override
  String get dxRequestLab => 'Omba vipimo vya maabara';

  @override
  String get dxRequestImaging => 'Omba kipimo cha picha';

  @override
  String get dxAcknowledge => 'Thibitisha umeona majibu ya hatari';

  @override
  String get dxAcknowledgeBody =>
      'Hii inaandika kwamba umeyaona. Mgonjwa anaweza kuyasoma baada ya hapa.';

  @override
  String get dxCancel => 'Futa rufaa';

  @override
  String get dxCancelBody => 'Rufaa itafutwa.';

  @override
  String get dxChanged => 'Hii imebadilika au hairuhusiwi. Angalia tena.';

  @override
  String get dxLabSearch => 'Tafuta maabara kwa jina';

  @override
  String get dxCentreSearch => 'Tafuta kituo cha picha kwa jina';

  @override
  String get dxSearch => 'Tafuta';

  @override
  String get dxNotOffered => 'Hakuna kinachotolewa hapo';

  @override
  String get dxChooseOne => 'Chagua angalau kimoja';

  @override
  String dxSendTitle(String place) {
    return 'Utume kwa $place?';
  }

  @override
  String get dxSend => 'Tuma rufaa';

  @override
  String get dxRequestRefused =>
      'Rufaa haikukubaliwa. Angalia ulichochagua na kama ushauri bado uko wazi.';

  @override
  String get dxLabWork => 'Kazi za maabara';

  @override
  String get dxImagingWork => 'Kazi za picha';

  @override
  String get dxLabWorkHint => 'Sampuli na majibu';

  @override
  String get dxImagingWorkHint => 'Vipimo na ripoti';

  @override
  String get dxNoWorkplace =>
      'Hujaidhinishwa kwenye kituo chochote kwa kazi hii';

  @override
  String get dxWorkplace => 'Kituo cha kazi';

  @override
  String get dxQueueEmpty => 'Hakuna kinachosubiri';

  @override
  String get dxCollect => 'Chukua sampuli';

  @override
  String get dxReceive => 'Pokea sampuli';

  @override
  String dxAccession(String code) {
    return 'Lebo ya sampuli: $code';
  }

  @override
  String get dxRejectSpecimen => 'Kataa sampuli';

  @override
  String get dxSpecimenHaemolysed => 'Imevunjika chembe (haemolysed)';

  @override
  String get dxSpecimenClotted => 'Imeganda';

  @override
  String get dxSpecimenInsufficient => 'Haitoshi';

  @override
  String get dxSpecimenContainer => 'Chombo si sahihi';

  @override
  String get dxSpecimenMislabelled => 'Lebo si sahihi';

  @override
  String get dxSpecimenOld => 'Imekaa muda mrefu';

  @override
  String get dxOther => 'Nyingine';

  @override
  String get dxEnterResult => 'Andika majibu';

  @override
  String get dxReplaceResult => 'Badilisha majibu';

  @override
  String get dxSaveResult => 'Hifadhi majibu';

  @override
  String get dxResultRefused => 'Majibu hayakukubaliwa. Angalia thamani.';

  @override
  String get dxAnalyte => 'Kilichopimwa';

  @override
  String get dxValue => 'Thamani';

  @override
  String get dxUnit => 'Kipimo (si lazima)';

  @override
  String get dxRange => 'Kiwango cha kawaida (si lazima)';

  @override
  String get dxAddValue => 'Ongeza thamani nyingine';

  @override
  String get dxValueRequired => 'Jaza kilichopimwa na thamani yake';

  @override
  String get dxCorrectionReason => 'Sababu ya kusahihisha';

  @override
  String get dxReasonRequired => 'Chagua sababu';

  @override
  String get dxCorrectionEntry => 'Kosa la uandishi';

  @override
  String get dxCorrectionRepeat => 'Kipimo kimerudiwa';

  @override
  String get dxCorrectionAnalyser => 'Hitilafu ya mashine';

  @override
  String get dxCorrectionSpecimen => 'Tatizo la sampuli';

  @override
  String get dxCorrectionReview => 'Mapitio zaidi';

  @override
  String get dxCorrectionImages => 'Picha si sahihi';

  @override
  String get dxCorrectionNew => 'Taarifa mpya';

  @override
  String get dxAuthorise => 'Idhinisha';

  @override
  String get dxAuthoriseBody =>
      'Je, ni majibu ya hatari? Majibu ya hatari hayaonyeshwi kwa mgonjwa hadi daktari ayaone.';

  @override
  String get dxAuthoriseCritical => 'Ni ya hatari';

  @override
  String get dxAuthoriseNormal => 'Si ya hatari';

  @override
  String get dxSchedule => 'Panga muda';

  @override
  String get dxPerformed => 'Andika kimefanyika';

  @override
  String get dxSafetyBody =>
      'Thibitisha tu kama uchunguzi wa usalama ulifanyika kwa mgonjwa huyu kabla ya kipimo.';

  @override
  String get dxSafetyConfirm => 'Uchunguzi ulifanyika';

  @override
  String get dxWriteReport => 'Andika ripoti';

  @override
  String get dxReplaceReport => 'Badilisha ripoti';

  @override
  String get dxStudyId => 'Namba ya picha';

  @override
  String get dxStudyInvalid =>
      'Namba ya picha: tumia herufi, tarakimu, nukta, _ au -';

  @override
  String get dxReportRequired => 'Andika kilichoonekana na hitimisho';

  @override
  String get dxReportRefused =>
      'Ripoti haikukubaliwa. Aliyeomba kipimo hawezi kuandika ripoti yake.';

  @override
  String get dxSign => 'Saini ripoti';

  @override
  String get dxSignBody =>
      'Kusaini kunatoa ripoti. Je, ni ya hatari? Ripoti ya hatari haionyeshwi kwa mgonjwa hadi daktari aione.';

  @override
  String get dxSignCritical => 'Saini kama ya hatari';

  @override
  String get dxSignNormal => 'Saini, si ya hatari';

  @override
  String get ntfLabResultReady => 'Majibu ya maabara yako tayari';

  @override
  String get ntfLabResultCritical => 'Majibu ya hatari ya maabara: thibitisha';

  @override
  String get ntfLabCriticalUnacknowledged =>
      'Majibu ya hatari hayajathibitishwa: mpigie daktari';

  @override
  String get ntfImagingResultReady => 'Ripoti ya picha iko tayari';

  @override
  String get ntfImagingResultCritical =>
      'Ripoti ya hatari ya picha: thibitisha';

  @override
  String get ntfImagingCriticalUnacknowledged =>
      'Ripoti ya hatari haijathibitishwa: mpigie daktari';

  @override
  String get dxCriticalTitle => 'Majibu ya hatari';

  @override
  String get dxCriticalHint => 'Yanasubiri uthibitishe';

  @override
  String get dxNoCritical => 'Hakuna kinachosubiri';

  @override
  String get dxNotAcknowledged => 'Bado haijathibitishwa';

  @override
  String get ntfOpenFromVisit => 'Fungua ziara ili kusoma';
}
