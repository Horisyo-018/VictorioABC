import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_strings.dart';
import '../config/models.dart';
import '../widgets/ios_motion.dart';
import 'biometric_auth_service.dart';
import 'dose_reminder_service.dart';
import 'local_cache_service.dart';
import 'push_messaging_service.dart';
import 'supabase_repository.dart';

/// Supported OS permissions gated behind Just-in-Time rationale prompts.
enum DemoPermission { location }

/// Patient Mobile state backed by Supabase + SharedPreferences local cache.
class VabcAppState extends ChangeNotifier {
  VabcAppState({
    bool startAuthenticated = false,
    bool preGrantDemoPermissions = false,
    bool initialDarkMode = false,
    AppLanguage initialLanguage = AppLanguage.en,
    this.repository,
    this.cache,
    this.reminderScheduler,
    this.pushClient,
    this.biometricAuth,
  }) : _isAuthenticated = startAuthenticated,
        _isDemoPreview = startAuthenticated,
        _isDarkMode = initialDarkMode,
        _language = initialLanguage {
    if (preGrantDemoPermissions) {
      _grantedPermissions.addAll(DemoPermission.values);
    }
    VabcMotion.hapticsEnabled = _hapticsEnabled;
    VabcMotion.forceReduceMotion = _reduceMotionDemo;
  }

  static const String regimenName = 'DOH 2-Site Intradermal (Days 0, 3, 7, 28)';
  static const DohCategory verifiedRegimenCategory = DohCategory.cat2;
  static const int defaultSlotCapacity = 4;
  static const List<String> nearMeAreas = <String>[
    'Sta. Maria',
    'Baliwag',
    'DRT',
    'Sto. Niño',
    'Meycauayan',
    'Redsoil',
    'Antipolo',
    'Caloocan',
    'Valenzuela',
    'Novaliches',
  ];

  static const List<String> _defaultSlots = <String>[
    '08:30 AM',
    '10:00 AM',
    '11:00 AM',
    '01:30 PM',
    '03:00 PM',
    '04:00 PM',
  ];

  final SupabaseRepository? repository;
  final LocalCacheService? cache;
  final DoseReminderScheduler? reminderScheduler;
  final PushMessagingClient? pushClient;
  final BiometricAuthClient? biometricAuth;

  bool _isAuthenticated;
  bool _isDemoPreview;
  bool _isAuthBusy = false;
  String? _liveUserId;
  String? _livePatientRowId;
  String? _activePushToken;
  int _scheduledLocalAlarmCount = 0;
  RealtimeChannel? _realtimeChannel;
  bool _isAppLocked = false;
  String? _lastDeleteError;
  int _currentTab = 0;
  bool _isOfflineMode = false;
  bool _isDarkMode;
  AppLanguage _language;
  bool _hapticsEnabled = true;
  bool _reduceMotionDemo = false;
  bool _autoBoostQr = false;
  bool _biometricLockDemo = false;
  String _reminderLeadTime = '3h';
  int _nextIdCounter = 100;
  String _selectedArea = 'Baliwag';
  final Set<OnboardingStep> _completedOnboardingSteps = <OnboardingStep>{};
  String? _acceptedPolicyVersion;
  DateTime? _acceptedPolicyAt;
  bool _pepRemindersEnabled = true;
  bool _marketingOptIn = false;
  final Set<DemoPermission> _grantedPermissions = <DemoPermission>{};
  final Map<String, List<SlotAvailability>> _slotAvailabilityCache =
      <String, List<SlotAvailability>>{};

  SiteSettings _siteSettings = const SiteSettings();
  List<SiteFaq> _siteFaqs = const <SiteFaq>[];

  PatientProfile _patient = const PatientProfile(
    patientUid: 'VABC-2026-00481',
    fullName: 'Maria Santos',
    phone: '+63 917 555 0148',
    email: 'maria.santos@example.ph',
    barangay: 'Poblacion',
    municipality: 'Baliwag, Bulacan',
    homeBranchCode: 'VABC-BLW',
    homeBranchName: 'Baliwag',
  );

  PatientMedicalInfo _medicalInfo = const PatientMedicalInfo(
    dateOfBirth: 'May 14, 1998',
    ageYears: 28,
    sex: 'Female',
    weightKg: 56.0,
    bloodType: 'O+',
    emergencyContactName: 'Roberto Santos',
    emergencyContactPhone: '+63 917 555 0112',
    allergies: <String>['Penicillin'],
    otherAllergiesNotes: '',
    hasPriorRabiesVaccine: false,
    priorRabiesVaccineDetails: '',
    lastTetanusShot: '2023 (Booster)',
    currentMedications: 'None',
    conditions: <String>['Asthma'],
  );

