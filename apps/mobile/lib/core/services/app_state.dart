import 'package:flutter/foundation.dart';

import '../config/app_strings.dart';
import '../config/models.dart';
import '../widgets/ios_motion.dart';

/// Supported OS permissions gated behind Just-in-Time rationale prompts.
enum DemoPermission { camera, photos, location }

/// In-memory UI state for the Victorio ABC Patient Mobile App prototype.
class VabcAppState extends ChangeNotifier {
  VabcAppState({
    bool startAuthenticated = false,
    bool preGrantDemoPermissions = false,
    bool initialDarkMode = false,
    AppLanguage initialLanguage = AppLanguage.en,
  })  : _isAuthenticated = startAuthenticated,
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
  static const List<String> nearMeAreas = <String>[
    'Baliwag',
    'Santa Maria',
    'Pandi',
    'DRT',
    'Meycauayan',
    'Pulilan',
  ];

  bool _isAuthenticated;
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

  PatientProfile _patient = const PatientProfile(
    patientUid: 'VABC-2026-00481',
    fullName: 'Maria Santos',
    phone: '+63 917 555 0148',
    email: 'maria.santos@example.ph',
    barangay: 'Poblacion',
    municipality: 'Baliwag, Bulacan',
    homeBranchCode: 'BR-001',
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

  final List<ClinicBranch> _branches = const <ClinicBranch>[
    ClinicBranch(
      code: 'BR-001',
      name: 'Baliwag',
      municipality: 'Baliwag, Bulacan',
      address: 'DRT Highway, Brgy. Bagong Nayon, Baliwag',
      hours: 'Daily · 8:00 AM – 6:00 PM',
      contactNo: '(044) 766-1021',
      status: BranchStatus.active,
      availableSlots: <String>[
        '08:30 AM',
        '10:00 AM',
        '01:30 PM',
        '03:30 PM',
      ],
    ),
    ClinicBranch(
      code: 'BR-002',
      name: 'Santa Maria',
      municipality: 'Santa Maria, Bulacan',
      address: 'Gov. F. Halili Ave., Poblacion, Santa Maria',
      hours: 'Daily · 8:00 AM – 6:00 PM',
      contactNo: '(044) 815-4402',
      status: BranchStatus.active,
      availableSlots: <String>['09:00 AM', '11:00 AM', '02:00 PM', '04:00 PM'],
    ),
    ClinicBranch(
      code: 'BR-003',
      name: 'Pandi',
      municipality: 'Pandi, Bulacan',
      address: 'Bunsuran I National Rd., Pandi',
      hours: 'Mon–Sat · 8:00 AM – 5:00 PM',
      contactNo: '(044) 661-3190',
      status: BranchStatus.active,
      availableSlots: <String>['08:30 AM', '10:30 AM', '02:30 PM'],
    ),
    ClinicBranch(
      code: 'BR-004',
      name: 'Doña Remedios Trinidad',
      municipality: 'DRT, Bulacan',
      address: 'Pulong Sampaloc Town Center, DRT',
      hours: 'Mon–Sat · 8:00 AM – 5:00 PM',
      contactNo: '(044) 901-2245',
      status: BranchStatus.active,
      availableSlots: <String>['09:00 AM', '11:30 AM', '02:00 PM'],
    ),
    ClinicBranch(
      code: 'BR-005',
      name: 'Meycauayan',
      municipality: 'Meycauayan, Bulacan',
      address: 'McArthur Highway, Calvario, Meycauayan',
      hours: 'Daily · 8:00 AM – 7:00 PM',
      contactNo: '(044) 701-8834',
      status: BranchStatus.active,
      availableSlots: <String>[
        '08:30 AM',
        '10:00 AM',
        '01:00 PM',
        '04:30 PM',
      ],
    ),
    ClinicBranch(
      code: 'BR-006',
      name: 'Pulilan (Opening Soon)',
      municipality: 'Pulilan, Bulacan',
      address: 'Cutcot Junction, Pulilan',
      hours: 'Temporarily Closed for Fit-Out',
      contactNo: '(044) 000-0000',
      status: BranchStatus.tempClosed,
      availableSlots: <String>[],
    ),
  ];

  final List<PepDose> _pepDoses = const <PepDose>[
    PepDose(
      doseNumber: 1,
      dayLabel: 'Day 0',
      scheduledDateLabel: 'Nov 29, 2026',
      status: PepDoseStatus.completed,
      branchCode: 'BR-001',
      branchName: 'Baliwag',
      administeredBy: 'Nurse R. Dela Cruz',
      channels: <String>['SMS', 'Email', 'Push'],
    ),
    PepDose(
      doseNumber: 2,
      dayLabel: 'Day 3',
      scheduledDateLabel: 'Dec 02, 2026',
      status: PepDoseStatus.completed,
      branchCode: 'BR-001',
      branchName: 'Baliwag',
      administeredBy: 'Nurse R. Dela Cruz',
      channels: <String>['SMS', 'Email', 'Push'],
    ),
    PepDose(
      doseNumber: 3,
      dayLabel: 'Day 7',
      scheduledDateLabel: 'Today · Dec 06, 2026',
      status: PepDoseStatus.dueToday,
      branchCode: 'BR-002',
      branchName: 'Santa Maria',
      administeredBy: null,
      channels: <String>['SMS', 'Email', 'Push'],
    ),
    PepDose(
      doseNumber: 4,
      dayLabel: 'Day 28',
      scheduledDateLabel: 'Dec 27, 2026',
      status: PepDoseStatus.upcoming,
      branchCode: 'BR-001',
      branchName: 'Baliwag',
      administeredBy: null,
      channels: <String>['SMS', 'Email', 'Push'],
    ),
  ];

  final List<WoundTriageRecord> _triageRecords = <WoundTriageRecord>[
    const WoundTriageRecord(
      id: 'TRG-2026-019',
      createdLabel: 'Nov 29, 2026 · 09:12 AM',
      biteSite: 'Right Calf',
      animalType: 'Stray Dog',
      aiCategory: DohCategory.cat3,
      confidencePercent: 86,
      executionMode: 'On-Device Edge Preview',
      status: TriageVerificationStatus.overriddenByProvider,
      verifiedCategory: DohCategory.cat2,
      verifiedBy: 'Dr. A. Mendoza (BR-001)',
      attachedToQr: false,
    ),
    const WoundTriageRecord(
      id: 'TRG-2026-011',
      createdLabel: 'Aug 14, 2026 · 03:40 PM',
      biteSite: 'Left Forearm',
      animalType: 'House Cat',
      aiCategory: DohCategory.cat1,
      confidencePercent: 93,
      executionMode: 'On-Device Edge Preview',
      status: TriageVerificationStatus.providerVerified,
      verifiedCategory: DohCategory.cat1,
      verifiedBy: 'Nurse R. Dela Cruz (BR-001)',
      attachedToQr: false,
    ),
  ];

  final List<ClinicAppointment> _appointments = <ClinicAppointment>[
    const ClinicAppointment(
      id: 'APT-2026-304',
      branchCode: 'BR-002',
      branchName: 'Santa Maria',
      visitType: 'Follow-Up PEP Dose (Day 7)',
      dateLabel: 'Today · Dec 06, 2026',
      timeSlot: '02:00 PM',
      status: 'Booked',
      hasAttachedTriage: false,
    ),
    const ClinicAppointment(
      id: 'APT-2026-288',
      branchCode: 'BR-001',
      branchName: 'Baliwag',
      visitType: 'Follow-Up PEP Dose (Day 3)',
      dateLabel: 'Dec 02, 2026',
      timeSlot: '10:00 AM',
      status: 'Completed',
      hasAttachedTriage: false,
    ),
    const ClinicAppointment(
      id: 'APT-2026-271',
      branchCode: 'BR-001',
      branchName: 'Baliwag',
      visitType: 'Initial Bite Assessment (Day 0)',
      dateLabel: 'Nov 29, 2026',
      timeSlot: '09:30 AM',
      status: 'Completed',
      hasAttachedTriage: true,
    ),
  ];

  final List<AppNotification> _notifications = <AppNotification>[
    const AppNotification(
      id: 'NTF-1',
      title: 'PEP Dose 3 (Day 7) Due Today',
      body:
          'Present QR Pass VABC-2026-00481 at BR-002 Santa Maria (02:00 PM) or any active Victorio ABC branch.',
      timestampLabel: '07:00 AM · Automated Daily Reminder',
      channels: <String>['SMS', 'Email', 'Push'],
      isRead: false,
      isUrgent: true,
    ),
    const AppNotification(
      id: 'NTF-2',
      title: 'Cross-Branch Booking Confirmed',
      body:
          'Your Day 7 PEP dose visit at Victorio ABC Santa Maria (BR-002) is confirmed for 02:00 PM.',
      timestampLabel: 'Yesterday · 04:15 PM',
      channels: <String>['Push', 'Email'],
      isRead: false,
    ),
    const AppNotification(
      id: 'NTF-3',
      title: 'Dose 2 Recorded in EHR',
      body:
          'Day 3 ARV dose logged at BR-001 Baliwag. Day 7 and Day 28 schedule automatically updated.',
      timestampLabel: 'Dec 02, 2026 · 10:22 AM',
      channels: <String>['Push'],
      isRead: true,
    ),
  ];

  bool get isAuthenticated => _isAuthenticated;
  int get currentTab => _currentTab;
  bool get isOfflineMode => _isOfflineMode;
  bool get isDarkMode => _isDarkMode;
  AppLanguage get language => _language;
  VabcStrings get strings => VabcStrings.ofLanguage(_language);
  bool get hapticsEnabled => _hapticsEnabled;
  bool get reduceMotionDemo => _reduceMotionDemo;
  bool get autoBoostQr => _autoBoostQr;
  bool get biometricLockDemo => _biometricLockDemo;
  String get reminderLeadTime => _reminderLeadTime;
  String get selectedArea => _selectedArea;
  PatientProfile get patient => _patient;
  PatientMedicalInfo get medicalInfo => _medicalInfo;
  List<ClinicBranch> get branches => List.unmodifiable(_branches);
  List<ClinicBranch> get activeBranches =>
      _branches.where((b) => b.isBookable).toList(growable: false);
  List<PepDose> get pepDoses => List.unmodifiable(_pepDoses);
  List<WoundTriageRecord> get triageRecords =>
      List.unmodifiable(_triageRecords);
  List<ClinicAppointment> get appointments => List.unmodifiable(_appointments);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  Set<OnboardingStep> get completedOnboardingSteps =>
      Set.unmodifiable(_completedOnboardingSteps);
  int get completedOnboardingCount => _completedOnboardingSteps.length;
  bool get isOnboardingComplete =>
      _completedOnboardingSteps.length >= OnboardingStep.values.length;

  String? get acceptedPolicyVersion => _acceptedPolicyVersion;
  DateTime? get acceptedPolicyAt => _acceptedPolicyAt;
  bool get pepRemindersEnabled => _pepRemindersEnabled;
  bool get marketingOptIn => _marketingOptIn;

  bool isPermissionGranted(DemoPermission permission) =>
      _grantedPermissions.contains(permission);

  void grantPermission(DemoPermission permission) {
    if (_grantedPermissions.add(permission)) {
      notifyListeners();
    }
  }

  void togglePepReminders(bool value) {
    if (_pepRemindersEnabled == value) return;
    _pepRemindersEnabled = value;
    notifyListeners();
  }

  void toggleMarketingOptIn(bool value) {
    if (_marketingOptIn == value) return;
    _marketingOptIn = value;
    notifyListeners();
  }

  int get completedDosesCount =>
      _pepDoses.where((d) => d.status == PepDoseStatus.completed).length;

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  PepDose? get nextScheduledDose {
    for (final dose in _pepDoses) {
      if (dose.status != PepDoseStatus.completed) return dose;
    }
    return null;
  }

  WoundTriageRecord? get attachedPendingTriage {
    for (final record in _triageRecords) {
      if (record.attachedToQr &&
          record.status == TriageVerificationStatus.pendingVerification) {
        return record;
      }
    }
    return null;
  }

  WoundTriageRecord? get latestPendingTriage {
    for (final record in _triageRecords) {
      if (record.status == TriageVerificationStatus.pendingVerification) {
        return record;
      }
    }
    return null;
  }

  /// Compact payload encoded into both the QR Pass and Medical Intake QR.
  String get scannableMedicalQrPayload {
    final pending = attachedPendingTriage;
    final triageCode = pending != null ? pending.aiCategory.shortCode : 'NONE';
    return 'VABC|ID:${_patient.patientUid}|NAME:${_patient.fullName}'
        '|WT:${_medicalInfo.weightKg.toStringAsFixed(1)}kg'
        '|ALG:${_medicalInfo.allergiesDisplay}'
        '|PEP:${_medicalInfo.hasPriorRabiesVaccine ? "YES" : "NO"}'
        '|TET:${_medicalInfo.lastTetanusShot}'
        '|TRG:$triageCode';
  }

  /// Structured intake card previewed when a clinic nurse scans the QR.
  Map<String, String> get scannableMedicalSummary {
    final pending = attachedPendingTriage;
    return <String, String>{
      'Patient ID': _patient.patientUid,
      'Full Name': _patient.fullName,
      'Age / Sex': '${_medicalInfo.ageYears} yrs · ${_medicalInfo.sex}',
      'Weight (RIG Dose)': '${_medicalInfo.weightKg.toStringAsFixed(1)} kg',
      'Blood Type': _medicalInfo.bloodType,
      'Known Allergies': _medicalInfo.allergiesDisplay,
      'Prior Rabies Vaccine': _medicalInfo.hasPriorRabiesVaccine
          ? (_medicalInfo.priorRabiesVaccineDetails.isNotEmpty
                ? 'Yes (${_medicalInfo.priorRabiesVaccineDetails})'
                : 'Yes')
          : 'No prior PEP/PrEP recorded',
      'Last Tetanus Shot': _medicalInfo.lastTetanusShot,
      'Conditions / Meds':
          '${_medicalInfo.conditionsDisplay} · Meds: ${_medicalInfo.currentMedications}',
      'Emergency Contact':
          '${_medicalInfo.emergencyContactName} (${_medicalInfo.emergencyContactPhone})',
      'Active PEP Regimen': '$regimenName ($completedDosesCount/${_pepDoses.length} doses)',
      'Attached AI Triage': pending != null
          ? '${pending.aiCategory.badgeText} (${pending.biteSite} · Pending Verification)'
          : 'None attached',
    };
  }

  /// Estimated distance matrix across Bulacan branches for Victorio Near Me.
  List<BranchDistanceEstimate> get branchesByDistance {
    const distanceMap = <String, Map<String, double>>{
      'Baliwag': <String, double>{
        'BR-001': 1.2,
        'BR-006': 5.4,
        'BR-003': 11.8,
        'BR-002': 19.6,
        'BR-004': 24.0,
        'BR-005': 31.2,
      },
      'Santa Maria': <String, double>{
        'BR-002': 1.5,
        'BR-003': 9.4,
        'BR-005': 12.1,
        'BR-001': 19.6,
        'BR-006': 21.8,
        'BR-004': 26.5,
      },
      'Pandi': <String, double>{
        'BR-003': 1.1,
        'BR-002': 9.4,
        'BR-001': 11.8,
        'BR-006': 14.5,
        'BR-005': 19.2,
        'BR-004': 23.0,
      },
      'DRT': <String, double>{
        'BR-004': 2.4,
        'BR-001': 24.0,
        'BR-003': 23.0,
        'BR-002': 26.5,
        'BR-006': 28.4,
        'BR-005': 39.0,
      },
      'Meycauayan': <String, double>{
        'BR-005': 1.4,
        'BR-002': 12.1,
        'BR-003': 19.2,
        'BR-001': 31.2,
        'BR-006': 33.6,
        'BR-004': 39.0,
      },
      'Pulilan': <String, double>{
        'BR-006': 1.0,
        'BR-001': 5.4,
        'BR-003': 14.5,
        'BR-002': 21.8,
        'BR-004': 28.4,
        'BR-005': 33.6,
      },
    };

    const routeHints = <String, String>{
      'BR-001': 'Via DRT Highway near Baliwag Public Market',
      'BR-002': 'Via Gov. F. Halili Ave., Poblacion center',
      'BR-003': 'Via Pandi-Bunsuran Rd., near town plaza',
      'BR-004': 'Via Pulong Sampaloc Main Rd., town hall side',
      'BR-005': 'Via McArthur Highway, Calvario crossing',
      'BR-006': 'Via Cutcot Junction (fit-out in progress)',
    };

    final weights =
        distanceMap[_selectedArea] ?? distanceMap['Baliwag'] ?? const <String, double>{};
    final estimates = _branches.map((branch) {
      final km = weights[branch.code] ?? 15.0;
      final mins = (km * 2.6).round().clamp(4, 90);
      return BranchDistanceEstimate(
        branch: branch,
        distanceKm: km,
        travelMinutes: mins,
        routeHint: routeHints[branch.code] ?? branch.address,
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

  void signInDemo() {
    _isAuthenticated = true;
    _currentTab = 0;
    notifyListeners();
  }

  void registerPatient({
    required String fullName,
    required String phone,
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

    _patient = PatientProfile(
      patientUid: 'VABC-2026-00$_nextIdCounter',
      fullName: cleanName,
      phone: cleanPhone,
      email: '${cleanName.toLowerCase().replaceAll(' ', '.')}@example.ph',
      barangay: 'Poblacion',
      municipality: cleanCity,
      homeBranchCode: homeBranch.code,
      homeBranchName: homeBranch.name,
    );
    _acceptedPolicyVersion = policyVersion;
    _acceptedPolicyAt = DateTime.now();
    _marketingOptIn = marketingOptIn;
    _isAuthenticated = true;
    _currentTab = 0;
    notifyListeners();
  }

  void deleteAccount() {
    _patient = const PatientProfile(
      patientUid: 'VABC-2026-00481',
      fullName: 'Maria Santos',
      phone: '+63 917 555 0148',
      email: 'maria.santos@example.ph',
      barangay: 'Poblacion',
      municipality: 'Baliwag, Bulacan',
      homeBranchCode: 'BR-001',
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
    _triageRecords.removeWhere(
      (r) => r.id != 'TRG-2026-019' && r.id != 'TRG-2026-011',
    );
    _appointments.removeWhere(
      (a) =>
          a.id != 'APT-2026-304' &&
          a.id != 'APT-2026-288' &&
          a.id != 'APT-2026-271',
    );
    _completedOnboardingSteps.clear();
    _grantedPermissions.clear();
    _acceptedPolicyVersion = null;
    _acceptedPolicyAt = null;
    _pepRemindersEnabled = true;
    _marketingOptIn = false;
    _isOfflineMode = false;
    _isAuthenticated = false;
    _currentTab = 0;
    notifyListeners();
  }

  void signOut() {
    _isAuthenticated = false;
    _currentTab = 0;
    notifyListeners();
  }

  void setTab(int index) {
    if (index < 0 || index > 4) return;
    var changed = false;
    if (index != _currentTab) {
      _currentTab = index;
      changed = true;
    }
    if (index == 1 && _completedOnboardingSteps.add(OnboardingStep.viewQrPass)) {
      changed = true;
    } else if (index == 3 &&
        _completedOnboardingSteps.add(OnboardingStep.checkVisits)) {
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void toggleOfflineMode() {
    _isOfflineMode = !_isOfflineMode;
    notifyListeners();
  }

  void setDarkMode(bool value) {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    notifyListeners();
  }

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void setLanguage(AppLanguage language) {
    if (_language == language) return;
    _language = language;
    notifyListeners();
  }

  void setHapticsEnabled(bool value) {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    VabcMotion.hapticsEnabled = value;
    notifyListeners();
  }

  void setReduceMotionDemo(bool value) {
    if (_reduceMotionDemo == value) return;
    _reduceMotionDemo = value;
    VabcMotion.forceReduceMotion = value;
    notifyListeners();
  }

  void setAutoBoostQr(bool value) {
    if (_autoBoostQr == value) return;
    _autoBoostQr = value;
    notifyListeners();
  }

  void setBiometricLockDemo(bool value) {
    if (_biometricLockDemo == value) return;
    _biometricLockDemo = value;
    notifyListeners();
  }

  void setReminderLeadTime(String lead) {
    if (_reminderLeadTime == lead) return;
    _reminderLeadTime = lead;
    notifyListeners();
  }

  void setHomeBranch(ClinicBranch branch) {
    if (_patient.homeBranchCode == branch.code) return;
    _patient = _patient.copyWith(
      homeBranchCode: branch.code,
      homeBranchName: branch.name,
    );
    notifyListeners();
  }

  void resetOnboardingGuide() {
    _completedOnboardingSteps.clear();
    notifyListeners();
  }

  void resetDemoData() {
    _triageRecords
      ..clear()
      ..addAll(const <WoundTriageRecord>[
        WoundTriageRecord(
          id: 'TRG-2026-019',
          createdLabel: 'Nov 29, 2026 · 09:12 AM',
          biteSite: 'Right Calf',
          animalType: 'Stray Dog',
          aiCategory: DohCategory.cat3,
          confidencePercent: 86,
          executionMode: 'On-Device Edge Preview',
          status: TriageVerificationStatus.overriddenByProvider,
          verifiedCategory: DohCategory.cat2,
          verifiedBy: 'Dr. A. Mendoza (BR-001)',
          attachedToQr: false,
        ),
        WoundTriageRecord(
          id: 'TRG-2026-011',
          createdLabel: 'Aug 14, 2026 · 03:40 PM',
          biteSite: 'Left Forearm',
          animalType: 'House Cat',
          aiCategory: DohCategory.cat1,
          confidencePercent: 93,
          executionMode: 'On-Device Edge Preview',
          status: TriageVerificationStatus.providerVerified,
          verifiedCategory: DohCategory.cat1,
          verifiedBy: 'Nurse R. Dela Cruz (BR-001)',
          attachedToQr: false,
        ),
      ]);
    _appointments
      ..clear()
      ..addAll(const <ClinicAppointment>[
        ClinicAppointment(
          id: 'APT-2026-304',
          branchCode: 'BR-002',
          branchName: 'Santa Maria',
          visitType: 'Follow-Up PEP Dose (Day 7)',
          dateLabel: 'Today · Dec 06, 2026',
          timeSlot: '02:00 PM',
          status: 'Booked',
          hasAttachedTriage: false,
        ),
        ClinicAppointment(
          id: 'APT-2026-288',
          branchCode: 'BR-001',
          branchName: 'Baliwag',
          visitType: 'Follow-Up PEP Dose (Day 3)',
          dateLabel: 'Dec 02, 2026',
          timeSlot: '10:00 AM',
          status: 'Completed',
          hasAttachedTriage: false,
        ),
        ClinicAppointment(
          id: 'APT-2026-271',
          branchCode: 'BR-001',
          branchName: 'Baliwag',
          visitType: 'Initial Bite Assessment (Day 0)',
          dateLabel: 'Nov 29, 2026',
          timeSlot: '09:30 AM',
          status: 'Completed',
          hasAttachedTriage: true,
        ),
      ]);
    _notifications
      ..clear()
      ..addAll(const <AppNotification>[
        AppNotification(
          id: 'NTF-1',
          title: 'PEP Dose 3 (Day 7) Due Today',
          body:
              'Present QR Pass VABC-2026-00481 at BR-002 Santa Maria (02:00 PM) or any active Victorio ABC branch.',
          timestampLabel: '07:00 AM · Automated Daily Reminder',
          channels: <String>['SMS', 'Email', 'Push'],
          isRead: false,
          isUrgent: true,
        ),
        AppNotification(
          id: 'NTF-2',
          title: 'Cross-Branch Booking Confirmed',
          body:
              'Your Day 7 PEP dose visit at Victorio ABC Santa Maria (BR-002) is confirmed for 02:00 PM.',
          timestampLabel: 'Yesterday · 04:15 PM',
          channels: <String>['Push', 'Email'],
          isRead: false,
        ),
        AppNotification(
          id: 'NTF-3',
          title: 'Dose 2 Recorded in EHR',
          body:
              'Day 3 ARV dose logged at BR-001 Baliwag. Day 7 and Day 28 schedule automatically updated.',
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
    notifyListeners();
  }

  WoundTriageRecord createMockTriage({
    required DohCategory category,
    required String biteSite,
    required String animalType,
    String? exposureSummary,
  }) {
    _nextIdCounter += 1;
    final confidence = switch (category) {
      DohCategory.cat1 => 94,
      DohCategory.cat2 => 91,
      DohCategory.cat3 => 95,
    };
    final record = WoundTriageRecord(
      id: 'TRG-2026-$_nextIdCounter',
      createdLabel: 'Just now · UI Preview',
      biteSite: biteSite,
      animalType: animalType,
      aiCategory: category,
      confidencePercent: confidence,
      executionMode: _isOfflineMode
          ? 'Offline On-Device Preview'
          : 'Hybrid Edge Preview',
      status: TriageVerificationStatus.pendingVerification,
      attachedToQr: false,
      exposureSummary: exposureSummary,
    );
    _triageRecords.insert(0, record);
    _completedOnboardingSteps.add(OnboardingStep.tryWoundCheck);
    notifyListeners();
    return record;
  }

  void attachTriageToQr(String triageId) {
    for (var i = 0; i < _triageRecords.length; i++) {
      final item = _triageRecords[i];
      if (item.id == triageId) {
        _triageRecords[i] = item.copyWith(attachedToQr: true);
      } else if (item.attachedToQr) {
        _triageRecords[i] = item.copyWith(attachedToQr: false);
      }
    }
    notifyListeners();
  }

  void bookAppointment({
    required ClinicBranch branch,
    required String visitType,
    required String dateLabel,
    required String timeSlot,
    required bool attachPendingTriage,
  }) {
    _nextIdCounter += 1;
    final pending = latestPendingTriage;
    if (attachPendingTriage && pending != null) {
      attachTriageToQr(pending.id);
    }

    _appointments.insert(
      0,
      ClinicAppointment(
        id: 'APT-2026-$_nextIdCounter',
        branchCode: branch.code,
        branchName: branch.name,
        visitType: visitType,
        dateLabel: dateLabel,
        timeSlot: timeSlot,
        status: 'Booked',
        hasAttachedTriage: attachPendingTriage && pending != null,
      ),
    );

    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-$_nextIdCounter',
        title: 'Visit Booked · ${branch.code} ${branch.name}',
        body:
            '$visitType scheduled for $dateLabel at $timeSlot. Reminders queued.',
        timestampLabel: _isOfflineMode ? 'Queued Offline' : 'Just now',
        channels: const <String>['Push', 'SMS'],
      ),
    );
    _completedOnboardingSteps.add(OnboardingStep.checkVisits);
    notifyListeners();
  }

  void cancelAppointment(String appointmentId) {
    for (var i = 0; i < _appointments.length; i++) {
      if (_appointments[i].id == appointmentId &&
          _appointments[i].status == 'Booked') {
        _appointments[i] = _appointments[i].copyWith(status: 'Cancelled');
        break;
      }
    }
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    notifyListeners();
  }
}
