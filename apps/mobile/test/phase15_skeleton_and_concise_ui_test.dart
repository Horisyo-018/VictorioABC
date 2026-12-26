import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:victorio_abc_mobile/app.dart';
import 'package:victorio_abc_mobile/core/config/app_strings.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/theme/app_colors.dart';
import 'package:victorio_abc_mobile/core/theme/app_theme.dart';
import 'package:victorio_abc_mobile/core/widgets/ios_motion.dart';
import 'package:victorio_abc_mobile/core/widgets/vabc_skeleton.dart';
import 'package:victorio_abc_mobile/features/appointments/appointments_view.dart';
import 'package:victorio_abc_mobile/features/appointments/book_visit_sheet.dart';
import 'package:victorio_abc_mobile/features/branches/victorio_near_me_sheet.dart';
import 'package:victorio_abc_mobile/features/family/family_profile_switcher_sheet.dart';
import 'package:victorio_abc_mobile/features/home/home_screen.dart';
import 'package:victorio_abc_mobile/features/notifications/notifications_sheet.dart';
import 'package:victorio_abc_mobile/features/profile/profile_screen.dart';
import 'package:victorio_abc_mobile/features/qr_pass/qr_pass_screen.dart';
import 'package:victorio_abc_mobile/features/vaccine_schedule/pep_schedule_view.dart';

Widget _wrapApp(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? VabcTheme.light(),
    home: Scaffold(body: child),
  );
}

