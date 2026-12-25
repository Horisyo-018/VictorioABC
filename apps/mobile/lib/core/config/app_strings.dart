import 'package:flutter/widgets.dart';

import 'app_strings_regional.dart';
import 'models.dart';

/// Supported languages in Victorio ABC Patient Mobile (English + 11 Philippine languages).
enum AppLanguage {
  en('English', 'Philippines · Default'),
  tl('Tagalog / Filipino', 'Metro Manila & Luzon'),
  ceb('Bisaya / Cebuano', 'Central Visayas & Mindanao'),
  ilo('Ilocano', 'Northern Luzon'),
  hil('Hiligaynon (Ilonggo)', 'Western Visayas'),
  pam('Kapampangan', 'Pampanga & Bulacan'),
  bcl('Bikol (Central Bikol)', 'Bicol Region'),
  war('Waray-Waray', 'Eastern Visayas'),
  pag('Pangasinan', 'Pangasinan & Ilocos'),
  cbk('Chavacano', 'Zamboanga & Cavite'),
  tsg('Tausug', 'Sulu Archipelago'),
  mrw('Maranao', 'Lanao & BARMM');

  const AppLanguage(this.nativeName, this.regionLabel);

  final String nativeName;
  final String regionLabel;
}

/// Inherited scope exposing the active [VabcStrings] instance everywhere in the tree.
class VabcStringsScope extends InheritedWidget {
  const VabcStringsScope({
    required this.strings,
    required super.child,
    super.key,
  });

  final VabcStrings strings;

  @override
  bool updateShouldNotify(VabcStringsScope oldWidget) =>
      oldWidget.strings.language != strings.language;
}

/// Complete localized copy & clinical helpers across English and Philippine languages.
class VabcStrings {
  VabcStrings._(this.language, this._table);

  factory VabcStrings.ofLanguage(AppLanguage language) {
    return VabcStrings._(language, tableFor(language));
  }

  static VabcStrings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VabcStringsScope>();
    return scope?.strings ?? VabcStrings.ofLanguage(AppLanguage.en);
  }

  final AppLanguage language;
  final Map<String, String> _table;

  String t(String key, [Map<String, String> params = const <String, String>{}]) {
    var value = _table[key] ?? _en[key] ?? key;
    params.forEach((k, v) {
      value = value.replaceAll('{$k}', v);
    });
    return value;
  }

  static Map<String, String> tableFor(AppLanguage language) {
    return switch (language) {
      AppLanguage.en => _en,
      AppLanguage.tl => _tl,
      AppLanguage.ceb => _ceb,
      AppLanguage.ilo => _ilo,
      AppLanguage.hil => hiligaynonStrings,
      AppLanguage.pam => kapampanganStrings,
      AppLanguage.bcl => bikolStrings,
      AppLanguage.war => warayStrings,
      AppLanguage.pag => pangasinanStrings,
      AppLanguage.cbk => chavacanoStrings,
      AppLanguage.tsg => tausugStrings,
      AppLanguage.mrw => maranaoStrings,
    };
  }

  static Set<String> get requiredKeys => _en.keys.toSet();

  // Shell & Navigation
  String get navHome => t('navHome');
  String get navQrPass => t('navQrPass');
  String get navScan => t('navScan');
  String get navVisits => t('navVisits');
  String get navProfile => t('navProfile');
  String get woundCheckSemantic => t('woundCheckSemantic');
  String get online => t('online');
  String get offline => t('offline');
  String get nearMeTooltip => t('nearMeTooltip');
  String get remindersTooltip => t('remindersTooltip');
  String get closeTooltip => t('closeTooltip');
  String get themeSummaryLabel => t('themeSummaryLabel');

  // Welcome & Auth
  String get preview => t('preview');
  String get previewTooltip => t('previewTooltip');
  String get needUrgentCare => t('needUrgentCare');
  String openCountLabel(int count) => t('openCountLabel', <String, String>{'count': '$count'});
  String get urgentNoAccountSubtitle => t('urgentNoAccountSubtitle');
  String get victorioNearMe => t('victorioNearMe');
  String get bulacanBranches => t('bulacanBranches');
  String get firstAidGuest => t('firstAidGuest');
  String get firstAidQuickSubtitle => t('firstAidQuickSubtitle');
  String get signUp => t('signUp');
  String get signIn => t('signIn');
  String get back => t('back');
  String get previous => t('previous');
  String stepOfThree(int step) => t('stepOfThree', <String, String>{'step': '$step'});
  String get createAccount => t('createAccount');
  String get stepBasicDetails => t('stepBasicDetails');
  String get stepClinicLocation => t('stepClinicLocation');
  String get stepConsentFinish => t('stepConsentFinish');
  String get progressInfo => t('progressInfo');
  String get progressBranch => t('progressBranch');
  String get progressConsent => t('progressConsent');
  String get emailPhonePatientId => t('emailPhonePatientId');
  String get password => t('password');
  String get showPassword => t('showPassword');
  String get hidePassword => t('hidePassword');
  String get or => t('or');
  String get orSignUpManually => t('orSignUpManually');
  String get continueWithGoogle => t('continueWithGoogle');
  String get signUpWithGoogle => t('signUpWithGoogle');
  String get signedInGoogleToast => t('signedInGoogleToast');
  String get googlePrefilledToast => t('googlePrefilledToast');
  String get newToVictorio => t('newToVictorio');
  String get alreadyHaveAccount => t('alreadyHaveAccount');
  String get fullName => t('fullName');
  String get fullNameHint => t('fullNameHint');
  String get mobileNumber => t('mobileNumber');
  String get mobileNumberHint => t('mobileNumberHint');
  String get continueLabel => t('continueLabel');
  String get barangayMunicipality => t('barangayMunicipality');
  String get barangayHint => t('barangayHint');
  String get preferredHomeBranch => t('preferredHomeBranch');
  String get qrWorksAllBranches => t('qrWorksAllBranches');
  String get newPatient => t('newPatient');
  String get homePrefix => t('homePrefix');
  String get agreeLegalLabel => t('agreeLegalLabel');
  String get termsOfService => t('termsOfService');
  String get privacyPolicyLabel => t('privacyPolicyLabel');
  String get confirmAgeLabel => t('confirmAgeLabel');
  String get optionalMarketingLabel => t('optionalMarketingLabel');
  String get createAccountGenerateQr => t('createAccountGenerateQr');
  String get errSignInRequired => t('errSignInRequired');
  String get errSignUpBasicRequired => t('errSignUpBasicRequired');
  String get errSignUpBasicShort => t('errSignUpBasicShort');
  String get errAcceptLegal => t('errAcceptLegal');
  String get errConfirmAge => t('errConfirmAge');

  // Home
  String get homeEyebrow => t('homeEyebrow');
  String helloPatient(String name) => t('helloPatient', <String, String>{'name': name});
  String get offlineBanner => t('offlineBanner');
  String nextDoseHeader(int doseNumber, String dayLabel) =>
      t('nextDoseHeader', <String, String>{'dose': '$doseNumber', 'day': dayLabel});
  String get pepCompleteHeader => t('pepCompleteHeader');
  String dosesCompletedOf(int completed, int total) =>
      t('dosesCompletedOf', <String, String>{'done': '$completed', 'total': '$total'});
  String get regimenName => t('regimenName');
  String get viewQrPass => t('viewQrPass');
  String get bookVisit => t('bookVisit');
  String get quickActions => t('quickActions');
  String get closestOpenClinic => t('closestOpenClinic');
  String get scanWoundCat1 => t('scanWoundCat1');
  String get preVisitCheck => t('preVisitCheck');
  String get medicalInfoQr => t('medicalInfoQr');
  String get allergiesAndWeight => t('allergiesAndWeight');
  String get firstAidGuide => t('firstAidGuide');
  String get dohCatCare => t('dohCatCare');
  String get attachedToQrPass => t('attachedToQrPass');
  String nurseVerifiesOnScan(String site, String animal) =>
      t('nurseVerifiesOnScan', <String, String>{'site': site, 'animal': animal});
  String get newBiteOrContact => t('newBiteOrContact');
  String get tapCenterScanHint => t('tapCenterScanHint');
  String get scanAction => t('scanAction');
  String get glanceDoses => t('glanceDoses');
  String get glanceBranch => t('glanceBranch');
  String get glanceAllergy => t('glanceAllergy');

  // QR Pass
  String get qrEyebrow => t('qrEyebrow');
  String get qrTitle => t('qrTitle');
  String get qrSubtitle => t('qrSubtitle');
  String get digitalPassportHeader => t('digitalPassportHeader');
  String get offlineReady => t('offlineReady');
  String get synced => t('synced');
  String get copyId => t('copyId');
  String copiedPatientId(String uid) => t('copiedPatientId', <String, String>{'uid': uid});
  String homeBranchLine(String code, String name) =>
      t('homeBranchLine', <String, String>{'code': code, 'name': name});
  String get boostOn => t('boostOn');
  String get boostOff => t('boostOff');
  String nextDoseBanner(
    int dose,
    String day,
    String date,
    String code,
    String branch,
  ) =>
      t('nextDoseBanner', <String, String>{
        'dose': '$dose',
        'day': day,
        'date': date,
        'code': code,
        'branch': branch,
      });
  String get allDosesComplete => t('allDosesComplete');
  String get medicalIntakeInQr => t('medicalIntakeInQr');
  String get editInfo => t('editInfo');
  String get weightLabel => t('weightLabel');
  String get bloodLabel => t('bloodLabel');
  String get tetanusLabel => t('tetanusLabel');
  String allergiesPrefix(String allergies) =>
      t('allergiesPrefix', <String, String>{'allergies': allergies});
  String get openFullMedicalQr => t('openFullMedicalQr');
  String get linkedPreVisitTriage => t('linkedPreVisitTriage');
  String triagePreviewDetails(String site, String animal, int pct) =>
      t('triagePreviewDetails', <String, String>{
        'site': site,
        'animal': animal,
        'pct': '$pct',
      });
  String get noUnverifiedWoundHint => t('noUnverifiedWoundHint');
  String get woundCheckAction => t('woundCheckAction');

  // Wound Check
  String get triageEyebrow => t('triageEyebrow');
  String get triageTitle => t('triageTitle');
  String get triageSubtitle => t('triageSubtitle');
  String get clinicalSafetyNotice => t('clinicalSafetyNotice');
  String get step1Title => t('step1Title');
  String get step1Subtitle => t('step1Subtitle');
  String get qContactType => t('qContactType');
  String get qSkinBroken => t('qSkinBroken');
  String get qAnimalStatus => t('qAnimalStatus');
  String get qWashed15Min => t('qWashed15Min');
  String get cat1Hint => t('cat1Hint');
  String get submitCat1Btn => t('submitCat1Btn');
  String get cat1LoggedToast => t('cat1LoggedToast');
  String get step2Title => t('step2Title');
  String get viewfinderTitle => t('viewfinderTitle');
  String get viewfinderHint => t('viewfinderHint');
  String get edgeOfflineReady => t('edgeOfflineReady');
  String get uiDemoMode => t('uiDemoMode');
  String get animalAndBodySite => t('animalAndBodySite');
  String get demoCategoryToPreview => t('demoCategoryToPreview');
  String get captureAndPreview => t('captureAndPreview');
  String get pickPhoto => t('pickPhoto');
  String previewReadyToast(String source, String code) =>
      t('previewReadyToast', <String, String>{'source': source, 'code': code});
  String get preliminaryAiSuggestion => t('preliminaryAiSuggestion');
  String previewMeta(String urgency, int pct, String mode) =>
      t('previewMeta', <String, String>{
        'urgency': urgency,
        'pct': '$pct',
        'mode': mode,
      });
  String intakeAnswersPrefix(String summary) =>
      t('intakeAnswersPrefix', <String, String>{'summary': summary});
  String get immediateFirstAidStrip => t('immediateFirstAidStrip');
  String get attachedBookVisit => t('attachedBookVisit');
  String get attachAndBookVisit => t('attachAndBookVisit');
  String get triageHistoryHeader => t('triageHistoryHeader');
  String screeningPrefix(String summary) =>
      t('screeningPrefix', <String, String>{'summary': summary});
  String verifiedMeta(String date, String catCode, String by) =>
      t('verifiedMeta', <String, String>{'date': date, 'cat': catCode, 'by': by});
  String unverifiedMeta(String date, int pct, String mode) =>
      t('unverifiedMeta', <String, String>{'date': date, 'pct': '$pct', 'mode': mode});

  // Camera-First Scanner, Goal Gradient, Peak-End & Decluttered Hubs
  String get scannerCat23Tab => t('scannerCat23Tab');
  String get scannerCat1Tab => t('scannerCat1Tab');
  String get cameraShutterLabel => t('cameraShutterLabel');
  String get galleryShort => t('galleryShort');
  String get scanDetailsLabel => t('scanDetailsLabel');
  String get scanDetailsSheetTitle => t('scanDetailsSheetTitle');
  String get scanDetailsSheetSubtitle => t('scanDetailsSheetSubtitle');
  String get pastChecksBtn => t('pastChecksBtn');
  String get cat1ModeSubtitle => t('cat1ModeSubtitle');
  String get shortSafetyHint => t('shortSafetyHint');
  String goalProgressCaption(int pct, int left) => t(
        'goalProgressCaption',
        <String, String>{'pct': '$pct', 'left': '$left'},
      );
  String get goalCompleteCaption => t('goalCompleteCaption');
  String get bookingConfirmedTitle => t('bookingConfirmedTitle');
  String bookingConfirmedSub(
    String code,
    String branch,
    String date,
    String slot,
  ) =>
      t('bookingConfirmedSub', <String, String>{
        'code': code,
        'branch': branch,
        'date': date,
        'slot': slot,
      });
  String get doneLabel => t('doneLabel');
  String get medicalSavedTitle => t('medicalSavedTitle');
  String get medicalSavedSub => t('medicalSavedSub');
  String get triageLoggedTitle => t('triageLoggedTitle');
  String get cat1CalmTitle => t('cat1CalmTitle');
  String get cat1CalmSub => t('cat1CalmSub');
  String get medicalProfileRowTitle => t('medicalProfileRowTitle');
  String medicalProfileRowSub(String weight, String blood) => t(
        'medicalProfileRowSub',
        <String, String>{'weight': weight, 'blood': blood},
      );
  String get healthRecordsHeader => t('healthRecordsHeader');
  String get appAccountHeader => t('appAccountHeader');
  String get upcomingVisitsHeader => t('upcomingVisitsHeader');
  String get pastVisitsHeader => t('pastVisitsHeader');
  String get showQrNow => t('showQrNow');
  String bookingStepOfFour(int step) =>
      t('bookingStepOfFour', <String, String>{'step': '$step'});
  String get bookingStepReason => t('bookingStepReason');
  String get bookingStepClinic => t('bookingStepClinic');
  String get bookingStepSchedule => t('bookingStepSchedule');
  String get bookingStepReview => t('bookingStepReview');
  String get visitPrepVaccine => t('visitPrepVaccine');
  String get visitTetanusBooster => t('visitTetanusBooster');
  String get visitFollowUpSub => t('visitFollowUpSub');
  String get visitInitialSub => t('visitInitialSub');
  String get visitPrepSub => t('visitPrepSub');
  String get visitTetanusSub => t('visitTetanusSub');
  String get visitingForHeader => t('visitingForHeader');
  String get forMyself => t('forMyself');
  String get forDependent => t('forDependent');
  String get dependentNameHint => t('dependentNameHint');
  String get searchBranchHint => t('searchBranchHint');
  String get noBranchesMatch => t('noBranchesMatch');
  String get morningSlots => t('morningSlots');
  String get afternoonSlots => t('afternoonSlots');
  String get changeBtn => t('changeBtn');
  String get clinicNoteLabel => t('clinicNoteLabel');
  String get clinicNoteHint => t('clinicNoteHint');
  String get whatToBringTitle => t('whatToBringTitle');
  String get whatToBringBody => t('whatToBringBody');
  String get navBook => t('navBook');
  String get emailLabel => t('emailLabel');
  String get passwordLabel => t('passwordLabel');
  String get errPasswordShort => t('errPasswordShort');
  String get callBtn => t('callBtn');
  String get mapsBtn => t('mapsBtn');
  String get fbPageBtn => t('fbPageBtn');
  String get clinicPricingLabel => t('clinicPricingLabel');
  String get clinicFaqTitle => t('clinicFaqTitle');
  String get clinicFaqSub => t('clinicFaqSub');
  String get previewModeBadge => t('previewModeBadge');
  String get liveSyncBadge => t('liveSyncBadge');

  // Visits, PEP & Appointments
  String get visitsEyebrow => t('visitsEyebrow');
  String get visitsTitle => t('visitsTitle');
  String get pepScheduleTab => t('pepScheduleTab');
  String get appointmentsTab => t('appointmentsTab');
  String get activePepRegimen => t('activePepRegimen');
  String dosesCountBadge(int done, int total) =>
      t('dosesCountBadge', <String, String>{'done': '$done', 'total': '$total'});
  String get crossBranchContinuityNote => t('crossBranchContinuityNote');
  String doseNodeTitle(int num, String day) =>
      t('doseNodeTitle', <String, String>{'num': '$num', 'day': day});
  String branchLine(String code, String name) =>
      t('branchLine', <String, String>{'code': code, 'name': name});
  String remindersLine(String channels) =>
      t('remindersLine', <String, String>{'channels': channels});
  String administeredByLine(String staff) =>
      t('administeredByLine', <String, String>{'staff': staff});
  String get bookClinicVisit => t('bookClinicVisit');
  String get noAppointmentsYet => t('noAppointmentsYet');
  String get triageAttachedNote => t('triageAttachedNote');
  String get cancelVisit => t('cancelVisit');
  String get bookVisitSubtitle => t('bookVisitSubtitle');
  String get selectBranch => t('selectBranch');
  String get visitType => t('visitType');
  String get preferredDate => t('preferredDate');
  String availableTimeSlots(String code) =>
      t('availableTimeSlots', <String, String>{'code': code});
  String get attachPreliminaryTriage => t('attachPreliminaryTriage');
  String get awaitingClinicianCheck => t('awaitingClinicianCheck');
  String get confirmAppointment => t('confirmAppointment');
  String visitBookedToast(String code, String branch, String date, String slot) =>
      t('visitBookedToast', <String, String>{
        'code': code,
        'branch': branch,
        'date': date,
        'slot': slot,
      });

  // Near Me, Notifications, App Guide
  String nearMeSubtitle(String area) =>
      t('nearMeSubtitle', <String, String>{'area': area});
  String mapPreviewLabel(String area) =>
      t('mapPreviewLabel', <String, String>{'area': area});
  String get mapLegendYou => t('mapLegendYou');
  String get yourCurrentArea => t('yourCurrentArea');
  String get useGpsDemo => t('useGpsDemo');
  String get gpsSetToast => t('gpsSetToast');
  String get clinicDistanceRanking => t('clinicDistanceRanking');
  String get closestClinics => t('closestClinics');
  String get nearestOpen => t('nearestOpen');
  String get directions => t('directions');
  String get bookHere => t('bookHere');
  String get selectClinic => t('selectClinic');
  String directionsTitle(String code, String name) =>
      t('directionsTitle', <String, String>{'code': code, 'name': name});
  String directionsDrive(double km, int mins) => t(
        'directionsDrive',
        <String, String>{'km': km.toStringAsFixed(1), 'mins': '$mins'},
      );
  String get directionsDemoNote => t('directionsDemoNote');
  String selectedBranchSignInToast(String code, String name) =>
      t('selectedBranchSignInToast', <String, String>{'code': code, 'name': name});
  String get remindersTitle => t('remindersTitle');
  String get remindersSubtitle => t('remindersSubtitle');
  String get markAllRead => t('markAllRead');
  String get unread => t('unread');
  String channelsPrefix(String ts, String ch) =>
      t('channelsPrefix', <String, String>{'ts': ts, 'ch': ch});
  String guideButton(int done, int total) =>
      t('guideButton', <String, String>{'done': '$done', 'total': '$total'});
  String guideSheetTitle(int done, int total) =>
      t('guideSheetTitle', <String, String>{'done': '$done', 'total': '$total'});
  String get guideSheetSubtitle => t('guideSheetSubtitle');

  // Profile, Medical QR, Legal & Permissions
  String get profileEyebrow => t('profileEyebrow');
  String get profileTitle => t('profileTitle');
  String get showScannableMedicalQr => t('showScannableMedicalQr');
  String get patientIdentityHeader => t('patientIdentityHeader');
  String get dateOfBirth => t('dateOfBirth');
  String get sexLabel => t('sexLabel');
  String get female => t('female');
  String get male => t('male');
  String get weightRigLabel => t('weightRigLabel');
  String get bloodTypeLabel => t('bloodTypeLabel');
  String get addressMunicipality => t('addressMunicipality');
  String get allergiesAlertsHeader => t('allergiesAlertsHeader');
  String get knownAllergiesTitle => t('knownAllergiesTitle');
  String get knownAllergiesSubtitle => t('knownAllergiesSubtitle');
  String get otherAllergiesLabel => t('otherAllergiesLabel');
  String get otherAllergiesHint => t('otherAllergiesHint');
  String get existingConditionsTitle => t('existingConditionsTitle');
  String get vaccinationMedsHeader => t('vaccinationMedsHeader');
  String get priorRabiesQuestion => t('priorRabiesQuestion');
  String get priorRabiesDetailsLabel => t('priorRabiesDetailsLabel');
  String get priorRabiesDetailsHint => t('priorRabiesDetailsHint');
  String get lastTetanusLabel => t('lastTetanusLabel');
  String get currentMedsLabel => t('currentMedsLabel');
  String get emergencySaveHeader => t('emergencySaveHeader');
  String get emergencyNameLabel => t('emergencyNameLabel');
  String get emergencyPhoneLabel => t('emergencyPhoneLabel');
  String get saveMedicalInfo => t('saveMedicalInfo');
  String get medicalSavedToast => t('medicalSavedToast');
  String get clinicUtilitiesHeader => t('clinicUtilitiesHeader');
  String activeBulacanClinics(int count) =>
      t('activeBulacanClinics', <String, String>{'count': '$count'});
  String get dohGuideTitle => t('dohGuideTitle');
  String get dohGuideSubtitle => t('dohGuideSubtitle');
  String get notifPrivacyTitle => t('notifPrivacyTitle');
  String get notifPrivacySubtitle => t('notifPrivacySubtitle');
  String get offlineModeTitle => t('offlineModeTitle');
  String get offlineActiveSubtitle => t('offlineActiveSubtitle');
  String get onlineSyncSubtitle => t('onlineSyncSubtitle');
  String get signOutPreview => t('signOutPreview');
  String get accessibilitySupport => t('accessibilitySupport');
  String get deleteAccount => t('deleteAccount');
  String policyVersionFooter(String version) =>
      t('policyVersionFooter', <String, String>{'version': version});
  String get medicalQrTitle => t('medicalQrTitle');
  String get medicalQrSubtitle => t('medicalQrSubtitle');
  String allergyAlertEncoded(String allergies) =>
      t('allergyAlertEncoded', <String, String>{'allergies': allergies});
  String get hideClinicScanPreview => t('hideClinicScanPreview');
  String get simulateClinicScan => t('simulateClinicScan');
  String get nurseScanResultTitle => t('nurseScanResultTitle');
  String get firstAidSheetSubtitle => t('firstAidSheetSubtitle');
  String get firstAidImmediateTitle => t('firstAidImmediateTitle');
  String get firstAidStepsBody => t('firstAidStepsBody');
  String get privacySheetTitle => t('privacySheetTitle');
  String get privacySheetSubtitle => t('privacySheetSubtitle');
  String get privacyBannerTitle => t('privacyBannerTitle');
  String get privacyBannerBody => t('privacyBannerBody');
  String get termsSheetSubtitle => t('termsSheetSubtitle');
  String get termsBannerTitle => t('termsBannerTitle');
  String get termsBannerBody => t('termsBannerBody');
  String get clinicalPrivacyStandards => t('clinicalPrivacyStandards');
  String get notifSheetTitle => t('notifSheetTitle');
  String get notifSheetSubtitle => t('notifSheetSubtitle');
  String get pepDoseReminders => t('pepDoseReminders');
  String get pepDoseRemindersSub => t('pepDoseRemindersSub');
  String get promoUpdates => t('promoUpdates');
  String get promoUpdatesSub => t('promoUpdatesSub');
  String get supportSubtitle => t('supportSubtitle');
  String get patientSupportDesk => t('patientSupportDesk');
  String get supportIssueLabel => t('supportIssueLabel');
  String get supportIssueHint => t('supportIssueHint');
  String get supportEmptyError => t('supportEmptyError');
  String get supportSentToast => t('supportSentToast');
  String get completeProfileTitle => t('completeProfileTitle');
  String get completeProfileSub => t('completeProfileSub');
  String get whosVisitingTitle => t('whosVisitingTitle');
  String whosVisitingSub(int count, int max) => t(
        'whosVisitingSub',
        <String, String>{'count': '$count', 'max': '$max'},
      );
  String get completeProfileSheetTitle => t('completeProfileSheetTitle');
  String get completeProfileStep1Sub => t('completeProfileStep1Sub');
  String get completeProfileStep2Sub => t('completeProfileStep2Sub');
  String get switchLabel => t('switchLabel');
  String get switchProfileTooltip => t('switchProfileTooltip');
  String get sendSupportNote => t('sendSupportNote');
  String get deleteAccountSubtitle => t('deleteAccountSubtitle');
  String get deleteAccountWarning => t('deleteAccountWarning');
  String get typeDeleteConfirm => t('typeDeleteConfirm');
  String get deleteEmptyError => t('deleteEmptyError');
  String get deleteConfirmBtn => t('deleteConfirmBtn');
  String get accountDeletedToast => t('accountDeletedToast');
  String get allowCamera => t('allowCamera');
  String get cameraRationale => t('cameraRationale');
  String get allowPhotos => t('allowPhotos');
  String get photosRationale => t('photosRationale');
  String get allowLocation => t('allowLocation');
  String get locationRationale => t('locationRationale');
  String get notNow => t('notNow');

  // Settings
  String get settingsTitle => t('settingsTitle');
  String settingsSummary(bool isDark) =>
      '${isDark ? t('darkModeLabel') : t('lightModeLabel')} · ${language.nativeName}';
  String get settingsAppearanceHeader => t('settingsAppearanceHeader');
  String get darkModeTitle => t('darkModeTitle');
  String get darkModeOnSub => t('darkModeOnSub');
  String get darkModeOffSub => t('darkModeOffSub');
  String get appLanguageTitle => t('appLanguageTitle');
  String get languagePickerTitle => t('languagePickerTitle');
  String get languagePickerSubtitle => t('languagePickerSubtitle');
  String get settingsClinicHeader => t('settingsClinicHeader');
  String get autoBoostQrTitle => t('autoBoostQrTitle');
  String get autoBoostQrSub => t('autoBoostQrSub');
  String get preferredBranchTitle => t('preferredBranchTitle');
  String get chooseBranchTitle => t('chooseBranchTitle');
  String branchUpdatedToast(String branch) =>
      t('branchUpdatedToast', <String, String>{'branch': branch});
  String get hapticsTitle => t('hapticsTitle');
  String get hapticsSub => t('hapticsSub');
  String get reduceMotionTitle => t('reduceMotionTitle');
  String get reduceMotionSub => t('reduceMotionSub');
  String get biometricLockTitle => t('biometricLockTitle');
  String get biometricLockSub => t('biometricLockSub');
  String get reminderLeadTitle => t('reminderLeadTitle');
  String get reminderLeadSub => t('reminderLeadSub');
  String get lead1Hr => t('lead1Hr');
  String get lead3Hrs => t('lead3Hrs');
  String get lead1Day => t('lead1Day');
  String get settingsDemoHeader => t('settingsDemoHeader');
  String get resetGuideTitle => t('resetGuideTitle');
  String get resetGuideSub => t('resetGuideSub');
  String get guideResetToast => t('guideResetToast');
  String get restoreDemoDataTitle => t('restoreDemoDataTitle');
  String get restoreDemoDataSub => t('restoreDemoDataSub');
  String get demoDataRestoredToast => t('demoDataRestoredToast');
  String get clearCacheTitle => t('clearCacheTitle');
  String get clearCacheSub => t('clearCacheSub');
  String get cacheClearedToast => t('cacheClearedToast');
  String get aboutAppHeader => t('aboutAppHeader');
  String get appVersionTitle => t('appVersionTitle');
  String get appVersionSub => t('appVersionSub');

  // Enum & Dynamic Domain Translations
  String dohBadge(DohCategory category) => switch (category) {
        DohCategory.cat1 => t('cat1Badge'),
        DohCategory.cat2 => t('cat2Badge'),
        DohCategory.cat3 => t('cat3Badge'),
      };

  String dohUrgency(DohCategory category) => switch (category) {
        DohCategory.cat1 => t('cat1Urgency'),
        DohCategory.cat2 => t('cat2Urgency'),
        DohCategory.cat3 => t('cat3Urgency'),
      };

  String dohSummary(DohCategory category) => switch (category) {
        DohCategory.cat1 => t('cat1Summary'),
        DohCategory.cat2 => t('cat2Summary'),
        DohCategory.cat3 => t('cat3Summary'),
      };

  String pepStatus(PepDoseStatus status) => switch (status) {
        PepDoseStatus.completed => t('doseCompleted'),
        PepDoseStatus.dueToday => t('doseDueToday'),
        PepDoseStatus.upcoming => t('doseUpcoming'),
        PepDoseStatus.overdue => t('doseOverdue'),
      };

  String branchStatus(BranchStatus status) => switch (status) {
        BranchStatus.active => t('branchActive'),
        BranchStatus.tempClosed => t('branchTempClosed'),
      };

  String appointmentStatus(String status) => switch (status) {
        'Booked' => t('aptBooked'),
        'Completed' => t('aptCompleted'),
        'Cancelled' => t('aptCancelled'),
        _ => status,
      };

  String visitTypeLabel(String visitType) {
    if (visitType.startsWith('Follow-Up PEP Dose')) {
      return visitType.replaceFirst('Follow-Up PEP Dose', t('visitFollowUpPep'));
    }
    if (visitType.startsWith('Initial Bite Assessment')) {
      return visitType.replaceFirst(
        'Initial Bite Assessment',
        t('visitInitialAssessment'),
      );
    }
    if (visitType.startsWith('PrEP Vaccination')) {
      return visitType.replaceFirst('PrEP Vaccination', t('visitPrepVaccine'));
    }
    if (visitType.startsWith('Anti-Tetanus / Booster')) {
      return visitType.replaceFirst(
        'Anti-Tetanus / Booster',
        t('visitTetanusBooster'),
      );
    }
    return visitType;
  }

  String dayLabelText(String raw) {
    return raw.replaceFirst('Day ', '${t('dayWord')} ');
  }

  String onboardingTitle(OnboardingStep step) => switch (step) {
        OnboardingStep.viewQrPass => t('stepQrTitle'),
        OnboardingStep.findNearMe => t('stepNearMeTitle'),
        OnboardingStep.completeMedicalInfo => t('stepMedInfoTitle'),
        OnboardingStep.checkVisits => t('stepVisitsTitle'),
      };

  String onboardingSubtitle(OnboardingStep step) => switch (step) {
        OnboardingStep.viewQrPass => t('stepQrSub'),
        OnboardingStep.findNearMe => t('stepNearMeSub'),
        OnboardingStep.completeMedicalInfo => t('stepMedInfoSub'),
        OnboardingStep.checkVisits => t('stepVisitsSub'),
      };

  String onboardingAction(OnboardingStep step) => switch (step) {
        OnboardingStep.viewQrPass => t('stepQrAction'),
        OnboardingStep.findNearMe => t('stepNearMeAction'),
        OnboardingStep.completeMedicalInfo => t('stepMedInfoAction'),
        OnboardingStep.checkVisits => t('stepVisitsAction'),
      };

  String optionLabel(String canonical) {
    const mapKeys = <String, String>{
      'Touched / Fed Animal': 'optTouchedAnimal',
      'Licked Intact Skin': 'optLickedIntact',
      'Licked Broken Skin': 'optLickedBroken',
      'Scratch / Bite': 'optScratchBite',
      'Intact Skin (No Break)': 'optIntactSkin',
      'Minor Scratch (No Bleeding)': 'optMinorScratch',
      'Bleeding / Deep Bite': 'optBleedingBite',
      'Vaccinated Pet': 'optVaccinatedPet',
      'Unvaccinated Pet': 'optUnvaccinatedPet',
      'Stray / Unknown': 'optStrayUnknown',
      'Dog': 'optDog',
      'Cat': 'optCat',
      'Other': 'optOther',
      'Hand / Finger': 'optHandFinger',
      'Leg / Calf': 'optLegCalf',
      'Arm': 'optArm',
      'Face / Neck': 'optFaceNeck',
      'None Known': 'optNoneKnown',
      'Asthma': 'optAsthma',
      'Diabetes': 'optDiabetes',
      'Hypertension': 'optHypertension',
      'Immunocompromised': 'optImmunocompromised',
      'Pregnant / Breastfeeding': 'optPregnant',
    };
    final key = mapKeys[canonical];
    return key == null ? canonical : t(key);
  }

  List<(String, String)> get privacySections => <(String, String)>[
        (t('priv1Title'), t('priv1Body')),
        (t('priv2Title'), t('priv2Body')),
        (t('priv3Title'), t('priv3Body')),
        (t('priv4Title'), t('priv4Body')),
        (t('priv5Title'), t('priv5Body')),
      ];

  List<(String, String)> get termsSections => <(String, String)>[
        (t('term1Title'), t('term1Body')),
        (t('term2Title'), t('term2Body')),
        (t('term3Title'), t('term3Body')),
        (t('term4Title'), t('term4Body')),
      ];
}

