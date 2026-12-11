import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:victorio_abc_mobile/app.dart';
import 'package:victorio_abc_mobile/core/config/app_strings.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/theme/app_colors.dart';
import 'package:victorio_abc_mobile/core/widgets/clinical_tag.dart';
import 'package:victorio_abc_mobile/core/widgets/qr_pass_matrix.dart';
import 'package:victorio_abc_mobile/core/widgets/victorio_logo.dart';
import 'package:victorio_abc_mobile/features/appointments/book_visit_sheet.dart';
import 'package:victorio_abc_mobile/features/branches/victorio_near_me_sheet.dart';
import 'package:victorio_abc_mobile/features/profile/medical_profile_editor_screen.dart';
import 'package:victorio_abc_mobile/features/profile/profile_screen.dart';
import 'package:victorio_abc_mobile/features/settings/settings_screen.dart';
import 'package:victorio_abc_mobile/features/wound_triage/wound_check_screen.dart';

/// Scrolls a scrollable view in controlled steps until [target]'s center sits
/// clearly between frosted top/bottom bars, then taps it.
Future<void> _scrollToSafeBandAndTap(
  WidgetTester tester,
  Finder target,
  Finder scrollable, {
  bool scrollDown = true,
}) async {
  final dyDelta = scrollDown ? -160.0 : 160.0;
  for (var i = 0; i < 48; i++) {
    if (tester.any(target)) {
      final center = tester.getCenter(target);
      if (center.dy >= 96 && center.dy <= 460) {
        await tester.tap(target);
        await tester.pumpAndSettle();
        return;
      }
      if (center.dy < 96) {
        await tester.drag(scrollable, const Offset(0, 120));
        await tester.pumpAndSettle();
        continue;
      }
      await tester.drag(scrollable, const Offset(0, -120));
      await tester.pumpAndSettle();
      continue;
    }
    await tester.drag(scrollable, Offset(0, dyDelta));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'welcome screen centers logo without Patient Portal copy, places Urgent Care above Sign Up/In, and supports top-right Preview & Google Sign In demo',
    (tester) async {
      final state = VabcAppState();
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(VictorioLogo), findsOneWidget);
      expect(find.textContaining('Patient Portal'), findsNothing);
      expect(find.text('Preview'), findsOneWidget);
      expect(find.text('Need Urgent Care Right Now?'), findsOneWidget);
      expect(find.text('10 Open'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.textContaining('Privacy Policy'), findsNothing);

      // Urgent Care card sits above Sign Up and Sign In buttons
      final urgentTop =
          tester.getTopLeft(find.text('Need Urgent Care Right Now?')).dy;
      final signUpTop = tester.getTopLeft(find.text('Sign Up')).dy;
      final signInTop = tester.getTopLeft(find.text('Sign In')).dy;
      expect(urgentTop, lessThan(signUpTop));
      expect(signUpTop, lessThan(signInTop));

      // Guest Near Me & First-Aid Guide both work from Urgent Care dock before login
      final nearMeBtn = find.text('Victorio Near Me');
      await tester.ensureVisible(nearMeBtn);
      await tester.pumpAndSettle();
      await tester.tap(nearMeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Closest Clinics'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      final firstAidBtn = find.text('First-Aid Guide (Guest)');
      await tester.ensureVisible(firstAidBtn);
      await tester.pumpAndSettle();
      await tester.tap(firstAidBtn);
      await tester.pumpAndSettle();
      expect(find.text('DOH Exposure & First-Aid Guide'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Open Sign In view -> verify Google demo button & no Privacy Policy clutter
      await tester.ensureVisible(find.text('Sign In'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google (Demo)'), findsOneWidget);
      expect(find.textContaining('Privacy Policy'), findsNothing);

      await tester.ensureVisible(find.text('Continue with Google (Demo)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google (Demo)'));
      await tester.pumpAndSettle();

      expect(state.isAuthenticated, isTrue);
      expect(find.text('Home'), findsOneWidget);

      // Sign out and verify discreet top-right Preview button on Welcome
      state.signOut();
      await tester.pumpAndSettle();
      expect(find.text('Preview'), findsOneWidget);
      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();
      expect(state.isAuthenticated, isTrue);
    },
  );

  testWidgets(
    'progressive 3-step Sign Up shows progress bar, Google demo prefill, unchecked clickwrap & preserves summary on in-app legal preview',
    (tester) async {
      final state = VabcAppState();
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sign Up'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      // Step 1 of 3
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Sign up with Google (Demo)'), findsOneWidget);

      // Google demo sign-up prefills & advances directly to Step 2
      await tester.tap(find.text('Sign up with Google (Demo)'));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 3'), findsOneWidget);

      // Step back to Step 1 and verify manual entry & validation
      await tester.tap(find.text('Previous'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Full Name'),
        'Juan Dela Cruz',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Mobile Number'),
        '+63 917 123 4567',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Step 2 of 3 -> Continue to Step 3 of 3
      expect(find.text('Step 2 of 3'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(find.text('Juan Dela Cruz'), findsOneWidget);

      // All 3 checkboxes start unchecked
      final checkboxes =
          tester.widgetList<Checkbox>(find.byType(Checkbox)).toList();
      expect(checkboxes.length, 3);
      for (final box in checkboxes) {
        expect(box.value, isFalse);
      }

      // Open in-app Privacy Policy sheet & close without wiping typed info
      final policyLink = find.text('Privacy Policy (RA 10173)');
      await tester.ensureVisible(policyLink);
      await tester.pumpAndSettle();
      await tester.tap(policyLink);
      await tester.pumpAndSettle();
      expect(
        find.text('Philippine Data Privacy Act of 2012 (RA 10173)'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Juan Dela Cruz'), findsOneWidget);

      // Validation blocks submit until legal & age boxes are checked
      final submitBtn = find.text('Create Account & Generate QR');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Please accept the Terms of Service and Privacy Policy (RA 10173).',
        ),
        findsOneWidget,
      );

      final agreeBox = find.textContaining('I agree to the Victorio ABC Terms');
      await tester.ensureVisible(agreeBox);
      await tester.pumpAndSettle();
      await tester.tap(agreeBox);
      await tester.pumpAndSettle();

      final ageBox = find.textContaining('I confirm I am 18+');
      await tester.ensureVisible(ageBox);
      await tester.pumpAndSettle();
      await tester.tap(ageBox);
      await tester.pumpAndSettle();

      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(state.isAuthenticated, isTrue);
      expect(state.acceptedPolicyVersion, 'v2026.1');
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    },
  );

  testWidgets(
    'center circular Wound Check opens Camera-first in Category II/III mode, supports Just-in-Time camera permission, and switches to Category I',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Wound Check'));
      await tester.pumpAndSettle();

      // Category II / III is active first, showing the Camera Viewfinder and clean History row.
      expect(find.text('Category II / III'), findsOneWidget);
      expect(find.text('Category I'), findsOneWidget);
      expect(find.text('Camera Viewfinder Preview'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('History (2)'), findsNothing);

      final woundScrollable = find
          .descendant(
            of: find.byType(WoundCheckScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      final captureBtn = find.bySemanticsLabel('Capture & Preview');
      expect(captureBtn, findsOneWidget);
      await _scrollToSafeBandAndTap(tester, captureBtn, woundScrollable);

      expect(find.text('Allow Camera Access'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      final attachBtn = find.text('Attach to QR Pass & Book Visit');
      await tester.scrollUntilVisible(
        attachBtn,
        140,
        scrollable: woundScrollable,
      );
      await tester.pumpAndSettle();
      expect(attachBtn, findsOneWidget);

      // Switch to Category I mode (pinned above scroll) -> shows intact-skin questions and submits calmly
      await tester.tap(find.text('Category I'));
      await tester.pumpAndSettle();

      final cat1Scrollable = find
          .descendant(
            of: find.byType(WoundCheckScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final cat1Btn = find.text(
        'Submit Category I Assessment (No Photo Needed)',
      );
      await _scrollToSafeBandAndTap(tester, cat1Btn, cat1Scrollable);

      // Peak-End calm confirmation sheet appears for Category I
      expect(find.text('Low-Risk Check Logged'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Profile hub opens Medical Profile Editor cleanly, supports medical QR scan, cardless grey legal footer, and in-app Delete Account',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      final profileScrollable = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      // Dedicated Medical Intake & Identity editor saves cleanly with Peak-End sheet
      await _scrollToSafeBandAndTap(
        tester,
        find.text('Medical Intake & Identity'),
        profileScrollable,
      );
      expect(find.byType(MedicalProfileEditorScreen), findsOneWidget);
      final editorScroll = find
          .descendant(
            of: find.byType(MedicalProfileEditorScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await _scrollToSafeBandAndTap(
        tester,
        find.text('Save Medical Info'),
        editorScroll,
      );
      expect(find.text('Medical QR Updated'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await _scrollToSafeBandAndTap(
        tester,
        find.text('Show Scannable Medical Info QR (Demo)'),
        profileScrollable,
        scrollDown: false,
      );
      expect(find.text('Scannable Medical Info QR'), findsOneWidget);
      expect(find.textContaining('Penicillin'), findsWidgets);

      final simulateBtn = find.text('Simulate Clinic Scan (Demo)');
      await tester.ensureVisible(simulateBtn);
      await tester.pumpAndSettle();
      await tester.tap(simulateBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Nurse Intake Scan Result (Simulated < 3s Retrieval)'),
        findsOneWidget,
      );
      expect(find.text('56.0 kg'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await _scrollToSafeBandAndTap(
        tester,
        find.text('Terms of Service'),
        profileScrollable,
      );
      expect(find.text('Clinical Safety & Acceptable Use'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Privacy Policy (RA 10173)'), findsOneWidget);
      expect(find.text('Accessibility & Support'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);

      await _scrollToSafeBandAndTap(
        tester,
        find.text('Delete Account'),
        profileScrollable,
      );
      expect(find.text('Permanently Delete Account'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Type DELETE to confirm'),
        'DELETE',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Permanently Delete Account'));
      await tester.pumpAndSettle();

      expect(state.isAuthenticated, isFalse);
      expect(find.byType(VictorioLogo), findsOneWidget);
    },
  );

  testWidgets(
    'App Guide button tracks 5 steps and disappears once all 5 are complete',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      expect(find.text('Guide · 0/5'), findsOneWidget);

      await tester.tap(find.text('Guide · 0/5'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Get to Know Victorio ABC'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      for (final step in OnboardingStep.values) {
        state.completeOnboardingStep(step);
      }
      await tester.pumpAndSettle();

      expect(state.isOnboardingComplete, isTrue);
      expect(find.textContaining('Guide ·'), findsNothing);
    },
  );

  testWidgets(
    'PhonePreviewFrame renders simulated iPhone bezel on wide viewport without overflow',
    (tester) async {
      final state = VabcAppState();
      await tester.pumpWidget(
        VictorioAbcApp(state: state, forcePhoneFrame: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('9:41'), findsOneWidget);
      expect(find.text('Victorio Near Me'), findsOneWidget);
    },
  );

  testWidgets(
    'Visits segmented control switches PEP Schedule and Appointments cleanly',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Visits'));
      await tester.pumpAndSettle();

      expect(find.text('Active PEP Regimen'), findsOneWidget);

      await tester.tap(find.text('Appointments'));
      await tester.pumpAndSettle();
      expect(find.text('Book Clinic Visit'), findsOneWidget);

      await tester.tap(find.text('PEP Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Active PEP Regimen'), findsOneWidget);
    },
  );

  testWidgets(
    'Welcome, progressive Sign Up, and Home/Profile reflow without overflow at 390x844 with 200% font scale and high contrast',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = VabcAppState();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2.0),
            disableAnimations: true,
            highContrast: true,
          ),
          child: VictorioAbcApp(state: state),
        ),
      );
      await tester.pumpAndSettle();

      final signUpBtn = find.text('Sign Up');
      await tester.scrollUntilVisible(
        signUpBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(signUpBtn);
      await tester.pumpAndSettle();

      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Step 1 of 3'), findsOneWidget);

      state.signInDemo();
      await tester.pumpAndSettle();
      expect(find.textContaining('Hello,'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Patient Profile & Medical Info'), findsOneWidget);
    },
  );

  test(
    'all 12 languages contain every required localization key and distinct core translations',
    () {
      final enTable = VabcStrings.tableFor(AppLanguage.en);
      for (final lang in AppLanguage.values) {
        final table = VabcStrings.tableFor(lang);
        for (final key in VabcStrings.requiredKeys) {
          expect(
            table[key],
            isNotNull,
            reason: 'Missing key "$key" in ${lang.name}',
          );
          expect(
            (table[key] ?? '').trim(),
            isNotEmpty,
            reason: 'Empty key "$key" in ${lang.name}',
          );
        }
        if (lang != AppLanguage.en) {
          expect(
            table['signIn'] != enTable['signIn'] ||
                table['navHome'] != enTable['navHome'],
            isTrue,
            reason: '${lang.name} should translate core navigation/auth text',
          );
        }
      }
    },
  );

  testWidgets(
    'Settings dark mode updates inside screens and Welcome landing page while keeping QR Pass quiet zone white',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      final profileScrollable = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      await _scrollToSafeBandAndTap(
        tester,
        find.text('Settings'),
        profileScrollable,
      );
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('Dark Mode'))).brightness,
        Brightness.light,
      );

      // Toggle Dark Mode ON inside Settings
      await tester.tap(find.byType(CupertinoSwitch).first);
      await tester.pumpAndSettle();

      expect(state.isDarkMode, isTrue);
      expect(
        Theme.of(tester.element(find.text('Dark Mode'))).brightness,
        Brightness.dark,
      );

      // Return to Profile -> switch to QR Pass -> ensure QR matrix container keeps pure white quiet zone
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('QR Pass'));
      await tester.pumpAndSettle();

      expect(
        Theme.of(tester.element(find.text('Digital QR Vaccination Passport')))
            .brightness,
        Brightness.dark,
      );
      final qrContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(QrPassMatrix),
              matching: find.byType(Container),
            )
            .first,
      );
      final qrDeco = qrContainer.decoration as BoxDecoration?;
      expect(qrDeco?.color, VabcColors.surface);

      // Sign out to Welcome landing page -> Dark Mode also applies to Welcome page
      state.signOut();
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Sign Up'))).brightness,
        Brightness.dark,
      );
      expect(find.byType(VictorioLogo), findsOneWidget);
    },
  );

  testWidgets(
    'Settings Philippine language selector translates Welcome, tabs, and demo controls live',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      final profileScrollable = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      await _scrollToSafeBandAndTap(
        tester,
        find.text('Settings'),
        profileScrollable,
      );

      // Switch to Tagalog / Filipino
      await tester.tap(find.text('App Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tagalog / Filipino'));
      await tester.pumpAndSettle();

      expect(state.language, AppLanguage.tl);
      expect(find.text('Mga Setting'), findsOneWidget);

      // Test demo controls: Reset 5-Step App Guide
      for (final step in OnboardingStep.values) {
        state.completeOnboardingStep(step);
      }
      await tester.pumpAndSettle();
      expect(state.isOnboardingComplete, isTrue);

      final settingsScroll = find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await _scrollToSafeBandAndTap(
        tester,
        find.text('I-reset ang 5-Hakbang na Gabay'),
        settingsScroll,
      );
      expect(state.isOnboardingComplete, isFalse);

      // Switch to Bisaya / Cebuano, then verify Welcome landing page uses Bisaya
      await _scrollToSafeBandAndTap(
        tester,
        find.text('Wika ng App'),
        settingsScroll,
        scrollDown: false,
      );
      await tester.tap(find.text('Bisaya / Cebuano'));
      await tester.pumpAndSettle();
      expect(state.language, AppLanguage.ceb);
      expect(find.text('Mga Setting'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('APP UG ACCOUNT'), findsOneWidget);
      expect(find.text('Mga Setting'), findsOneWidget);

      state.signOut();
      await tester.pumpAndSettle();
      expect(find.text('Pag-sign Up'), findsOneWidget);
      expect(find.text('Pag-sign In'), findsOneWidget);
      expect(find.text('Nagkinahanglan ug Dinaliang Tabang Karon?'), findsOneWidget);
    },
  );

  testWidgets(
    'Dark Mode + Tagalog renders without overflow across Welcome, tabs, and Settings at 390x844 with 200% text scale',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = VabcAppState(
        initialDarkMode: true,
        initialLanguage: AppLanguage.tl,
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2.0),
            disableAnimations: true,
          ),
          child: VictorioAbcApp(state: state),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mag-sign Up'), findsOneWidget);

      state.signInDemo();
      await tester.pumpAndSettle();
      expect(find.textContaining('Kamusta,'), findsOneWidget);

      await tester.tap(find.text('QR Pass'));
      await tester.pumpAndSettle();
      expect(find.text('Digital QR Vaccination Passport'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Suri ng Sugat'));
      await tester.pumpAndSettle();
      expect(find.text('Category II / III'), findsOneWidget);
      expect(find.text('Category I'), findsOneWidget);
      await tester.tap(find.text('Category I'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bisita'));
      await tester.pumpAndSettle();
      expect(find.text('PEP at Mga Bisita sa Klinika'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Profile at Impormasyong Medikal'), findsOneWidget);

      final profileScrollable = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await _scrollToSafeBandAndTap(
        tester,
        find.text('Mga Setting'),
        profileScrollable,
      );
      expect(find.byType(SettingsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Home Next Dose header keeps title single-line and Due Today flush-right at 390x844',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      final titleFinder = find.text('Next Dose: Dose 3 (Day 7)');
      final statusFinder = find.text('Due Today');
      expect(titleFinder, findsOneWidget);
      expect(statusFinder, findsOneWidget);

      // Trailing status label sits flush against the right card padding instead of stranded mid-row.
      expect(tester.getTopRight(statusFinder).dx, greaterThanOrEqualTo(340));

      // Home Quick Actions avoids duplicating QR Pass tab while keeping clinics & first aid.
      expect(find.text('Medical Info QR'), findsNothing);
      expect(find.text('Victorio Near Me'), findsOneWidget);
      expect(find.text('First-Aid Guide'), findsOneWidget);
    },
  );

  testWidgets(
    'branch catalog exposes all 10 official clinics and ranks nearest by Haversine distance',
    (tester) async {
      final state = VabcAppState();
      final names = state.activeBranches.map((b) => b.name).toList();
      expect(names, <String>[
        'Baliwag',
        'Sta. Maria',
        'DRT',
        'Sto. Niño',
        'Poblacion',
        'Redsoil',
        'Mayamot',
        'Cefels',
        'Paso de Blas',
        'Jordan Plains',
      ]);

      state.setSelectedArea('Antipolo');
      expect(state.branchesByDistance.first.branch.name, 'Mayamot');
      expect(state.branchesByDistance.first.branch.code, 'BR-007');
    },
  );

  testWidgets(
    'guided 4-step booking wizard filters 10 clinics, groups slots, and shows What to bring checklist',
    (tester) async {
      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Book Visit'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await tester.tap(find.text('PrEP Vaccination'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Mayamot');
      await tester.pumpAndSettle();
      await tester.tap(find.text('BR-007 · Mayamot (Antipolo)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Step 3 of 4'), findsOneWidget);
      final sheetList = find
          .descendant(
            of: find.byType(BookVisitSheet),
            matching: find.byType(ListView),
          )
          .first;
      await tester.drag(sheetList, const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.text('03:00 PM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Step 4 of 4'), findsOneWidget);
      expect(find.text('What to bring'), findsOneWidget);
      expect(find.text('BR-007 · Mayamot (Antipolo)'), findsOneWidget);

      await tester.tap(find.text('Confirm Clinic Appointment'));
      await tester.pumpAndSettle();

      expect(find.text('Appointment Confirmed'), findsOneWidget);
      expect(state.appointments.first.branchCode, 'BR-007');
      expect(state.appointments.first.timeSlot, '03:00 PM');
    },
  );

  testWidgets(
    'SelectableBox chips keep exact bounds without layout shift when selecting areas',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = VabcAppState(startAuthenticated: true);
      await tester.pumpWidget(VictorioAbcApp(state: state));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(CupertinoIcons.location));
      await tester.pumpAndSettle();

      final sheetList = find
          .descendant(
            of: find.byType(VictorioNearMeSheet),
            matching: find.byType(ListView),
          )
          .first;
      await tester.drag(sheetList, const Offset(0, -160));
      await tester.pumpAndSettle();

      final initialRects = <String, Rect>{
        for (final area in VabcAppState.nearMeAreas)
          area: tester.getRect(find.widgetWithText(SelectableBox, area)),
      };

      for (final targetArea in const <String>[
        'Redsoil',
        'Meycauayan',
        'Valenzuela',
        'Novaliches',
      ]) {
        await tester.tap(find.widgetWithText(SelectableBox, targetArea));
        await tester.pumpAndSettle();

        for (final area in VabcAppState.nearMeAreas) {
          final currentRect = tester.getRect(
            find.widgetWithText(SelectableBox, area),
          );
          expect(
            currentRect,
            initialRects[area],
            reason: 'Selecting $targetArea shifted $area',
          );
        }
      }
    },
  );
}