BoxDecoration _boxDecorationOf(WidgetTester tester) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byType(VabcSkeletonBox),
      matching: find.byType(Container),
    ),
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  tearDown(() {
    VabcMotion.forceReduceMotion = false;
  });

  group('VabcShimmer', () {
    testWidgets('renders animated sweep gradient in Light Mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapApp(
          const VabcShimmer(
            child: VabcSkeletonBox(width: 120, height: 24),
          ),
          theme: VabcTheme.light(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      final decoration = _boxDecorationOf(tester);
      expect(decoration.gradient, isA<LinearGradient>());
      expect(decoration.color, isNull);
    });

    testWidgets('renders animated sweep gradient in Dark Mode', (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          const VabcShimmer(
            child: VabcSkeletonBox(width: 120, height: 24),
          ),
          theme: VabcTheme.dark(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      final decoration = _boxDecorationOf(tester);
      expect(decoration.gradient, isA<LinearGradient>());
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors.first, VabcColors.darkPalette.surfaceSubtle);
    });

    testWidgets('renders static tinted surface when forceReduceMotion is true',
        (tester) async {
      VabcMotion.forceReduceMotion = true;
      await tester.pumpWidget(
        _wrapApp(
          const VabcShimmer(
            child: VabcSkeletonBox(width: 120, height: 24),
          ),
          theme: VabcTheme.light(),
        ),
      );
      await tester.pumpAndSettle();

      final decoration = _boxDecorationOf(tester);
      expect(decoration.gradient, isNull);
      expect(decoration.color, VabcColors.lightPalette.surfaceSubtle);
    });
  });

  group('VabcAppState skeleton flags', () {
    test('signInDemo keeps isHydratingCloud and isLoadingPatientData false',
        () {
      final state = VabcAppState();
      state.setSkeletonLoadingForTest(patientData: true);
      expect(state.isLoadingPatientData, isTrue);

      state.signInDemo();
      expect(state.isHydratingCloud, isFalse);
      expect(state.isLoadingPatientData, isFalse);
    });
  });

  group('Skeleton loading transitions across all 8 views', () {
    testWidgets('HomeScreen swaps HomeSkeletonView to real content', (
      tester,
    ) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(patientData: true);

      await tester.pumpWidget(_wrapApp(HomeScreen(state: state)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeSkeletonView), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('home-content')), findsNothing);

      state.setSkeletonLoadingForTest(patientData: false);
      await tester.pumpAndSettle();

      expect(find.byType(HomeSkeletonView), findsNothing);
      expect(
          find.byKey(const ValueKey<String>('home-content')), findsOneWidget);
    });

    testWidgets('QrPassScreen swaps QrPassSkeletonView to real content', (
      tester,
    ) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(patientData: true);

      await tester.pumpWidget(_wrapApp(QrPassScreen(state: state)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(QrPassSkeletonView), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('qr-content')), findsNothing);

      state.setSkeletonLoadingForTest(patientData: false);
      await tester.pumpAndSettle();

      expect(find.byType(QrPassSkeletonView), findsNothing);
      expect(find.byKey(const ValueKey<String>('qr-content')), findsOneWidget);
    });

    testWidgets('PepScheduleView swaps PepScheduleSkeletonView to real content',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(patientData: true);

      await tester.pumpWidget(_wrapApp(PepScheduleView(state: state)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(PepScheduleSkeletonView), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pep-content')), findsNothing);

      state.setSkeletonLoadingForTest(patientData: false);
      await tester.pumpAndSettle();

      expect(find.byType(PepScheduleSkeletonView), findsNothing);
      expect(
          find.byKey(const ValueKey<String>('pep-content')), findsOneWidget);
    });

    testWidgets(
        'AppointmentsView swaps AppointmentsSkeletonView to real content',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(patientData: true);

      await tester.pumpWidget(_wrapApp(AppointmentsView(state: state)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(AppointmentsSkeletonView), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('appointments-content')),
          findsNothing);

      state.setSkeletonLoadingForTest(patientData: false);
      await tester.pumpAndSettle();

      expect(find.byType(AppointmentsSkeletonView), findsNothing);
      expect(find.byKey(const ValueKey<String>('appointments-content')),
          findsOneWidget);
    });

    testWidgets(
        'BookVisitSheet swaps BranchListSkeletonView on Step 2 and BookingSlotsSkeletonView on Step 3',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(_wrapApp(BookVisitSheet(state: state)));
      await tester.pumpAndSettle();

      // Advance Step 1 -> Step 2 (Branch selection).
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      state.setSkeletonLoadingForTest(branches: true);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(BranchListSkeletonView), findsOneWidget);

      state.setSkeletonLoadingForTest(branches: false);
      await tester.pumpAndSettle();
      expect(find.byType(BranchListSkeletonView), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('booking-branches-content')),
        findsOneWidget,
      );

      // Advance Step 2 -> Step 3 (Date & time slots).
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      state.setSkeletonLoadingForTest(slots: true);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(BookingSlotsSkeletonView), findsOneWidget);

      state.setSkeletonLoadingForTest(slots: false);
      await tester.pumpAndSettle();
      expect(find.byType(BookingSlotsSkeletonView), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('booking-slots-content')),
        findsOneWidget,
      );
    });

    testWidgets(
        'VictorioNearMeSheet swaps BranchListSkeletonView to real content',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(branches: true);

      await tester.pumpWidget(
        _wrapApp(VictorioNearMeSheet(state: state, allowBooking: true)),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(BranchListSkeletonView), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('near-me-branches-content')),
        findsNothing,
      );

      state.setSkeletonLoadingForTest(branches: false);
      await tester.pumpAndSettle();

      expect(find.byType(BranchListSkeletonView), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('near-me-branches-content')),
        findsOneWidget,
      );
    });

    testWidgets(
        'NotificationsSheet swaps NotificationsSkeletonView to real content',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(patientData: true);

      await tester.pumpWidget(_wrapApp(NotificationsSheet(state: state)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(NotificationsSkeletonView), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('notifications-content')),
        findsNothing,
      );

      state.setSkeletonLoadingForTest(patientData: false);
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsSkeletonView), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('notifications-content')),
        findsOneWidget,
      );
    });

    testWidgets('ProfileScreen swaps ProfileSkeletonView to real content', (
      tester,
    ) async {
      final state = VabcAppState(startAuthenticated: true);
      state.setSkeletonLoadingForTest(patientData: true);

      await tester.pumpWidget(_wrapApp(ProfileScreen(state: state)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(ProfileSkeletonView), findsOneWidget);
      expect(
          find.byKey(const ValueKey<String>('profile-content')), findsNothing);

      state.setSkeletonLoadingForTest(patientData: false);
      await tester.pumpAndSettle();

      expect(find.byType(ProfileSkeletonView), findsNothing);
      expect(find.byKey(const ValueKey<String>('profile-content')),
          findsOneWidget);
    });
  });

  group('Concise UI & 375x812 Viewport Checks', () {
    testWidgets(
        'BookVisitSheet shows 2x2 procedures grid, single Auto-book toggle, collapsed + Add note, and 3 bring pills',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(_wrapApp(BookVisitSheet(state: state)));
      await tester.pumpAndSettle();

      // Step 1: 2x2 procedures grid (all 4 procedure cards visible)
      expect(find.text('Follow-Up Shot'), findsOneWidget);
      expect(find.text('New Bite Check'), findsOneWidget);
      expect(find.text('PrEP Vaccine'), findsOneWidget);
      expect(find.text('Tetanus Shot'), findsOneWidget);

      // Select New Bite Check so Step 4 shows Auto-book PEP toggle
      await tester.tap(find.text('New Bite Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Single (non-duplicated) Auto-book toggle
      expect(find.text('Auto-book Days 3, 7, 28'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);

      // Collapsed + Add note toggle expands on tap
      expect(find.text('+ Add note'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('+ Add note'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);

      // 3 bring pills
      expect(find.text('QR Pass'), findsOneWidget);
      expect(find.text('Valid ID'), findsOneWidget);
      expect(find.text('Old Card'), findsOneWidget);
    });

    testWidgets(
        'FamilyProfileSwitcherSheet renders each dependent once (no duplicate ListTile) + Add tile',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(
        _wrapApp(FamilyProfileSwitcherSheet(state: state)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsNothing);
      expect(find.text('Lucas Santos'), findsOneWidget);
      expect(find.text('+ Add'), findsOneWidget);
    });

    testWidgets(
        'VictorioNearMeSheet branch cards have no duplicate Directions button and expandable Details',
        (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(
        _wrapApp(VictorioNearMeSheet(state: state, allowBooking: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Directions'), findsNothing);
      expect(find.text('Details'), findsWidgets);

      final sheetList = find
          .descendant(
            of: find.byType(VictorioNearMeSheet),
            matching: find.byType(ListView),
          )
          .first;
      await tester.drag(sheetList, const Offset(0, -180));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Details').first);
      await tester.pumpAndSettle();
      expect(find.text('Hide details'), findsOneWidget);
    });

    testWidgets(
        'FirstAidGuideSheet shows 3 visual steps and expandable Cat I-III chips',
        (tester) async {
      final s = VabcStrings.ofLanguage(AppLanguage.en);
      await tester.pumpWidget(
        _wrapApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showFirstAidGuideSheet(context),
              child: const Text('Open First Aid'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open First Aid'));
      await tester.pumpAndSettle();

      expect(find.text(s.firstAidStep1Title), findsOneWidget);
      expect(find.text(s.firstAidStep2Title), findsOneWidget);
      expect(find.text(s.firstAidStep3Title), findsOneWidget);

      expect(find.text('Cat I · Wash'), findsOneWidget);
      expect(find.text('Cat II · Vaccine'), findsOneWidget);
      expect(find.text('Cat III · Vaccine + RIG'), findsOneWidget);

      expect(find.text(s.dohSummary(DohCategory.cat1)), findsNothing);
      await tester.tap(find.text('Cat I · Wash'));
      await tester.pumpAndSettle();
      expect(find.text(s.dohSummary(DohCategory.cat1)), findsOneWidget);
    });

    for (final scale in <double>[1.0, 1.3]) {
      testWidgets(
          '375x812 viewport renders Home, QR Pass, Visits, Profile, and Booking without RenderFlex overflow at ${scale}x text scale',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(375, 812));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = VabcAppState(startAuthenticated: true);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(375, 812),
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: VictorioAbcApp(state: state, skipLaunchSplash: true),
          ),
        );
        await tester.pumpAndSettle();

        // QR Pass tab
        await tester.tap(find.text('QR Pass'));
        await tester.pumpAndSettle();

        // Visits tab
        await tester.tap(find.text('Visits'));
        await tester.pumpAndSettle();

        // Profile tab
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();

        // Booking sheet
        await tester.tap(find.text('Book').last);
        await tester.pumpAndSettle();
      });
    }
  });
}
