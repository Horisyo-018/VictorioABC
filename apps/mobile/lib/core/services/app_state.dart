import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_strings.dart';
import '../config/models.dart';
import '../widgets/ios_motion.dart';
import 'app_logger.dart';
import 'app_state_demo_fixtures.dart';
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
    if (startAuthenticated) {
      _seedDemoFixtures();
    }
    VabcMotion.hapticsEnabled = _hapticsEnabled;
    VabcMotion.forceReduceMotion = _reduceMotionDemo;
  }

  static const String regimenName = 'DOH 2-Site Intradermal (Days 0, 3, 7, 28)';
  static const DohCategory verifiedRegimenCategory = DohCategory.cat2;
  static const int defaultSlotCapacity = 4;
  static const int maxDependents = 5;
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

  final SupabaseRepository? repository;
  final LocalCacheService? cache;
  final DoseReminderScheduler? reminderScheduler;
  final PushMessagingClient? pushClient;
  final BiometricAuthClient? biometricAuth;

  bool _isAuthenticated;
  bool _isDemoPreview;
  bool _isAuthBusy = false;
  bool _isBootstrapping = false;
  bool _isHydratingCloud = false;
  bool _isLoadingSlots = false;
  bool _isLoadingBranches = false;
  bool _needsOnboardingPrompt = false;
  String? _liveUserId;
  String? _livePatientRowId;
  String? _activeDependentId;
  String? _activePushToken;
  int _scheduledLocalAlarmCount = 0;
  RealtimeChannel? _realtimeChannel;
  StreamSubscription<AuthState>? _authSub;
  bool _isAppLocked = false;
  String? _lastDeleteError;
  String? _lastAuthError;
  String? _lastBookingError;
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

  PatientProfile _patient = VabcDemoFixtures.blankPatient;

  PatientMedicalInfo _medicalInfo = VabcDemoFixtures.blankMedicalInfo;

  final List<ClinicBranch> _branches =
      List<ClinicBranch>.of(VabcDemoFixtures.defaultBranches);

  final List<PepDose> _pepDoses = <PepDose>[];

  final List<ClinicAppointment> _appointments = <ClinicAppointment>[];

  final List<AppNotification> _notifications = <AppNotification>[];

  final List<FamilyDependent> _dependents = <FamilyDependent>[];

  void _seedDemoFixtures() {
    _patient = VabcDemoFixtures.demoPatient;
    _medicalInfo = VabcDemoFixtures.demoMedicalInfo;
    _pepDoses
      ..clear()
      ..addAll(VabcDemoFixtures.defaultPepDoses);
    _appointments
      ..clear()
      ..addAll(VabcDemoFixtures.defaultAppointments);
    _notifications
      ..clear()
      ..addAll(VabcDemoFixtures.defaultNotifications);
    _dependents
      ..clear()
      ..addAll(VabcDemoFixtures.defaultDependents);
    _activeDependentId = null;
    _needsOnboardingPrompt = false;
  }

  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoPreview => _isDemoPreview;
  bool get isAuthBusy => _isAuthBusy;
  bool get isBootstrapping => _isBootstrapping;
  bool get isHydratingCloud => _isHydratingCloud;
  bool get isLoadingPatientData => _isBootstrapping || _isHydratingCloud;
  bool get isLoadingSlots => _isLoadingSlots;
  bool get isLoadingBranches => _isLoadingBranches;
  bool get needsOnboardingPrompt => _needsOnboardingPrompt;
  bool get isProfileIncomplete =>
      _isAuthenticated &&
      (!_patient.profileCompleted ||
          _patient.phone.trim().isEmpty ||
          _medicalInfo.dateOfBirth.trim().isEmpty ||
          _medicalInfo.emergencyContactPhone.trim().isEmpty);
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
  List<FamilyDependent> get dependents => List.unmodifiable(_dependents);
  String? get activeDependentId => _activeDependentId;
  FamilyDependent? get activeDependent {
    final id = _activeDependentId;
    if (id == null) return null;
    for (final d in _dependents) {
      if (d.id == id) return d;
    }
    return null;
  }

  String get activeProfileName => activeDependent?.fullName ?? _patient.fullName;
  String get activeProfileUid =>
      activeDependent?.dependentUid ?? _patient.patientUid;
  PatientMedicalInfo get activeMedicalInfo =>
      activeDependent?.toMedicalInfo(
        emergencyContactName: _medicalInfo.emergencyContactName,
        emergencyContactPhone: _medicalInfo.emergencyContactPhone,
      ) ??
      _medicalInfo;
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

  /// Opaque, PHI-free clinic lookup token encoded into the patient's QR Pass.
  String get scannableMedicalQrPayload {
    return 'VABC|V2|UID:$activeProfileUid|BRANCH:${_patient.homeBranchCode}';
  }

  Map<String, String> _buildMedicalSummaryFields({
    required String nameKey,
    required String allergyKey,
    required bool combineWeightAndBlood,
  }) {
    final med = activeMedicalInfo;
    return <String, String>{
      'Patient UID': activeProfileUid,
      nameKey: '$activeProfileName (${med.ageYears}y, ${med.sex})',
      if (combineWeightAndBlood)
        'Weight & Blood':
            '${med.weightKg.toStringAsFixed(1)} kg · Blood ${med.bloodType}'
      else ...<String, String>{
        'Weight': '${med.weightKg.toStringAsFixed(1)} kg',
        'Blood Type': med.bloodType,
      },
      allergyKey: med.allergiesDisplay,
      'Prior Rabies / Tetanus':
          '${med.hasPriorRabiesVaccine ? med.priorRabiesVaccineDetails : 'None'} · Tetanus: ${med.lastTetanusShot}',
      'Conditions / Meds':
          '${med.conditionsDisplay} · Meds: ${med.currentMedications}',
      'Emergency Contact':
          '${med.emergencyContactName} (${med.emergencyContactPhone})',
      'Active PEP Regimen':
          '$regimenName ($completedDosesCount/${_pepDoses.length} doses)',
    };
  }

  Map<String, String> get scannableMedicalSummary => _buildMedicalSummaryFields(
        nameKey: 'Full Name',
        allergyKey: 'Known Allergies',
        combineWeightAndBlood: false,
      );

  Map<String, String> get qrSummaryFields => _buildMedicalSummaryFields(
        nameKey: 'Name',
        allergyKey: 'Drug Allergies',
        combineWeightAndBlood: true,
      );

  /// Hydrates cached preferences and fetches live branches/settings/session from Supabase.
  Future<void> bootstrap() async {
    _isBootstrapping = true;
    notifyListeners();
    try {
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
        final cachedPatient = localCache.readPatient();
        if (cachedPatient != null) {
          _patient = cachedPatient;
        }
        final cachedMedical = localCache.readMedicalInfo();
        if (cachedMedical != null) {
          _medicalInfo = cachedMedical;
        }
        notifyListeners();
      }

      await reminderScheduler?.initialize(
        onNotificationTap: handleNotificationPayload,
      );
      await _initPushMessaging();

      final repo = repository;
      if (repo != null) {
        await _syncPublicWebCatalog(repo);

        await _authSub?.cancel();
        _authSub = repo.onAuthStateChange.listen((AuthState data) {
          final user = data.session?.user;
          if ((data.event == AuthChangeEvent.signedIn ||
                  data.event == AuthChangeEvent.initialSession) &&
              user != null &&
              (_liveUserId != user.id || !_isAuthenticated)) {
            _liveUserId = user.id;
            _isDemoPreview = false;
            _isAuthenticated = true;
            _lastAuthError = null;
            if (_biometricLockDemo) {
              _isAppLocked = true;
            }
            notifyListeners();
            unawaited(
              _hydrateCloudPatient(user.id).then((_) async {
                if (_isAuthenticated && _liveUserId != null) {
                  await _syncDeviceTokenToCloud();
                  _startRealtimeSync();
                }
              }),
            );
          }
        });

        final existingUser = repo.currentUser;
        if (existingUser != null) {
          _liveUserId = existingUser.id;
          _isDemoPreview = false;
          _isAuthenticated = true;
          if (_biometricLockDemo) {
            _isAppLocked = true;
          }
          await _hydrateCloudPatient(existingUser.id);
          if (_isAuthenticated && _liveUserId != null) {
            await _syncDeviceTokenToCloud();
            _startRealtimeSync();
          }
        }
      }
      await _rescheduleLocalReminders();
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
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
      onNotificationTap: handleNotificationPayload,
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

  @visibleForTesting
  void setSkeletonLoadingForTest({
    bool? patientData,
    bool? slots,
    bool? branches,
  }) {
    if (patientData != null) {
      _isHydratingCloud = patientData;
    }
    if (slots != null) {
      _isLoadingSlots = slots;
    }
    if (branches != null) {
      _isLoadingBranches = branches;
    }
    notifyListeners();
  }

  Future<void> _syncPublicWebCatalog(SupabaseRepository repo) async {
    _isLoadingBranches = true;
    notifyListeners();
    try {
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
    } finally {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  String? get lastAuthError => _lastAuthError;
  String? get lastBookingError => _lastBookingError;

  void clearAuthError() {
    if (_lastAuthError == null) return;
    _lastAuthError = null;
    notifyListeners();
  }

  Future<void> _hydrateCloudPatient(String userId) async {
    final repo = repository;
    if (repo == null) return;
    _isHydratingCloud = true;
    notifyListeners();
    try {
      final PatientCloudBundle bundle;
      try {
        bundle = await repo.loadPatientBundle(
          userId: userId,
          branches: _branches,
        );
      } on StaffAccountBlockedException catch (e) {
        await signOut();
        _lastAuthError = e.message;
        return;
      }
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
      if (bundle.dependents != null) {
        _dependents
          ..clear()
          ..addAll(bundle.dependents!);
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
    } finally {
      _isHydratingCloud = false;
      notifyListeners();
    }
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
    _seedDemoFixtures();
    _isHydratingCloud = false;
    _isDemoPreview = true;
    _liveUserId = null;
    _isAuthenticated = true;
    _currentTab = 0;
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  /// Google OAuth Sign-In/Sign-Up with graceful showcase fallback offline.
  Future<bool> signInWithGoogle({bool isSignUp = false}) async {
    final repo = repository;
    if (repo != null && !_isOfflineMode) {
      _isAuthBusy = true;
      _lastAuthError = null;
      notifyListeners();
      var launched = false;
      try {
        launched = await repo.signInWithGoogle();
      } catch (error, stack) {
        AppLogger.capture(error, stack, tag: 'VabcAppState.signInWithGoogle');
        launched = false;
      }
      _isAuthBusy = false;
      if (launched) {
        notifyListeners();
        return true;
      }
      _lastAuthError = 'Unable to complete Google sign-in. Please try again.';
      notifyListeners();
      return false;
    }

    _nextIdCounter += 1;
    final home = _branches.first;
    _patient = PatientProfile(
      patientUid: 'VABC-2026-00$_nextIdCounter',
      fullName: 'Google Patient',
      phone: '',
      email: 'patient.google@gmail.com',
      barangay: '',
      municipality: home.municipality,
      homeBranchCode: home.code,
      homeBranchName: home.name,
      authProvider: 'google',
      profileCompleted: false,
    );
    _medicalInfo = VabcDemoFixtures.blankMedicalInfo;
    _dependents.clear();
    _activeDependentId = null;
    _isDemoPreview = true;
    _isAuthenticated = true;
    _needsOnboardingPrompt = isSignUp || isProfileIncomplete;
    _currentTab = 0;
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
    return true;
  }

  /// Apple / iOS Sign-In/Sign-Up showcase demo creating an incomplete profile.
  void signInWithAppleDemo({
    required bool isSignUp,
    String? fullName,
    String? email,
    bool hideMyEmail = false,
  }) {
    _nextIdCounter += 1;
    final home = _branches.first;
    final resolvedName =
        (fullName != null && fullName.trim().isNotEmpty)
            ? fullName.trim()
            : 'Apple Patient';
    final resolvedEmail = hideMyEmail || email == null || email.trim().isEmpty
        ? 'privaterelay@privaterelay.appleid.com'
        : email.trim();
    _patient = PatientProfile(
      patientUid: 'VABC-2026-00$_nextIdCounter',
      fullName: resolvedName,
      phone: '',
      email: resolvedEmail,
      barangay: '',
      municipality: home.municipality,
      homeBranchCode: home.code,
      homeBranchName: home.name,
      authProvider: 'apple',
      profileCompleted: false,
    );
    _medicalInfo = VabcDemoFixtures.blankMedicalInfo;
    _dependents.clear();
    _activeDependentId = null;
    _isDemoPreview = true;
    _isAuthenticated = true;
    _needsOnboardingPrompt = isSignUp || isProfileIncomplete;
    _currentTab = 0;
    unawaited(_rescheduleLocalReminders());
    notifyListeners();
  }

  void dismissOnboardingPrompt() {
    if (!_needsOnboardingPrompt) return;
    _needsOnboardingPrompt = false;
    notifyListeners();
  }

  Future<void> completeProfileSetup({
    required String fullName,
    required String phone,
    required String municipality,
    required String dateOfBirth,
    required String sex,
    required String emergencyContactName,
    required String emergencyContactPhone,
    String bloodType = 'O+',
    double weightKg = 56.0,
    List<String> allergies = const <String>[],
    FamilyDependent? firstDependent,
    bool markCompleted = true,
  }) async {
    _patient = _patient.copyWith(
      fullName: fullName.trim().isEmpty ? _patient.fullName : fullName.trim(),
      phone: phone.trim(),
      municipality: municipality.trim().isEmpty
          ? _patient.municipality
          : municipality.trim(),
      profileCompleted: markCompleted,
    );
    _medicalInfo = _medicalInfo.copyWith(
      dateOfBirth: dateOfBirth.trim(),
      sex: sex,
      weightKg: weightKg,
      bloodType: bloodType,
      emergencyContactName: emergencyContactName.trim(),
      emergencyContactPhone: emergencyContactPhone.trim(),
      allergies: allergies,
    );
    _needsOnboardingPrompt = false;
    unawaited(cache?.savePatient(_patient) ?? Future<void>.value());
    unawaited(cache?.saveMedicalInfo(_medicalInfo) ?? Future<void>.value());

    if (firstDependent != null) {
      await addDependent(firstDependent);
    }

    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode && repository != null) {
      final homeBranch = _branches.firstWhere(
        (b) => b.code == _patient.homeBranchCode,
        orElse: () => _branches.first,
      );
      await repository!.markPatientProfileCompleted(
        userId: uid,
        profile: _patient,
        medical: _medicalInfo,
        branchId: homeBranch.id,
      );
    }
    notifyListeners();
  }

  void selectActiveProfile(String? dependentId) {
    if (_activeDependentId == dependentId) return;
    _activeDependentId = dependentId;
    notifyListeners();
  }

  Future<bool> addDependent(FamilyDependent dependent) async {
    if (_dependents.length >= maxDependents) return false;
    _nextIdCounter += 1;
    final resolvedId = dependent.id.isNotEmpty
        ? dependent.id
        : 'dep-local-$_nextIdCounter';
    final resolvedUid = dependent.dependentUid.isNotEmpty
        ? dependent.dependentUid
        : 'VABC-DEP-2026-$_nextIdCounter';
    var nextDep = dependent.copyWith(
      id: resolvedId,
      dependentUid: resolvedUid,
      guardianUserId: _liveUserId ?? '',
      primaryPatientId: _livePatientRowId ?? '',
    );

    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode && repository != null) {
      final saved = await repository!.upsertDependent(
        guardianUserId: uid,
        dependent: nextDep,
        primaryPatientId: _livePatientRowId,
      );
      if (saved != null) {
        nextDep = saved;
      }
    }

    _dependents.add(nextDep);
    notifyListeners();
    return true;
  }

  Future<void> updateDependent(FamilyDependent dependent) async {
    final idx = _dependents.indexWhere((d) => d.id == dependent.id);
    if (idx == -1) return;
    var updated = dependent;
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode && repository != null) {
      final saved = await repository!.upsertDependent(
        guardianUserId: uid,
        dependent: dependent,
        primaryPatientId: _livePatientRowId,
      );
      if (saved != null) {
        updated = saved;
      }
    }
    _dependents[idx] = updated;
    notifyListeners();
  }

  Future<void> removeDependent(String dependentId) async {
    _dependents.removeWhere((d) => d.id == dependentId);
    if (_activeDependentId == dependentId) {
      _activeDependentId = null;
    }
    final uid = _liveUserId;
    if (uid != null && !_isOfflineMode && repository != null) {
      await repository!.deleteDependent(
        guardianUserId: uid,
        dependentId: dependentId,
      );
    }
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

    _lastAuthError = null;
    _liveUserId = res.userId;
    _isDemoPreview = false;
    _isAuthenticated = true;
    _currentTab = 0;
    await _hydrateCloudPatient(res.userId ?? '');
    if (!_isAuthenticated || _liveUserId == null) {
      notifyListeners();
      return _lastAuthError ??
          'This account is registered for Clinic Staff. Please use the Victorio ABC Staff Web Portal.';
    }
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

  void _resetPatientSessionState() {
    _liveUserId = null;
    _livePatientRowId = null;
    _isDemoPreview = false;
    _isAppLocked = false;
    _biometricLockDemo = false;
    _patient = VabcDemoFixtures.blankPatient;
    _medicalInfo = VabcDemoFixtures.blankMedicalInfo;
    _appointments.clear();
    _notifications.clear();
    _pepDoses.clear();
    _dependents.clear();
    _activeDependentId = null;
    _needsOnboardingPrompt = false;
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
    unawaited(cache?.clearPatientData() ?? Future<void>.value());
    unawaited(_rescheduleLocalReminders());
  }

  Future<bool> deleteAccount() async {
    _lastDeleteError = null;
    final uid = _liveUserId;
    final token = _activePushToken;
    if (uid != null && (_isOfflineMode || repository == null)) {
      _lastDeleteError = 'Internet connection required to erase your account.';
      notifyListeners();
      return false;
    }
    if (uid != null && repository != null) {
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
    }

    _resetPatientSessionState();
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
    _resetPatientSessionState();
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

  /// Routes local/push notification taps to the matching shell tab or deep link.
  void handleNotificationPayload(String? payload) {
    if (payload == null) return;
    final trimmed = payload.trim();
    if (trimmed.isEmpty) return;

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('pep_dose') ||
        lower.startsWith('appointment') ||
        lower == '/visits' ||
        lower == 'visits') {
      setTab(2);
      return;
    }
    if (lower.startsWith('qr') || lower == '/qr') {
      setTab(1);
      return;
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed != null &&
        (parsed.path.isNotEmpty || parsed.hasScheme)) {
      handleDeepLinkUri(parsed);
    }
  }

  /// Routes incoming app/universal links (`/visits`, `/qr`, `/branches/<slug>`).
  void handleDeepLinkUri(Uri uri) {
    final segments = uri.pathSegments
        .where((s) => s.trim().isNotEmpty)
        .toList(growable: false);
    if (segments.isEmpty) {
      setTab(0);
      return;
    }

    final head = segments.first.toLowerCase();
    if (head == 'visits' || head == 'appointments') {
      setTab(2);
      return;
    }
    if (head == 'qr' || head == 'qr-pass') {
      setTab(1);
      return;
    }
    if (head == 'profile') {
      setTab(3);
      return;
    }
    if (head == 'branches') {
      if (segments.length >= 2) {
        final target = _normalizeSlug(segments[1]);
        for (final branch in _branches) {
          final matches = <String>[
            branch.id,
            branch.code,
            branch.name,
            branch.area,
            branch.municipality,
          ].any((candidate) {
            final norm = _normalizeSlug(candidate);
            return norm == target || norm.contains(target);
          });
          if (matches) {
            setSelectedArea(branch.area);
            break;
          }
        }
      }
      setTab(0);
      return;
    }
    setTab(0);
  }

  static String _normalizeSlug(String input) =>
      input.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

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
    _seedDemoFixtures();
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
      _isLoadingSlots = true;
      notifyListeners();
      try {
        final remote = await repo.fetchBranchSlotAvailability(
          branchId: branch.id,
          date: date,
        );
        if (remote != null && remote.isNotEmpty) {
          final key = '${branch.id}|${_isoDateKey(date)}';
          _slotAvailabilityCache[key] = remote;
        }
      } finally {
        _isLoadingSlots = false;
        notifyListeners();
      }
    }
    return slotAvailabilityFor(branch, date);
  }

  Future<void> clearLocalCache() async {
    _slotAvailabilityCache.clear();
    await cache?.clearNonAuthCache();
    notifyListeners();
  }

  Future<bool> bookAppointment({
    required ClinicBranch branch,
    required String visitType,
    required String dateLabel,
    required String timeSlot,
    String? dependentName,
    String? dependentId,
    String? visitNote,
    DateTime? scheduledDate,
    bool autoSchedulePepFollowUps = false,
  }) async {
    _lastBookingError = null;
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
        _lastBookingError = 'Selected slot is no longer available.';
        notifyListeners();
        return false;
      }
    }

    var tempCounter = _nextIdCounter + 1;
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
        shouldAutoPep ? 'PEP-${branch.code}-$tempCounter' : null;
    final seatNo = targetSlot != null ? targetSlot.bookedCount + 1 : null;

    final apt = ClinicAppointment(
      id: 'APT-2026-$tempCounter',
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

    final repo = repository;
    final uid = _liveUserId;
    if (repo != null && !_isOfflineMode && uid != null) {
      var ok = false;
      try {
        if (normalizedDate != null) {
          final (startsAt, endsAt) = _slotWindowFor(normalizedDate, timeSlot);
          ok = await repo.bookClinicSlotRpc(
            userId: uid,
            appointment: apt,
            branchId: branch.id,
            scheduledDate: normalizedDate,
            startsAt: startsAt,
            endsAt: endsAt,
            patientRowId: _livePatientRowId,
            dependentId: dependentId,
            autoSchedulePepFollowUps: shouldAutoPep,
          );
        } else {
          ok = await repo.insertAppointment(
            userId: uid,
            appointment: apt,
            branchId: branch.id,
            patientRowId: _livePatientRowId,
          );
        }
      } catch (error, stack) {
        AppLogger.capture(error, stack, tag: 'VabcAppState.bookAppointment');
        ok = false;
      }
      if (!ok) {
        _lastBookingError = 'Unable to book appointment. Please try again.';
        notifyListeners();
        return false;
      }
    }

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
        tempCounter += 1;
        final fuVisitBase = 'Follow-Up PEP Dose (Day $offset)';
        final fuVisitType = trimmedDependent.isNotEmpty
            ? '$fuVisitBase · For $trimmedDependent'
            : fuVisitBase;
        _appointments.insert(
          0,
          ClinicAppointment(
            id: 'APT-2026-$tempCounter',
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

    _nextIdCounter = tempCounter;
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

    await _rescheduleLocalReminders();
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
    unawaited(_authSub?.cancel() ?? Future<void>.value());
    unawaited(_stopRealtimeSync());
    unawaited(pushClient?.dispose() ?? Future<void>.value());
    super.dispose();
  }
}
