import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:victorio_abc_mobile/app.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/services/supabase_repository.dart';
import 'package:victorio_abc_mobile/core/widgets/victorio_home_logo.dart';
import 'package:victorio_abc_mobile/features/auth/auth_screen.dart';
import 'package:victorio_abc_mobile/features/home/home_screen.dart';
import 'package:victorio_abc_mobile/features/qr_pass/qr_pass_screen.dart';

class _SlowBootstrapRepo implements SupabaseRepository {
  _SlowBootstrapRepo(this._gate);

  final Completer<void> _gate;

  @override
  User? get currentUser => null;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream<AuthState>.empty();

  @override
  Future<List<ClinicBranch>?> fetchActiveBranches() async {
    await _gate.future;
    return null;
  }

  @override
  Future<SiteSettings?> fetchSiteSettings() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets('VictorioHomeLogo renders universal victorio_abc_logo.png',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: VictorioHomeLogo(size: 64))),
      ),
    );
    final img = tester.widget<Image>(find.byType(Image));
    final asset = img.image as AssetImage;
    expect(asset.assetName, 'assets/images/victorio_abc_logo.png');
  });

  testWidgets(
      '_AppLaunchSplash waits for 1850ms AND isBootstrapping == false before AuthScreen',
      (tester) async {
    final gate = Completer<void>();
    final state = VabcAppState(repository: _SlowBootstrapRepo(gate));
    unawaited(state.bootstrap());

    await tester.pumpWidget(VictorioAbcApp(state: state));
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.byKey(const ValueKey<String>('app-launch-splash')),
      findsOneWidget,
    );
    expect(find.text('Victorio Animal Bite Center'), findsOneWidget);
    expect(find.byType(VictorioHomeLogo), findsOneWidget);

    // Advance past 1850ms while bootstrap is still pending -> splash stays visible
    await tester.pump(const Duration(milliseconds: 1500));
    expect(state.isBootstrapping, isTrue);
    expect(
      find.byKey(const ValueKey<String>('app-launch-splash')),
      findsOneWidget,
    );

    // Complete bootstrap -> transitions to AuthScreen
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets(
      'Apple/Google incomplete profile triggers Home reminder banner until completeProfileSetup',
      (tester) async {
    final state = VabcAppState();
    state.signInWithAppleDemo(
      isSignUp: true,
      fullName: 'Sofia Mendoza',
      hideMyEmail: true,
    );

    expect(state.isAuthenticated, isTrue);
    expect(state.patient.authProvider, 'apple');
    expect(state.patient.email, 'privaterelay@privaterelay.appleid.com');
    expect(state.isProfileIncomplete, isTrue);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: HomeScreen(state: state))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Complete your patient profile'), findsOneWidget);

    await state.completeProfileSetup(
      fullName: 'Sofia Mendoza',
      phone: '+63 917 555 0190',
      municipality: 'Baliwag, Bulacan',
      dateOfBirth: 'Jan 10, 1995',
      sex: 'Female',
      emergencyContactName: 'Marco Mendoza',
      emergencyContactPhone: '+63 917 555 0191',
      firstDependent: const FamilyDependent(
        id: '',
        dependentUid: '',
        fullName: 'Mateo Mendoza',
        relationship: 'Child',
        ageYears: 6,
      ),
    );

    expect(state.isProfileIncomplete, isFalse);
    expect(state.dependents.length, 1);
    expect(state.dependents.first.fullName, 'Mateo Mendoza');

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: HomeScreen(state: state))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Complete your patient profile'), findsNothing);
  });

  test('Family dependents enforce max 5 cap and wipe cleanly on signOut',
      () async {
    final state = VabcAppState(startAuthenticated: true);
    // Demo fixture starts with 1 dependent (Lucas Santos)
    expect(state.dependents.length, 1);
    expect(state.dependents.first.fullName, 'Lucas Santos');

    for (var i = 2; i <= 5; i++) {
      final ok = await state.addDependent(
        FamilyDependent(
          id: '',
          dependentUid: '',
          fullName: 'Child $i',
          relationship: 'Child',
          ageYears: i + 2,
        ),
      );
      expect(ok, isTrue);
    }
    expect(state.dependents.length, 5);

    // 6th dependent must be rejected
    final sixth = await state.addDependent(
      const FamilyDependent(
        id: '',
        dependentUid: '',
        fullName: 'Child 6',
        relationship: 'Child',
        ageYears: 9,
      ),
    );
    expect(sixth, isFalse);
    expect(state.dependents.length, 5);

    // Switching active profile updates QR payload and active identity
    final lucas = state.dependents.first;
    state.selectActiveProfile(lucas.id);
    expect(state.activeProfileName, 'Lucas Santos');
    expect(state.activeProfileUid, lucas.dependentUid);
    expect(
      state.scannableMedicalQrPayload,
      'VABC|V2|UID:${lucas.dependentUid}|BRANCH:${state.patient.homeBranchCode}',
    );
    expect(state.scannableMedicalQrPayload, isNot(contains('Lucas Santos')));

    await state.signOut();
    expect(state.dependents, isEmpty);
    expect(state.activeDependentId, isNull);
  });

  testWidgets('QrPassScreen displays Child / Dependent Pass badge when switched',
      (tester) async {
    final state = VabcAppState(startAuthenticated: true);
    state.selectActiveProfile(state.dependents.first.id);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: QrPassScreen(state: state))),
    );
    expect(find.text('Lucas Santos'), findsOneWidget);
    expect(find.textContaining('Child / Dependent Pass'), findsOneWidget);
  });
}