  final List<ClinicBranch> _branches = <ClinicBranch>[
    const ClinicBranch(
      id: 'baliwag',
      code: 'VABC-BLW',
      name: 'Baliwag',
      area: 'Baliwag',
      municipality: 'Baliwag, Bulacan',
      address: '347 Benigno S. Aquino Avenue, Baliwag, Bulacan',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0993 326 9641',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.9556,
      lng: 120.9009,
      mapsQuery: '347 Benigno S. Aquino Avenue, Baliwag, Bulacan',
      facebookUrl: 'https://www.facebook.com/profile.php?id=61582587141902',
    ),
    const ClinicBranch(
      id: 'sta-maria',
      code: 'VABC-STM',
      name: 'Sta. Maria',
      area: 'Sta. Maria',
      municipality: 'Sta. Maria, Bulacan',
      address: 'Santa Maria Bypass Rd, Sta. Maria, Bulacan',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0945 437 8284',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.8238,
      lng: 120.9545,
      mapsQuery: 'RXF3+GR7, Santa Maria Bypass Rd, Santa Maria, Bulacan',
      facebookUrl: 'https://www.facebook.com/profile.php?id=61590283871799',
    ),
    const ClinicBranch(
      id: 'drt',
      code: 'VABC-DRT',
      name: 'DRT',
      area: 'DRT',
      municipality: 'Doña Remedios Trinidad, Bulacan',
      address:
          '201 M. Valte Road, Pulong Sampalok, Doña Remedios Trinidad, Bulacan',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0975 186 1541',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.9964,
      lng: 121.0853,
      mapsQuery:
          '201 M. Valte Road, Pulong Sampalok, Doña Remedios Trinidad, Bulacan',
      facebookUrl:
          'https://www.facebook.com/p/Victorio-Animal-Bite-Center-DRT-Bulacan-61580980903304/',
    ),
    const ClinicBranch(
      id: 'sto-nino',
      code: 'VABC-STN',
      name: 'Sto. Niño',
      area: 'Sto. Niño',
      municipality: 'Bulacan',
      address: 'Sto. Niño, Bulacan (Main Highway)',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0945 437 8284',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.7842,
      lng: 120.9854,
      mapsQuery: 'Victorio Animal Bite Center Sto. Nino Bulacan',
    ),
    const ClinicBranch(
      id: 'poblacion',
      code: 'VABC-PBL',
      name: 'Poblacion',
      area: 'Meycauayan',
      municipality: 'Meycauayan, Bulacan',
      address:
          '009 Pacheco Street, Calvario / Poblacion, Meycauayan, 3020 Bulacan',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0910 190 9050',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.7369,
      lng: 120.9606,
      mapsQuery: '009 Pacheco Street, Calvario, Meycauayan, 3020 Bulacan',
      facebookUrl:
          'https://www.facebook.com/p/VICTORIO-Animal-Bite-Center-POBLACION-MEYCAUAYAN-61572101825058/',
    ),
    const ClinicBranch(
      id: 'redsoil',
      code: 'VABC-RDS',
      name: 'Redsoil',
      area: 'Redsoil',
      municipality: 'Bulacan / North Metro Manila',
      address: 'Redsoil Commercial Area, Bulacan / North Metro Manila',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0951 773 4066',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.7695,
      lng: 121.0215,
      mapsQuery: 'Victorio Animal Bite Center Redsoil',
    ),
    const ClinicBranch(
      id: 'mayamot',
      code: 'VABC-MYM',
      name: 'Mayamot',
      area: 'Antipolo',
      municipality: 'Antipolo, Rizal',
      address: 'Marcos Highway, Barangay Mayamot, Antipolo, Rizal',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0945 331 1310',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.6238,
      lng: 121.1162,
      mapsQuery: 'Victorio Animal Bite Center Mayamot Antipolo Rizal',
    ),
    const ClinicBranch(
      id: 'cefels',
      code: 'VABC-CFL',
      name: 'Cefels',
      area: 'Caloocan',
      municipality: 'Caloocan, Metro Manila',
      address:
          'Flojems Building Second Floor, Cefels, Caloocan, 1427 Metro Manila',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0945 331 1310',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.7566,
      lng: 121.0445,
      mapsQuery:
          'Flojems Building Second Floor, Cefels, Caloocan, 1427 Metro Manila',
      facebookUrl:
          'https://www.facebook.com/p/Victorio-Animal-Bite-Center-Cefels-Caloocan-61591528577336/',
    ),
    const ClinicBranch(
      id: 'paso-de-blas',
      code: 'VABC-PDB',
      name: 'Paso de Blas',
      area: 'Valenzuela',
      municipality: 'Valenzuela City, Metro Manila',
      address:
          'Paso de Blas Road, Barangay Paso de Blas, Valenzuela City, Metro Manila',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0951 773 4066',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.7069,
      lng: 120.9997,
      mapsQuery: 'Victorio Animal Bite Center Paso de Blas Valenzuela City',
    ),
    const ClinicBranch(
      id: 'jordan-plains',
      code: 'VABC-JDP',
      name: 'Jordan Plains',
      area: 'Novaliches',
      municipality: 'Novaliches, Quezon City',
      address: 'Jordan Plains, Barangay Sta. Monica, Novaliches, Quezon City',
      hours: 'Open Daily · 8:00 AM – 5:00 PM',
      contactNo: '0945 331 1310',
      status: BranchStatus.active,
      availableSlots: _defaultSlots,
      lat: 14.7289,
      lng: 121.0378,
      mapsQuery:
          'Victorio Animal Bite Center Jordan Plains Novaliches Quezon City',
    ),
  ];

  static const List<PepDose> _defaultPepDoses = <PepDose>[
    PepDose(
      doseNumber: 1,
      dayLabel: 'Day 0',
      scheduledDateLabel: 'Nov 29, 2026',
      status: PepDoseStatus.completed,
      branchCode: 'VABC-BLW',
      branchName: 'Baliwag',
      administeredBy: 'Nurse R. Dela Cruz',
      channels: <String>['SMS', 'Email', 'Push'],
    ),
    PepDose(
      doseNumber: 2,
      dayLabel: 'Day 3',
      scheduledDateLabel: 'Dec 02, 2026',
      status: PepDoseStatus.completed,
      branchCode: 'VABC-BLW',
      branchName: 'Baliwag',
      administeredBy: 'Nurse R. Dela Cruz',
      channels: <String>['SMS', 'Email', 'Push'],
    ),
    PepDose(
      doseNumber: 3,
      dayLabel: 'Day 7',
      scheduledDateLabel: 'Today · Dec 06, 2026',
      status: PepDoseStatus.dueToday,
      branchCode: 'VABC-STM',
      branchName: 'Sta. Maria',
      administeredBy: null,
      channels: <String>['SMS', 'Email', 'Push'],
    ),
    PepDose(
      doseNumber: 4,
      dayLabel: 'Day 28',
      scheduledDateLabel: 'Dec 27, 2026',
      status: PepDoseStatus.upcoming,
      branchCode: 'VABC-BLW',
      branchName: 'Baliwag',
      administeredBy: null,
      channels: <String>['SMS', 'Email', 'Push'],
    ),
  ];

  final List<PepDose> _pepDoses = List<PepDose>.of(_defaultPepDoses);

  final List<ClinicAppointment> _appointments = <ClinicAppointment>[
    const ClinicAppointment(
      id: 'APT-2026-304',
      branchCode: 'VABC-STM',
      branchName: 'Sta. Maria',
      visitType: 'Follow-Up PEP Dose (Day 7)',
      dateLabel: 'Today · Dec 06, 2026',
      timeSlot: '02:00 PM',
      status: 'Booked',
    ),
    const ClinicAppointment(
      id: 'APT-2026-288',
      branchCode: 'VABC-BLW',
      branchName: 'Baliwag',
      visitType: 'Follow-Up PEP Dose (Day 3)',
      dateLabel: 'Dec 02, 2026',
      timeSlot: '10:00 AM',
      status: 'Completed',
    ),
    const ClinicAppointment(
      id: 'APT-2026-271',
      branchCode: 'VABC-BLW',
      branchName: 'Baliwag',
      visitType: 'Initial Bite Assessment (Day 0)',
      dateLabel: 'Nov 29, 2026',
      timeSlot: '09:30 AM',
      status: 'Completed',
    ),
  ];

