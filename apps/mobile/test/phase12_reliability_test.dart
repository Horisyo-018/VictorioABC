import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:victorio_abc_mobile/core/config/app_strings.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/services/dose_reminder_service.dart';
import 'package:victorio_abc_mobile/core/services/local_cache_service.dart';
import 'package:victorio_abc_mobile/core/services/supabase_repository.dart';
import 'package:victorio_abc_mobile/core/theme/app_theme.dart';
import 'package:victorio_abc_mobile/features/profile/medical_qr_sheet.dart';
import 'package:victorio_abc_mobile/features/qr_pass/qr_pass_screen.dart';

class _Phase12FakeRepo implements SupabaseRepository {
  _Phase12FakeRepo({
    this.googleOAuthResult = false,
    this.bookSlotRpcResult = true,
  });

  final bool googleOAuthResult;
  final bool bookSlotRpcResult;

  final StreamController<AuthState> authController =
      StreamController<AuthState>.broadcast();
  User? _currentUser;
  String? lastDependentId;
  List<SlotAvailability>? remoteSlots;

  @override
  User? get currentUser => _currentUser;

  @override
  Stream<AuthState> get onAuthStateChange => authController.stream;

  @override
  Future<bool> signInWithGoogle() async => googleOAuthResult;

  @override
  Future<List<ClinicBranch>?> fetchActiveBranches() async => null;

  @override
  Future<SiteSettings?> fetchSiteSettings() async => null;

  @override
  Future<PatientCloudBundle> loadPatientBundle({
    required String userId,
    required List<ClinicBranch> branches,
  }) async {
    return const PatientCloudBundle(
      profile: PatientProfile(
        patientUid: 'VABC-CLOUD-999',
        fullName: 'Maria Cloud',
        phone: '+63 917 555 0199',
        email: 'maria.cloud@example.ph',
        barangay: 'Poblacion',
        municipality: 'Baliwag',
        homeBranchCode: 'VABC-BLW',
        homeBranchName: 'Baliwag',
        profileCompleted: true,
      ),
    );
  }

  @override
  Future<List<SlotAvailability>?> fetchBranchSlotAvailability({
    required String branchId,
    required DateTime date,
  }) async {
    return remoteSlots;
  }

