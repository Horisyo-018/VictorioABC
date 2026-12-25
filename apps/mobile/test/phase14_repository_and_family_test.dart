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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SupabaseRepository role-guard & model parsing edge cases', () {
    test('isAllowedPatientRoleValues excludes staff/unknown roles and accepts patient', () {
      for (final staff in <String>[
        'admin',
        'doctor',
        'nurse',
        'franchise',
        ' Admin ',
        'NURSE',
        'staff',
      ]) {
        expect(
          SupabaseRepository.isAllowedPatientRoleValues(appMetadataRole: staff),
          isFalse,
          reason: 'Expected appMetadataRole="$staff" to be blocked',
        );
        expect(
          SupabaseRepository.isAllowedPatientRoleValues(profileRole: staff),
          isFalse,
          reason: 'Expected profileRole="$staff" to be blocked',
        );
      }

      expect(
        SupabaseRepository.isAllowedPatientRoleValues(
          appMetadataRole: ' patient ',
          profileRole: 'PATIENT',
        ),
        isTrue,
      );
      expect(
        SupabaseRepository.isAllowedPatientRoleValues(
          appMetadataRole: null,
          profileRole: '',
        ),
        isTrue,
      );
    });

    test('isPatientRole ignores spoofed userMetadata role when appMetadata is staff', () async {
      final repo = SupabaseRepository(
        SupabaseClient('https://example.supabase.co', 'anon-key'),
      );

      final spoofedStaff = _makeUser(
        id: 'staff-spoof-1',
        appMetadata: const <String, dynamic>{'role': 'nurse'},
        userMetadata: const <String, dynamic>{'role': 'patient'},
      );
      expect(await repo.isPatientRole(spoofedStaff), isFalse);
    });

    test('FamilyDependent.fromSupabase handles complete and minimal rows', () {
      final full = FamilyDependent.fromSupabase(const <String, dynamic>{
        'id': 'dep-1',
        'guardian_user_id': 'user-1',
        'primary_patient_id': 'pat-1',
        'dependent_uid': 'VABC-DEP-001',
        'full_name': 'Mateo Santos',
        'relationship': 'Son',
        'date_of_birth': '2018-05-12',
        'age_years': 8,
        'sex': 'Male',
        'weight_kg': 26,
        'blood_type': 'O+',
        'allergies': <String>['Penicillin'],
        'other_allergies_notes': 'Dust',
        'conditions': <String>['Asthma'],
        'current_medications': 'Salbutamol',
        'has_prior_rabies_vaccine': true,
        'last_tetanus_shot': '2024',
        'avatar_color': '#0EA5E9',
      });

      expect(full.id, 'dep-1');
      expect(full.dependentUid, 'VABC-DEP-001');
      expect(full.fullName, 'Mateo Santos');
      expect(full.weightKg, 26.0);
      expect(full.allergiesDisplay, 'Penicillin, Dust');
      expect(full.hasPriorRabiesVaccine, isTrue);

      final minimal = FamilyDependent.fromSupabase(const <String, dynamic>{});
      expect(minimal.id, '');
      expect(minimal.relationship, 'Child');
      expect(minimal.sex, 'Male');
      expect(minimal.ageYears, 0);
      expect(minimal.weightKg, 0.0);
      expect(minimal.allergiesDisplay, 'None known');
      expect(minimal.currentMedications, 'None');
      expect(minimal.hasPriorRabiesVaccine, isFalse);
    });

    test('PepDose.fromSupabase resolves statuses, branch lookup, and defaults', () {
      final branches = <ClinicBranch>[
        ClinicBranch.fromSupabase(const <String, dynamic>{
          'id': 'br-1',
          'branch_code': 'BLW',
          'name': 'Baliwag Main',
        }),
      ];

      final completed = PepDose.fromSupabase(
        const <String, dynamic>{
          'dose_number': 1,
          'dose_day': 0,
          'status': 'scheduled',
          'administered_at': '2026-12-20T09:00:00Z',
          'branch_id': 'br-1',
        },
        branches: branches,
      );
      expect(completed.status, PepDoseStatus.completed);
      expect(completed.branchCode, 'BLW');
      expect(completed.branchName, 'Baliwag Main');

      final pastDue = PepDose.fromSupabase(
        <String, dynamic>{
          'dose_day': 3,
          'status': 'scheduled',
          'scheduled_date':
              DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        },
        fallbackDoseNumber: 2,
      );
      expect(pastDue.doseNumber, 2);
      expect(pastDue.dayLabel, 'Day 3');
      expect(pastDue.status, PepDoseStatus.overdue);

      final futureDose = PepDose.fromSupabase(
        <String, dynamic>{
          'dose_day': 7,
          'status': 'scheduled',
          'scheduled_date':
              DateTime.now().add(const Duration(days: 5)).toIso8601String(),
        },
        fallbackDoseNumber: 3,
      );
      expect(futureDose.status, PepDoseStatus.upcoming);
    });

    test('SlotAvailability, SiteSettings, and SiteFaq handle missing/null fields safely', () {
      final slot = SlotAvailability.fromRpcJson(const <String, dynamic>{
        'slot_label': '09:00 AM',
        'booked_count': 2,
        'total_capacity': 5,
      });
      expect(slot.slotLabel, '09:00 AM');
      expect(slot.remainingSeats, 3);
      expect(slot.isAvailable, isTrue);

      final settings = SiteSettings.fromJson(null);
      expect(settings.emergencyHotline, isNotEmpty);

      final faq = SiteFaq.fromJson(const <String, dynamic>{
        'id': 'faq-1',
        'question': 'Open on Sundays?',
        'answer': 'Yes, 8 AM to 5 PM.',
      });
      expect(faq.id, 'faq-1');
      expect(faq.question, 'Open on Sundays?');
    });
  });

  group('Phase 6-10 Family Profile Flows in VabcAppState', () {
    FamilyDependent makeDep(int index) => FamilyDependent(
          id: '',
          dependentUid: '',
          fullName: 'Dependent $index',
          relationship: 'Child',
          ageYears: 5 + index,
          sex: index.isEven ? 'Female' : 'Male',
          weightKg: 18.0 + index,
          bloodType: 'A+',
          allergies: index == 1 ? const <String>['Sulfa'] : const <String>[],
        );

    test('enforces 5-dependent cap and rejects the 6th dependent', () async {
      final state = VabcAppState(startAuthenticated: true);

      // Fill up to maxDependents (5)
      var nextIdx = 1;
      while (state.dependents.length < VabcAppState.maxDependents) {
        final added = await state.addDependent(makeDep(nextIdx++));
        expect(added, isTrue);
      }

      expect(state.dependents.length, VabcAppState.maxDependents);

      // 6th dependent must be rejected
      final rejected = await state.addDependent(makeDep(99));
      expect(rejected, isFalse);
      expect(state.dependents.length, VabcAppState.maxDependents);
    });

    test('switching active profile updates identity, QR payload, and both summary getters', () async {
      final state = VabcAppState(startAuthenticated: true);
      final primaryName = state.activeProfileName;
      final primaryUid = state.activeProfileUid;

      await state.addDependent(
        const FamilyDependent(
          id: 'dep-switch-1',
          dependentUid: 'VABC-DEP-SWITCH-1',
          fullName: 'Lia Mendoza',
          relationship: 'Daughter',
          ageYears: 7,
          sex: 'Female',
          weightKg: 22.5,
          bloodType: 'B+',
          allergies: <String>['Amoxicillin'],
        ),
      );

      state.selectActiveProfile('dep-switch-1');

      expect(state.activeDependentId, 'dep-switch-1');
      expect(state.activeProfileName, 'Lia Mendoza');
      expect(state.activeProfileUid, 'VABC-DEP-SWITCH-1');
      expect(
        state.scannableMedicalQrPayload,
        'VABC|V2|UID:VABC-DEP-SWITCH-1|BRANCH:${state.patient.homeBranchCode}',
      );

      final summary = state.scannableMedicalSummary;
      expect(summary['Patient UID'], 'VABC-DEP-SWITCH-1');
      expect(summary['Full Name'], 'Lia Mendoza (7y, Female)');
      expect(summary['Weight'], '22.5 kg');
      expect(summary['Blood Type'], 'B+');
      expect(summary['Known Allergies'], 'Amoxicillin');

      final qrFields = state.qrSummaryFields;
      expect(qrFields['Patient UID'], 'VABC-DEP-SWITCH-1');
      expect(qrFields['Name'], 'Lia Mendoza (7y, Female)');
      expect(qrFields['Weight & Blood'], '22.5 kg · Blood B+');
      expect(qrFields['Drug Allergies'], 'Amoxicillin');

      // Switch back to primary patient
      state.selectActiveProfile(null);
      expect(state.activeDependentId, isNull);
      expect(state.activeProfileName, primaryName);
      expect(state.activeProfileUid, primaryUid);
      expect(
        state.scannableMedicalQrPayload,
        'VABC|V2|UID:$primaryUid|BRANCH:${state.patient.homeBranchCode}',
      );
    });

    test('editing dependent details updates active summaries and deleting resets active profile to primary', () async {
      final state = VabcAppState(startAuthenticated: true);
      final primaryName = state.activeProfileName;
      final primaryUid = state.activeProfileUid;

      await state.addDependent(
        const FamilyDependent(
          id: 'dep-edit-1',
          dependentUid: 'VABC-DEP-EDIT-1',
          fullName: 'Noah Cruz',
          relationship: 'Son',
          ageYears: 6,
          sex: 'Male',
          weightKg: 20.0,
          bloodType: 'O+',
        ),
      );
      state.selectActiveProfile('dep-edit-1');
      expect(state.activeProfileName, 'Noah Cruz');

      final existing = state.activeDependent!;
      await state.updateDependent(
        existing.copyWith(
          fullName: 'Noah Cruz Jr.',
          weightKg: 21.5,
          allergies: const <String>['Latex'],
        ),
      );

      expect(state.activeProfileName, 'Noah Cruz Jr.');
      expect(state.scannableMedicalSummary['Full Name'], 'Noah Cruz Jr. (6y, Male)');
      expect(state.scannableMedicalSummary['Weight'], '21.5 kg');
      expect(state.qrSummaryFields['Drug Allergies'], 'Latex');

      // Deleting active dependent must safely reset to primary patient
      await state.removeDependent('dep-edit-1');
      expect(state.dependents.any((d) => d.id == 'dep-edit-1'), isFalse);
      expect(state.activeDependentId, isNull);
      expect(state.activeProfileName, primaryName);
      expect(state.activeProfileUid, primaryUid);
    });
  });
}