  final List<AppNotification> _notifications = <AppNotification>[
    const AppNotification(
      id: 'NTF-1',
      title: 'PEP Dose 3 (Day 7) Due Today',
      body:
          'Present QR Pass VABC-2026-00481 at VABC-STM Sta. Maria (02:00 PM) or any active Victorio ABC branch.',
      timestampLabel: '07:00 AM · Automated Daily Reminder',
      channels: <String>['SMS', 'Email', 'Push'],
      isRead: false,
      isUrgent: true,
    ),
    const AppNotification(
      id: 'NTF-2',
      title: 'Cross-Branch Booking Confirmed',
      body:
          'Your Day 7 PEP dose visit at Victorio ABC Sta. Maria (VABC-STM) is confirmed for 02:00 PM.',
      timestampLabel: 'Yesterday · 04:15 PM',
      channels: <String>['Push', 'Email'],
      isRead: false,
    ),
    const AppNotification(
      id: 'NTF-3',
      title: 'Dose 2 Recorded in EHR',
      body:
          'Day 3 ARV dose logged at VABC-BLW Baliwag. Day 7 and Day 28 schedule automatically updated.',
      timestampLabel: 'Dec 02, 2026 · 10:22 AM',
      channels: <String>['Push'],
      isRead: true,
    ),
  ];

  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoPreview => _isDemoPreview;
  bool get isAuthBusy => _isAuthBusy;
  bool get isLiveConnected =>
      repository != null && !_isDemoPreview && _liveUserId != null;
  int get currentTab => _currentTab;
  bool get isOfflineMode => _isOfflineMode;
  bool get isDarkMode => _isDarkMode;
  AppLanguage get language => _language;
  VabcStrings get strings => VabcStrings.ofLanguage(_language);
  bool get hapticsEnabled => _hapticsEnabled;
  bool get reduceMotionDemo => _reduceMotionDemo;
  bool get autoBoostQr => _autoBoostQr;
  bool get biometricLockDemo => _biometricLockDemo;
  bool get isAppLocked => _isAppLocked;
  bool get isRealtimeConnected => _realtimeChannel != null;
  String? get lastDeleteError => _lastDeleteError;
  String get reminderLeadTime => _reminderLeadTime;
  String get selectedArea => _selectedArea;
  String? get acceptedPolicyVersion => _acceptedPolicyVersion;
  DateTime? get acceptedPolicyAt => _acceptedPolicyAt;
  bool get pepRemindersEnabled => _pepRemindersEnabled;
  bool get marketingOptIn => _marketingOptIn;
  int get scheduledLocalAlarmCount => _scheduledLocalAlarmCount;
  String? get activePushToken => _activePushToken;
  SiteSettings get siteSettings => _siteSettings;
  List<SiteFaq> get siteFaqs => List.unmodifiable(_siteFaqs);

  bool isPermissionGranted(DemoPermission p) =>
      _grantedPermissions.contains(p);

  void grantPermission(DemoPermission p) {
    if (_grantedPermissions.add(p)) {
      notifyListeners();
    }
  }

  Set<OnboardingStep> get completedOnboardingSteps =>
      Set.unmodifiable(_completedOnboardingSteps);

  int get completedOnboardingCount => _completedOnboardingSteps.length;
  bool get isOnboardingComplete =>
      _completedOnboardingSteps.length >= OnboardingStep.values.length;

  bool isStepCompleted(OnboardingStep step) =>
      _completedOnboardingSteps.contains(step);

  PatientProfile get patient => _patient;
  PatientMedicalInfo get medicalInfo => _medicalInfo;
  List<ClinicBranch> get branches => List.unmodifiable(_branches);
  List<ClinicBranch> get activeBranches =>
      _branches.where((b) => b.isBookable).toList(growable: false);
  List<PepDose> get pepDoses => List.unmodifiable(_pepDoses);
  List<ClinicAppointment> get appointments => List.unmodifiable(_appointments);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  int get completedDosesCount =>
      _pepDoses.where((d) => d.status == PepDoseStatus.completed).length;

  PepDose? get nextScheduledDose {
    for (final dose in _pepDoses) {
      if (dose.status == PepDoseStatus.dueToday ||
          dose.status == PepDoseStatus.upcoming) {
        return dose;
      }
    }
    return null;
  }

  /// Structured scannable payload encoded into the patient's QR Pass.
  String get scannableMedicalQrPayload {
    return 'VABC|UID:${_patient.patientUid}'
        '|NAME:${_patient.fullName}'
        '|HOME:${_patient.homeBranchCode}'
        '|WT:${_medicalInfo.weightKg.toStringAsFixed(1)}kg'
        '|BLOOD:${_medicalInfo.bloodType}'
        '|ALLERGY:${_medicalInfo.allergiesDisplay}'
        '|COND:${_medicalInfo.conditionsDisplay}'
        '|PRIOR_ARV:${_medicalInfo.hasPriorRabiesVaccine ? 'YES' : 'NO'}'
        '|TET:${_medicalInfo.lastTetanusShot}'
        '|ICE:${_medicalInfo.emergencyContactPhone}'
        '|PEP:$completedDosesCount/${_pepDoses.length}';
  }

  Map<String, String> get scannableMedicalSummary => <String, String>{
        'Patient UID': _patient.patientUid,
        'Full Name':
            '${_patient.fullName} (${_medicalInfo.ageYears}y, ${_medicalInfo.sex})',
        'Weight': '${_medicalInfo.weightKg.toStringAsFixed(1)} kg',
        'Blood Type': _medicalInfo.bloodType,
        'Known Allergies': _medicalInfo.allergiesDisplay,
        'Prior Rabies / Tetanus':
            '${_medicalInfo.hasPriorRabiesVaccine ? _medicalInfo.priorRabiesVaccineDetails : 'None'} · Tetanus: ${_medicalInfo.lastTetanusShot}',
        'Conditions / Meds':
            '${_medicalInfo.conditionsDisplay} · Meds: ${_medicalInfo.currentMedications}',
        'Emergency Contact':
            '${_medicalInfo.emergencyContactName} (${_medicalInfo.emergencyContactPhone})',
        'Active PEP Regimen':
            '$regimenName ($completedDosesCount/${_pepDoses.length} doses)',
      };

  Map<String, String> get qrSummaryFields {
    return <String, String>{
      'Patient UID': _patient.patientUid,
      'Name': '${_patient.fullName} (${_medicalInfo.ageYears}y, ${_medicalInfo.sex})',
      'Weight & Blood':
          '${_medicalInfo.weightKg.toStringAsFixed(1)} kg · Blood ${_medicalInfo.bloodType}',
      'Drug Allergies': _medicalInfo.allergiesDisplay,
      'Prior Rabies / Tetanus':
          '${_medicalInfo.hasPriorRabiesVaccine ? _medicalInfo.priorRabiesVaccineDetails : 'None'} · Tetanus: ${_medicalInfo.lastTetanusShot}',
      'Conditions / Meds':
          '${_medicalInfo.conditionsDisplay} · Meds: ${_medicalInfo.currentMedications}',
      'Emergency Contact':
          '${_medicalInfo.emergencyContactName} (${_medicalInfo.emergencyContactPhone})',
      'Active PEP Regimen':
          '$regimenName ($completedDosesCount/${_pepDoses.length} doses)',
    };
  }