  @override
  Future<bool> bookClinicSlotRpc({
    required String userId,
    required ClinicAppointment appointment,
    required String branchId,
    required DateTime scheduledDate,
    required DateTime startsAt,
    required DateTime endsAt,
    String? patientRowId,
    String? dependentId,
    bool autoSchedulePepFollowUps = false,
  }) async {
    lastDependentId = dependentId;
    return bookSlotRpcResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _SpyReminderScheduler implements DoseReminderScheduler {
  int syncCalls = 0;

  @override
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {}

  @override
  Future<void> syncPlans(List<ScheduledReminderPlan> plans) async {
    syncCalls += 1;
  }

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isUrgent = false,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Phase 12 mobile reliability', () {
    test(
      'F-13: online Google OAuth failure sets lastAuthError and never falls back to demo session',
      () async {
        final repo = _Phase12FakeRepo(googleOAuthResult: false);
        addTearDown(repo.authController.close);

        final state = VabcAppState(repository: repo);
        await state.bootstrap();

        final ok = await state.signInWithGoogle();
        expect(ok, isFalse);
        expect(state.isAuthenticated, isFalse);
        expect(state.isDemoPreview, isFalse);
        expect(state.lastAuthError, isNotNull);
        expect(state.patient.email, isNot('patient.google@gmail.com'));
      },
    );

    test(
      'F-13: onAuthStateChange signedIn event hydrates cloud patient',
      () async {
        final repo = _Phase12FakeRepo(googleOAuthResult: true);
        addTearDown(repo.authController.close);

        final state = VabcAppState(repository: repo);
        await state.bootstrap();

        final user = User(
          id: 'uid-oauth-1',
          appMetadata: const <String, dynamic>{'role': 'patient'},
          userMetadata: const <String, dynamic>{},
          aud: 'authenticated',
          createdAt: '2026-12-25T00:00:00Z',
        );
        repo.authController.add(
          AuthState(
            AuthChangeEvent.signedIn,
            Session(
              accessToken: 'tok',
              tokenType: 'bearer',
              user: user,
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(state.isAuthenticated, isTrue);
        expect(state.isDemoPreview, isFalse);
        expect(state.patient.fullName, 'Maria Cloud');
        expect(state.patient.patientUid, 'VABC-CLOUD-999');
      },
    );

    test(
      'F-14: bookAppointment fails closed when RPC fails without mutating state or scheduling alarms',
      () async {
        final repo = _Phase12FakeRepo(bookSlotRpcResult: false);
        addTearDown(repo.authController.close);
        final scheduler = _SpyReminderScheduler();

        final user = User(
          id: 'uid-live-book',
          appMetadata: const <String, dynamic>{'role': 'patient'},
          userMetadata: const <String, dynamic>{},
          aud: 'authenticated',
          createdAt: '2026-12-25T00:00:00Z',
        );
        repo._currentUser = user;

        final state = VabcAppState(
          repository: repo,
          reminderScheduler: scheduler,
        );
        await state.bootstrap();
        final initialAptCount = state.appointments.length;
        final initialSyncCalls = scheduler.syncCalls;

        final ok = await state.bookAppointment(
          branch: state.branches.first,
          visitType: 'Initial Bite Assessment',
          dateLabel: 'Dec 26, 2026',
          timeSlot: '08:30 AM',
          dependentName: 'Baby Juan',
          dependentId: 'dep-uuid-1',
          scheduledDate: DateTime(2026, 12, 26),
        );

        expect(ok, isFalse);
        expect(state.lastBookingError, isNotNull);
        expect(state.appointments.length, initialAptCount);
        expect(scheduler.syncCalls, initialSyncCalls);
        expect(repo.lastDependentId, 'dep-uuid-1');
      },
    );

    test(
      'F-15: offline cold-start bootstrap hydrates cached patient and medical info',
      () async {
        final sp = await SharedPreferences.getInstance();
        final cache = LocalCacheService(
          sp,
          secureStore: MemorySecureKeyValueStore(),
        );
        await cache.savePatient(
          const PatientProfile(
            patientUid: 'VABC-CACHED-007',
            fullName: 'Cached Elena',
            phone: '+63 917 111 2222',
            email: 'elena@example.ph',
            barangay: 'San Jose',
            municipality: 'Baliwag',
            homeBranchCode: 'VABC-BLW',
            homeBranchName: 'Baliwag',
            profileCompleted: true,
          ),
        );
        await cache.saveMedicalInfo(
          const PatientMedicalInfo(
            dateOfBirth: '1994-05-12',
            ageYears: 32,
            sex: 'Female',
            weightKg: 56.0,
            bloodType: 'O+',
            emergencyContactName: 'Pedro',
            emergencyContactPhone: '+63 917 333 4444',
            allergies: <String>['Penicillin'],
            otherAllergiesNotes: '',
            hasPriorRabiesVaccine: false,
            priorRabiesVaccineDetails: '',
            lastTetanusShot: '2022',
            currentMedications: 'None',
            conditions: <String>[],
          ),
        );

        final state = VabcAppState(cache: cache);
        await state.bootstrap();

        expect(state.patient.fullName, 'Cached Elena');
        expect(state.patient.patientUid, 'VABC-CACHED-007');
        expect(state.medicalInfo.allergies, <String>['Penicillin']);
        expect(state.medicalInfo.bloodType, 'O+');
      },
    );

    testWidgets(
      'F-39: QR pass and Medical QR sheet display active dependent UID, name, and allergies',
      (tester) async {
        final state = VabcAppState(startAuthenticated: true);
        await state.addDependent(
          const FamilyDependent(
            id: 'dep-allergy-1',
            dependentUid: 'VABC-DEP-ALLERGY-1',
            fullName: 'Mateo Allergy Kid',
            relationship: 'Child',
            dateOfBirth: '2018-04-10',
            ageYears: 8,
            sex: 'Male',
            weightKg: 26,
            bloodType: 'A+',
            allergies: <String>['Seafood'],
          ),
        );
        final dep = state.dependents.last;
        state.selectActiveProfile(dep.id);

        await tester.pumpWidget(
          MaterialApp(
            theme: VabcTheme.light(),
            home: VabcStringsScope(
              strings: VabcStrings.ofLanguage(AppLanguage.en),
              child: Scaffold(body: QrPassScreen(state: state)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(dep.fullName), findsOneWidget);
        expect(find.text(dep.dependentUid), findsOneWidget);

        unawaited(
          showMedicalQrSheet(
            tester.element(find.byType(QrPassScreen)),
            state,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(dep.fullName), findsWidgets);
        expect(find.text(dep.dependentUid), findsWidgets);
        expect(find.textContaining('Seafood'), findsWidgets);
      },
    );

    test(
      'F-41: clearLocalCache clears slot availability cache and non-auth cached entries',
      () async {
        final sp = await SharedPreferences.getInstance();
        final cache = LocalCacheService(
          sp,
          secureStore: MemorySecureKeyValueStore(),
        );
        final repo = _Phase12FakeRepo();
        addTearDown(repo.authController.close);
        repo._currentUser = User(
          id: 'uid-cache-test',
          appMetadata: const <String, dynamic>{'role': 'patient'},
          userMetadata: const <String, dynamic>{},
          aud: 'authenticated',
          createdAt: '2026-12-25T00:00:00Z',
        );
        final targetDate = DateTime(2026, 12, 28);
        repo.remoteSlots = <SlotAvailability>[
          SlotAvailability(
            slotLabel: '08:30 AM',
            startsAt: DateTime(2026, 12, 28, 8, 30),
            endsAt: DateTime(2026, 12, 28, 10, 0),
            totalCapacity: 4,
            bookedCount: 4,
            remainingSeats: 0,
            isAvailable: false,
          ),
        ];

        final state = VabcAppState(repository: repo, cache: cache);
        await state.bootstrap();
        await cache.saveBranches(state.branches);
        await cache.saveSiteSettings(const SiteSettings());

        final branch = state.branches.first;
        final populated = await state.loadBranchSlotAvailability(
          branch,
          targetDate,
        );
        expect(populated.first.bookedCount, 4);
        expect(cache.readBranches(), isNotNull);
        expect(cache.readSiteSettings(), isNotNull);

        await state.clearLocalCache();

        final afterClear = state.slotAvailabilityFor(branch, targetDate);
        expect(afterClear.first.bookedCount, 0);
        expect(cache.readBranches(), isNull);
        expect(cache.readSiteSettings(), isNull);
      },
    );
  });
}
