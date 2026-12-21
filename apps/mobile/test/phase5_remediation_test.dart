import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_logger.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/services/local_cache_service.dart';
import 'package:victorio_abc_mobile/core/services/supabase_repository.dart';

/// Minimal fake repository using noSuchMethod for isolated unit tests.
class _MockSupabaseRepo implements SupabaseRepository {
  _MockSupabaseRepo();

  final String _userId = 'user-live-1';
  final List<String> updatedTables = <String>[];
  bool signOutCalled = false;

  @override
  Future<bool> updatePreferredBranch({
    required String userId,
    required String branchId,
  }) async {
    updatedTables.add('patients');
    return true;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }

  @override
  Future<AuthOperationResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    return AuthOperationResult(userId: _userId);
  }

  @override
  Future<PatientCloudBundle> loadPatientBundle({
    required String userId,
    required List<ClinicBranch> branches,
  }) async {
    return const PatientCloudBundle(
      profile: PatientProfile(
        patientUid: 'VABC-LIVE-1',
        fullName: 'Juan Dela Cruz',
        phone: '+63 917 000 0001',
        email: 'juan@example.ph',
        barangay: 'Poblacion',
        municipality: 'Baliwag',
        homeBranchCode: 'VABC-BLW',
        homeBranchName: 'Baliwag',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LocalCacheService migrates legacy plaintext PHI to encrypted store and wipes plaintext', () async {
    final patient = const PatientProfile(
      patientUid: 'VABC-2026-00999',
      fullName: 'Ana Reyes',
      phone: '+63 917 111 2222',
      email: 'ana@example.ph',
      barangay: 'San Jose',
      municipality: 'Baliwag, Bulacan',
      homeBranchCode: 'VABC-BLW',
      homeBranchName: 'Baliwag',
    );
    SharedPreferences.setMockInitialValues(<String, Object>{
      'vabc_patient_cache': jsonEncode(patient.toJson()),
      'vabc_biometric_lock': 'true',
    });
    final prefs = await SharedPreferences.getInstance();
    final secureStore = MemorySecureKeyValueStore();

    final cache = await LocalCacheService.createSafe(
      prefs: prefs,
      secureStore: secureStore,
    );
    expect(cache, isNotNull);

    // Plaintext keys removed from SharedPreferences
    expect(prefs.containsKey('vabc_patient_cache'), isFalse);
    expect(prefs.containsKey('vabc_biometric_lock'), isFalse);

    // Encrypted store holds migrated values
    expect(secureStore.snapshot['vabc_patient_cache'], isNotEmpty);
    expect(secureStore.snapshot['vabc_biometric_lock'], 'true');
    expect(cache!.readPatient()?.fullName, 'Ana Reyes');
    expect(cache.readBiometricLock(), isTrue);

    await cache.clearPatientData();
    expect(cache.readPatient(), isNull);
    expect(cache.readBiometricLock(), isNull);
    expect(secureStore.snapshot.isEmpty, isTrue);
  });

  test('VabcAppState starts blank when unauthenticated and wipes PHI on signOut', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final secureStore = MemorySecureKeyValueStore();
    final cache = await LocalCacheService.createSafe(
      prefs: prefs,
      secureStore: secureStore,
    );

    final state = VabcAppState(cache: cache);
    expect(state.isAuthenticated, isFalse);
    expect(state.patient.fullName, isEmpty);
    expect(state.pepDoses, isEmpty);
    expect(state.appointments, isEmpty);

    state.signInDemo();
    expect(state.isAuthenticated, isTrue);
    expect(state.patient.fullName, 'Maria Santos');
    expect(state.pepDoses, isNotEmpty);

    await cache!.savePatient(state.patient);
    await cache.saveBiometricLock(true);
    expect(secureStore.snapshot.isNotEmpty, isTrue);

    await state.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(state.isAuthenticated, isFalse);
    expect(state.patient.fullName, isEmpty);
    expect(state.pepDoses, isEmpty);
    expect(state.appointments, isEmpty);
    expect(state.notifications, isEmpty);
    expect(state.biometricLockDemo, isFalse);
    expect(cache.readPatient(), isNull);
    expect(cache.readBiometricLock(), isNull);
    expect(secureStore.snapshot.isEmpty, isTrue);
  });

  test('deleteAccount fails closed when live user is offline', () async {
    final repo = _MockSupabaseRepo();
    final state = VabcAppState(repository: repo);

    final err = await state.signInWithEmail(
      email: 'juan@example.ph',
      password: 'password123',
    );
    expect(err, isNull);
    expect(state.isAuthenticated, isTrue);

    state.toggleOfflineMode();
    expect(state.isOfflineMode, isTrue);

    final deleted = await state.deleteAccount();
    expect(deleted, isFalse);
    expect(state.lastDeleteError, contains('Internet connection required'));
    expect(state.isAuthenticated, isTrue);
    expect(state.patient.fullName, 'Juan Dela Cruz');
  });

  test('setHomeBranch calls updatePreferredBranch on patients only', () async {
    final repo = _MockSupabaseRepo();
    final state = VabcAppState(repository: repo);
    await state.signInWithEmail(
      email: 'juan@example.ph',
      password: 'password123',
    );

    final targetBranch = state.branches.firstWhere((b) => b.code == 'VABC-STM');
    state.setHomeBranch(targetBranch);

    expect(repo.updatedTables, <String>['patients']);
    expect(repo.updatedTables.contains('profiles'), isFalse);
  });

  test('AppLogger.capture redacts email, phone, and JWT tokens', () {
    final captured = <String>[];
    AppLogger.sink = (tag, msg, _) => captured.add('$tag:$msg');
    addTearDown(() => AppLogger.sink = null);

    AppLogger.capture(
      Exception(
        'Failed for maria.santos@example.ph +639175550148 token eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig',
      ),
      StackTrace.current,
      tag: 'TestTag',
    );

    expect(captured, hasLength(1));
    expect(captured.first, contains('[REDACTED_EMAIL]'));
    expect(captured.first, contains('[REDACTED_PHONE]'));
    expect(captured.first, contains('[REDACTED_JWT]'));
    expect(captured.first, isNot(contains('maria.santos@example.ph')));
  });
}