const Map<String, String> _en = <String, String>{
  'navHome': 'Home',
  'navQrPass': 'QR Pass',
  'navScan': 'Scan',
  'navVisits': 'Visits',
  'navProfile': 'Profile',
  'woundCheckSemantic': 'Wound Check',
  'online': 'Online',
  'offline': 'Offline',
  'nearMeTooltip': 'Victorio Near Me',
  'remindersTooltip': 'Reminders',
  'closeTooltip': 'Close',
  'themeSummaryLabel': 'Theme',
  'preview': 'Preview',
  'previewTooltip': 'Preview Demo Patient (VABC-2026-00481)',
  'needUrgentCare': 'Need Urgent Care Right Now?',
  'openCountLabel': '{count} Open',
  'urgentNoAccountSubtitle': 'Immediate care tools available with no account needed.',
  'victorioNearMe': 'Victorio Near Me',
  'bulacanBranches': 'Victorio ABC branches',
  'firstAidGuest': 'First-Aid Guide (Guest)',
  'firstAidQuickSubtitle': '15-min wash · Cat I–III',
  'signUp': 'Sign Up',
  'signIn': 'Sign In',
  'back': 'Back',
  'previous': 'Previous',
  'stepOfThree': 'Step {step} of 3',
  'createAccount': 'Create Account',
  'stepBasicDetails': 'Basic Details',
  'stepClinicLocation': 'Clinic & Location',
  'stepConsentFinish': 'Consent & Finish',
  'progressInfo': '1. Info',
  'progressBranch': '2. Branch',
  'progressConsent': '3. Consent',
  'emailPhonePatientId': 'Email, Mobile Number, or Patient ID',
  'password': 'Password',
  'showPassword': 'Show password',
  'hidePassword': 'Hide password',
  'or': 'or',
  'orSignUpManually': 'or sign up manually',
  'continueWithGoogle': 'Continue with Google (Demo)',
  'signUpWithGoogle': 'Sign up with Google (Demo)',
  'signedInGoogleToast': 'Signed in with Google (Demo) as Maria Santos',
  'googlePrefilledToast': 'Google profile pre-filled (Demo). Confirm branch & consent to finish.',
  'newToVictorio': 'New to Victorio ABC?',
  'alreadyHaveAccount': 'Already have an account?',
  'fullName': 'Full Name',
  'fullNameHint': 'e.g., Juan Dela Cruz',
  'mobileNumber': 'Mobile Number',
  'mobileNumberHint': '+63 917 000 0000',
  'continueLabel': 'Continue',
  'barangayMunicipality': 'Barangay & Municipality',
  'barangayHint': 'e.g., Poblacion, Baliwag, Bulacan',
  'preferredHomeBranch': 'Preferred Home Branch',
  'qrWorksAllBranches': 'Your Digital QR Pass works across all active Victorio ABC branches.',
  'newPatient': 'New Patient',
  'homePrefix': 'Home',
  'agreeLegalLabel': 'I agree to the Victorio ABC Terms of Service and Privacy Policy (RA 10173).',
  'termsOfService': 'Terms of Service',
  'privacyPolicyLabel': 'Privacy Policy (RA 10173)',
  'confirmAgeLabel': 'I confirm I am 18+ or registering as a parent/guardian.',
  'optionalMarketingLabel': 'Optional: Send clinic promos & health updates (SMS/Email).',
  'createAccountGenerateQr': 'Create Account & Generate QR',
  'errSignInRequired': 'Enter your Email/Patient ID and password to sign in.',
  'errSignUpBasicRequired': 'Please enter your full name and mobile number before continuing.',
  'errSignUpBasicShort': 'Please enter your full name and mobile number before creating an account.',
  'errAcceptLegal': 'Please accept the Terms of Service and Privacy Policy (RA 10173).',
  'errConfirmAge': 'Please confirm you are 18+ or registering as a parent or guardian.',
  'homeEyebrow': 'Patient Health Summary',
  'helloPatient': 'Hello, {name}',
  'offlineBanner': 'Offline Mode: QR Pass, Medical Info QR, and cached clinic records stay available.',
  'nextDoseHeader': 'Next Dose: Dose {dose} ({day})',
  'pepCompleteHeader': 'PEP Regimen Complete',
  'dosesCompletedOf': '{done} of {total} doses completed',
  'regimenName': 'DOH 2-Site Intradermal (Days 0, 3, 7, 28)',
  'viewQrPass': 'View QR Pass',
  'bookVisit': 'Book Visit',
  'quickActions': 'Quick Actions',
  'closestOpenClinic': 'Closest open clinic',
  'scanWoundCat1': 'Scan Wound / Cat I',
  'preVisitCheck': 'Pre-visit check',
  'medicalInfoQr': 'Medical Info QR',
  'allergiesAndWeight': 'Allergies & weight',
  'firstAidGuide': 'First-Aid Guide',
  'dohCatCare': 'DOH Cat I–III care',
  'attachedToQrPass': 'Attached to Your QR Pass',
  'nurseVerifiesOnScan': '{site} · {animal}. Nurse verifies upon QR scan.',
  'newBiteOrContact': 'New Bite or Contact?',
  'tapCenterScanHint': 'Tap the center Scan button for Cat I screening or AI wound preview.',
  'scanAction': 'Scan',
  'glanceDoses': 'PEP Progress',
  'glanceBranch': 'Home Clinic',
  'glanceAllergy': 'Allergies',
  'qrEyebrow': 'Clinic Check-In Pass',
  'qrTitle': 'Digital QR Vaccination Passport',
  'qrSubtitle': 'Present at any active Victorio ABC clinic desk for < 3 second check-in and medical intake retrieval.',
  'digitalPassportHeader': 'VICTORIO ABC · DIGITAL PASSPORT',
  'offlineReady': 'Offline Ready',
  'synced': 'Synced',
  'copyId': 'Copy ID',
  'copiedPatientId': 'Copied Patient ID {uid}',
  'homeBranchLine': 'Home Branch: {code} · {name}',
  'boostOn': 'Scan Brightness Boost: ON',
  'boostOff': 'Boost Brightness for Scanner',
  'nextDoseBanner': 'Next: Dose {dose} ({day}) · {date} · {code} {branch}',
  'allDosesComplete': 'All scheduled PEP doses completed',
  'medicalIntakeInQr': 'Medical Intake Encoded in QR',
  'editInfo': 'Edit Info',
  'weightLabel': 'Weight',
  'bloodLabel': 'Blood',
  'tetanusLabel': 'Tetanus',
  'allergiesPrefix': 'Allergies: {allergies}',
  'openFullMedicalQr': 'Open Full Medical QR & Scan Preview',
  'linkedPreVisitTriage': 'Linked Pre-Visit Wound Triage',
  'triagePreviewDetails': '{site} ({animal}) · {pct}% preview confidence. Shown automatically to nurse upon QR scan.',
  'noUnverifiedWoundHint': 'No unverified wound check attached. Need a pre-visit category or Cat I screening?',
  'woundCheckAction': 'Wound Check',
  'triageEyebrow': 'Pre-Visit Triage',
  'triageTitle': 'AI Pre-Visit Wound Check',
  'triageSubtitle': 'Answer quick exposure questions (including Category I intact-skin checks) or preview a wound scan.',
  'clinicalSafetyNotice': 'Clinical Safety Notice: Preliminary AI triage is never a final diagnosis. A licensed Victorio ABC nurse or physician must verify your category upon arrival.',
  'step1Title': 'Step 1 · Exposure & Category I Questions',
  'step1Subtitle': 'Category I exposures have intact skin with no visible wound to scan.',
  'qContactType': 'How did the contact happen?',
  'qSkinBroken': 'Is the skin broken or bleeding?',
  'qAnimalStatus': 'Animal Vaccination / Status',
  'qWashed15Min': 'Washed area with soap & water for 15 minutes?',
  'cat1Hint': 'Answers indicate possible Category I (intact skin). You can submit this assessment directly without uploading a wound photo.',
  'submitCat1Btn': 'Submit Category I Assessment (No Photo Needed)',
  'cat1LoggedToast': 'Category I screening logged (Pending Verification). No photo required.',
  'step2Title': 'Step 2 · Wound Photo Scanner (Demo)',
  'viewfinderTitle': 'Camera Viewfinder Preview',
  'viewfinderHint': 'Good lighting · Sharp focus · Center the bite',
  'edgeOfflineReady': 'Edge Triage Offline Ready',
  'uiDemoMode': 'UI Demo Mode (No AI Backend)',
  'animalAndBodySite': 'Animal & Body Site',
  'demoCategoryToPreview': 'Demo Category Output to Preview',
  'captureAndPreview': 'Capture & Preview',
  'pickPhoto': 'Pick Photo',
  'previewReadyToast': '{source} preview ready: {code} (Pending Verification)',
  'preliminaryAiSuggestion': 'Preliminary AI Suggestion',
  'previewMeta': '{urgency} · {pct}% preview score · {mode}',
  'intakeAnswersPrefix': 'Intake answers: {summary}',
  'immediateFirstAidStrip': 'Immediate First Aid: Wash the area thoroughly with soap and running water for at least 15 minutes.',
  'attachedBookVisit': 'Attached to QR · Book Visit',
  'attachAndBookVisit': 'Attach to QR Pass & Book Visit',
  'triageHistoryHeader': 'Triage Verification History',
  'screeningPrefix': 'Screening: {summary}',
  'verifiedMeta': '{date} · Verified {cat} ({by})',
  'unverifiedMeta': '{date} · {pct}% ({mode})',
  'visitsEyebrow': 'Treatment Timeline',
  'visitsTitle': 'PEP & Clinic Visits',
  'pepScheduleTab': 'PEP Schedule',
  'appointmentsTab': 'Appointments',
  'activePepRegimen': 'Active PEP Regimen',
  'dosesCountBadge': '{done} / {total} Doses',
  'crossBranchContinuityNote': 'Valid across any active Victorio ABC clinic — your QR carries your completed doses.',
  'doseNodeTitle': 'Dose {num} · {day}',
  'branchLine': 'Branch: {code} · {name}',
  'remindersLine': 'Reminders: {channels}',
  'administeredByLine': 'Administered by {staff}',
  'bookClinicVisit': 'Book Clinic Visit',
  'noAppointmentsYet': 'No appointments booked yet.',
  'triageAttachedNote': 'Preliminary AI wound triage attached for nurse review',
  'cancelVisit': 'Cancel Visit',
  'bookVisitSubtitle': 'Select any active Victorio ABC branch — your EHR and QR Pass work across all locations.',
  'selectBranch': 'Select Branch',
  'visitType': 'Visit Type',
  'preferredDate': 'Preferred Date',
  'availableTimeSlots': 'Available Time Slots ({code})',
  'attachPreliminaryTriage': 'Attach Preliminary AI Wound Triage',
  'awaitingClinicianCheck': 'Awaiting clinician check',
  'confirmAppointment': 'Confirm Clinic Appointment',
  'visitBookedToast': 'Visit booked at {code} {branch} · {date} ({slot})',
  'nearMeSubtitle': 'Nearest active clinics from {area} (UI demo distances).',
  'mapPreviewLabel': 'Clinic Map Preview · {area}',
  'mapLegendYou': 'You',
  'yourCurrentArea': 'Your Current Area (Demo)',
  'useGpsDemo': 'Use GPS (Demo)',
  'gpsSetToast': 'Demo location set to Baliwag, Bulacan',
  'clinicDistanceRanking': 'Clinic Distance Ranking',
  'closestClinics': 'Closest Clinics',
  'nearestOpen': 'Nearest Open',
  'directions': 'Directions',
  'bookHere': 'Book Here',
  'selectClinic': 'Select Clinic',
  'directionsTitle': 'Directions to {code} · {name}',
  'directionsDrive': '{km} km · ~{mins} min drive',
  'directionsDemoNote': 'Demo preview: Live turn-by-turn GPS opens Apple Maps / Google Maps when location services are wired.',
  'selectedBranchSignInToast': 'Selected {code} {name}. Sign in or tap "Preview Demo Patient" to book.',
  'remindersTitle': 'PEP & Visit Reminders',
  'remindersSubtitle': 'Automated reminders delivered across SMS, Email, and Mobile Push.',
  'markAllRead': 'Mark all read',
  'unread': 'Unread',
  'channelsPrefix': '{ts} · Channels: {ch}',
  'guideButton': 'Guide · {done}/{total}',
  'guideSheetTitle': 'Get to Know Victorio ABC ({done}/{total})',
  'guideSheetSubtitle': 'Complete these 5 quick steps to explore the app. This guide button disappears automatically when finished.',
  'profileEyebrow': 'Electronic Health Record',
  'profileTitle': 'Patient Profile & Medical Info',
  'showScannableMedicalQr': 'Show Scannable Medical Info QR (Demo)',
  'patientIdentityHeader': 'Patient Identity',
  'dateOfBirth': 'Date of Birth',
  'sexLabel': 'Sex',
  'female': 'Female',
  'male': 'Male',
  'weightRigLabel': 'Weight (kg · for RIG)',
  'bloodTypeLabel': 'Blood Type',
  'addressMunicipality': 'Address / Municipality',
  'allergiesAlertsHeader': 'Allergies & Clinical Alerts',
  'knownAllergiesTitle': 'Known Drug, Vaccine, or Food Allergies',
  'knownAllergiesSubtitle': 'Checked by Victorio ABC nurses before ARV, RIG, or Tetanus.',
  'otherAllergiesLabel': 'Other Allergies / Reactions (Optional)',
  'otherAllergiesHint': 'e.g., Sulfa drugs, seafood, mild rash',
  'existingConditionsTitle': 'Existing Medical Conditions',
  'vaccinationMedsHeader': 'Vaccination & Medications',
  'priorRabiesQuestion': 'Previous Anti-Rabies Vaccination (PEP / PrEP)?',
  'priorRabiesDetailsLabel': 'Year & Clinic of Prior Rabies Shot',
  'priorRabiesDetailsHint': 'e.g., 2024 · Victorio ABC Baliwag',
  'lastTetanusLabel': 'Last Tetanus Toxoid Shot',
  'currentMedsLabel': 'Current Medications / Blood Thinners',
  'emergencySaveHeader': 'Emergency Contact & Save',
  'emergencyNameLabel': 'Emergency Contact Name',
  'emergencyPhoneLabel': 'Emergency Contact Phone',
  'saveMedicalInfo': 'Save Medical Info',
  'medicalSavedToast': 'Medical info & allergies saved and updated in your scannable QR.',
  'clinicUtilitiesHeader': 'Clinic Utilities',
  'activeBulacanClinics': '{count} active clinics',
  'dohGuideTitle': 'DOH Exposure & First-Aid Guide',
  'dohGuideSubtitle': 'Category I, II, III rules & 15-minute wound wash',
  'notifPrivacyTitle': 'Notification & Privacy Preferences',
  'notifPrivacySubtitle': 'PEP reminders & optional promo updates',
  'offlineModeTitle': 'Offline Mode Preview',
  'offlineActiveSubtitle': 'Offline active: QR Pass & local triage stay available.',
  'onlineSyncSubtitle': 'Online: syncs automatically when connected.',
  'signOutPreview': 'Sign Out of Preview',
  'accessibilitySupport': 'Accessibility & Support',
  'deleteAccount': 'Delete Account',
  'policyVersionFooter': 'Victorio ABC · Policy {version}',
  'medicalQrTitle': 'Scannable Medical Info QR',
  'medicalQrSubtitle': 'Clinic staff scan this QR to read your allergies, weight for RIG dosing, and prior vaccination status.',
  'allergyAlertEncoded': 'Allergy Alert Encoded: {allergies}',
  'hideClinicScanPreview': 'Hide Clinic Scan Preview',
  'simulateClinicScan': 'Simulate Clinic Scan (Demo)',
  'nurseScanResultTitle': 'Nurse Intake Scan Result (Simulated < 3s Retrieval)',
  'firstAidSheetSubtitle': 'Based on DOH Administrative Order No. 2018-0013.',
  'firstAidImmediateTitle': 'Immediate First Aid (Do This Right Away)',
  'firstAidStepsBody': '1. Wash the bite or scratch immediately with soap and clean running water for at least 15 minutes.\n2. Apply povidone-iodine or 70% alcohol if available.\n3. Do not apply garlic, herbs, or tight bandages over the wound.\n4. Visit any active Victorio ABC branch for clinician assessment.',
  'privacySheetTitle': 'Privacy Policy',
  'privacySheetSubtitle': 'Policy v2026.1 · Republic Act No. 10173',
  'privacyBannerTitle': 'Philippine Data Privacy Act of 2012 (RA 10173)',
  'privacyBannerBody': 'Victorio Animal Bite Center protects your clinical records, wound images, and contact details across all active branches.',
  'termsSheetSubtitle': 'Victorio ABC Patient Portal · Effective 2026',
  'termsBannerTitle': 'Clinical Safety & Acceptable Use',
  'termsBannerBody': 'By creating a Patient Portal account, you agree to provide accurate health and allergy data for safe clinic vaccination.',
  'clinicalPrivacyStandards': 'Clinical Privacy Standards',
  'notifSheetTitle': 'Notifications & Privacy',
  'notifSheetSubtitle': 'Manage essential clinical dose reminders separately from promotional updates.',
  'pepDoseReminders': 'PEP Dose Reminders',
  'pepDoseRemindersSub': 'Day 0, Day 3, Day 7, and Day 28 SMS, Push & Email alerts.',
  'promoUpdates': 'Promotional & Clinic Updates',
  'promoUpdatesSub': 'Optional branch openings, rabies awareness & wellness promos.',
  'supportSubtitle': 'Report VoiceOver/TalkBack barriers or get help with your Victorio ABC account.',
  'patientSupportDesk': 'Patient Support Desk',
  'supportIssueLabel': 'Accessibility or Account Issue',
  'supportIssueHint': 'Describe what you need help with or where screen-reader focus failed.',
  'supportEmptyError': 'Please enter your question or accessibility issue first.',
  'supportSentToast': 'Support note logged (demo). Contact care@victorioabc.ph or (044) 766-1021.',
  'completeProfileTitle': 'Complete your patient profile',
  'completeProfileSub': 'Add mobile number, DOB, and emergency contact for faster QR check-in.',
  'whosVisitingTitle': "Who's Visiting?",
  'whosVisitingSub': 'Switch active QR Passport & booking profile ({count}/{max} dependents)',
  'completeProfileSheetTitle': 'Complete Your Patient Profile',
  'completeProfileStep1Sub': 'Step 1 of 2 · Required clinical identity & ICE contact',
  'completeProfileStep2Sub': 'Step 2 of 2 · Medical baseline & family dependents',
  'switchLabel': 'Switch',
  'switchProfileTooltip': 'Switch profile',
  'sendSupportNote': 'Send Support Note (Demo)',
  'deleteAccountSubtitle': 'Permanently remove your Patient Portal account and locally cached EHR preview.',
  'deleteAccountWarning': 'Deleting your account clears your Digital QR Pass, medical allergy summary, and appointment records from this device.',
  'typeDeleteConfirm': 'Type DELETE to confirm',
  'deleteEmptyError': 'Type DELETE in uppercase to confirm account deletion.',
  'deleteConfirmBtn': 'Permanently Delete Account',
  'accountDeletedToast': 'Your demo account and local records have been deleted.',
  'allowCamera': 'Allow Camera Access',
  'cameraRationale': 'Victorio ABC uses your camera only to capture a wound photo for pre-visit DOH category screening.',
  'allowPhotos': 'Allow Photo Library Access',
  'photosRationale': 'Victorio ABC accesses only the wound photo you select for pre-visit DOH category screening.',
  'allowLocation': 'Allow Location Access',
  'locationRationale': 'Victorio ABC uses your location only to rank nearby open clinics and estimate travel distance.',
  'notNow': 'Not Now',
  'settingsTitle': 'Settings',
  'settingsAppearanceHeader': 'Appearance & Language',
  'darkModeTitle': 'Dark Mode',
  'darkModeOnSub': 'Dark surfaces & light text (brand colors preserved)',
  'darkModeOffSub': 'Light surfaces & classic paper canvas',
  'appLanguageTitle': 'App Language',
  'languagePickerTitle': 'Select Language',
  'languagePickerSubtitle': 'Choose English or any supported Philippine language to translate all screens live.',
  'settingsClinicHeader': 'Clinic & App Preferences (Demo)',
  'autoBoostQrTitle': 'Auto-Boost QR Brightness',
  'autoBoostQrSub': 'Maximize QR scanner contrast automatically when opening QR Pass',
  'preferredBranchTitle': 'Preferred Home Branch',
  'chooseBranchTitle': 'Choose Home Branch',
  'branchUpdatedToast': 'Preferred branch switched to {branch}',
  'hapticsTitle': 'Tactile Haptics',
  'hapticsSub': 'Subtle vibration feedback on buttons and tabs',
  'reduceMotionTitle': 'Reduce Motion Preview',
  'reduceMotionSub': 'Minimize screen slide and reveal transitions',
  'biometricLockTitle': 'Face ID / Biometric Pass Lock (Demo)',
  'biometricLockSub': 'Require device unlock before viewing Medical Intake QR',
  'reminderLeadTitle': 'Dose Reminder Timing',
  'reminderLeadSub': 'How early to alert before your scheduled PEP dose',
  'lead1Hr': '1 hr before',
  'lead3Hrs': '3 hrs before',
  'lead1Day': '1 day before',
  'settingsDemoHeader': 'Demo Tools & Controls',
  'resetGuideTitle': 'Reset 5-Step App Guide',
  'resetGuideSub': 'Show the floating bottom-right onboarding guide again',
  'guideResetToast': '5-Step App Guide reset and visible again.',
  'restoreDemoDataTitle': 'Restore Sample Records',
  'restoreDemoDataSub': 'Reset sample appointments & notifications',
  'demoDataRestoredToast': 'Sample clinic appointments and records restored.',
  'clearCacheTitle': 'Clear Local Offline Cache (Demo)',
  'clearCacheSub': 'Keep account signed in, clear temporary preview drafts',
  'cacheClearedToast': 'Temporary local demo cache cleared.',
  'aboutAppHeader': 'About Victorio ABC',
  'appVersionTitle': 'Victorio ABC Patient Mobile',
  'appVersionSub': 'Version 1.0.0 · UI Prototype (Offline Demo)',
  'lightModeLabel': 'Light Mode',
  'darkModeLabel': 'Dark Mode',
  'cat1Badge': 'CAT I · Wash Only',
  'cat2Badge': 'CAT II · ARV Required',
  'cat3Badge': 'CAT III · ARV + RIG Urgent',
  'cat1Urgency': 'Low Risk · Standard Care',
  'cat2Urgency': 'Moderate · Same-Day Visit',
  'cat3Urgency': 'High Urgency · Immediate Clinic Care',
  'cat1Summary': 'Touching/feeding animals or licks on intact skin. Immediate soap-and-water washing; no ARV/RIG usually required unless advised by clinician.',
  'cat2Summary': 'Nibbling of uncovered skin, minor scratches, or abrasions without bleeding. Requires immediate wound washing and anti-rabies vaccine (ARV).',
  'cat3Summary': 'Single or multiple transdermal bites/scratches, licks on broken skin, or head/neck exposure. Requires immediate wound wash, ARV, and RIG.',
  'statusPendingVerify': 'Pending Verification',
  'statusProviderVerified': 'Provider Verified',
  'statusOverridden': 'Overridden by Provider',
  'doseCompleted': 'Completed',
  'doseDueToday': 'Due Today',
  'doseUpcoming': 'Upcoming',
  'doseOverdue': 'Overdue',
  'branchActive': 'Active',
  'branchTempClosed': 'Temp. Closed',
  'aptBooked': 'Booked',
  'aptCompleted': 'Completed',
  'aptCancelled': 'Cancelled',
  'visitFollowUpPep': 'Follow-Up PEP Dose',
  'visitInitialAssessment': 'Initial Bite Assessment',
  'dayWord': 'Day',
  'stepQrTitle': 'View Digital QR Pass',
  'stepQrSub': 'Open QR Pass to see your < 3s check-in code & encoded medical summary.',
  'stepQrAction': 'Open QR Pass',
  'stepWoundTitle': 'Try Wound Check / Cat I Screening',
  'stepWoundSub': 'Use the center scan button for Category I questions or wound preview.',
  'stepWoundAction': 'Open Scanner',
  'stepNearMeTitle': 'Explore Victorio Near Me',
  'stepNearMeSub': 'Find the nearest active Victorio ABC clinic by area.',
  'stepNearMeAction': 'Find Clinic',
  'stepMedInfoTitle': 'Save Patient Medical Info & Allergies',
  'stepMedInfoSub': 'Keep weight, allergies, and prior shots ready for nurse QR scanning.',
  'stepMedInfoAction': 'Go to Profile',
  'stepVisitsTitle': 'Review PEP Schedule & Appointments',
  'stepVisitsSub': 'Check your Day 0–28 dose timeline or book a cross-branch visit.',
  'stepVisitsAction': 'Open Visits',
  'optTouchedAnimal': 'Touched / Fed Animal',
  'optLickedIntact': 'Licked Intact Skin',
  'optLickedBroken': 'Licked Broken Skin',
  'optScratchBite': 'Scratch / Bite',
  'optIntactSkin': 'Intact Skin (No Break)',
  'optMinorScratch': 'Minor Scratch (No Bleeding)',
  'optBleedingBite': 'Bleeding / Deep Bite',
  'optVaccinatedPet': 'Vaccinated Pet',
  'optUnvaccinatedPet': 'Unvaccinated Pet',
  'optStrayUnknown': 'Stray / Unknown',
  'optDog': 'Dog',
  'optCat': 'Cat',
  'optOther': 'Other',
  'optHandFinger': 'Hand / Finger',
  'optLegCalf': 'Leg / Calf',
  'optArm': 'Arm',
  'optFaceNeck': 'Face / Neck',
  'optNoneKnown': 'None Known',
  'optAsthma': 'Asthma',
  'optDiabetes': 'Diabetes',
  'optHypertension': 'Hypertension',
  'optImmunocompromised': 'Immunocompromised',
  'optPregnant': 'Pregnant / Breastfeeding',
  'priv1Title': '1. Health & Identity Data We Collect',
  'priv1Body': 'We collect your name, date of birth, sex, weight (needed for Rabies Immunoglobulin dosing), contact details, emergency contact, known allergies, and prior rabies/tetanus vaccination history.',
  'priv2Title': '2. Cross-Branch Care Continuity',
  'priv2Body': 'Your Patient ID, Digital QR Pass, PEP schedule, and medical intake summary are accessible to authorized Victorio ABC nurses and physicians across all active branches so you can receive follow-up doses at any branch without restarting treatment.',
  'priv3Title': '3. Clinical Record & QR Safeguards',
  'priv3Body': 'Your Digital QR Pass and clinical intake details are stored in private encrypted storage and used solely for clinic check-in and cross-branch PEP scheduling.',
  'priv4Title': '4. Offline QR Cache & Reminders',
  'priv4Body': 'Your Digital QR Pass and medical intake summary are cached locally on your device so clinic staff can scan them even during weak internet connectivity. Essential PEP alerts and optional clinic promos are controlled separately in Preferences.',
  'priv5Title': '5. Your Rights, Deletion & Prototype Notice',
  'priv5Body': 'Under RA 10173, you can access, correct, or permanently delete your account inside Profile Settings at any time. Note: This mobile build is a local UI demo using sample data with no server transmission.',
  'term1Title': '1. Clinical Non-Diagnosis Disclaimer',
  'term1Body': 'A licensed Victorio ABC nurse or physician physically inspects and verifies every patient exposure in clinic before administering PEP or RIG.',
  'term2Title': '2. Cross-Branch Appointments & QR Pass',
  'term2Body': 'Your Digital QR Vaccination Passport lets any active Victorio ABC branch access your allergy and PEP schedule. Arrive on your scheduled Day 0, Day 3, Day 7, or Day 28 date for continuous protection.',
  'term3Title': '3. Accurate Allergy & Age Information',
  'term3Body': 'Patients (or parents/guardians for minors under 18) must keep drug allergies, tetanus history, and weight accurate because Rabies Immunoglobulin (RIG) dosing depends on body weight.',
  'term4Title': '4. Local Demo Environment',
  'term4Body': 'This build runs offline in demo mode with synthetic patient records (Maria Santos · VABC-2026-00481) and no live medical record persistence or payment billing.',
  'scannerCat23Tab': 'Category II / III',
  'scannerCat1Tab': 'Category I',
  'cameraShutterLabel': 'Capture & Preview',
  'galleryShort': 'Gallery',
  'scanDetailsLabel': 'Details',
  'scanDetailsSheetTitle': 'Scan Details',
  'scanDetailsSheetSubtitle': 'Select animal, bite site, and preview category before capturing.',
  'pastChecksBtn': 'History',
  'cat1ModeSubtitle': 'Intact skin with no visible wound or bleeding. Answer quick exposure checks.',
  'shortSafetyHint': 'Preliminary AI guidance only — verified by a clinician on arrival.',
  'goalProgressCaption': '{pct}% complete · {left} more to full protection',
  'goalCompleteCaption': '100% complete · Full PEP series finished',
  'bookingConfirmedTitle': 'Appointment Confirmed',
  'bookingConfirmedSub': 'Your slot at {code} {branch} is reserved for {date} at {slot}.',
  'doneLabel': 'Done',
  'medicalSavedTitle': 'Medical QR Updated',
  'medicalSavedSub': 'Clinic nurses will see your updated weight, allergies, and contact on scan.',
  'triageLoggedTitle': 'Pre-Visit Check Ready',
  'cat1CalmTitle': 'Low-Risk Check Logged',
  'cat1CalmSub': 'No wound photo needed. Wash the area with soap and water for 15 minutes and confirm with a clinician if unsure.',
  'medicalProfileRowTitle': 'Medical Intake & Identity',
  'medicalProfileRowSub': '{weight} kg · Blood {blood} · Edit profile',
  'healthRecordsHeader': 'Health & Clinic',
  'appAccountHeader': 'App & Account',
  'upcomingVisitsHeader': 'Upcoming',
  'pastVisitsHeader': 'Past Visits',
  'showQrNow': 'Show QR Pass',
  'bookingStepOfFour': 'Step {step} of 4',
  'bookingStepReason': 'Reason for Visit',
  'bookingStepClinic': 'Choose Clinic',
  'bookingStepSchedule': 'Date & Time',
  'bookingStepReview': 'Review & Confirm',
  'visitPrepVaccine': 'PrEP Vaccination',
  'visitTetanusBooster': 'Anti-Tetanus / Booster',
  'visitFollowUpSub': 'Scheduled Day 3, 7, or 28 anti-rabies shot',
  'visitInitialSub': 'New bite or scratch check + vaccine',
  'visitPrepSub': 'Pre-exposure protection for pet owners & riders',
  'visitTetanusSub': 'Tetanus toxoid or post-bite booster dose',
  'visitingForHeader': 'Who is this visit for?',
  'forMyself': 'Myself',
  'forDependent': 'Dependent',
  'dependentNameHint': 'Dependent\'s full name',
  'searchBranchHint': 'Search branch, city, or area...',
  'noBranchesMatch': 'No matching branches found.',
  'morningSlots': 'Morning',
  'afternoonSlots': 'Afternoon',
  'changeBtn': 'Change',
  'clinicNoteLabel': 'Note for clinic team (optional)',
  'clinicNoteHint': 'e.g., bite time, wound wash, or questions',
  'whatToBringTitle': 'What to bring',
  'whatToBringBody': 'Digital QR Pass · Valid ID · Past vaccine card (if any)',
  'navBook': 'Book',
  'emailLabel': 'Email Address',
  'passwordLabel': 'Password (min 6 chars)',
  'errPasswordShort': 'Please enter a password with at least 6 characters.',
  'callBtn': 'Call',
  'mapsBtn': 'Maps',
  'fbPageBtn': 'FB Page',
  'clinicPricingLabel': 'Clinic Rates',
  'clinicFaqTitle': 'Clinic FAQs',
  'clinicFaqSub': 'Common questions synced from Victorio ABC',
  'previewModeBadge': 'Preview Mode',
  'liveSyncBadge': 'Live Synced',
};