  /// Hydrates cached preferences and fetches live branches/settings/session from Supabase.
  Future<void> bootstrap() async {
    final localCache = cache;
    if (localCache != null) {
      _isDarkMode = localCache.readDarkMode() ?? _isDarkMode;
      _language = localCache.readLanguage() ?? _language;
      _isOfflineMode = localCache.readOfflineMode() ?? _isOfflineMode;
      _hapticsEnabled = localCache.readHaptics() ?? _hapticsEnabled;
      _reduceMotionDemo = localCache.readReduceMotion() ?? _reduceMotionDemo;
      _autoBoostQr = localCache.readAutoBoostQr() ?? _autoBoostQr;
      _reminderLeadTime = localCache.readReminderLead() ?? _reminderLeadTime;
      _pepRemindersEnabled =
          localCache.readPepRemindersEnabled() ?? _pepRemindersEnabled;
      _biometricLockDemo =
          localCache.readBiometricLock() ?? _biometricLockDemo;
      VabcMotion.hapticsEnabled = _hapticsEnabled;
      VabcMotion.forceReduceMotion = _reduceMotionDemo;

      final cachedBranches = localCache.readBranches();
      if (cachedBranches != null && cachedBranches.isNotEmpty) {
        _branches
          ..clear()
          ..addAll(cachedBranches);
      }
      final cachedSettings = localCache.readSiteSettings();
      if (cachedSettings != null) {
        _siteSettings = cachedSettings;
      }
      notifyListeners();
    }

    await reminderScheduler?.initialize();
    await _initPushMessaging();

    final repo = repository;
    if (repo != null) {
      await _syncPublicWebCatalog(repo);

      final existingUser = repo.currentUser;
      if (existingUser != null) {
        _liveUserId = existingUser.id;
        _isDemoPreview = false;
        _isAuthenticated = true;
        if (_biometricLockDemo) {
          _isAppLocked = true;
        }
        await _hydrateCloudPatient(existingUser.id);
        await _syncDeviceTokenToCloud();
        _startRealtimeSync();
      }
    }
    await _rescheduleLocalReminders();
    notifyListeners();
  }

  String get _currentPlatformName {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  }

  Future<void> _initPushMessaging() async {
    final client = pushClient;
    if (client == null) return;
    final token = await client.initializeAndGetToken(
      onTokenRefresh: (String newToken) {
        _activePushToken = newToken;
        unawaited(_syncDeviceTokenToCloud());
        notifyListeners();
      },
      onForegroundMessage: ({
        required String title,
        required String body,
        String? payload,
        bool isUrgent = false,
      }) {
        _nextIdCounter += 1;
        final notifId = _nextIdCounter;
        _notifications.insert(
          0,
          AppNotification(
            id: 'NTF-FCM-$notifId',
            title: title,
            body: body,
            timestampLabel: 'Just now',
            channels: const <String>['Push'],
            isUrgent: isUrgent,
          ),
        );
        unawaited(
          reminderScheduler?.showImmediate(
                id: 900000 + notifId,
                title: title,
                body: body,
                payload: payload,
                isUrgent: isUrgent,
              ) ??
              Future<void>.value(),
        );
        notifyListeners();
      },
    );
    if (token != null && token.isNotEmpty) {
      _activePushToken = token;
    }
  }

  Future<void> _syncDeviceTokenToCloud() async {
    final uid = _liveUserId;
    final token = _activePushToken;
    if (uid == null || token == null || token.isEmpty || _isOfflineMode) {
      return;
    }
    await repository?.upsertDeviceToken(
      userId: uid,
      token: token,
      platform: _currentPlatformName,
      patientRowId: _livePatientRowId,
    );
  }

  void _startRealtimeSync() {
    if (!isLiveConnected || _isOfflineMode || _realtimeChannel != null) return;
    _realtimeChannel = repository?.subscribeToPatientRealtime(
      userId: _liveUserId!,
      onNotificationInsert: handleRealtimeNotificationInsert,
      onNotificationUpdate: handleRealtimeNotificationUpdate,
      onAppointmentsChanged: () {
        final uid = _liveUserId;
        if (uid != null) {
          unawaited(_hydrateCloudPatient(uid));
        }
      },
    );
  }

  Future<void> _stopRealtimeSync() async {
    final ch = _realtimeChannel;
    _realtimeChannel = null;
    if (ch != null) {
      await repository?.unsubscribeRealtime(ch);
    }
  }

  void handleRealtimeNotificationInsert(AppNotification notif) {
    if (_notifications.any((n) => n.id == notif.id)) return;
    _notifications.insert(0, notif);
    if (_pepRemindersEnabled) {
      _nextIdCounter += 1;
      unawaited(
        reminderScheduler?.showImmediate(
              id: 800000 + _nextIdCounter,
              title: notif.title,
              body: notif.body,
              isUrgent: notif.isUrgent,
            ) ??
            Future<void>.value(),
      );
    }
    notifyListeners();
  }

  void handleRealtimeNotificationUpdate(AppNotification notif) {
    final idx = _notifications.indexWhere((n) => n.id == notif.id);
    if (idx == -1) return;
    _notifications[idx] = notif;
    notifyListeners();
  }

  Future<void> _rescheduleLocalReminders() async {
    if (!_isAuthenticated || !_pepRemindersEnabled) {
      _scheduledLocalAlarmCount = 0;
      await reminderScheduler?.cancelAll();
      return;
    }
    final plans = buildReminderPlans(
      enabled: _pepRemindersEnabled,
      leadTime: _reminderLeadTime,
      pepDoses: _pepDoses,
      appointments: _appointments,
      patient: _patient,
    );
    _scheduledLocalAlarmCount = plans.length;
    await reminderScheduler?.syncPlans(plans);
  }

