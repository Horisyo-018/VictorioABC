import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/services/supabase_repository.dart';

User _makeUser({
  required String id,
  Map<String, dynamic> appMetadata = const <String, dynamic>{},
  Map<String, dynamic> userMetadata = const <String, dynamic>{},
}) {
  return User(
    id: id,
    appMetadata: appMetadata,
    userMetadata: userMetadata,
    aud: 'authenticated',
    createdAt: '2026-12-25T00:00:00Z',
  );
}

class _StaffBlockedFakeRepo implements SupabaseRepository {
  _StaffBlockedFakeRepo(this.fakeUser);

  final User fakeUser;
  int signOutCalls = 0;

  @override
  User? get currentUser => fakeUser;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream<AuthState>.empty();

  @override
  Future<List<ClinicBranch>?> fetchActiveBranches() async => null;

  @override
  Future<SiteSettings?> fetchSiteSettings() async => null;

  @override
  Future<PatientCloudBundle> loadPatientBundle({
    required String userId,
    required List<ClinicBranch> branches,
  }) async {
    throw const StaffAccountBlockedException();
  }

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('F-79: Patient QR PHI minimization', () {
    test(
        'scannableMedicalQrPayload emits opaque V2 token without raw PHI while preserving in-app summaries',
        () {
      final state = VabcAppState(startAuthenticated: true);
      final med = state.activeMedicalInfo;
      final payload = state.scannableMedicalQrPayload;

      expect(payload, startsWith('VABC|V2|UID:'));
      expect(
        payload,
        'VABC|V2|UID:${state.activeProfileUid}|BRANCH:${state.patient.homeBranchCode}',
      );

      // Zero raw PHI in the scannable QR string
      expect(payload, isNot(contains(state.activeProfileName)));
      expect(payload, isNot(contains(med.bloodType)));
      expect(payload, isNot(contains(med.allergiesDisplay)));
      expect(payload, isNot(contains(med.conditionsDisplay)));
      expect(payload, isNot(contains(med.emergencyContactPhone)));
      expect(payload, isNot(contains('NAME:')));
      expect(payload, isNot(contains('BLOOD:')));
      expect(payload, isNot(contains('ALLERGY:')));
      expect(payload, isNot(contains('COND:')));
      expect(payload, isNot(contains('ICE:')));

      // Authenticated in-app views remain populated
      expect(
        state.scannableMedicalSummary['Full Name'],
        contains(state.activeProfileName),
      );
      expect(state.qrSummaryFields['Drug Allergies'], med.allergiesDisplay);
    });
  });

  group('F-26: Mobile OAuth staff role exclusion', () {
    const staffRoles = <String>['admin', 'doctor', 'nurse', 'franchise'];

    test('blocks admin, doctor, nurse, franchise and allows patient', () async {
      final repo = SupabaseRepository(
        SupabaseClient('https://example.supabase.co', 'anon-key'),
      );

      for (final role in staffRoles) {
        final staffUser = _makeUser(
          id: 'staff-$role',
          appMetadata: <String, dynamic>{'role': role},
          // Spoofed userMetadata must NEVER bypass appMetadata/profiles role checks
          userMetadata: const <String, dynamic>{'role': 'patient'},
        );
        expect(
          await repo.isPatientRole(staffUser),
          isFalse,
          reason: 'Expected $role in appMetadata to be blocked',
        );
        expect(
          SupabaseRepository.isAllowedPatientRoleValues(profileRole: role),
          isFalse,
          reason: 'Expected $role in profiles.role to be blocked',
        );
      }

      expect(
        SupabaseRepository.isAllowedPatientRoleValues(
          appMetadataRole: 'patient',
          profileRole: 'patient',
        ),
        isTrue,
      );
      expect(
        SupabaseRepository.isAllowedPatientRoleValues(
          appMetadataRole: null,
          profileRole: 'patient',
        ),
        isTrue,
      );
    });

    test(
        'VabcAppState signs out cleanly and sets lastAuthError on StaffAccountBlockedException',
        () async {
      final repo = _StaffBlockedFakeRepo(
        _makeUser(
          id: 'staff-oauth-1',
          appMetadata: const <String, dynamic>{'role': 'doctor'},
        ),
      );
      final state = VabcAppState(repository: repo);

      await state.bootstrap();

      expect(state.isAuthenticated, isFalse);
      expect(repo.signOutCalls, 1);
      expect(state.lastAuthError, isNotNull);
      expect(state.lastAuthError, contains('Clinic Staff'));
    });
  });
}