const Map<String, String> _tl = <String, String>{
  'navHome': 'Tahanan',
  'navQrPass': 'QR Pass',
  'navScan': 'Suri',
  'navVisits': 'Bisita',
  'navProfile': 'Profile',
  'woundCheckSemantic': 'Suri ng Sugat',
  'online': 'Online',
  'offline': 'Offline',
  'nearMeTooltip': 'Victorio Malapit sa Akin',
  'remindersTooltip': 'Mga Paalala',
  'closeTooltip': 'Isara',
  'themeSummaryLabel': 'Tema',
  'preview': 'Silipin',
  'previewTooltip': 'Silipin ang Demo Pasyente (VABC-2026-00481)',
  'needUrgentCare': 'Kailangan ng Agarang Lunas Ngayon?',
  'openCountLabel': '{count} Bukas',
  'urgentNoAccountSubtitle': 'Agarang gabay at klinika kahit walang account.',
  'victorioNearMe': 'Victorio Malapit sa Akin',
  'bulacanBranches': 'Mga sangay ng Victorio ABC',
  'firstAidGuest': 'Paunang Lunas (Bisita)',
  'firstAidQuickSubtitle': '15-min hugas · Cat I–III',
  'signUp': 'Mag-sign Up',
  'signIn': 'Mag-sign In',
  'back': 'Bumalik',
  'previous': 'Nakaraan',
  'stepOfThree': 'Hakbang {step} sa 3',
  'createAccount': 'Gumawa ng Account',
  'stepBasicDetails': 'Pangunahing Impormasyon',
  'stepClinicLocation': 'Klinika at Lokasyon',
  'stepConsentFinish': 'Pahintulot at Tapusin',
  'progressInfo': '1. Info',
  'progressBranch': '2. Sangay',
  'progressConsent': '3. Pagsang-ayon',
  'emailPhonePatientId': 'Email, Numero ng Mobile, o Patient ID',
  'password': 'Password',
  'showPassword': 'Ipakita ang password',
  'hidePassword': 'Itago ang password',
  'or': 'o',
  'orSignUpManually': 'o mag-sign up nang manu-mano',
  'continueWithGoogle': 'Magpatuloy gamit ang Google (Demo)',
  'signUpWithGoogle': 'Mag-sign up gamit ang Google (Demo)',
  'signedInGoogleToast': 'Naka-sign in gamit ang Google (Demo) bilang Maria Santos',
  'googlePrefilledToast': 'Nalagyan ang Google profile (Demo). Kumpirmahin ang sangay at pahintulot.',
  'newToVictorio': 'Bago sa Victorio ABC?',
  'alreadyHaveAccount': 'May account ka na ba?',
  'fullName': 'Buong Pangalan',
  'fullNameHint': 'hal., Juan Dela Cruz',
  'mobileNumber': 'Numero ng Mobile',
  'mobileNumberHint': '+63 917 000 0000',
  'continueLabel': 'Magpatuloy',
  'barangayMunicipality': 'Barangay at Munisipalidad',
  'barangayHint': 'hal., Poblacion, Baliwag, Bulacan',
  'preferredHomeBranch': 'Napiling Pangunahing Sangay',
  'qrWorksAllBranches': 'Gumagana ang iyong Digital QR Pass sa lahat ng bukas na sangay ng Victorio ABC.',
  'newPatient': 'Bagong Pasyente',
  'homePrefix': 'Sangay',
  'agreeLegalLabel': 'Sumasang-ayon ako sa Terms of Service at Privacy Policy (RA 10173) ng Victorio ABC.',
  'termsOfService': 'Mga Tuntunin ng Serbisyo',
  'privacyPolicyLabel': 'Patakaran sa Privacy (RA 10173)',
  'confirmAgeLabel': 'Pinatutunayan kong ako ay 18+ o nagrerehistro bilang magulang/tagapangalaga.',
  'optionalMarketingLabel': 'Opsyonal: Magpadala ng promo ng klinika at paalalang pangkalusugan (SMS/Email).',
  'createAccountGenerateQr': 'Gumawa ng Account at QR',
  'errSignInRequired': 'Ilagay ang iyong Email/Patient ID at password upang mag-sign in.',
  'errSignUpBasicRequired': 'Ilagay ang buong pangalan at numero ng mobile bago magpatuloy.',
  'errSignUpBasicShort': 'Ilagay ang buong pangalan at numero ng mobile bago gumawa ng account.',
  'errAcceptLegal': 'Pakitanggap ang Terms of Service at Privacy Policy (RA 10173).',
  'errConfirmAge': 'Kumpirmahin na ikaw ay 18+ o nagrerehistro bilang magulang o tagapangalaga.',
  'homeEyebrow': 'Buod ng Kalusugan',
  'helloPatient': 'Kamusta, {name}',
  'offlineBanner': 'Offline Mode: Magagamit pa rin ang QR Pass, Medical Info QR, at naka-cache na tala.',
  'nextDoseHeader': 'Susunod na Bakuna: Dose {dose} ({day})',
  'pepCompleteHeader': 'Kumpleto na ang Bakunang PEP',
  'dosesCompletedOf': '{done} sa {total} na dose ang tapos na',
  'regimenName': 'DOH 2-Site Intradermal (Araw 0, 3, 7, 28)',
  'viewQrPass': 'Tingnan ang QR Pass',
  'bookVisit': 'Magpa-appointment',
  'quickActions': 'Mabilisang Aksyon',
  'closestOpenClinic': 'Pinakamalapit na bukas na klinika',
  'scanWoundCat1': 'Suriin ang Sugat / Cat I',
  'preVisitCheck': 'Paunang pagsusuri',
  'medicalInfoQr': 'Medical Info QR',
  'allergiesAndWeight': 'Allergy at timbang',
  'firstAidGuide': 'Gabay sa Paunang Lunas',
  'dohCatCare': 'Gabay sa DOH Cat I–III',
  'attachedToQrPass': 'Nakalakip sa Iyong QR Pass',
  'nurseVerifiesOnScan': '{site} · {animal}. Kukumpirmahin ng nars pag-scan ng QR.',
  'newBiteOrContact': 'Bagong Kagat o Kalmot?',
  'tapCenterScanHint': 'Pindutin ang gitnang Suri para sa Cat I check o AI wound preview.',
  'scanAction': 'Suriin',
  'glanceDoses': 'Progreso ng PEP',
  'glanceBranch': 'Pangunahing Klinika',
  'glanceAllergy': 'Mga Allergy',
  'qrEyebrow': 'Pass sa Pag-check-in',
  'qrTitle': 'Digital QR Vaccination Passport',
  'qrSubtitle': 'Ipakita sa alinmang bukas na klinika ng Victorio ABC para sa < 3 segundong check-in.',
  'digitalPassportHeader': 'VICTORIO ABC · DIGITAL PASSPORT',
  'offlineReady': 'Handa Offline',
  'synced': 'Naka-sync',
  'copyId': 'Kopyahin ang ID',
  'copiedPatientId': 'Nakopya ang Patient ID {uid}',
  'homeBranchLine': 'Pangunahing Sangay: {code} · {name}',
  'boostOn': 'Liwanag sa Pag-scan: BUKAS',
  'boostOff': 'Palakasin ang Liwanag ng Scanner',
  'nextDoseBanner': 'Susunod: Dose {dose} ({day}) · {date} · {code} {branch}',
  'allDosesComplete': 'Tapos na ang lahat ng nakatakdang dose ng PEP',
  'medicalIntakeInQr': 'Impormasyong Medikal sa QR',
  'editInfo': 'I-edit ang Info',
  'weightLabel': 'Timbang',
  'bloodLabel': 'Dugo',
  'tetanusLabel': 'Tetanus',
  'allergiesPrefix': 'Mga Allergy: {allergies}',
  'openFullMedicalQr': 'Buksan ang Buong Medical QR at Preview',
  'linkedPreVisitTriage': 'Naka-link na Paunang Triage ng Sugat',
  'triagePreviewDetails': '{site} ({animal}) · {pct}% tiwala ng preview. Awtomatikong makikita ng nars.',
  'noUnverifiedWoundHint': 'Walang nakalakip na suri ng sugat. Kailangan ng Cat I screening?',
  'woundCheckAction': 'Suri ng Sugat',
  'triageEyebrow': 'Paunang Pagsusuri',
  'triageTitle': 'AI Paunang Suri ng Sugat',
  'triageSubtitle': 'Sagutin ang maikling tanong (kasama ang Category I) o subukan ang preview ng scanner.',
  'clinicalSafetyNotice': 'Paalalang Klinikal: Ang paunang AI triage ay hindi panghuling diagnosis. Kailangang suriin ng lisensyadong nars o doktor ng Victorio ABC pagdating sa klinika.',
  'step1Title': 'Hakbang 1 · Tanong sa Pagkakalantad at Cat I',
  'step1Subtitle': 'Walang sugat na kailangang i-scan para sa Category I na buong balat.',
  'qContactType': 'Paano nangyari ang pagkakalantad?',
  'qSkinBroken': 'May sugat o dumudugo ba ang balat?',
  'qAnimalStatus': 'Kalagayan ng Bakuna ng Hayop',
  'qWashed15Min': 'Hinugasan ba ng sabon at tubig nang 15 minuto?',
  'cat1Hint': 'Mukhang Category I (buong balat). Maaari mong isumite ito nang walang larawan ng sugat.',
  'submitCat1Btn': 'Isumite ang Category I (Walang Larawan)',
  'cat1LoggedToast': 'Naitala ang Category I screening (Naghihintay ng Kumpirmasyon).',
  'step2Title': 'Hakbang 2 · Wound Photo Scanner (Demo)',
  'viewfinderTitle': 'Preview ng Camera Viewfinder',
  'viewfinderHint': 'Maliwanag na kuha · Malinaw · Igitna ang sugat',
  'edgeOfflineReady': 'Handa Offline ang Edge Triage',
  'uiDemoMode': 'UI Demo Mode (Walang AI Server)',
  'animalAndBodySite': 'Hayop at Bahagi ng Katawan',
  'demoCategoryToPreview': 'Demo Category na Sisilipin',
  'captureAndPreview': 'Kumuha at Silipin',
  'pickPhoto': 'Pumili ng Larawan',
  'previewReadyToast': 'Handa na ang {source} preview: {code} (Naghihintay ng Kumpirmasyon)',
  'preliminaryAiSuggestion': 'Paunang Mungkahi ng AI',
  'previewMeta': '{urgency} · {pct}% iskor · {mode}',
  'intakeAnswersPrefix': 'Mga sagot: {summary}',
  'immediateFirstAidStrip': 'Agarang Paunang Lunas: Hugasan agad ng sabon at umaagos na tubig nang hindi bababa sa 15 minuto.',
  'attachedBookVisit': 'Nakalakip sa QR · Magpa-book',
  'attachAndBookVisit': 'Ilakip sa QR Pass at Magpa-book',
  'triageHistoryHeader': 'Kasaysayan ng Pagsusuri',
  'screeningPrefix': 'Pagsusuri: {summary}',
  'verifiedMeta': '{date} · Kumpirmado {cat} ({by})',
  'unverifiedMeta': '{date} · {pct}% ({mode})',
  'visitsEyebrow': 'Talaan ng Gamutan',
  'visitsTitle': 'PEP at Mga Bisita sa Klinika',
  'pepScheduleTab': 'Iskedyul ng PEP',
  'appointmentsTab': 'Mga Appointment',
  'activePepRegimen': 'Kasalukuyang PEP Regimen',
  'dosesCountBadge': '{done} / {total} Dose',
  'crossBranchContinuityNote': 'Magagamit sa alinmang bukas na klinika ng Victorio ABC — dala ng QR ang nakumpletong dose.',
  'doseNodeTitle': 'Dose {num} · {day}',
  'branchLine': 'Sangay: {code} · {name}',
  'remindersLine': 'Mga Paalala: {channels}',
  'administeredByLine': 'Ibinigay ni {staff}',
  'bookClinicVisit': 'Mag-book ng Bisita sa Klinika',
  'noAppointmentsYet': 'Wala pang naka-book na appointment.',
  'triageAttachedNote': 'May nakalakip na paunang AI triage para sa pagsusuri ng nars',
  'cancelVisit': 'Kanselahin ang Bisita',
  'bookVisitSubtitle': 'Pumili ng kahit anong bukas na sangay ng Victorio ABC — gumagana ang iyong EHR at QR Pass kahit saan.',
  'selectBranch': 'Pumili ng Sangay',
  'visitType': 'Uri ng Bisita',
  'preferredDate': 'Napiling Petsa',
  'availableTimeSlots': 'Bukas na Oras ({code})',
  'attachPreliminaryTriage': 'Ilakip ang Paunang AI Wound Triage',
  'awaitingClinicianCheck': 'Naghihintay ng pagsusuri ng klinika',
  'confirmAppointment': 'Kumpirmahin ang Appointment',
  'visitBookedToast': 'Naka-book sa {code} {branch} · {date} ({slot})',
  'nearMeSubtitle': 'Pinakamalapit na bukas na klinika mula sa {area} (demo).',
  'mapPreviewLabel': 'Mapa ng Klinika · {area}',
  'mapLegendYou': 'Ikaw',
  'yourCurrentArea': 'Kasalukuyang Lugar Mo (Demo)',
  'useGpsDemo': 'Gamitin ang GPS (Demo)',
  'gpsSetToast': 'Naitakda ang demo lokasyon sa Baliwag, Bulacan',
  'clinicDistanceRanking': 'Layo ng Mga Klinika',
  'closestClinics': 'Pinakamalapit na Klinika',
  'nearestOpen': 'Pinakamalapit na Bukas',
  'directions': 'Direksyon',
  'bookHere': 'Mag-book Dito',
  'selectClinic': 'Piliin ang Klinika',
  'directionsTitle': 'Direksyon papuntang {code} · {name}',
  'directionsDrive': '{km} km · ~{mins} min biyahe',
  'directionsDemoNote': 'Demo preview: Bubukas ang Apple Maps / Google Maps kapag nakakonekta ang GPS.',
  'selectedBranchSignInToast': 'Napili ang {code} {name}. Mag-sign in o pindutin ang "Silipin" upang mag-book.',
  'remindersTitle': 'Mga Paalala sa PEP at Bisita',
  'remindersSubtitle': 'Awtomatikong paalala sa SMS, Email, at Push notification.',
  'markAllRead': 'Markahang nabasa lahat',
  'unread': 'Hindi pa nababasa',
  'channelsPrefix': '{ts} · Daluyan: {ch}',
  'guideButton': 'Gabay · {done}/{total}',
  'guideSheetTitle': 'Kilalanin ang Victorio ABC ({done}/{total})',
  'guideSheetSubtitle': 'Tapusin ang 5 mabilis na hakbang. Awtomatikong mawawala ang pindutan pagkatapos.',
  'profileEyebrow': 'Talaang Pangkalusugan (EHR)',
  'profileTitle': 'Profile at Impormasyong Medikal',
  'showScannableMedicalQr': 'Ipakita ang Medical Info QR (Demo)',
  'patientIdentityHeader': 'Pagkakakilanlan ng Pasyente',
  'dateOfBirth': 'Petsa ng Kapanganakan',
  'sexLabel': 'Kasarian',
  'female': 'Babae',
  'male': 'Lalaki',
  'weightRigLabel': 'Timbang (kg · para sa RIG)',
  'bloodTypeLabel': 'Uri ng Dugo',
  'addressMunicipality': 'Tirahan / Munisipalidad',
  'allergiesAlertsHeader': 'Mga Allergy at Babalang Klinikal',
  'knownAllergiesTitle': 'Mga Alam na Allergy sa Gamot, Bakuna, o Pagkain',
  'knownAllergiesSubtitle': 'Sinusuri ng nars bago magbigay ng ARV, RIG, o Tetanus.',
  'otherAllergiesLabel': 'Iba Pang Allergy / Reaksyon (Opsyonal)',
  'otherAllergiesHint': 'hal., Gamot sa sulfa, pagkaing-dagat, pantal',
  'existingConditionsTitle': 'Mga Kasalukuyang Kondisyong Medikal',
  'vaccinationMedsHeader': 'Bakuna at Mga Gamot',
  'priorRabiesQuestion': 'May Nakaraang Bakuna sa Rabies (PEP / PrEP)?',
  'priorRabiesDetailsLabel': 'Taon at Klinika ng Nakaraang Bakuna',
  'priorRabiesDetailsHint': 'hal., 2024 · Victorio ABC Baliwag',
  'lastTetanusLabel': 'Huling Bakuna sa Tetanus Toxoid',
  'currentMedsLabel': 'Kasalukuyang Iniinom na Gamot',
  'emergencySaveHeader': 'Emergency Contact at I-save',
  'emergencyNameLabel': 'Pangalan ng Emergency Contact',
  'emergencyPhoneLabel': 'Numero ng Emergency Contact',
  'saveMedicalInfo': 'I-save ang Medical Info',
  'medicalSavedToast': 'Na-save ang medikal na impormasyon at allergy sa iyong QR.',
  'clinicUtilitiesHeader': 'Mga Kagamitan sa Klinika',
  'activeBulacanClinics': '{count} bukas na klinika',
  'dohGuideTitle': 'Gabay sa DOH Exposure at Paunang Lunas',
  'dohGuideSubtitle': 'Mga panuntunan ng Cat I, II, III at 15-minutong paghugas',
  'notifPrivacyTitle': 'Mga Paalala at Privacy',
  'notifPrivacySubtitle': 'Paalala sa PEP at opsyonal na abiso ng klinika',
  'offlineModeTitle': 'Preview ng Offline Mode',
  'offlineActiveSubtitle': 'Naka-offline: Magagamit pa rin ang QR Pass at triage.',
  'onlineSyncSubtitle': 'Online: awtomatikong nagsi-sync kapag may internet.',
  'signOutPreview': 'Mag-sign Out sa Preview',
  'accessibilitySupport': 'Accessibility at Suporta',
  'deleteAccount': 'Burahin ang Account',
  'policyVersionFooter': 'Victorio ABC · Patakaran {version}',
  'medicalQrTitle': 'Scannable Medical Info QR',
  'medicalQrSubtitle': 'Ini-scan ito ng staff upang makita ang iyong allergy, timbang para sa RIG, at nakaraang bakuna.',
  'allergyAlertEncoded': 'Naka-encode na Babala sa Allergy: {allergies}',
  'hideClinicScanPreview': 'Itago ang Scan Preview',
  'simulateClinicScan': 'Subukan ang Clinic Scan (Demo)',
  'nurseScanResultTitle': 'Resulta ng Scan ng Nars (< 3s Demo)',
  'firstAidSheetSubtitle': 'Batay sa DOH Administrative Order No. 2018-0013.',
  'firstAidImmediateTitle': 'Agarang Paunang Lunas (Gawin Agad)',
  'firstAidStepsBody': '1. Hugasan agad ang kagat o kalmot gamit ang sabon at malinis na umaagos na tubig nang hindi bababa sa 15 minuto.\n2. Maglagay ng povidone-iodine o 70% alcohol kung mayroon.\n3. Huwag maglagay ng bawang, dahon, o masikip na benda.\n4. Pumunta sa alinmang bukas na sangay ng Victorio ABC para masuri.',
  'privacySheetTitle': 'Patakaran sa Privacy',
  'privacySheetSubtitle': 'Patakaran v2026.1 · Republic Act No. 10173',
  'privacyBannerTitle': 'Philippine Data Privacy Act of 2012 (RA 10173)',
  'privacyBannerBody': 'Pinoprotektahan ng Victorio Animal Bite Center ang iyong medikal na talaan at impormasyon sa lahat ng sangay.',
  'termsSheetSubtitle': 'Victorio ABC Patient Portal · Epektibo 2026',
  'termsBannerTitle': 'Kaligtasang Klinikal at Wastong Paggamit',
  'termsBannerBody': 'Sa paggawa ng account, sumasang-ayon kang magbigay ng tamang impormasyon sa kalusugan at allergy.',
  'clinicalPrivacyStandards': 'Mga Pamantayan sa Privacy',
  'notifSheetTitle': 'Mga Paalala at Privacy',
  'notifSheetSubtitle': 'Hiwalay na pamahalaan ang mahahalagang paalala sa bakuna at mga promo.',
  'pepDoseReminders': 'Mga Paalala sa Dose ng PEP',
  'pepDoseRemindersSub': 'Mga abiso sa Araw 0, 3, 7, at 28 sa SMS, Push at Email.',
  'promoUpdates': 'Mga Promo at Balita ng Klinika',
  'promoUpdatesSub': 'Opsyonal na bagong sangay at impormasyong pangkalusugan.',
  'supportSubtitle': 'Mag-ulat ng problema sa screen reader o humingi ng tulong sa iyong account.',
  'patientSupportDesk': 'Tanggapan ng Suporta sa Pasyente',
  'supportIssueLabel': 'Problema sa Accessibility o Account',
  'supportIssueHint': 'Ilarawan ang kailangan mong tulong.',
  'supportEmptyError': 'Ilagay muna ang iyong tanong o problema.',
  'supportSentToast': 'Naipadala ang mensahe (demo). Tumawag sa (044) 766-1021.',
  'completeProfileTitle': 'Kumpletuhin ang profile ng pasyente',
  'completeProfileSub': 'Ilagay ang numero ng telepono, kaarawan, at emergency contact para sa mas mabilis na QR check-in.',
  'whosVisitingTitle': 'Sino ang Bibisita?',
  'whosVisitingSub': 'Palitan ang aktibong QR Passport at profile sa pag-book ({count}/{max} dependent)',
  'completeProfileSheetTitle': 'Kumpletuhin ang Profile ng Pasyente',
  'completeProfileStep1Sub': 'Hakbang 1 ng 2 · Kinakailangang impormasyon at emergency contact',
  'completeProfileStep2Sub': 'Hakbang 2 ng 2 · Medikal na detalye at mga dependent sa pamilya',
  'switchLabel': 'Palitan',
  'switchProfileTooltip': 'Palitan ang profile',
  'sendSupportNote': 'Ipadala ang Suporta (Demo)',
  'deleteAccountSubtitle': 'Permanenteng tanggalin ang iyong account at nakaimbak na talaan sa device.',
  'deleteAccountWarning': 'Mabubura ang iyong Digital QR Pass, listahan ng allergy, at mga appointment sa device na ito.',
  'typeDeleteConfirm': 'I-type ang DELETE upang kumpirmahin',
  'deleteEmptyError': 'I-type ang DELETE sa malalaking titik upang magpatuloy.',
  'deleteConfirmBtn': 'Permanenteng Burahin ang Account',
  'accountDeletedToast': 'Nabura na ang iyong demo account at lokal na talaan.',
  'allowCamera': 'Payagan ang Camera',
  'cameraRationale': 'Ginagamit lamang ang camera upang kunan ng larawan ang sugat para sa paunang pagsusuri.',
  'allowPhotos': 'Payagan ang Mga Larawan',
  'photosRationale': 'Tanging ang napiling larawan ng sugat ang babasahin para sa paunang pagsusuri.',
  'allowLocation': 'Payagan ang Lokasyon',
  'locationRationale': 'Ginagamit ang lokasyon upang hanapin ang pinakamalapit na bukas na klinika.',
  'notNow': 'Hindi Ngayon',
  'settingsTitle': 'Mga Setting',
  'settingsAppearanceHeader': 'Hitsura at Wika',
  'darkModeTitle': 'Dark Mode',
  'darkModeOnSub': 'Madilim na background at maliwanag na teksto',
  'darkModeOffSub': 'Maliwanag na background at klasikong papel',
  'appLanguageTitle': 'Wika ng App',
  'languagePickerTitle': 'Pumili ng Wika',
  'languagePickerSubtitle': 'Pumili ng Ingles o wikang Pilipino upang palitan agad ang lahat ng teksto.',
  'settingsClinicHeader': 'Kagustuhan sa Klinika at App (Demo)',
  'autoBoostQrTitle': 'Awtomatikong Liwanag ng QR',
  'autoBoostQrSub': 'Palakasin agad ang contrast kapag binuksan ang QR Pass',
  'preferredBranchTitle': 'Pangunahing Sangay',
  'chooseBranchTitle': 'Piliin ang Pangunahing Sangay',
  'branchUpdatedToast': 'Napalitan ang sangay sa {branch}',
  'hapticsTitle': 'Taktil na Haptics',
  'hapticsSub': 'Mahinang pag-vibrate kapag pumipindot',
  'reduceMotionTitle': 'Bawasan ang Galaw (Demo)',
  'reduceMotionSub': 'Pagaanin ang mga animation sa paglipat ng screen',
  'biometricLockTitle': 'Face ID / Passcode Lock (Demo)',
  'biometricLockSub': 'Humingi ng unlock bago ipakita ang Medical Info QR',
  'reminderLeadTitle': 'Oras ng Paalala Bago ang Bakuna',
  'reminderLeadSub': 'Gaano kaaga ipapaalala bago ang iyong PEP dose',
  'lead1Hr': '1 oras bago',
  'lead3Hrs': '3 oras bago',
  'lead1Day': '1 araw bago',
  'settingsDemoHeader': 'Mga Kontrol ng Demo',
  'resetGuideTitle': 'I-reset ang 5-Hakbang na Gabay',
  'resetGuideSub': 'Ipakita muli ang lumulutang na gabay sa ibaba',
  'guideResetToast': 'Na-reset na ang 5-Hakbang na Gabay.',
  'restoreDemoDataTitle': 'Ibalik ang Halimbawang Talaan',
  'restoreDemoDataSub': 'Ibalik ang mga halimbawang bisita at paalala',
  'demoDataRestoredToast': 'Naibalik ang mga halimbawang talaan.',
  'clearCacheTitle': 'Linisin ang Lokal na Cache (Demo)',
  'clearCacheSub': 'Manatiling naka-sign in at burahin ang mga draft',
  'cacheClearedToast': 'Nalinis ang pansamantalang lokal na cache.',
  'aboutAppHeader': 'Tungkol sa Victorio ABC',
  'appVersionTitle': 'Victorio ABC Patient Mobile',
  'appVersionSub': 'Bersyon 1.0.0 · UI Demo (Offline)',
  'lightModeLabel': 'Maliwanag',
  'darkModeLabel': 'Madilim',
  'cat1Badge': 'CAT I · Hugas Lamang',
  'cat2Badge': 'CAT II · Kailangan ng ARV',
  'cat3Badge': 'CAT III · Agarang ARV + RIG',
  'cat1Urgency': 'Mababang Panganib · Karaniwang Lunas',
  'cat2Urgency': 'Katamtaman · Bisita Ngayon',
  'cat3Urgency': 'Mataas na Panganib · Agarang Lunas',
  'cat1Summary': 'Paghawak/pagpapakain sa hayop o dila sa buong balat. Hugasan agad ng sabon at tubig; karaniwang hindi kailangan ng ARV/RIG.',
  'cat2Summary': 'Mahinang kagat o gasgas na walang dugo. Kailangan ng agarang paghugas at bakunang anti-rabies (ARV).',
  'cat3Summary': 'Malalim na kagat/kalmot na dumudugo, dila sa sirang balat, o sa ulo/leeg. Kailangan ng hugas, ARV, at RIG agad.',
  'statusPendingVerify': 'Naghihintay ng Kumpirmasyon',
  'statusProviderVerified': 'Kumpirmado ng Klinika',
  'statusOverridden': 'Binago ng Doktor/Nars',
  'doseCompleted': 'Tapos Na',
  'doseDueToday': 'Ngayon ang Iskedyul',
  'doseUpcoming': 'Paparating',
  'doseOverdue': 'Lampas sa Oras',
  'branchActive': 'Bukas',
  'branchTempClosed': 'Sarado Muna',
  'aptBooked': 'Naka-book',
  'aptCompleted': 'Nakumpleto',
  'aptCancelled': 'Kinansela',
  'visitFollowUpPep': 'Kasunod na Dose ng PEP',
  'visitInitialAssessment': 'Unang Pagsusuri sa Kagat',
  'dayWord': 'Araw',
  'stepQrTitle': 'Tingnan ang Digital QR Pass',
  'stepQrSub': 'Buksan ang QR Pass para sa < 3s check-in at buod na medikal.',
  'stepQrAction': 'Buksan ang QR',
  'stepWoundTitle': 'Subukan ang Suri ng Sugat / Cat I',
  'stepWoundSub': 'Gamitin ang gitnang scan para sa mga tanong o preview ng sugat.',
  'stepWoundAction': 'Buksan ang Suri',
  'stepNearMeTitle': 'Hanapin ang Victorio Malapit sa Akin',
  'stepNearMeSub': 'Tingnan ang pinakamalapit na bukas na klinika.',
  'stepNearMeAction': 'Hanapin',
  'stepMedInfoTitle': 'I-save ang Impormasyong Medikal at Allergy',
  'stepMedInfoSub': 'Panatilihing handa ang timbang at allergy para sa pag-scan ng nars.',
  'stepMedInfoAction': 'Sa Profile',
  'stepVisitsTitle': 'Suriin ang Iskedyul ng PEP at Bisita',
  'stepVisitsSub': 'Tingnan ang Araw 0–28 na timeline o mag-book ng bisita.',
  'stepVisitsAction': 'Mga Bisita',
  'optTouchedAnimal': 'Hinawakan / Pinakain',
  'optLickedIntact': 'Dinilaan ang Buong Balat',
  'optLickedBroken': 'Dinilaan ang May Sugat',
  'optScratchBite': 'Kalmot / Kagat',
  'optIntactSkin': 'Buong Balat (Walang Sugat)',
  'optMinorScratch': 'Mababaw na Gasgas (Walang Dugo)',
  'optBleedingBite': 'Dumudugo / Malalim na Kagat',
  'optVaccinatedPet': 'Bakunadong Alaga',
  'optUnvaccinatedPet': 'Hindi Bakunadong Alaga',
  'optStrayUnknown': 'Gala / Hindi Alam',
  'optDog': 'Aso',
  'optCat': 'Pusa',
  'optOther': 'Iba Pa',
  'optHandFinger': 'Kamay / Daliri',
  'optLegCalf': 'Binti',
  'optArm': 'Braso',
  'optFaceNeck': 'Mukha / Leeg',
  'optNoneKnown': 'Walang Alam',
  'optAsthma': 'Hika (Asthma)',
  'optDiabetes': 'Diabetes',
  'optHypertension': 'Altapresyon',
  'optImmunocompromised': 'Mahina ang Resistensya',
  'optPregnant': 'Buntis / Nagpapasuso',
  'priv1Title': '1. Datos na Pangkalusugan na Kinokolekta',
  'priv1Body': 'Kinokolekta namin ang iyong pangalan, kaarawan, timbang (para sa sukat ng RIG), kontak, allergy, nakaraang bakuna, at sagot sa paunang suri.',
  'priv2Title': '2. Pagpapatuloy ng Gamutan sa Bawat Sangay',
  'priv2Body': 'Magagamit ng mga nars at doktor sa lahat ng bukas na sangay ng Victorio ABC ang iyong QR Pass at iskedyul ng PEP.',
  'priv3Title': '3. Pangangalaga sa Tala ng Klinika at QR',
  'priv3Body': 'Ang iyong Digital QR Pass at impormasyong medikal ay naka-encrypt at ginagamit lamang para sa check-in at PEP schedule.',
  'priv4Title': '4. Offline na QR Cache at Mga Paalala',
  'priv4Body': 'Naka-imbak sa device ang iyong QR Pass upang mabasa kahit mahina ang signal. Hiwalay ang mga paalala sa mga promo.',
  'priv5Title': '5. Mga Karapatan at Paalala sa Demo',
  'priv5Body': 'Sa ilalim ng RA 10173, maaari mong itama o burahin ang iyong account anumang oras. Ang app na ito ay lokal na UI demo lamang.',
  'term1Title': '1. Hindi Panghuling Diagnosis ang AI',
  'term1Body': 'Ang lisensyadong nars o doktor ng Victorio ABC ay palaging nagsasagawa ng pisikal na pagsusuri bago magbigay ng PEP o RIG.',
  'term2Title': '2. Pagbisita sa Iba-ibang Sangay',
  'term2Body': 'Pinahihintulutan ng Digital QR Pass ang tuloy-tuloy na bakuna sa Araw 0, 3, 7, at 28 sa alinmang bukas na sangay.',
  'term3Title': '3. Tamang Timbang at Allergy',
  'term3Body': 'Panatilihing tama ang timbang at allergy dahil nakabatay rito ang tamang dosis ng RIG.',
  'term4Title': '4. Lokal na Demo Mode',
  'term4Body': 'Gumagana ang build na ito offline gamit ang halimbawang datos (Maria Santos · VABC-2026-00481) nang walang live server.',
  'scannerCat23Tab': 'Category II / III',
  'scannerCat1Tab': 'Category I',
  'cameraShutterLabel': 'Kumuha at Silipin',
  'galleryShort': 'Galeriya',
  'scanDetailsLabel': 'Detalye',
  'scanDetailsSheetTitle': 'Detalye ng Pag-scan',
  'scanDetailsSheetSubtitle': 'Piliin ang hayop, bahagi ng katawan, at preview bago kumuha ng larawan.',
  'pastChecksBtn': 'Kasaysayan',
  'cat1ModeSubtitle': 'Buong balat na walang sugat o dugo. Sagutin ang maikling tsek.',
  'shortSafetyHint': 'Paunang gabay lang ng AI — susuriin ng nars o doktor pagdating.',
  'goalProgressCaption': '{pct}% tapos · {left} na lang para sa buong proteksyon',
  'goalCompleteCaption': '100% tapos · Kumpleto na ang seryeng PEP',
  'bookingConfirmedTitle': 'Kumpirmado ang Appointment',
  'bookingConfirmedSub': 'Nakareserba ang iyong bisita sa {code} {branch} sa {date} nang {slot}.',
  'doneLabel': 'Tapos',
  'medicalSavedTitle': 'Na-update ang Medical QR',
  'medicalSavedSub': 'Makikita agad ng nars ang iyong timbang, allergy, at emergency contact pag-scan.',
  'triageLoggedTitle': 'Handa ang Paunang Tsek',
  'cat1CalmTitle': 'Naitala ang Low-Risk na Tsek',
  'cat1CalmSub': 'Hindi kailangan ng larawan. Hugasan ng sabon at tubig nang 15 minuto at magpatingin kung hindi sigurado.',
  'medicalProfileRowTitle': 'Impormasyong Medikal at Profile',
  'medicalProfileRowSub': '{weight} kg · Dugo {blood} · I-edit ang info',
  'healthRecordsHeader': 'Kalusugan at Klinika',
  'appAccountHeader': 'App at Account',
  'upcomingVisitsHeader': 'Paparating',
  'pastVisitsHeader': 'Mga Nakaraan',
  'showQrNow': 'Ipakita ang QR Pass',
  'bookingStepOfFour': 'Hakbang {step} sa 4',
  'bookingStepReason': 'Dahilan ng Bisita',
  'bookingStepClinic': 'Piliin ang Klinika',
  'bookingStepSchedule': 'Petsa at Oras',
  'bookingStepReview': 'Suriin at Kumpirmahin',
  'visitPrepVaccine': 'Bakuna na PrEP',
  'visitTetanusBooster': 'Anti-Tetanus / Booster',
  'visitFollowUpSub': 'Naka-iskedyul na turok sa Araw 3, 7, o 28',
  'visitInitialSub': 'Bagong kagat o kalmot na tsek + bakuna',
  'visitPrepSub': 'Proteksyon bago makagat para sa may alagang hayop',
  'visitTetanusSub': 'Bakunang anti-tetanus o booster pagkatapos makagat',
  'visitingForHeader': 'Para kanino ang bisitang ito?',
  'forMyself': 'Para sa Akin',
  'forDependent': 'Para sa Kasama / Anak',
  'dependentNameHint': 'Buong pangalan ng pasyente',
  'searchBranchHint': 'Maghanap ng sangay o lugar...',
  'noBranchesMatch': 'Walang nahanap na tugmang sangay.',
  'morningSlots': 'Umaga',
  'afternoonSlots': 'Hapon',
  'changeBtn': 'Palitan',
  'clinicNoteLabel': 'Tala para sa klinika (opsyonal)',
  'clinicNoteHint': 'hal., oras ng kagat, paghugas, o tanong',
  'whatToBringTitle': 'Mga dapat dalhin',
  'whatToBringBody': 'Digital QR Pass · Valid ID · Dating vaccine card (kung mayroon)',
  'navBook': 'Mag-book',
  'emailLabel': 'Email Address',
  'passwordLabel': 'Password (hindi bababa sa 6 na karakter)',
  'errPasswordShort': 'Maglagay ng password na may hindi bababa sa 6 na karakter.',
  'callBtn': 'Tawagan',
  'mapsBtn': 'Mapa',
  'fbPageBtn': 'FB Page',
  'clinicPricingLabel': 'Presyo ng Klinika',
  'clinicFaqTitle': 'Mga Madalas Itanong (FAQ)',
  'clinicFaqSub': 'Gabay mula sa Victorio ABC',
  'previewModeBadge': 'Preview Mode',
  'liveSyncBadge': 'Naka-sync',
};