  Future<void> _syncPublicWebCatalog(SupabaseRepository repo) async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      repo.fetchActiveBranches(),
      repo.fetchSiteSettings(),
    ]);
    final liveBranches = results[0] as List<ClinicBranch>?;
    final liveSettings = results[1] as SiteSettings?;

    if (liveBranches != null && liveBranches.isNotEmpty) {
      _branches
        ..clear()
        ..addAll(liveBranches);
      unawaited(cache?.saveBranches(liveBranches) ?? Future<void>.value());
    }
    if (liveSettings != null) {
      _siteSettings = liveSettings;
      unawaited(cache?.saveSiteSettings(liveSettings) ?? Future<void>.value());
      if (liveSettings.showFaq) {
        final faqs = await repo.fetchSiteFaqs();
        if (faqs != null) {
          _siteFaqs = faqs;
        }
      } else {
        _siteFaqs = const <SiteFaq>[];
      }
    }
  }

  Future<void> _hydrateCloudPatient(String userId) async {
    final repo = repository;
    if (repo == null) return;
    final bundle = await repo.loadPatientBundle(
      userId: userId,
      branches: _branches,
    );
    if (bundle.profile != null) {
      _patient = bundle.profile ?? _patient;
      unawaited(cache?.savePatient(_patient) ?? Future<void>.value());
    }
    if (bundle.medicalInfo != null) {
      _medicalInfo = bundle.medicalInfo ?? _medicalInfo;
      unawaited(cache?.saveMedicalInfo(_medicalInfo) ?? Future<void>.value());
    }
    _livePatientRowId = bundle.patientRowId;
    if (bundle.appointments != null) {
      _appointments
        ..clear()
        ..addAll(bundle.appointments ?? const <ClinicAppointment>[]);
    }
    if (bundle.pepDoses != null && bundle.pepDoses!.isNotEmpty) {
      _pepDoses
        ..clear()
        ..addAll(bundle.pepDoses!);
    }
    if (bundle.notifications != null) {
      _notifications
        ..clear()
        ..addAll(bundle.notifications ?? const <AppNotification>[]);
    }
    if (bundle.pepRemindersEnabled != null) {
      _pepRemindersEnabled = bundle.pepRemindersEnabled!;
      unawaited(
        cache?.savePepRemindersEnabled(_pepRemindersEnabled) ??
            Future<void>.value(),
      );
    }
    if (bundle.reminderLeadTime != null &&
        bundle.reminderLeadTime!.isNotEmpty) {
      _reminderLeadTime = bundle.reminderLeadTime!;
      unawaited(
        cache?.saveReminderLead(_reminderLeadTime) ?? Future<void>.value(),
      );
    }
    if (bundle.marketingOptIn != null) {
      _marketingOptIn = bundle.marketingOptIn!;
    }
    await _rescheduleLocalReminders();
    notifyListeners();
  }

  /// Haversine distance ranking across all active Victorio ABC branches.
  List<BranchDistanceEstimate> get branchesByDistance {
    ClinicBranch origin = _branches.first;
    for (final b in _branches) {
      if (b.area == _selectedArea || b.name == _selectedArea) {
        origin = b;
        break;
      }
    }

    final estimates = _branches.map((branch) {
      final rawKm = branch.code == origin.code
          ? 0.8
          : _haversineKm(origin.lat, origin.lng, branch.lat, branch.lng) * 1.25;
      final km = double.parse(rawKm.toStringAsFixed(1));
      final mins = (km * 2.8).round().clamp(4, 95);
      return BranchDistanceEstimate(
        branch: branch,
        distanceKm: km,
        travelMinutes: mins,
        routeHint: branch.address,
      );
    }).toList();

    estimates.sort((a, b) {
      if (a.branch.isBookable != b.branch.isBookable) {
        return a.branch.isBookable ? -1 : 1;
      }
      return a.distanceKm.compareTo(b.distanceKm);
    });
    return estimates;
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthKm * c;
  }

  void setSelectedArea(String area) {
    if (_selectedArea == area) return;
    _selectedArea = area;
    notifyListeners();
  }

  void completeOnboardingStep(OnboardingStep step) {
    if (_completedOnboardingSteps.add(step)) {
      notifyListeners();
    }
  }

  /// Offline capstone demo login.
  void signInDemo() {
    _isDemoPreview = true;
    _liveUserId = null;
    _isAuthenticated = true;
    _currentTab = 0;
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  /// Real Supabase email/password sign-in (falls back cleanly when offline).
  Future<String?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final repo = repository;
    if (repo == null) {
      signInDemo();
      return null;
    }
    _isAuthBusy = true;
    notifyListeners();

    final res = await repo.signInWithPassword(
      email: email,
      password: password,
    );
    _isAuthBusy = false;
    if (!res.ok) {
      notifyListeners();
      return res.errorMessage;
    }

    _liveUserId = res.userId;
    _isDemoPreview = false;
    _isAuthenticated = true;
    _currentTab = 0;
    await _hydrateCloudPatient(res.userId ?? '');
    await _syncDeviceTokenToCloud();
    _startRealtimeSync();
    notifyListeners();
    return null;
  }

  /// Real Supabase patient registration with legal consent timestamping.
  Future<String?> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String municipality,
    required ClinicBranch homeBranch,
    String policyVersion = 'v2026.1',
    bool marketingOptIn = false,
  }) async {
    final repo = repository;
    if (repo == null) {
      registerPatient(
        fullName: fullName,
        phone: phone,
        email: email,
        municipality: municipality,
        homeBranch: homeBranch,
        policyVersion: policyVersion,
        marketingOptIn: marketingOptIn,
      );
      return null;
    }

    _isAuthBusy = true;
    notifyListeners();

    _nextIdCounter += 1;
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();
    final cleanCity = municipality.trim().isEmpty
        ? homeBranch.municipality
        : municipality.trim();
    final generatedUid = 'VABC-2026-00$_nextIdCounter';

    final res = await repo.signUpPatient(
      email: email,
      password: password,
      fullName: cleanName,
      phone: cleanPhone,
      municipality: cleanCity,
      homeBranch: homeBranch,
      patientUid: generatedUid,
      policyVersion: policyVersion,
      marketingOptIn: marketingOptIn,
    );

    _isAuthBusy = false;
    if (!res.ok) {
      notifyListeners();
      return res.errorMessage;
    }

    _liveUserId = res.userId;
    _isDemoPreview = false;
    _patient = PatientProfile(
      patientUid: generatedUid,
      fullName: cleanName,
      phone: cleanPhone,
      email: email.trim(),
      barangay: 'Poblacion',
      municipality: cleanCity,
      homeBranchCode: homeBranch.code,
      homeBranchName: homeBranch.name,
    );
    _acceptedPolicyVersion = policyVersion;
    _acceptedPolicyAt = DateTime.now();
    _marketingOptIn = marketingOptIn;
    _appointments.clear();
    _notifications.clear();
    _isAuthenticated = true;
    _currentTab = 0;
    unawaited(cache?.savePatient(_patient) ?? Future<void>.value());
    unawaited(_syncDeviceTokenToCloud());
    _startRealtimeSync();
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
    return null;
  }

  void registerPatient({
    required String fullName,
    required String phone,
    String email = '',
    required String municipality,
    required ClinicBranch homeBranch,
    String policyVersion = 'v2026.1',
    bool marketingOptIn = false,
  }) {
    _nextIdCounter += 1;
    final cleanName =
        fullName.trim().isEmpty ? 'Juan Dela Cruz' : fullName.trim();
    final cleanPhone =
        phone.trim().isEmpty ? '+63 917 555 0199' : phone.trim();
    final cleanCity = municipality.trim().isEmpty
        ? homeBranch.municipality
        : municipality.trim();
    final cleanEmail = email.trim().isNotEmpty
        ? email.trim()
        : '${cleanName.toLowerCase().replaceAll(' ', '.')}@example.ph';

    _patient = PatientProfile(
      patientUid: 'VABC-2026-00$_nextIdCounter',
      fullName: cleanName,
      phone: cleanPhone,
      email: cleanEmail,
      barangay: 'Poblacion',
      municipality: cleanCity,
      homeBranchCode: homeBranch.code,
      homeBranchName: homeBranch.name,
    );
    _acceptedPolicyVersion = policyVersion;
    _acceptedPolicyAt = DateTime.now();
    _marketingOptIn = marketingOptIn;
    _isDemoPreview = true;
    _isAuthenticated = true;
    _currentTab = 0;
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    _lastDeleteError = null;
    final uid = _liveUserId;
    final token = _activePushToken;
    if (uid != null && !_isOfflineMode && repository != null) {
      if (token != null && token.isNotEmpty) {
        await repository!.deactivateDeviceToken(userId: uid, token: token);
      }
      await _stopRealtimeSync();
      final res = await repository!.deletePatientAccount();
      if (!res.ok) {
        _lastDeleteError =
            res.errorMessage ?? 'Unable to delete account right now.';
        _startRealtimeSync();
        notifyListeners();
        return false;
      }
    } else if (uid != null) {
      if (token != null && token.isNotEmpty) {
        unawaited(
          repository?.deactivateDeviceToken(userId: uid, token: token) ??
              Future<void>.value(),
        );
      }
      unawaited(_stopRealtimeSync());
      unawaited(repository?.signOut() ?? Future<void>.value());
    }

    _liveUserId = null;
    _livePatientRowId = null;
    _isDemoPreview = false;
    _isAppLocked = false;
    _biometricLockDemo = false;
    _patient = const PatientProfile(
      patientUid: 'VABC-2026-00481',
      fullName: 'Maria Santos',
      phone: '+63 917 555 0148',
      email: 'maria.santos@example.ph',
      barangay: 'Poblacion',
      municipality: 'Baliwag, Bulacan',
      homeBranchCode: 'VABC-BLW',
      homeBranchName: 'Baliwag',
    );
    _medicalInfo = const PatientMedicalInfo(
      dateOfBirth: 'May 14, 1998',
      ageYears: 28,
      sex: 'Female',
      weightKg: 56.0,
      bloodType: 'O+',
      emergencyContactName: 'Roberto Santos',
      emergencyContactPhone: '+63 917 555 0112',
      allergies: <String>['Penicillin'],
      otherAllergiesNotes: '',
      hasPriorRabiesVaccine: false,
      priorRabiesVaccineDetails: '',
      lastTetanusShot: '2023 (Booster)',
      currentMedications: 'None',
      conditions: <String>['Asthma'],
    );
    _appointments.removeWhere(
      (a) =>
          a.id != 'APT-2026-304' &&
          a.id != 'APT-2026-288' &&
          a.id != 'APT-2026-271',
    );
    _completedOnboardingSteps.clear();
    _grantedPermissions.clear();
    _slotAvailabilityCache.clear();
    _acceptedPolicyVersion = null;
    _acceptedPolicyAt = null;
    _pepRemindersEnabled = true;
    _marketingOptIn = false;
    _isOfflineMode = false;
    _isAuthenticated = false;
    _currentTab = 0;
    _pepDoses
      ..clear()
      ..addAll(_defaultPepDoses);
    unawaited(cache?.clearPatientData() ?? Future<void>.value());
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    final uid = _liveUserId;
    final token = _activePushToken;
    if (uid != null && token != null && token.isNotEmpty) {
      await repository?.deactivateDeviceToken(userId: uid, token: token);
    }
    await _stopRealtimeSync();
    if (uid != null) {
      await repository?.signOut();
    }
    _liveUserId = null;
    _livePatientRowId = null;
    _isDemoPreview = false;
    _isAppLocked = false;
    _isAuthenticated = false;
    _currentTab = 0;
    await _rescheduleLocalReminders();
    notifyListeners();
  }

  /// Switches between the 4 main tabs (Home 0, QR Pass 1, Visits 2, Profile 3).
  void setTab(int index) {
    if (index < 0 || index > 3) return;
    var changed = false;
    if (index != _currentTab) {
      _currentTab = index;
      changed = true;
    }
    if (index == 1 && _completedOnboardingSteps.add(OnboardingStep.viewQrPass)) {
      changed = true;
    } else if (index == 2 &&
        _completedOnboardingSteps.add(OnboardingStep.checkVisits)) {
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void toggleOfflineMode() {
    _isOfflineMode = !_isOfflineMode;
    unawaited(cache?.saveOfflineMode(_isOfflineMode) ?? Future<void>.value());
    if (_isOfflineMode) {
      unawaited(_stopRealtimeSync());
    } else {
      _startRealtimeSync();
    }
    notifyListeners();
  }

  void setDarkMode(bool value) {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    unawaited(cache?.saveDarkMode(value) ?? Future<void>.value());
    notifyListeners();
  }

  void toggleDarkMode() {
    setDarkMode(!_isDarkMode);
  }

  void setLanguage(AppLanguage language) {
    if (_language == language) return;
    _language = language;
    unawaited(cache?.saveLanguage(language) ?? Future<void>.value());
    notifyListeners();
  }

  void setHapticsEnabled(bool value) {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    VabcMotion.hapticsEnabled = value;
    unawaited(cache?.saveHaptics(value) ?? Future<void>.value());
    notifyListeners();
  }

  void setReduceMotionDemo(bool value) {
    if (_reduceMotionDemo == value) return;
    _reduceMotionDemo = value;
    VabcMotion.forceReduceMotion = value;
    unawaited(cache?.saveReduceMotion(value) ?? Future<void>.value());
    notifyListeners();
  }

  void setAutoBoostQr(bool value) {
    if (_autoBoostQr == value) return;
    _autoBoostQr = value;
    unawaited(cache?.saveAutoBoostQr(value) ?? Future<void>.value());
    notifyListeners();
  }

  void setBiometricLockDemo(bool value) {
    if (_biometricLockDemo == value) return;
    _biometricLockDemo = value;
    if (!value) {
      _isAppLocked = false;
    }
    unawaited(cache?.saveBiometricLock(value) ?? Future<void>.value());
    notifyListeners();
  }

  void lockApp() {
    if (!_isAuthenticated || !_biometricLockDemo || _isAppLocked) return;
    _isAppLocked = true;
    notifyListeners();
  }

  Future<bool> toggleBiometricLock(bool enabled) async {
    if (enabled == _biometricLockDemo) return true;
    if (enabled) {
      final client = biometricAuth;
      if (client != null) {
        final supported = await client.isSupported();
        if (!supported) return false;
        final authenticated = await client.authenticate(
          localizedReason: 'Verify your identity to enable biometric lock.',
        );
        if (!authenticated) return false;
      }
      _biometricLockDemo = true;
      unawaited(cache?.saveBiometricLock(true) ?? Future<void>.value());
      notifyListeners();
      return true;
    }

    _biometricLockDemo = false;
    _isAppLocked = false;
    unawaited(cache?.saveBiometricLock(false) ?? Future<void>.value());
    notifyListeners();
    return true;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!_isAppLocked) return true;
    final client = biometricAuth;
    if (client == null) {
      _isAppLocked = false;
      notifyListeners();
      return true;
    }
    final ok = await client.authenticate(
      localizedReason: 'Unlock your Victorio ABC Vaccination Passport.',
    );
    if (ok) {
      _isAppLocked = false;
      notifyListeners();
    }
    return ok;
  }

  void setReminderLeadTime(String lead) {
    if (_reminderLeadTime == lead) return;
    _reminderLeadTime = lead;
    unawaited(cache?.saveReminderLead(lead) ?? Future<void>.value());
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      unawaited(
        repository?.updateReminderPreferences(
              userId: uid,
              reminderLeadTime: lead,
            ) ??
            Future<void>.value(),
      );
    }
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  void setHomeBranch(ClinicBranch branch) {
    if (_patient.homeBranchCode == branch.code) return;
    _patient = _patient.copyWith(
      homeBranchCode: branch.code,
      homeBranchName: branch.name,
    );
    unawaited(cache?.savePatient(_patient) ?? Future<void>.value());
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      unawaited(
        repository?.updatePreferredBranch(userId: uid, branchId: branch.id) ??
            Future<void>.value(),
      );
    }
    notifyListeners();
  }

  void resetOnboardingGuide() {
    _completedOnboardingSteps.clear();
    notifyListeners();
  }

  void resetDemoData() {
    _slotAvailabilityCache.clear();
    _appointments
      ..clear()
      ..addAll(const <ClinicAppointment>[
        ClinicAppointment(
          id: 'APT-2026-304',
          branchCode: 'VABC-STM',
          branchName: 'Sta. Maria',
          visitType: 'Follow-Up PEP Dose (Day 7)',
          dateLabel: 'Today · Dec 06, 2026',
          timeSlot: '02:00 PM',
          status: 'Booked',
        ),
        ClinicAppointment(
          id: 'APT-2026-288',
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          visitType: 'Follow-Up PEP Dose (Day 3)',
          dateLabel: 'Dec 02, 2026',
          timeSlot: '10:00 AM',
          status: 'Completed',
        ),
        ClinicAppointment(
          id: 'APT-2026-271',
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          visitType: 'Initial Bite Assessment (Day 0)',
          dateLabel: 'Nov 29, 2026',
          timeSlot: '09:30 AM',
          status: 'Completed',
        ),
      ]);
    _notifications
      ..clear()
      ..addAll(const <AppNotification>[
        AppNotification(
          id: 'NTF-1',
          title: 'PEP Dose 3 (Day 7) Due Today',
          body:
              'Present QR Pass VABC-2026-00481 at VABC-STM Sta. Maria (02:00 PM) or any active Victorio ABC branch.',
          timestampLabel: '07:00 AM · Automated Daily Reminder',
          channels: <String>['SMS', 'Email', 'Push'],
          isRead: false,
          isUrgent: true,
        ),
        AppNotification(
          id: 'NTF-2',
          title: 'Cross-Branch Booking Confirmed',
          body:
              'Your Day 7 PEP dose visit at Victorio ABC Sta. Maria (VABC-STM) is confirmed for 02:00 PM.',
          timestampLabel: 'Yesterday · 04:15 PM',
          channels: <String>['Push', 'Email'],
          isRead: false,
        ),
        AppNotification(
          id: 'NTF-3',
          title: 'Dose 2 Recorded in EHR',
          body:
              'Day 3 ARV dose logged at VABC-BLW Baliwag. Day 7 and Day 28 schedule automatically updated.',
          timestampLabel: 'Dec 02, 2026 · 10:22 AM',
          channels: <String>['Push'],
          isRead: true,
        ),
      ]);
    notifyListeners();
  }

  void updatePatientAndMedicalInfo({
    required String fullName,
    required String phone,
    required String municipality,
    required PatientMedicalInfo medicalInfo,
  }) {
    _patient = _patient.copyWith(
      fullName: fullName.trim().isEmpty ? _patient.fullName : fullName.trim(),
      phone: phone.trim().isEmpty ? _patient.phone : phone.trim(),
      municipality: municipality.trim().isEmpty
          ? _patient.municipality
          : municipality.trim(),
    );
    _medicalInfo = medicalInfo;
    _completedOnboardingSteps.add(OnboardingStep.completeMedicalInfo);
    unawaited(cache?.savePatient(_patient) ?? Future<void>.value());
    unawaited(cache?.saveMedicalInfo(_medicalInfo) ?? Future<void>.value());

    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      final homeBranch = _branches.firstWhere(
        (b) => b.code == _patient.homeBranchCode,
        orElse: () => _branches.first,
      );
      unawaited(
        repository?.upsertPatientProfileAndMedical(
              userId: uid,
              profile: _patient,
              medical: _medicalInfo,
              branchId: homeBranch.id,
            ) ??
            Future<void>.value(),
      );
    }
    notifyListeners();
  }

  static String _isoDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static (DateTime, DateTime) _slotWindowFor(DateTime date, String slotLabel) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(slotLabel.trim());
    var hour = 8;
    var minute = 30;
    if (match != null) {
      hour = int.tryParse(match.group(1) ?? '8') ?? 8;
      minute = int.tryParse(match.group(2) ?? '30') ?? 30;
      final period = (match.group(3) ?? 'AM').toUpperCase();
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
    }
    final startsAt = DateTime(date.year, date.month, date.day, hour, minute);
    return (startsAt, startsAt.add(const Duration(minutes: 30)));
  }

  static String _formatFollowUpDateLabel(DateTime date) {
    const weekdays = <String>[
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final dow = weekdays[date.weekday - 1];
    final mon = months[date.month - 1];
    final day = date.day.toString().padLeft(2, '0');
    return '$dow · $mon $day';
  }

  /// Computes real-time seat availability for [branch] on [date] by merging
  /// any live Supabase RPC cache with local active `Booked`/`CheckedIn` visits.
  List<SlotAvailability> slotAvailabilityFor(ClinicBranch branch, DateTime date) {
    final key = '${branch.id}|${_isoDateKey(date)}';
    final cached = _slotAvailabilityCache[key];

    final baseSlots = cached ??
        branch.availableSlots.map((slotLabel) {
          final (startsAt, endsAt) = _slotWindowFor(date, slotLabel);
          final cap = branch.isBookable ? defaultSlotCapacity : 0;
          return SlotAvailability(
            slotLabel: slotLabel,
            startsAt: startsAt,
            endsAt: endsAt,
            totalCapacity: cap,
            bookedCount: 0,
            remainingSeats: cap,
            isAvailable: branch.isBookable && cap > 0,
          );
        }).toList(growable: false);

    return baseSlots.map((slot) {
      final localBooked = _appointments.where((a) {
        if (a.branchCode != branch.code) return false;
        if (a.status != 'Booked' && a.status != 'CheckedIn') return false;
        if (a.timeSlot != slot.slotLabel) return false;
        if (a.scheduledDate != null) {
          return _isSameDay(a.scheduledDate!, date);
        }
        return false;
      }).length;

      final effectiveBooked = math.max(slot.bookedCount, localBooked);
      final remaining = math.max(0, slot.totalCapacity - effectiveBooked);
      return slot.copyWith(
        bookedCount: effectiveBooked,
        remainingSeats: remaining,
        isAvailable: branch.isBookable && remaining > 0,
      );
    }).toList(growable: false);
  }

  /// Queries live Supabase slot availability when connected and caches per
  /// `(branchId, yyyy-MM-dd)`. Falls back cleanly to local availability offline.
  Future<List<SlotAvailability>> loadBranchSlotAvailability(
    ClinicBranch branch,
    DateTime date,
  ) async {
    final repo = repository;
    if (isLiveConnected && !_isOfflineMode && repo != null) {
      final remote = await repo.fetchBranchSlotAvailability(
        branchId: branch.id,
        date: date,
      );
      if (remote != null && remote.isNotEmpty) {
        final key = '${branch.id}|${_isoDateKey(date)}';
        _slotAvailabilityCache[key] = remote;
        notifyListeners();
      }
    }
    return slotAvailabilityFor(branch, date);
  }

  bool bookAppointment({
    required ClinicBranch branch,
    required String visitType,
    required String dateLabel,
    required String timeSlot,
    String? dependentName,
    String? visitNote,
    DateTime? scheduledDate,
    bool autoSchedulePepFollowUps = false,
  }) {
    SlotAvailability? targetSlot;
    if (scheduledDate != null) {
      final slots = slotAvailabilityFor(branch, scheduledDate);
      for (final s in slots) {
        if (s.slotLabel == timeSlot) {
          targetSlot = s;
          break;
        }
      }
      if (targetSlot != null && !targetSlot.isAvailable) {
        return false;
      }
    }

    _nextIdCounter += 1;
    final trimmedDependent = dependentName?.trim() ?? '';
    final formattedVisitType = trimmedDependent.isNotEmpty
        ? '$visitType · For $trimmedDependent'
        : visitType;
    final trimmedNote = visitNote?.trim() ?? '';
    final noteSuffix = trimmedNote.isNotEmpty ? ' Note: $trimmedNote' : '';
    final normalizedDate = scheduledDate == null
        ? null
        : DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day);

    final shouldAutoPep = autoSchedulePepFollowUps && normalizedDate != null;
    final pepSeriesId =
        shouldAutoPep ? 'PEP-${branch.code}-$_nextIdCounter' : null;
    final seatNo = targetSlot != null ? targetSlot.bookedCount + 1 : null;

    final apt = ClinicAppointment(
      id: 'APT-2026-$_nextIdCounter',
      branchCode: branch.code,
      branchName: branch.name,
      visitType: formattedVisitType,
      dateLabel: dateLabel,
      timeSlot: timeSlot,
      status: 'Booked',
      dependentName: trimmedDependent,
      visitNote: trimmedNote,
      scheduledDate: normalizedDate,
      seatNo: seatNo,
      pepSeriesId: pepSeriesId,
      pepDayOffset: shouldAutoPep ? 0 : null,
    );

    if (shouldAutoPep) {
      const followUpOffsets = <int>[28, 7, 3];
      for (final offset in followUpOffsets) {
        final fuDate = normalizedDate.add(Duration(days: offset));
        final fuSlots = slotAvailabilityFor(branch, fuDate);
        SlotAvailability? fuSlot;
        for (final s in fuSlots) {
          if (s.slotLabel == timeSlot) {
            fuSlot = s;
            break;
          }
        }
        if (fuSlot != null && !fuSlot.isAvailable) {
          continue;
        }
        _nextIdCounter += 1;
        final fuVisitBase = 'Follow-Up PEP Dose (Day $offset)';
        final fuVisitType = trimmedDependent.isNotEmpty
            ? '$fuVisitBase · For $trimmedDependent'
            : fuVisitBase;
        _appointments.insert(
          0,
          ClinicAppointment(
            id: 'APT-2026-$_nextIdCounter',
            branchCode: branch.code,
            branchName: branch.name,
            visitType: fuVisitType,
            dateLabel: _formatFollowUpDateLabel(fuDate),
            timeSlot: timeSlot,
            status: 'Booked',
            dependentName: trimmedDependent,
            visitNote: trimmedNote,
            scheduledDate: fuDate,
            seatNo: fuSlot != null ? fuSlot.bookedCount + 1 : null,
            pepSeriesId: pepSeriesId,
            pepDayOffset: offset,
          ),
        );
      }
    }

    _appointments.insert(0, apt);

    final followUpNotice =
        shouldAutoPep ? ' Day 3, Day 7 & Day 28 PEP follow-ups reserved.' : '';
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-$_nextIdCounter',
        title: 'Visit Booked · ${branch.code} ${branch.name}',
        body:
            '$formattedVisitType scheduled for $dateLabel at $timeSlot.$noteSuffix$followUpNotice Reminders queued.',
        timestampLabel: _isOfflineMode ? 'Queued Offline' : 'Just now',
        channels: const <String>['Push', 'SMS'],
      ),
    );
    _completedOnboardingSteps.add(OnboardingStep.checkVisits);

    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      if (normalizedDate != null) {
        final (startsAt, endsAt) = _slotWindowFor(normalizedDate, timeSlot);
        unawaited(
          repository?.bookClinicSlotRpc(
                userId: uid,
                appointment: apt,
                branchId: branch.id,
                scheduledDate: normalizedDate,
                startsAt: startsAt,
                endsAt: endsAt,
                patientRowId: _livePatientRowId,
                autoSchedulePepFollowUps: shouldAutoPep,
              ) ??
              Future<void>.value(),
        );
      } else {
        unawaited(
          repository?.insertAppointment(
                userId: uid,
                appointment: apt,
                branchId: branch.id,
                patientRowId: _livePatientRowId,
              ) ??
              Future<void>.value(),
        );
      }
    }
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
    return true;
  }

  void cancelAppointment(String appointmentId) {
    for (var i = 0; i < _appointments.length; i++) {
      if (_appointments[i].id == appointmentId &&
          _appointments[i].status == 'Booked') {
        _appointments[i] = _appointments[i].copyWith(status: 'Cancelled');
        final uid = _liveUserId;
        if (uid != null && !_isOfflineMode) {
          unawaited(
            repository?.cancelAppointment(
                  userId: uid,
                  appointmentCode: appointmentId,
                ) ??
                Future<void>.value(),
          );
        }
        break;
      }
    }
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      unawaited(
        repository?.markAllNotificationsRead(uid) ?? Future<void>.value(),
      );
    }
    notifyListeners();
  }

  void togglePepReminders(bool value) {
    if (_pepRemindersEnabled == value) return;
    _pepRemindersEnabled = value;
    unawaited(
      cache?.savePepRemindersEnabled(value) ?? Future<void>.value(),
    );
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      unawaited(
        repository?.updateReminderPreferences(
              userId: uid,
              pepRemindersEnabled: value,
            ) ??
            Future<void>.value(),
      );
    }
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  void toggleMarketingOptIn(bool value) {
    if (_marketingOptIn == value) return;
    _marketingOptIn = value;
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      unawaited(
        repository?.updateReminderPreferences(
              userId: uid,
              marketingOptIn: value,
            ) ??
            Future<void>.value(),
      );
    }
    notifyListeners();
  }

  void setNotificationPreferences({
    required bool pepRemindersEnabled,
    required bool marketingOptIn,
  }) {
    _pepRemindersEnabled = pepRemindersEnabled;
    _marketingOptIn = marketingOptIn;
    unawaited(
      cache?.savePepRemindersEnabled(pepRemindersEnabled) ??
          Future<void>.value(),
    );
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode) {
      unawaited(
        repository?.updateReminderPreferences(
              userId: uid,
              pepRemindersEnabled: pepRemindersEnabled,
              marketingOptIn: marketingOptIn,
            ) ??
            Future<void>.value(),
      );
    }
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_stopRealtimeSync());
    unawaited(pushClient?.dispose() ?? Future<void>.value());
    super.dispose();
  }
}