const Map<String, String> _ceb = <String, String>{
  'navHome': 'Balay',
  'navQrPass': 'QR Pass',
  'navScan': 'Susi',
  'navVisits': 'Bisita',
  'navProfile': 'Profile',
  'woundCheckSemantic': 'Susi sa Samad',
  'online': 'Online',
  'offline': 'Offline',
  'nearMeTooltip': 'Victorio Duol Kanako',
  'remindersTooltip': 'Mga Pahinumdom',
  'closeTooltip': 'Sirad-i',
  'themeSummaryLabel': 'Tema',
  'preview': 'Tan-awa',
  'previewTooltip': 'Tan-awa ang Demo Pasyente (VABC-2026-00481)',
  'needUrgentCare': 'Nagkinahanglan ug Dinaliang Tabang Karon?',
  'openCountLabel': '{count} Abli',
  'urgentNoAccountSubtitle': 'Mga himan alang sa dinaliang pag-atiman bisan walay account.',
  'victorioNearMe': 'Victorio Duol Kanako',
  'bulacanBranches': 'Mga sanga sa Victorio ABC',
  'firstAidGuest': 'Giya sa Unang Tabang (Bisita)',
  'firstAidQuickSubtitle': '15-min hugas · Cat I–III',
  'signUp': 'Pag-sign Up',
  'signIn': 'Pag-sign In',
  'back': 'Balik',
  'previous': 'Miagi',
  'stepOfThree': 'Lakang {step} sa 3',
  'createAccount': 'Paghimo ug Account',
  'stepBasicDetails': 'Pangunang Detalye',
  'stepClinicLocation': 'Klinika ug Lokasyon',
  'stepConsentFinish': 'Pagtugot ug Humanon',
  'progressInfo': '1. Info',
  'progressBranch': '2. Sanga',
  'progressConsent': '3. Pagtugot',
  'emailPhonePatientId': 'Email, Numero sa Mobile, o Patient ID',
  'password': 'Password',
  'showPassword': 'Ipakita ang password',
  'hidePassword': 'Itago ang password',
  'or': 'o',
  'orSignUpManually': 'o pag-sign up nga mano-mano',
  'continueWithGoogle': 'Padayon gamit ang Google (Demo)',
  'signUpWithGoogle': 'Pag-sign up gamit ang Google (Demo)',
  'signedInGoogleToast': 'Naka-sign in gamit ang Google (Demo) isip Maria Santos',
  'googlePrefilledToast': 'Napuno na ang Google profile (Demo). Kumpirmaha ang sanga ug pagtugot.',
  'newToVictorio': 'Bag-o sa Victorio ABC?',
  'alreadyHaveAccount': 'Naa na kay account?',
  'fullName': 'Tibuok Pangalan',
  'fullNameHint': 'pananglitan, Juan Dela Cruz',
  'mobileNumber': 'Numero sa Mobile',
  'mobileNumberHint': '+63 917 000 0000',
  'continueLabel': 'Padayon',
  'barangayMunicipality': 'Barangay ug Munisipyo',
  'barangayHint': 'pananglitan, Poblacion, Baliwag, Bulacan',
  'preferredHomeBranch': 'Gipiling Pangunang Sanga',
  'qrWorksAllBranches': 'Ang imong Digital QR Pass magamit sa tanang abli nga sanga sa Victorio ABC.',
  'newPatient': 'Bag-ong Pasyente',
  'homePrefix': 'Sanga',
  'agreeLegalLabel': 'Mouyon ko sa Terms of Service ug Privacy Policy (RA 10173) sa Victorio ABC.',
  'termsOfService': 'Mga Lagda sa Serbisyo',
  'privacyPolicyLabel': 'Polisiya sa Privacy (RA 10173)',
  'confirmAgeLabel': 'Gikumpirma nako nga 18+ ko o nagrehistro isip ginikanan/tigbantay.',
  'optionalMarketingLabel': 'Opsyonal: Magpadala ug promo sa klinika ug pahibalo sa panglawas (SMS/Email).',
  'createAccountGenerateQr': 'Paghimo ug Account ug QR',
  'errSignInRequired': 'Isulod ang imong Email/Patient ID ug password aron maka-sign in.',
  'errSignUpBasicRequired': 'Palihug isulod ang tibuok pangalan ug numero sa mobile una mopadayon.',
  'errSignUpBasicShort': 'Palihug isulod ang tibuok pangalan ug numero sa mobile una maghimo ug account.',
  'errAcceptLegal': 'Palihug dawata ang Terms of Service ug Privacy Policy (RA 10173).',
  'errConfirmAge': 'Kumpirmaha nga 18+ ka o nagrehistro isip ginikanan o tigbantay.',
  'homeEyebrow': 'Sumada sa Panglawas',
  'helloPatient': 'Kumusta, {name}',
  'offlineBanner': 'Offline Mode: Magamit gihapon ang QR Pass, Medical Info QR, ug na-cache nga rekord.',
  'nextDoseHeader': 'Sunod nga Bakuna: Dose {dose} ({day})',
  'pepCompleteHeader': 'Kompleto na ang Bakunang PEP',
  'dosesCompletedOf': '{done} sa {total} ka dose ang nahuman',
  'regimenName': 'DOH 2-Site Intradermal (Adlaw 0, 3, 7, 28)',
  'viewQrPass': 'Tan-awa ang QR Pass',
  'bookVisit': 'Pagpa-iskedyul',
  'quickActions': 'Dali nga Aksyon',
  'closestOpenClinic': 'Pinakaduol nga abli nga klinika',
  'scanWoundCat1': 'Susi sa Samad / Cat I',
  'preVisitCheck': 'Paunang pagsusi',
  'medicalInfoQr': 'Medical Info QR',
  'allergiesAndWeight': 'Allergy ug timbang',
  'firstAidGuide': 'Giya sa Unang Tabang',
  'dohCatCare': 'Giya sa DOH Cat I–III',
  'attachedToQrPass': 'Gilakip sa Imong QR Pass',
  'nurseVerifiesOnScan': '{site} · {animal}. Susihon sa nars pag-scan sa QR.',
  'newBiteOrContact': 'Bag-ong Paak o Garas?',
  'tapCenterScanHint': 'Pindota ang tunga nga Susi para sa Cat I screening o AI wound preview.',
  'scanAction': 'Susiha',
  'glanceDoses': 'Progreso sa PEP',
  'glanceBranch': 'Pangunang Klinika',
  'glanceAllergy': 'Mga Allergy',
  'qrEyebrow': 'Pass sa Pag-check-in',
  'qrTitle': 'Digital QR Vaccination Passport',
  'qrSubtitle': 'Ipakita sa bisan asang abli nga klinika sa Victorio ABC alang sa < 3 ka segundong check-in.',
  'digitalPassportHeader': 'VICTORIO ABC · DIGITAL PASSPORT',
  'offlineReady': 'Andam Offline',
  'synced': 'Naka-sync',
  'copyId': 'Kopyaha ang ID',
  'copiedPatientId': 'Nakopya ang Patient ID {uid}',
  'homeBranchLine': 'Pangunang Sanga: {code} · {name}',
  'boostOn': 'Kahayag sa Pag-scan: ON',
  'boostOff': 'Pasigaon ang Kahayag sa Scanner',
  'nextDoseBanner': 'Sunod: Dose {dose} ({day}) · {date} · {code} {branch}',
  'allDosesComplete': 'Nahuman na ang tanang eskedyul sa PEP',
  'medicalIntakeInQr': 'Impormasyong Medikal sa QR',
  'editInfo': 'Usba ang Info',
  'weightLabel': 'Timbang',
  'bloodLabel': 'Dugo',
  'tetanusLabel': 'Tetanus',
  'allergiesPrefix': 'Mga Allergy: {allergies}',
  'openFullMedicalQr': 'Ablihi ang Tibuok Medical QR ug Preview',
  'linkedPreVisitTriage': 'Gilakip nga Paunang Triage sa Samad',
  'triagePreviewDetails': '{site} ({animal}) · {pct}% pagsalig sa preview. Makita dayon sa nars.',
  'noUnverifiedWoundHint': 'Walay gilakip nga susi sa samad. Nagkinahanglan ug Cat I screening?',
  'woundCheckAction': 'Susi sa Samad',
  'triageEyebrow': 'Paunang Pagsusi',
  'triageTitle': 'AI Paunang Susi sa Samad',
  'triageSubtitle': 'Tubaga ang mubo nga mga pangutana (apil ang Category I) o sulayi ang preview sa scanner.',
  'clinicalSafetyNotice': 'Pahibalo sa Kaluwasan: Ang paunang AI triage dili pinal nga diagnosis. Kinahanglan susihon sa lisensyadong nars o doktor sa pag-abot sa klinika.',
  'step1Title': 'Lakang 1 · Mga Pangutana sa Exposure ug Cat I',
  'step1Subtitle': 'Walay samad nga i-scan sa Category I basta walay garas ang panit.',
  'qContactType': 'Giunsa pagkahitabo ang kontak?',
  'qSkinBroken': 'Nabuak ba ang panit o nagdugo?',
  'qAnimalStatus': 'Kahimtang sa Bakuna sa Hayop',
  'qWashed15Min': 'Gihugasan ba ug sabon ug tubig sulod sa 15 minutos?',
  'cat1Hint': 'Ang tubag nagpakita ug Category I (buo nga panit). Mahimo nimo isumite kini nga walay litrato.',
  'submitCat1Btn': 'Isumite ang Category I (Walay Litrato)',
  'cat1LoggedToast': 'Narekord ang Category I screening (Naghulat sa Kumpirmasyon).',
  'step2Title': 'Lakang 2 · Wound Photo Scanner (Demo)',
  'viewfinderTitle': 'Preview sa Camera Viewfinder',
  'viewfinderHint': 'Hayag nga suga · Klaro · Isentro ang paak',
  'edgeOfflineReady': 'Andam Offline ang Edge Triage',
  'uiDemoMode': 'UI Demo Mode (Walay AI Server)',
  'animalAndBodySite': 'Hayop ug Bahin sa Lawas',
  'demoCategoryToPreview': 'Demo Category nga Tan-awon',
  'captureAndPreview': 'Kuhaa ug Tan-awa',
  'pickPhoto': 'Pili ug Litrato',
  'previewReadyToast': 'Andam na ang {source} preview: {code} (Naghulat sa Kumpirmasyon)',
  'preliminaryAiSuggestion': 'Paunang Sugyot sa AI',
  'previewMeta': '{urgency} · {pct}% iskor · {mode}',
  'intakeAnswersPrefix': 'Mga tubag: {summary}',
  'immediateFirstAidStrip': 'Dinaliang Unang Tabang: Hugasi dayon ug sabon ug nagaagos nga tubig sulod sa 15 minutos.',
  'attachedBookVisit': 'Gilakip sa QR · Pag-book',
  'attachAndBookVisit': 'Ilakip sa QR Pass ug Pag-book',
  'triageHistoryHeader': 'Kasaysayan sa Pagsusi',
  'screeningPrefix': 'Pagsusi: {summary}',
  'verifiedMeta': '{date} · Nakumpirma {cat} ({by})',
  'unverifiedMeta': '{date} · {pct}% ({mode})',
  'visitsEyebrow': 'Talaan sa Pagtambal',
  'visitsTitle': 'PEP ug Mga Bisita sa Klinika',
  'pepScheduleTab': 'Eskedyul sa PEP',
  'appointmentsTab': 'Mga Appointment',
  'activePepRegimen': 'Aktibo nga PEP Regimen',
  'dosesCountBadge': '{done} / {total} Dose',
  'crossBranchContinuityNote': 'Magamit sa bisan asang abli nga klinika sa Victorio ABC — dala sa QR ang nahuman nga dose.',
  'doseNodeTitle': 'Dose {num} · {day}',
  'branchLine': 'Sanga: {code} · {name}',
  'remindersLine': 'Mga Pahinumdom: {channels}',
  'administeredByLine': 'Gihatag ni {staff}',
  'bookClinicVisit': 'Pag-book ug Bisita sa Klinika',
  'noAppointmentsYet': 'Wala pay naka-book nga appointment.',
  'triageAttachedNote': 'Adunay gilakip nga paunang AI triage alang sa nars',
  'cancelVisit': 'Kanselahon ang Bisita',
  'bookVisitSubtitle': 'Pagpili ug bisan asang abli nga sanga sa Victorio ABC — magamit ang imong EHR ug QR Pass bisan asa.',
  'selectBranch': 'Pagpili ug Sanga',
  'visitType': 'Klase sa Bisita',
  'preferredDate': 'Gipiling Petsa',
  'availableTimeSlots': 'Bukas nga Oras ({code})',
  'attachPreliminaryTriage': 'Ilakip ang Paunang AI Wound Triage',
  'awaitingClinicianCheck': 'Naghulat sa pagsusi sa klinika',
  'confirmAppointment': 'Kumpirmaha ang Appointment',
  'visitBookedToast': 'Naka-book sa {code} {branch} · {date} ({slot})',
  'nearMeSubtitle': 'Pinakaduol nga abli nga klinika gikan sa {area} (demo).',
  'mapPreviewLabel': 'Mapa sa Klinika · {area}',
  'mapLegendYou': 'Ikaw',
  'yourCurrentArea': 'Imong Lugar Karon (Demo)',
  'useGpsDemo': 'Gamita ang GPS (Demo)',
  'gpsSetToast': 'Gibutang ang demo lokasyon sa Baliwag, Bulacan',
  'clinicDistanceRanking': 'Gilay-on sa Mga Klinika',
  'closestClinics': 'Pinakaduol nga Klinika',
  'nearestOpen': 'Pinakaduol nga Abli',
  'directions': 'Direksyon',
  'bookHere': 'Pag-book Dinhi',
  'selectClinic': 'Pilia ang Klinika',
  'directionsTitle': 'Direksyon padulong sa {code} · {name}',
  'directionsDrive': '{km} km · ~{mins} min biyahe',
  'directionsDemoNote': 'Demo preview: Mo-abli ang Apple Maps / Google Maps kon naka-on ang GPS.',
  'selectedBranchSignInToast': 'Napili ang {code} {name}. Pag-sign in o pindota ang "Tan-awa" aron maka-book.',
  'remindersTitle': 'Mga Pahinumdom sa PEP ug Bisita',
  'remindersSubtitle': 'Awtomatikong pahibalo pinaagi sa SMS, Email, ug Push.',
  'markAllRead': 'Markahi nga nabasa tanan',
  'unread': 'Wala pa nabasa',
  'channelsPrefix': '{ts} · Paagi: {ch}',
  'guideButton': 'Giya · {done}/{total}',
  'guideSheetTitle': 'Ilha ang Victorio ABC ({done}/{total})',
  'guideSheetSubtitle': 'Humanon ang 5 ka lakang aron masuhid ang app. Mawala kini human matapos.',
  'profileEyebrow': 'Talaang Panglawas (EHR)',
  'profileTitle': 'Profile ug Impormasyong Medikal',
  'showScannableMedicalQr': 'Ipakita ang Medical Info QR (Demo)',
  'patientIdentityHeader': 'Identidad sa Pasyente',
  'dateOfBirth': 'Petsa sa Pagkatawo',
  'sexLabel': 'Sekso',
  'female': 'Babaye',
  'male': 'Lalaki',
  'weightRigLabel': 'Timbang (kg · para sa RIG)',
  'bloodTypeLabel': 'Tipo sa Dugo',
  'addressMunicipality': 'Pinuy-anan / Munisipyo',
  'allergiesAlertsHeader': 'Mga Allergy ug Pahibalo sa Klinika',
  'knownAllergiesTitle': 'Mga Nahibaw-an nga Allergy sa Tambal, Bakuna, o Pagkaon',
  'knownAllergiesSubtitle': 'Susihon sa nars sa dili pa maghatag ug ARV, RIG, o Tetanus.',
  'otherAllergiesLabel': 'Ubang Allergy / Reaksyon (Opsyonal)',
  'otherAllergiesHint': 'pananglitan, Sulfa, pagkaon sa dagat, katol',
  'existingConditionsTitle': 'Kasalukuyang Kondisyon sa Panglawas',
  'vaccinationMedsHeader': 'Bakuna ug Mga Tambal',
  'priorRabiesQuestion': 'Nakadawat na ba ug Bakuna sa Rabies Kaniadto?',
  'priorRabiesDetailsLabel': 'Tuig ug Klinika sa Miaging Bakuna',
  'priorRabiesDetailsHint': 'pananglitan, 2024 · Victorio ABC Baliwag',
  'lastTetanusLabel': 'Katapusang Bakuna sa Tetanus',
  'currentMedsLabel': 'Karon nga Giinom nga Tambal',
  'emergencySaveHeader': 'Emergency Contact ug I-save',
  'emergencyNameLabel': 'Pangalan sa Emergency Contact',
  'emergencyPhoneLabel': 'Numero sa Emergency Contact',
  'saveMedicalInfo': 'I-save ang Medical Info',
  'medicalSavedToast': 'Na-save ang medikal nga impormasyon ug allergy sa imong QR.',
  'clinicUtilitiesHeader': 'Mga Himan sa Klinika',
  'activeBulacanClinics': '{count} ka abli nga klinika',
  'dohGuideTitle': 'Giya sa DOH Exposure ug Unang Tabang',
  'dohGuideSubtitle': 'Lagda sa Cat I, II, III ug 15-minutos nga paghugas',
  'notifPrivacyTitle': 'Mga Pahinumdom ug Privacy',
  'notifPrivacySubtitle': 'Pahinumdom sa PEP ug opsyonal nga balita',
  'offlineModeTitle': 'Preview sa Offline Mode',
  'offlineActiveSubtitle': 'Naka-offline: Magamit gihapon ang QR Pass ug triage.',
  'onlineSyncSubtitle': 'Online: awtomatikong mo-sync kon naay koneksyon.',
  'signOutPreview': 'Pag-sign Out sa Preview',
  'accessibilitySupport': 'Accessibility ug Suporta',
  'deleteAccount': 'Papason ang Account',
  'policyVersionFooter': 'Victorio ABC · Polisiya {version}',
  'medicalQrTitle': 'Scannable Medical Info QR',
  'medicalQrSubtitle': 'Gi-scan kini sa klinika aron mabasa ang imong allergy, timbang para sa RIG, ug bakuna.',
  'allergyAlertEncoded': 'Naka-encode nga Babala sa Allergy: {allergies}',
  'hideClinicScanPreview': 'Itago ang Scan Preview',
  'simulateClinicScan': 'Sulayan ang Clinic Scan (Demo)',
  'nurseScanResultTitle': 'Resulta sa Scan sa Nars (< 3s Demo)',
  'firstAidSheetSubtitle': 'Pinauyon sa DOH Administrative Order No. 2018-0013.',
  'firstAidImmediateTitle': 'Dinaliang Unang Tabang (Buhata Dayon)',
  'firstAidStepsBody': '1. Hugasi dayon ang paak o garas gamit ang sabon ug nagaagos nga tubig sulod sa 15 minutos.\n2. Pahiran ug povidone-iodine o 70% alcohol kon anaa.\n3. Ayaw pagbutang ug ahos, tanom, o hugot nga bendahe.\n4. Bisitaha ang bisan asang abli nga sanga sa Victorio ABC.',
  'privacySheetTitle': 'Polisiya sa Privacy',
  'privacySheetSubtitle': 'Polisiya v2026.1 · Republic Act No. 10173',
  'privacyBannerTitle': 'Philippine Data Privacy Act of 2012 (RA 10173)',
  'privacyBannerBody': 'Giprotektahan sa Victorio Animal Bite Center ang imong medikal nga rekord sa tanang sanga.',
  'termsSheetSubtitle': 'Victorio ABC Patient Portal · Epektibo 2026',
  'termsBannerTitle': 'Kaluwasan ug Husto nga Paggamit',
  'termsBannerBody': 'Sa paghimo ug account, mouyon ka sa paghatag ug sakto nga impormasyon sa panglawas ug allergy.',
  'clinicalPrivacyStandards': 'Mga Sukdanan sa Privacy',
  'notifSheetTitle': 'Mga Pahinumdom ug Privacy',
  'notifSheetSubtitle': 'Lainlaina pagdumala ang pahinumdom sa bakuna ug opsyonal nga promo.',
  'pepDoseReminders': 'Mga Pahinumdom sa Dose sa PEP',
  'pepDoseRemindersSub': 'Mga alerto sa Adlaw 0, 3, 7, ug 28 pinaagi sa SMS, Push ug Email.',
  'promoUpdates': 'Mga Promo ug Balita sa Klinika',
  'promoUpdatesSub': 'Opsyonal nga abli nga bag-ong sanga ug tambag panglawas.',
  'supportSubtitle': 'I-report ang babag sa screen reader o mangayo ug tabang sa account.',
  'patientSupportDesk': 'Buhatan sa Suporta sa Pasyente',
  'supportIssueLabel': 'Problema sa Accessibility o Account',
  'supportIssueHint': 'Isaysay unsay imong gikinahanglan.',
  'supportEmptyError': 'Palihug isulod una ang imong pangutana.',
  'supportSentToast': 'Nadawat ang mensahe (demo). Tawag sa (044) 766-1021.',
  'completeProfileTitle': 'Kompletoha ang profile sa pasyente',
  'completeProfileSub': 'Idugang ang numero sa telepono, adlaw nga natawhan, ug emergency contact para sa paspas nga QR check-in.',
  'whosVisitingTitle': 'Kinsa ang Mobisita?',
  'whosVisitingSub': 'Ilisi ang aktibong QR Passport ug profile sa pag-book ({count}/{max} ka dependent)',
  'completeProfileSheetTitle': 'Kompletoha ang Profile sa Pasyente',
  'completeProfileStep1Sub': 'Lakang 1 sa 2 · Kinahanglang detalye ug emergency contact',
  'completeProfileStep2Sub': 'Lakang 2 sa 2 · Medikal nga detalye ug mga dependent sa pamilya',
  'switchLabel': 'Ilisi',
  'switchProfileTooltip': 'Ilisi ang profile',
  'sendSupportNote': 'Ipadala ang Suporta (Demo)',
  'deleteAccountSubtitle': 'Permanenteng tangtangon ang imong account ug nakatago nga rekord sa device.',
  'deleteAccountWarning': 'Mawala ang imong Digital QR Pass, mga allergy, ug appointment niini nga device.',
  'typeDeleteConfirm': 'I-type ang DELETE aron makumpirma',
  'deleteEmptyError': 'I-type ang DELETE sa dagkong letra aron mopadayon.',
  'deleteConfirmBtn': 'Permanenteng Papason ang Account',
  'accountDeletedToast': 'Napapas na ang imong demo account ug lokal nga rekord.',
  'allowCamera': 'Tugoti ang Camera',
  'cameraRationale': 'Gamiton lang ang camera aron makakuha ug litrato sa samad para sa paunang pagsusi.',
  'allowPhotos': 'Tugoti ang Mga Litrato',
  'photosRationale': 'Ang gipili lang nimo nga litrato sa samad ang basahon para sa pagsusi.',
  'allowLocation': 'Tugoti ang Lokasyon',
  'locationRationale': 'Gamiton ang lokasyon aron makita ang pinakaduol nga abli nga klinika.',
  'notNow': 'Dili Karon',
  'settingsTitle': 'Mga Setting',
  'settingsAppearanceHeader': 'Hitsura ug Pinulongan',
  'darkModeTitle': 'Dark Mode',
  'darkModeOnSub': 'Ngitngit nga surface ug hayag nga teksto',
  'darkModeOffSub': 'Hayag nga surface ug klasikong papel',
  'appLanguageTitle': 'Pinulongan sa App',
  'languagePickerTitle': 'Pili ug Pinulongan',
  'languagePickerSubtitle': 'Pili ug English o pinulongang Pilipino aron usbon dayon ang tanang teksto.',
  'settingsClinicHeader': 'Mga Kagustuhan sa Klinika (Demo)',
  'autoBoostQrTitle': 'Auto-Boost sa Kahayag sa QR',
  'autoBoostQrSub': 'Pakusgan dayon ang kahayag inig abli sa QR Pass',
  'preferredBranchTitle': 'Gipiling Pangunang Sanga',
  'chooseBranchTitle': 'Pilia ang Pangunang Sanga',
  'branchUpdatedToast': 'Gibalhin ang pangunang sanga sa {branch}',
  'hapticsTitle': 'Taktil nga Haptics',
  'hapticsSub': 'Hinay nga pag-uyog inig pindot sa buton',
  'reduceMotionTitle': 'Pagpakunhod sa Lihok (Demo)',
  'reduceMotionSub': 'Pagpakunhod sa mga animation sa screen',
  'biometricLockTitle': 'Face ID / Passcode Lock (Demo)',
  'biometricLockSub': 'Kinahanglan ug unlock sa dili pa makita ang Medical Info QR',
  'reminderLeadTitle': 'Oras sa Pahinumdom sa Bakuna',
  'reminderLeadSub': 'Unsa ka sayo ipahinumdom sa dili pa ang PEP dose',
  'lead1Hr': '1 ka oras sa una',
  'lead3Hrs': '3 ka oras sa una',
  'lead1Day': '1 ka adlaw sa una',
  'settingsDemoHeader': 'Mga Kontrol sa Demo',
  'resetGuideTitle': 'I-reset ang 5-Lakang nga Giya',
  'resetGuideSub': 'Ipakita pag-usab ang giya sa ubos nga tuo',
  'guideResetToast': 'Na-reset na ang 5-Lakang nga Giya.',
  'restoreDemoDataTitle': 'Ibalik ang Halimbawang Rekord',
  'restoreDemoDataSub': 'Ibalik ang mga sample appointment ug pahinumdom',
  'demoDataRestoredToast': 'Nabalik ang mga halimbawang rekord.',
  'clearCacheTitle': 'Limpyohi ang Lokal nga Cache (Demo)',
  'clearCacheSub': 'Magpabilin nga naka-sign in ug limpyohan ang draft',
  'cacheClearedToast': 'Nalimpyohan ang lokal nga cache.',
  'aboutAppHeader': 'Mahitungod sa Victorio ABC',
  'appVersionTitle': 'Victorio ABC Patient Mobile',
  'appVersionSub': 'Bersyon 1.0.0 · UI Demo (Offline)',
  'lightModeLabel': 'Hayag',
  'darkModeLabel': 'Ngitngit',
  'cat1Badge': 'CAT I · Hugas Lamang',
  'cat2Badge': 'CAT II · Kinahanglan ug ARV',
  'cat3Badge': 'CAT III · Dinaliang ARV + RIG',
  'cat1Urgency': 'Ubos nga Risgo · Ordinaryong Pag-atiman',
  'cat2Urgency': 'Kasarangan · Bisita Karon',
  'cat3Urgency': 'Taas nga Risgo · Dinaliang Tabang',
  'cat1Summary': 'Paghikap/pagpakaon sa hayop o tilap sa buo nga panit. Hugasi dayon ug sabon ug tubig; kasagaran walay ARV/RIG.',
  'cat2Summary': 'Gamay nga kagat o garas nga walay dugo. Nagkinahanglan ug paghugas ug bakunang anti-rabies (ARV).',
  'cat3Summary': 'Lalom nga paak/garas nga nagdugo, tilap sa samad, o sa ulo/liog. Nagkinahanglan ug hugas, ARV, ug RIG dayon.',
  'statusPendingVerify': 'Naghulat sa Kumpirmasyon',
  'statusProviderVerified': 'Nakumpirma sa Klinika',
  'statusOverridden': 'Giusab sa Doktor/Nars',
  'doseCompleted': 'Nahuman',
  'doseDueToday': 'Karon ang Iskedyul',
  'doseUpcoming': 'Umaabot',
  'doseOverdue': 'Nalapas sa Oras',
  'branchActive': 'Abli',
  'branchTempClosed': 'Sirado Una',
  'aptBooked': 'Naka-book',
  'aptCompleted': 'Nahuman',
  'aptCancelled': 'Gikansela',
  'visitFollowUpPep': 'Sunod nga Dose sa PEP',
  'visitInitialAssessment': 'Unang Pagsusi sa Paak',
  'dayWord': 'Adlaw',
  'stepQrTitle': 'Tan-awa ang Digital QR Pass',
  'stepQrSub': 'Ablihi ang QR Pass alang sa < 3s check-in ug sumada sa rekord.',
  'stepQrAction': 'Ablihi ang QR',
  'stepWoundTitle': 'Sulayi ang Susi sa Samad / Cat I',
  'stepWoundSub': 'Gamita ang tunga nga scan para sa mga pangutana o preview.',
  'stepWoundAction': 'Ablihi ang Susi',
  'stepNearMeTitle': 'Susiha ang Victorio Duol Kanako',
  'stepNearMeSub': 'Pangitaa ang pinakaduol nga abli nga klinika.',
  'stepNearMeAction': 'Pangitaa',
  'stepMedInfoTitle': 'I-save ang Medical Info ug Allergy',
  'stepMedInfoSub': 'Andama ang timbang ug allergy alang sa QR scan sa nars.',
  'stepMedInfoAction': 'Sa Profile',
  'stepVisitsTitle': 'Tan-awa ang Iskedyul ug Bisita',
  'stepVisitsSub': 'Susiha ang Adlaw 0–28 o pag-book ug bisita sa sanga.',
  'stepVisitsAction': 'Mga Bisita',
  'optTouchedAnimal': 'Gihikap / Gipakaon',
  'optLickedIntact': 'Gitilapan ang Buo nga Panit',
  'optLickedBroken': 'Gitilapan ang Nabuak nga Panit',
  'optScratchBite': 'Garas / Paak',
  'optIntactSkin': 'Buo nga Panit (Walay Samad)',
  'optMinorScratch': 'Gamay nga Garas (Walay Dugo)',
  'optBleedingBite': 'Nagdugo / Lalom nga Paak',
  'optVaccinatedPet': 'Nabakunahang Alaga',
  'optUnvaccinatedPet': 'Walay Bakuna nga Alaga',
  'optStrayUnknown': 'Latagaw / Wala Mailhi',
  'optDog': 'Iro',
  'optCat': 'Iring',
  'optOther': 'Uban Pa',
  'optHandFinger': 'Kamot / Tudlo',
  'optLegCalf': 'Batiis',
  'optArm': 'Bukton',
  'optFaceNeck': 'Nawong / Liog',
  'optNoneKnown': 'Walay Nahibaw-an',
  'optAsthma': 'Hubak (Asthma)',
  'optDiabetes': 'Diabetes',
  'optHypertension': 'Alta Presyon',
  'optImmunocompromised': 'Luya ang Resistensya',
  'optPregnant': 'Mabdos / Nagpasuso',
  'priv1Title': '1. Datos sa Panglawas nga Gikolekta',
  'priv1Body': 'Gikolekta namo ang imong pangalan, adlawng natawhan, timbang (para sa RIG), kontak, allergy, miaging bakuna, ug tubag sa triage.',
  'priv2Title': '2. Padayon nga Pag-atiman sa Tanan Sanga',
  'priv2Body': 'Makita sa mga nars ug doktor sa tanang abli nga sanga sa Victorio ABC ang imong QR Pass ug iskedyul.',
  'priv3Title': '3. Seguridad sa Rekord ug QR Pass',
  'priv3Body': 'Ang imong Digital QR Pass ug impormasyong medikal naka-encrypt ug gigamit lang alang sa check-in ug PEP schedule.',
  'priv4Title': '4. Offline QR Cache ug Pahinumdom',
  'priv4Body': 'Nakatago sa device ang imong QR Pass aron ma-scan bisan walay signal.',
  'priv5Title': '5. Mga Katungod ug Demo Notice',
  'priv5Body': 'Ubos sa RA 10173, mahimo nimong usbon o papason ang account bisan kanus-a. Kini nga app lokal nga demo lamang.',
  'term1Title': '1. Dili Pinal nga Diagnosis ang AI',
  'term1Body': 'Ang lisensyadong doktor o nars sa Victorio ABC kanunay nga mosusi sa pasyente sa klinika sa dili pa mohatag ug PEP o RIG.',
  'term2Title': '2. Bisita sa Bisan Asang Sanga',
  'term2Body': 'Ang Digital QR Pass makapahimo sa padayon nga bakuna sa Adlaw 0, 3, 7, ug 28 sa bisan asang abli nga sanga.',
  'term3Title': '3. Husto nga Timbang ug Allergy',
  'term3Body': 'Ipadayon nga sakto ang timbang ug allergy tungod kay nakabase niini ang dosis sa RIG.',
  'term4Title': '4. Lokal nga Demo Mode',
  'term4Body': 'Nagdagan kini offline gamit ang sample data (Maria Santos · VABC-2026-00481) ug walay live server.',
  'scannerCat23Tab': 'Category II / III',
  'scannerCat1Tab': 'Category I',
  'cameraShutterLabel': 'Kuhaa ug Tan-awa',
  'galleryShort': 'Galeriya',
  'scanDetailsLabel': 'Detalye',
  'scanDetailsSheetTitle': 'Detalye sa Pag-scan',
  'scanDetailsSheetSubtitle': 'Pilia ang hayop, bahin sa lawas, ug preview sa dili pa mokuha ug litrato.',
  'pastChecksBtn': 'Kasaysayan',
  'cat1ModeSubtitle': 'Buo nga panit nga walay samad o dugo. Tubaga ang dali nga pagsusi.',
  'shortSafetyHint': 'Paunang giya lang sa AI — susihon sa klinika pag-abot.',
  'goalProgressCaption': '{pct}% nahuman · {left} na lang alang sa kompleto nga proteksyon',
  'goalCompleteCaption': '100% nahuman · Kompleto na ang serye sa PEP',
  'bookingConfirmedTitle': 'Nakumpirma ang Appointment',
  'bookingConfirmedSub': 'Nakareserba ang imong bisita sa {code} {branch} karong {date} sa {slot}.',
  'doneLabel': 'Human',
  'medicalSavedTitle': 'Na-update ang Medical QR',
  'medicalSavedSub': 'Makita dayon sa nars ang bag-ong timbang, allergy, ug emergency contact.',
  'triageLoggedTitle': 'Andam ang Paunang Pagsusi',
  'cat1CalmTitle': 'Narekord ang Low-Risk nga Pagsusi',
  'cat1CalmSub': 'Walay litrato nga gikinahanglan. Hugasi ug sabon ug tubig sulod sa 15 minutos.',
  'medicalProfileRowTitle': 'Impormasyong Medikal ug Profile',
  'medicalProfileRowSub': '{weight} kg · Dugo {blood} · Usba ang info',
  'healthRecordsHeader': 'Panglawas ug Klinika',
  'appAccountHeader': 'App ug Account',
  'upcomingVisitsHeader': 'Umaabot',
  'pastVisitsHeader': 'Mga Miagi',
  'showQrNow': 'Ipakita ang QR Pass',
  'bookingStepOfFour': 'Lakang {step} sa 4',
  'bookingStepReason': 'Hinungdan sa Bisita',
  'bookingStepClinic': 'Pilia ang Klinika',
  'bookingStepSchedule': 'Petsa ug Oras',
  'bookingStepReview': 'Susiha ug Kumpirmaha',
  'visitPrepVaccine': 'Bakuna nga PrEP',
  'visitTetanusBooster': 'Anti-Tetanus / Booster',
  'visitFollowUpSub': 'Naka-iskedyul nga bakuna sa Adlaw 3, 7, o 28',
  'visitInitialSub': 'Bag-ong pinaakan o garas nga pagsusi + bakuna',
  'visitPrepSub': 'Proteksyon sa dili pa mapaakan para sa tag-iya ug iro',
  'visitTetanusSub': 'Tetanus toxoid o booster human sa pinaakan',
  'visitingForHeader': 'Para kang kinsa kini nga bisita?',
  'forMyself': 'Alang Kanako',
  'forDependent': 'Para sa Dependent',
  'dependentNameHint': 'Tibuok ngalan sa pasyente',
  'searchBranchHint': 'Pangita ug sanga o lugar...',
  'noBranchesMatch': 'Walay nakit-an nga sanga.',
  'morningSlots': 'Buntag',
  'afternoonSlots': 'Hapon',
  'changeBtn': 'Ilisi',
  'clinicNoteLabel': 'Mubo nga sulat alang sa klinika (opsyonal)',
  'clinicNoteHint': 'pananglitan, oras sa pinaakan o pangutana',
  'whatToBringTitle': 'Unsa ang dad-on',
  'whatToBringBody': 'Digital QR Pass · Valid ID · Karaang vaccine card (kon naa)',
  'navBook': 'Mag-book',
  'emailLabel': 'Email Address',
  'passwordLabel': 'Password (labing menos 6 ka karakter)',
  'errPasswordShort': 'Pagbutang ug password nga labing menos 6 ka karakter.',
  'callBtn': 'Tawag',
  'mapsBtn': 'Mapa',
  'fbPageBtn': 'FB Page',
  'clinicPricingLabel': 'Presyo sa Klinika',
  'clinicFaqTitle': 'Mga Pangutana (FAQ)',
  'clinicFaqSub': 'Giya gikan sa Victorio ABC',
  'previewModeBadge': 'Preview Mode',
  'liveSyncBadge': 'Naka-sync',
};

const Map<String, String> _ilo = <String, String>{
  'navHome': 'Pagtaengan',
  'navQrPass': 'QR Pass',
  'navScan': 'Sukimat',
  'navVisits': 'Bisita',
  'navProfile': 'Profile',
  'woundCheckSemantic': 'Sukimat ti Sugat',
  'online': 'Online',
  'offline': 'Offline',
  'nearMeTooltip': 'Victorio Asideg Kaniak',
  'remindersTooltip': 'Palagip',
  'closeTooltip': 'Iserra',
  'themeSummaryLabel': 'Tema',
  'preview': 'Kitaen',
  'previewTooltip': 'Kitaen ti Demo Pasyente (VABC-2026-00481)',
  'needUrgentCare': 'Kasapulan ti Dagus a Taripato Ita?',
  'openCountLabel': '{count} Lukat',
  'urgentNoAccountSubtitle': 'Dagus a ramit uray awan pay ti account.',
  'victorioNearMe': 'Victorio Asideg Kaniak',
  'bulacanBranches': 'Sangay ti Victorio ABC',
  'firstAidGuest': 'Umuna a Tulong (Bisita)',
  'firstAidQuickSubtitle': '15-min ugas · Cat I–III',
  'signUp': 'Ag-sign Up',
  'signIn': 'Ag-sign In',
  'back': 'Agsubli',
  'previous': 'Immun-una',
  'stepOfThree': 'Addang {step} iti 3',
  'createAccount': 'Agaramid ti Account',
  'stepBasicDetails': 'Kangrunaan a Detalye',
  'stepClinicLocation': 'Klinika ken Lokasyon',
  'stepConsentFinish': 'Palubos ken Turposen',
  'progressInfo': '1. Info',
  'progressBranch': '2. Sangay',
  'progressConsent': '3. Palubos',
  'emailPhonePatientId': 'Email, Numero ti Mobile, wenno Patient ID',
  'password': 'Password',
  'showPassword': 'Ipakita ti password',
  'hidePassword': 'Ilemmeng ti password',
  'or': 'wenno',
  'orSignUpManually': 'wenno ag-sign up a mano-mano',
  'continueWithGoogle': 'Ituloy babaen ti Google (Demo)',
  'signUpWithGoogle': 'Ag-sign up babaen ti Google (Demo)',
  'signedInGoogleToast': 'Naka-sign in babaen ti Google (Demo) kas Maria Santos',
  'googlePrefilledToast': 'Napno ti Google profile (Demo). Pasingkedan ti sangay ken palubos.',
  'newToVictorio': 'Baro iti Victorio ABC?',
  'alreadyHaveAccount': 'Addaan kadin ti account?',
  'fullName': 'Sibubukel a Nagan',
  'fullNameHint': 'kas koma, Juan Dela Cruz',
  'mobileNumber': 'Numero ti Mobile',
  'mobileNumberHint': '+63 917 000 0000',
  'continueLabel': 'Ituloy',
  'barangayMunicipality': 'Barangay ken Munisipalidad',
  'barangayHint': 'kas koma, Poblacion, Baliwag, Bulacan',
  'preferredHomeBranch': 'Kayat a Kangrunaan a Sangay',
  'qrWorksAllBranches': 'Agobra ti Digital QR Pass kadagiti amin a lukat a sangay ti Victorio ABC.',
  'newPatient': 'Baro a Pasyente',
  'homePrefix': 'Sangay',
  'agreeLegalLabel': 'Umanamongak iti Terms of Service ken Privacy Policy (RA 10173) ti Victorio ABC.',
  'termsOfService': 'Pagannurotan ti Serbisyo',
  'privacyPolicyLabel': 'Polisiya ti Privacy (RA 10173)',
  'confirmAgeLabel': 'Pasingkedak a 18+ tawenakon wenno nagannak/agay-aywan.',
  'optionalMarketingLabel': 'Opsyonal: Agipatulod kadagiti promo ti klinika ken damag (SMS/Email).',
  'createAccountGenerateQr': 'Agaramid ti Account ken QR',
  'errSignInRequired': 'Isurat ti Email/Patient ID ken password tapno maka-sign in.',
  'errSignUpBasicRequired': 'Isurat ti sibubukel a nagan ken numero ti mobile sakbay nga ituloy.',
  'errSignUpBasicShort': 'Isurat ti nagan ken numero ti mobile sakbay nga agaramid ti account.',
  'errAcceptLegal': 'Pangngaasim ta awaten ti Terms of Service ken Privacy Policy (RA 10173).',
  'errConfirmAge': 'Pasingkedan a 18+ tawenakon wenno nagannak/agay-aywan.',
  'homeEyebrow': 'Pakabuklan ti Salun-at',
  'helloPatient': 'Kablaaw, {name}',
  'offlineBanner': 'Offline Mode: Magamit latta ti QR Pass, Medical Info QR, ken rekord ti klinika.',
  'nextDoseHeader': 'Sumaruno a Bakuna: Dose {dose} ({day})',
  'pepCompleteHeader': 'Nalpasen ti Bakuna a PEP',
  'dosesCompletedOf': '{done} iti {total} a dose ti nalpasen',
  'regimenName': 'DOH 2-Site Intradermal (Aldaw 0, 3, 7, 28)',
  'viewQrPass': 'Kitaen ti QR Pass',
  'bookVisit': 'Agpa-iskedyul',
  'quickActions': 'Pardas nga Aramid',
  'closestOpenClinic': 'Kaasidegan a lukat a klinika',
  'scanWoundCat1': 'Sukimaten ti Sugat / Cat I',
  'preVisitCheck': 'Umuna a sukimat',
  'medicalInfoQr': 'Medical Info QR',
  'allergiesAndWeight': 'Allergy ken timbang',
  'firstAidGuide': 'Giya ti Umuna a Tulong',
  'dohCatCare': 'Giya ti DOH Cat I–III',
  'attachedToQrPass': 'Nakikapet iti QR Pass mo',
  'nurseVerifiesOnScan': '{site} · {animal}. Pasingkedan ti nars inton ma-scan ti QR.',
  'newBiteOrContact': 'Baro a Kagat wenno Karamot?',
  'tapCenterScanHint': 'Pinduten ti tengnga a Sukimat para iti Cat I wenno AI preview.',
  'scanAction': 'Sukimaten',
  'glanceDoses': 'Progreso ti PEP',
  'glanceBranch': 'Kangrunaan a Klinika',
  'glanceAllergy': 'Allergies',
  'qrEyebrow': 'Pass ti Check-In',
  'qrTitle': 'Digital QR Vaccination Passport',
  'qrSubtitle': 'Ipakita iti aniaman a lukat a klinika ti Victorio ABC para iti < 3 segundo a check-in.',
  'digitalPassportHeader': 'VICTORIO ABC · DIGITAL PASSPORT',
  'offlineReady': 'Nakasagana Offline',
  'synced': 'Naka-sync',
  'copyId': 'Kopyaen ti ID',
  'copiedPatientId': 'Nakopya ti Patient ID {uid}',
  'homeBranchLine': 'Kangrunaan a Sangay: {code} · {name}',
  'boostOn': 'Lawag ti Scanner: ON',
  'boostOff': 'Papigsaen ti Lawag ti Scanner',
  'nextDoseBanner': 'Sumaruno: Dose {dose} ({day}) · {date} · {code} {branch}',
  'allDosesComplete': 'Nalpasen amin a nakaituding a dose ti PEP',
  'medicalIntakeInQr': 'Impormasyon Medikal iti QR',
  'editInfo': 'Baliwan ti Info',
  'weightLabel': 'Timbang',
  'bloodLabel': 'Dara',
  'tetanusLabel': 'Tetanus',
  'allergiesPrefix': 'Allergies: {allergies}',
  'openFullMedicalQr': 'Luktan ti Sibubukel a Medical QR ken Preview',
  'linkedPreVisitTriage': 'Nasilpo nga Umuna a Triage',
  'triagePreviewDetails': '{site} ({animal}) · {pct}% ti preview. Makita a dagus ti nars.',
  'noUnverifiedWoundHint': 'Awan pay ti nakasilpo a sukimat. Kasapulan ti Cat I check?',
  'woundCheckAction': 'Sukimat ti Sugat',
  'triageEyebrow': 'Umuna a Pagsukimat',
  'triageTitle': 'AI Umuna a Sukimat ti Sugat',
  'triageSubtitle': 'Sungbatan dagiti ababa a saludsod (karaman ti Category I) wenno padasen ti scanner preview.',
  'clinicalSafetyNotice': 'Pakaammo ti Kinasalun-at: Ti AI triage ket saan a pinal a diagnosis. Masapul a sukimaten ti lisensyado a nars wenno doktor.',
  'step1Title': 'Addang 1 · Saludsod iti Exposure ken Cat I',
  'step1Subtitle': 'Awan ti sugat a ma-scan iti Category I no sibubukel ti kudil.',
  'qContactType': 'Kasano a napasamak ti kontak?',
  'qSkinBroken': 'Nabuong wenno agdara kadi ti kudil?',
  'qAnimalStatus': 'Kasasaad ti Bakuna ti Ayop',
  'qWashed15Min': 'Naugasan kadi ti sabon ken danum iti 15 a minuto?',
  'cat1Hint': 'Dagiti sungbat ket agturong iti Category I. Mabalin nga isumite nga awan ti ladawan.',
  'submitCat1Btn': 'Isumite ti Category I (Awan Ladawan)',
  'cat1LoggedToast': 'Nairekord ti Category I screening (Agur-uray ti Pasingked).',
  'step2Title': 'Addang 2 · Wound Photo Scanner (Demo)',
  'viewfinderTitle': 'Preview ti Camera Viewfinder',
  'viewfinderHint': 'Nalawag · Nalinteg · Isentro ti kagat',
  'edgeOfflineReady': 'Nakasagana Offline ti Edge Triage',
  'uiDemoMode': 'UI Demo Mode (Awan AI Server)',
  'animalAndBodySite': 'Ayop ken Paset ti Bagi',
  'demoCategoryToPreview': 'Demo Category a Kitaen',
  'captureAndPreview': 'Alaen ken Kitaen',
  'pickPhoto': 'Agpili ti Ladawan',
  'previewReadyToast': 'Nakasagana ti {source} preview: {code} (Agur-uray ti Pasingked)',
  'preliminaryAiSuggestion': 'Umuna a Singasing ti AI',
  'previewMeta': '{urgency} · {pct}% iskor · {mode}',
  'intakeAnswersPrefix': 'Sungbat: {summary}',
  'immediateFirstAidStrip': 'Dagus a Tulong: Ugasen a dagus ti sabon ken agay-ayus a danum iti 15 a minuto.',
  'attachedBookVisit': 'Nakikapet iti QR · Ag-book',
  'attachAndBookVisit': 'Ikabil iti QR Pass ken Ag-book',
  'triageHistoryHeader': 'Pakasaritaan ti Pagsukimat',
  'screeningPrefix': 'Pagsukimat: {summary}',
  'verifiedMeta': '{date} · Napasingkedan {cat} ({by})',
  'unverifiedMeta': '{date} · {pct}% ({mode})',
  'visitsEyebrow': 'Talaan ti Panagagas',
  'visitsTitle': 'PEP ken Bisita iti Klinika',
  'pepScheduleTab': 'Iskedyul ti PEP',
  'appointmentsTab': 'Dagiti Appointment',
  'activePepRegimen': 'Agdama a PEP Regimen',
  'dosesCountBadge': '{done} / {total} Dose',
  'crossBranchContinuityNote': 'Magamit iti aniaman a lukat a klinika ti Victorio ABC — awit ti QR dagiti nalpas a dose.',
  'doseNodeTitle': 'Dose {num} · {day}',
  'branchLine': 'Sangay: {code} · {name}',
  'remindersLine': 'Palagip: {channels}',
  'administeredByLine': 'Inted ni {staff}',
  'bookClinicVisit': 'Ag-book ti Bisita iti Klinika',
  'noAppointmentsYet': 'Awan pay ti naka-book nga appointment.',
  'triageAttachedNote': 'Adda nakasilpo nga umuna nga AI triage para iti nars',
  'cancelVisit': 'Kanselaren ti Bisita',
  'bookVisitSubtitle': 'Agpili ti aniaman a lukat a sangay ti Victorio ABC — agobra ti EHR ken QR Pass mo uray sadino.',
  'selectBranch': 'Agpili ti Sangay',
  'visitType': 'Klase ti Bisita',
  'preferredDate': 'Kayat a Petsa',
  'availableTimeSlots': 'Lukat nga Oras ({code})',
  'attachPreliminaryTriage': 'Ikabil ti Umuna nga AI Wound Triage',
  'awaitingClinicianCheck': 'Agur-uray ti sukimat ti klinika',
  'confirmAppointment': 'Pasingkedan ti Appointment',
  'visitBookedToast': 'Naka-book idiay {code} {branch} · {date} ({slot})',
  'nearMeSubtitle': 'Kaasidegan a lukat a klinika manipud {area} (demo).',
  'mapPreviewLabel': 'Mapa ti Klinika · {area}',
  'mapLegendYou': 'Sika',
  'yourCurrentArea': 'Agdama a Lugarmo (Demo)',
  'useGpsDemo': 'Usaren ti GPS (Demo)',
  'gpsSetToast': 'Naikeddeng ti demo lokasyon idiay Baliwag, Bulacan',
  'clinicDistanceRanking': 'Kaadayo dagiti Klinika',
  'closestClinics': 'Kaasidegan a Klinika',
  'nearestOpen': 'Kaasidegan a Lukat',
  'directions': 'Direksyon',
  'bookHere': 'Ag-book Ditoy',
  'selectClinic': 'Pilien ti Klinika',
  'directionsTitle': 'Direksyon agturong iti {code} · {name}',
  'directionsDrive': '{km} km · ~{mins} min a biahe',
  'directionsDemoNote': 'Demo preview: Agbuka ti Apple Maps / Google Maps no nakakonekta ti GPS.',
  'selectedBranchSignInToast': 'Napili ti {code} {name}. Ag-sign in wenno pinduten ti "Kitaen" tapno maka-book.',
  'remindersTitle': 'Palagip iti PEP ken Bisita',
  'remindersSubtitle': 'Automatiko a palagip babaen ti SMS, Email, ken Push.',
  'markAllRead': 'Markaan a nabasan amin',
  'unread': 'Saan pay a nabasa',
  'channelsPrefix': '{ts} · Dalan: {ch}',
  'guideButton': 'Giya · {done}/{total}',
  'guideSheetTitle': 'Ammuen ti Victorio ABC ({done}/{total})',
  'guideSheetSubtitle': 'Turposen dagiti 5 nga addang tapno maammoan ti app.',
  'profileEyebrow': 'Rekord ti Salun-at (EHR)',
  'profileTitle': 'Profile ken Impormasyon Medikal',
  'showScannableMedicalQr': 'Ipakita ti Medical Info QR (Demo)',
  'patientIdentityHeader': 'Identidad ti Pasyente',
  'dateOfBirth': 'Petsa ti Pannakayanak',
  'sexLabel': 'Sekso',
  'female': 'Babai',
  'male': 'Lalaki',
  'weightRigLabel': 'Timbang (kg · para iti RIG)',
  'bloodTypeLabel': 'Tipo ti Dara',
  'addressMunicipality': 'Pagtaengan / Munisipyo',
  'allergiesAlertsHeader': 'Allergies ken Pakaammo',
  'knownAllergiesTitle': 'Ammo nga Allergy iti Agas, Bakuna, wenno Makan',
  'knownAllergiesSubtitle': 'Sukimaten ti nars sakbay ti ARV, RIG, wenno Tetanus.',
  'otherAllergiesLabel': 'Sabali pay nga Allergy (Opsyonal)',
  'otherAllergiesHint': 'kas koma, Sulfa, lames, gatel',
  'existingConditionsTitle': 'Agdama a Kasasaad ti Salun-at',
  'vaccinationMedsHeader': 'Bakuna ken Agas',
  'priorRabiesQuestion': 'Addaan kadi ti Immun-una a Bakuna ti Rabies?',
  'priorRabiesDetailsLabel': 'Tawen ken Klinika ti Immun-una a Bakuna',
  'priorRabiesDetailsHint': 'kas koma, 2024 · Victorio ABC Baliwag',
  'lastTetanusLabel': 'Maudi a Bakuna ti Tetanus',
  'currentMedsLabel': 'Agdama a Tomtomen nga Agas',
  'emergencySaveHeader': 'Emergency Contact ken I-save',
  'emergencyNameLabel': 'Nagan ti Emergency Contact',
  'emergencyPhoneLabel': 'Numero ti Emergency Contact',
  'saveMedicalInfo': 'I-save ti Medical Info',
  'medicalSavedToast': 'Naitalimeng ti medikal nga impormasyon ken allergy iti QR mo.',
  'clinicUtilitiesHeader': 'Ramit ti Klinika',
  'activeBulacanClinics': '{count} a lukat a klinika',
  'dohGuideTitle': 'Giya ti DOH Exposure ken Umuna a Tulong',
  'dohGuideSubtitle': 'Pagannurotan ti Cat I, II, III ken 15-minuto a panagugas',
  'notifPrivacyTitle': 'Palagip ken Privacy',
  'notifPrivacySubtitle': 'Palagip ti PEP ken opsyonal a damag',
  'offlineModeTitle': 'Preview ti Offline Mode',
  'offlineActiveSubtitle': 'Naka-offline: Agobra latta ti QR Pass ken triage.',
  'onlineSyncSubtitle': 'Online: automatiko nga ag-sync no adda signal.',
  'signOutPreview': 'Ag-sign Out iti Preview',
  'accessibilitySupport': 'Accessibility ken Suporta',
  'deleteAccount': 'Ikkaten ti Account',
  'policyVersionFooter': 'Victorio ABC · Polisiya {version}',
  'medicalQrTitle': 'Scannable Medical Info QR',
  'medicalQrSubtitle': 'I-scan ti staff daytoy tapno makita ti allergy, timbang, ken bakunam.',
  'allergyAlertEncoded': 'Naka-encode a Pakaammo ti Allergy: {allergies}',
  'hideClinicScanPreview': 'Ilemmeng ti Scan Preview',
  'simulateClinicScan': 'Padasen ti Clinic Scan (Demo)',
  'nurseScanResultTitle': 'Resulta ti Scan ti Nars (< 3s Demo)',
  'firstAidSheetSubtitle': 'Maibasar iti DOH Administrative Order No. 2018-0013.',
  'firstAidImmediateTitle': 'Dagus nga Umuna a Tulong (Aramiden Dagus)',
  'firstAidStepsBody': '1. Ugasen a dagus ti kagat wenno karamot ti sabon ken danum iti 15 a minuto.\n2. Ikkan ti povidone-iodine wenno 70% alcohol no adda.\n3. Saan nga ikkan ti bawang wenno nailet a bedbed.\n4. Bumisita iti aniaman a lukat a sangay ti Victorio ABC.',
  'privacySheetTitle': 'Polisiya ti Privacy',
  'privacySheetSubtitle': 'Polisiya v2026.1 · Republic Act No. 10173',
  'privacyBannerTitle': 'Philippine Data Privacy Act of 2012 (RA 10173)',
  'privacyBannerBody': 'Salakniban ti Victorio Animal Bite Center ti rekord ken impormasyon mo kadagiti amin a sangay.',
  'termsSheetSubtitle': 'Victorio ABC Patient Portal · Epektibo 2026',
  'termsBannerTitle': 'Kinasalun-at ken Husto a Panag-usar',
  'termsBannerBody': 'Babaen ti panagaramid ti account, umanamongka a mangited ti umno nga impormasyon.',
  'clinicalPrivacyStandards': 'Pagannurotan ti Privacy',
  'notifSheetTitle': 'Palagip ken Privacy',
  'notifSheetSubtitle': 'Imanehar a nailasin dagiti palagip ti bakuna ken promo.',
  'pepDoseReminders': 'Palagip iti Dose ti PEP',
  'pepDoseRemindersSub': 'Pakaammo iti Aldaw 0, 3, 7, ken 28 babaen ti SMS, Push ken Email.',
  'promoUpdates': 'Promo ken Damag ti Klinika',
  'promoUpdatesSub': 'Opsyonal a pakaammo ti baro a sangay ken salun-at.',
  'supportSubtitle': 'I-report ti problema wenno agkiddaw ti tulong iti account.',
  'patientSupportDesk': 'Tanggapan ti Suporta',
  'supportIssueLabel': 'Problema iti Accessibility wenno Account',
  'supportIssueHint': 'Ilawlawag no ania ti kasapulan a tulong.',
  'supportEmptyError': 'Isurat pay ti saludsod wenno problema.',
  'supportSentToast': 'Naipatulod ti mensahe (demo). Tumawag iti (044) 766-1021.',
  'completeProfileTitle': 'Kumpletuen ti profile ti pasiente',
  'completeProfileSub': 'Inayon ti numero ti selpon, petsa ti panagkasangay, ken emergency contact para iti napaspas a QR check-in.',
  'whosVisitingTitle': 'Asino ti Bumisita?',
  'whosVisitingSub': 'Sukatan ti aktibo a QR Passport ken profile ti panag-book ({count}/{max} a dependent)',
  'completeProfileSheetTitle': 'Kumpletuen ti Profile ti Pasiente',
  'completeProfileStep1Sub': 'Addang 1 iti 2 · Kasapulan a detalye ken emergency contact',
  'completeProfileStep2Sub': 'Addang 2 iti 2 · Medikal a detalye ken dagiti dependent ti pamilia',
  'switchLabel': 'Sukatan',
  'switchProfileTooltip': 'Sukatan ti profile',
  'sendSupportNote': 'Ipatulod ti Suporta (Demo)',
  'deleteAccountSubtitle': 'Ikkaten a permanente ti account ken nakatahir nga rekord.',
  'deleteAccountWarning': 'Maikkat ti Digital QR Pass, allergy, ken appointment iti daytoy a device.',
  'typeDeleteConfirm': 'Isurat ti DELETE tapno pasingkedan',
  'deleteEmptyError': 'Isurat ti DELETE iti dadakkel a letra tapno ituloy.',
  'deleteConfirmBtn': 'Permanente nga Ikkaten ti Account',
  'accountDeletedToast': 'Naikkaten ti demo account ken lokal a rekord.',
  'allowCamera': 'Palubosan ti Camera',
  'cameraRationale': 'Mausar laeng ti camera tapno mangala ti ladawan ti sugat para iti sukimat.',
  'allowPhotos': 'Palubosan dagiti Ladawan',
  'photosRationale': 'Ti laeng napili a ladawan ti sugat ti mabasa para iti sukimat.',
  'allowLocation': 'Palubosan ti Lokasyon',
  'locationRationale': 'Mausar ti lokasyon tapno masarakan ti kaasidegan a lukat a klinika.',
  'notNow': 'Saan Ita',
  'settingsTitle': 'Dagiti Setting',
  'settingsAppearanceHeader': 'Langana ken Pagsasao',
  'darkModeTitle': 'Dark Mode',
  'darkModeOnSub': 'Nasipnget a background ken nalawag a teksto',
  'darkModeOffSub': 'Nalawag a background ken klasiko a papel',
  'appLanguageTitle': 'Pagsasao ti App',
  'languagePickerTitle': 'Agpili ti Pagsasao',
  'languagePickerSubtitle': 'Agpili ti Ingles wenno pagsasao ti Pilipinas tapno baliwan amin a teksto.',
  'settingsClinicHeader': 'Pagpilian ti Klinika (Demo)',
  'autoBoostQrTitle': 'Auto-Boost ti Lawag ti QR',
  'autoBoostQrSub': 'Papigsaen a dagus ti lawag no luktan ti QR Pass',
  'preferredBranchTitle': 'Kayat a Sangay',
  'chooseBranchTitle': 'Pilien ti Kangrunaan a Sangay',
  'branchUpdatedToast': 'Naisukat ti sangay iti {branch}',
  'hapticsTitle': 'Taktil a Haptics',
  'hapticsSub': 'Bassit a tigerger no agpindut',
  'reduceMotionTitle': 'Bawasan ti Garaw (Demo)',
  'reduceMotionSub': 'Pabassiten ti animation ti screen',
  'biometricLockTitle': 'Face ID / Passcode Lock (Demo)',
  'biometricLockSub': 'Agkiddaw ti unlock sakbay ti Medical Info QR',
  'reminderLeadTitle': 'Oras ti Palagip Sakbay ti Bakuna',
  'reminderLeadSub': 'Kasano kasapa ti palagip sakbay ti PEP dose',
  'lead1Hr': '1 oras sakbay',
  'lead3Hrs': '3 oras sakbay',
  'lead1Day': '1 aldaw sakbay',
  'settingsDemoHeader': 'Kontrol ti Demo',
  'resetGuideTitle': 'I-reset ti 5-Addang a Giya',
  'resetGuideSub': 'Ipakita manen ti giya iti baba',
  'guideResetToast': 'Na-reset ti 5-Addang a Giya.',
  'restoreDemoDataTitle': 'Isubli ti Pagarigan a Rekord',
  'restoreDemoDataSub': 'Isubli dagiti sample appointment ken palagip',
  'demoDataRestoredToast': 'Naisubli dagiti pagarigan a rekord.',
  'clearCacheTitle': 'Dalusan ti Lokal a Cache (Demo)',
  'clearCacheSub': 'Agbati a naka-sign in ken dalusan ti draft',
  'cacheClearedToast': 'Nadalusan ti lokal a cache.',
  'aboutAppHeader': 'Maipapan iti Victorio ABC',
  'appVersionTitle': 'Victorio ABC Patient Mobile',
  'appVersionSub': 'Bersyon 1.0.0 · UI Demo (Offline)',
  'lightModeLabel': 'Nalawag',
  'darkModeLabel': 'Nasipnget',
  'cat1Badge': 'CAT I · Ugas Laeng',
  'cat2Badge': 'CAT II · Masapul ti ARV',
  'cat3Badge': 'CAT III · Dagus nga ARV + RIG',
  'cat1Urgency': 'Nababa a Risgo · Normal a Taripato',
  'cat2Urgency': 'Kalalaingan · Bisita Ita',
  'cat3Urgency': 'Nangato a Risgo · Dagus a Taripato',
  'cat1Summary': 'Panangsagid iti ayop wenno dila iti sibubukel a kudil. Ugasen a dagus ti sabon ken danum.',
  'cat2Summary': 'Bassit a kagat wenno garas nga awan dara. Masapul ti panagugas ken bakuna nga anti-rabies (ARV).',
  'cat3Summary': 'Nauneg a kagat/karamot nga agdara, wenno iti ulo/tengnged. Masapul ti ugas, ARV, ken RIG.',
  'statusPendingVerify': 'Agur-uray ti Pasingked',
  'statusProviderVerified': 'Napasingkedan ti Klinika',
  'statusOverridden': 'Binaliwan ti Doktor/Nars',
  'doseCompleted': 'Nalpas',
  'doseDueToday': 'Ita ti Iskedyul',
  'doseUpcoming': 'Sumaruno',
  'doseOverdue': 'Nalabasen',
  'branchActive': 'Lukat',
  'branchTempClosed': 'Serado Pay',
  'aptBooked': 'Naka-book',
  'aptCompleted': 'Nalpas',
  'aptCancelled': 'Nakansela',
  'visitFollowUpPep': 'Sumaruno a Dose ti PEP',
  'visitInitialAssessment': 'Umuna a Sukimat ti Kagat',
  'dayWord': 'Aldaw',
  'stepQrTitle': 'Kitaen ti Digital QR Pass',
  'stepQrSub': 'Luktan ti QR Pass para iti < 3s check-in ken medikal a rekord.',
  'stepQrAction': 'Luktan ti QR',
  'stepWoundTitle': 'Padasen ti Sukimat / Cat I',
  'stepWoundSub': 'Usaren ti tengnga a scan para iti saludsod wenno preview.',
  'stepWoundAction': 'Luktan',
  'stepNearMeTitle': 'Biroken ti Victorio Asideg Kaniak',
  'stepNearMeSub': 'Kitaen ti kaasidegan a lukat a klinika.',
  'stepNearMeAction': 'Biroken',
  'stepMedInfoTitle': 'I-save ti Medical Info ken Allergy',
  'stepMedInfoSub': 'Isagana ti timbang ken allergy para iti QR scan ti nars.',
  'stepMedInfoAction': 'Iti Profile',
  'stepVisitsTitle': 'Kitaen ti Iskedyul ken Bisita',
  'stepVisitsSub': 'Kitaen ti Aldaw 0–28 wenno ag-book ti bisita.',
  'stepVisitsAction': 'Bisita',
  'optTouchedAnimal': 'Nasagid / Napakan',
  'optLickedIntact': 'Dinilaan ti Sibubukel a Kudil',
  'optLickedBroken': 'Dinilaan ti Nasugatan a Kudil',
  'optScratchBite': 'Karamot / Kagat',
  'optIntactSkin': 'Sibubukel a Kudil (Awan Sugat)',
  'optMinorScratch': 'Bassit a Garas (Awan Dara)',
  'optBleedingBite': 'Agdara / Nauneg a Kagat',
  'optVaccinatedPet': 'Nabakunaan nga Ayop',
  'optUnvaccinatedPet': 'Awan Bakuna nga Ayop',
  'optStrayUnknown': 'Aglaklakad / Di Ammo',
  'optDog': 'Aso',
  'optCat': 'Pusa',
  'optOther': 'Sabali',
  'optHandFinger': 'Ima / Ramay',
  'optLegCalf': 'Gurong',
  'optArm': 'Takiag',
  'optFaceNeck': 'Rupa / Tengnged',
  'optNoneKnown': 'Awan Ammo',
  'optAsthma': 'Angkit (Asthma)',
  'optDiabetes': 'Diabetes',
  'optHypertension': 'High Blood',
  'optImmunocompromised': 'Nakapuy ti Resistensya',
  'optPregnant': 'Masikog / Agpapasuso',
  'priv1Title': '1. Datos ti Salun-at a Maurnong',
  'priv1Body': 'Urnongen mi ti nagan, petsa ti pannakayanak, timbang (para iti RIG), kontak, allergy, ken sungbat iti triage.',
  'priv2Title': '2. Agtultuloy a Taripato iti Sangay',
  'priv2Body': 'Mabalin a kitaen dagiti nars ken doktor kadagiti amin a lukat a sangay ti QR Pass ken iskedyul mo.',
  'priv3Title': '3. Salaknib iti Rekord ken QR Pass',
  'priv3Body': 'Na-encrypt ti Digital QR Pass ken impormasyon medikal mo para iti check-in ken PEP schedule laeng.',
  'priv4Title': '4. Offline QR Cache ken Palagip',
  'priv4Body': 'Natahir iti device ti QR Pass tapno ma-scan uray nakapuy ti signal.',
  'priv5Title': '5. Karbengan ken Demo Notice',
  'priv5Body': 'Iti baba ti RA 10173, mabalin nga ikkaten ti account uray kaano. Daytoy ket lokal a demo laeng.',
  'term1Title': '1. Saan a Pinal a Diagnosis ti AI',
  'term1Body': 'Masapul ti aktual a panagsukimat ti lisensyado a doktor wenno nars ti Victorio ABC sakbay a mangted ti PEP wenno RIG.',
  'term2Title': '2. Panagbisita iti Aniaman a Sangay',
  'term2Body': 'Palubosan ti QR Pass ti agtultuloy a bakuna iti Aldaw 0, 3, 7, ken 28.',
  'term3Title': '3. Umno a Timbang ken Allergy',
  'term3Body': 'Pagtalinaeden nga umno ti timbang ken allergy ta maibasar ditoy ti dosis ti RIG.',
  'term4Title': '4. Lokal a Demo Mode',
  'term4Body': 'Agobra daytoy offline babaen ti sample data (Maria Santos · VABC-2026-00481).',
  'scannerCat23Tab': 'Category II / III',
  'scannerCat1Tab': 'Category I',
  'cameraShutterLabel': 'Alaen ken Kitaen',
  'galleryShort': 'Galeriya',
  'scanDetailsLabel': 'Detalye',
  'scanDetailsSheetTitle': 'Detalye ti Panag-scan',
  'scanDetailsSheetSubtitle': 'Pilien ti ayop, paset ti bagi, ken preview sakbay nga agala ti ladawan.',
  'pastChecksBtn': 'Pakasaritaan',
  'cat1ModeSubtitle': 'Sibubukel a kudil nga awan sugat wenno dara. Sungbatan ti ababa a tsek.',
  'shortSafetyHint': 'Umuna a giya ti AI laeng — sukimaten ti klinika inton dumteng.',
  'goalProgressCaption': '{pct}% nalpas · {left} pay para iti naan-anay a salaknib',
  'goalCompleteCaption': '100% nalpas · Kompleto ti serye ti PEP',
  'bookingConfirmedTitle': 'Napasingkedan ti Appointment',
  'bookingConfirmedSub': 'Nailista ti bisitam idiay {code} {branch} inton {date} iti {slot}.',
  'doneLabel': 'Nalpas',
  'medicalSavedTitle': 'Na-update ti Medical QR',
  'medicalSavedSub': 'Makitanto a dagus ti nars ti timbang ken allergy mo.',
  'triageLoggedTitle': 'Nakasagana ti Umuna a Tsek',
  'cat1CalmTitle': 'Nairekord ti Low-Risk a Tsek',
  'cat1CalmSub': 'Saan a masapul ti ladawan. Ugasen ti sabon ken danum iti 15 a minuto.',
  'medicalProfileRowTitle': 'Impormasyon Medikal ken Profile',
  'medicalProfileRowSub': '{weight} kg · Dara {blood} · Baliwan',
  'healthRecordsHeader': 'Salun-at ken Klinika',
  'appAccountHeader': 'App ken Account',
  'upcomingVisitsHeader': 'Sumaruno',
  'pastVisitsHeader': 'Napalabas',
  'showQrNow': 'Ipakita ti QR Pass',
  'bookingStepOfFour': 'Addang {step} iti 4',
  'bookingStepReason': 'Rason ti Bisita',
  'bookingStepClinic': 'Pilien ti Klinika',
  'bookingStepSchedule': 'Petsa ken Oras',
  'bookingStepReview': 'Kitaen ken Pasingkedan',
  'visitPrepVaccine': 'Bakuna a PrEP',
  'visitTetanusBooster': 'Anti-Tetanus / Booster',
  'visitFollowUpSub': 'Naka-iskedyul a turok iti Aldaw 3, 7, wenno 28',
  'visitInitialSub': 'Baro a kagat wenno karamot a tsek + bakuna',
  'visitPrepSub': 'Salaknib sakbay ti kagat para kadagiti agtaraken',
  'visitTetanusSub': 'Anti-tetanus wenno booster kalpasan ti kagat',
  'visitingForHeader': 'Para asino daytoy a bisita?',
  'forMyself': 'Para Kaniak',
  'forDependent': 'Para iti Kaduwa / Anak',
  'dependentNameHint': 'Sibubukel a nagan ti pasyente',
  'searchBranchHint': 'Agsapul ti sangay wenno lugar...',
  'noBranchesMatch': 'Awan ti nasarakan a sangay.',
  'morningSlots': 'Bigat',
  'afternoonSlots': 'Malem',
  'changeBtn': 'Sukatan',
  'clinicNoteLabel': 'Palagip para iti klinika (opsyonal)',
  'clinicNoteHint': 'kas koma, oras ti kagat wenno saludsod',
  'whatToBringTitle': 'Dagiti masapul nga awiten',
  'whatToBringBody': 'Digital QR Pass · Valid ID · Daan a vaccine card (no adda)',
  'navBook': 'Ag-book',
  'emailLabel': 'Email Address',
  'passwordLabel': 'Password (saan a basbassit ngem 6 a letra)',
  'errPasswordShort': 'Mangikabil ti password nga addaan iti saan a basbassit ngem 6 a letra.',
  'callBtn': 'Tumawag',
  'mapsBtn': 'Mapa',
  'fbPageBtn': 'FB Page',
  'clinicPricingLabel': 'Presio ti Klinika',
  'clinicFaqTitle': 'Masansan a Saludsod (FAQ)',
  'clinicFaqSub': 'Giya manipud Victorio ABC',
  'previewModeBadge': 'Preview Mode',
  'liveSyncBadge': 'Naka-sync',
};
