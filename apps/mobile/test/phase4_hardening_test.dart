import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:victorio_abc_mobile/app.dart';
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/services/biometric_auth_service.dart';
import 'package:victorio_abc_mobile/core/services/dose_reminder_service.dart';
import 'package:victorio_abc_mobile/core/services/local_cache_service.dart';
import 'package:victorio_abc_mobile/core/services/push_messaging_service.dart';
import 'package:victorio_abc_mobile/core/services/supabase_repository.dart';

class FakeBiometricAuthClient implements BiometricAuthClient {
  FakeBiometricAuthClient({
    this.supported = true,
    this.authenticateResult = true,
  });

  bool supported;
  bool authenticateResult;
  int isSupportedCalls = 0;
  int authenticateCalls = 0;

  @override
  Future<bool> isSupported() async {
    isSupportedCalls += 1;
    return supported;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
  }) async {
    authenticateCalls += 1;
    return authenticateResult;
  }
}

class FakeDoseReminderScheduler implements DoseReminderScheduler {
  int cancelAllCalls = 0;
  final List<({int id, String title, String body, String? payload, bool isUrgent})>
      immediateShows =
      <({int id, String title, String body, String? payload, bool isUrgent})>[];

  @override
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {}

  @override
  Future<void> syncPlans(List<ScheduledReminderPlan> plans) async {}

  @override
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isUrgent = false,
  }) async {
    immediateShows.add((
      id: id,
      title: title,
      body: body,
      payload: payload,
      isUrgent: isUrgent,
    ));
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls += 1;
  }
}

class FakePushMessagingClient implements PushMessagingClient {
  FakePushMessagingClient({this.token = 'fake-push-token'});

  final String? token;

  @override
  Future<String?> initializeAndGetToken({
    required void Function(String token) onTokenRefresh,
    required ForegroundPushCallback onForegroundMessage,
    void Function(String? payload)? onNotificationTap,
  }) async {
    return token;
  }

  @override
  Future<void> dispose() async {}
}

class FakeSupabaseRepository extends SupabaseRepository {
  FakeSupabaseRepository({
    this.fakeUser,
    this.deleteResult = (ok: true, errorMessage: null),
  }) : super(SupabaseClient('https://example.supabase.co', 'public-anon-key'));

  User? fakeUser;
  ({bool ok, String? errorMessage}) deleteResult;
  int deactivateTokenCalls = 0;
  int deletePatientAccountCalls = 0;
  int signOutCalls = 0;

  @override
  User? get currentUser => fakeUser;

  @override
  Future<List<ClinicBranch>?> fetchActiveBranches() async => null;

  @override
  Future<SiteSettings?> fetchSiteSettings() async => null;

  @override
  Future<PatientCloudBundle> loadPatientBundle({
    required String userId,
    required List<ClinicBranch> branches,
  }) async {
    return const PatientCloudBundle();
  }

  @override
  Future<bool> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
    String? patientRowId,
    String deviceLabel = '',
  }) async {
    return true;
  }

  @override
  Future<bool> deactivateDeviceToken({
    required String userId,
    required String token,
  }) async {
    deactivateTokenCalls += 1;
    return true;
  }

  @override
  Future<({bool ok, String? errorMessage})> deletePatientAccount() async {
    deletePatientAccountCalls += 1;
    if (deleteResult.ok) {
      fakeUser = null;
    }
    return deleteResult;
  }

  @override
  RealtimeChannel? subscribeToPatientRealtime({
    required String userId,
    required void Function(AppNotification) onNotificationInsert,
    required void Function(AppNotification) onNotificationUpdate,
    required void Function() onAppointmentsChanged,
  }) {
    return null;
  }

  @override
  Future<void> unsubscribeRealtime(RealtimeChannel channel) async {}

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    fakeUser = null;
  }
}

User _makeFakeUser(String id) {
  return User(
    id: id,
    appMetadata: const <String, dynamic>{},
    userMetadata: const <String, dynamic>{},
    aud: 'authenticated',
    createdAt: '2026-12-21T00:00:00Z',
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('BiometricAuthClient integration', () {
    test('enabling requires auth pass, fails cleanly when denied/unsupported, and persists to cache', () async {
      final cache = await LocalCacheService.createSafe(
        secureStore: MemorySecureKeyValueStore(),
      );
      expect(cache, isNotNull);

      final bio = FakeBiometricAuthClient(
        supported: false,
        authenticateResult: true,
      );
      final state = VabcAppState(
        startAuthenticated: true,
        cache: cache,
        biometricAuth: bio,
      );

      // Unsupported -> returns false without enabling
      final unsupportedResult = await state.toggleBiometricLock(true);
      expect(unsupportedResult, isFalse);
      expect(state.biometricLockDemo, isFalse);
      expect(cache!.readBiometricLock(), isNull);

      // Supported but auth denied -> returns false without enabling
      bio.supported = true;
      bio.authenticateResult = false;
      final deniedResult = await state.toggleBiometricLock(true);
      expect(deniedResult, isFalse);
      expect(state.biometricLockDemo, isFalse);
      expect(cache.readBiometricLock(), isNull);

      // Supported and auth succeeds -> enables & persists to cache
      bio.authenticateResult = true;
      final enabledResult = await state.toggleBiometricLock(true);
      expect(enabledResult, isTrue);
      expect(state.biometricLockDemo, isTrue);
      expect(cache.readBiometricLock(), isTrue);

      // Disabling -> persists false and clears lock
      state.lockApp();
      expect(state.isAppLocked, isTrue);
      final disabledResult = await state.toggleBiometricLock(false);
      expect(disabledResult, isTrue);
      expect(state.biometricLockDemo, isFalse);
      expect(state.isAppLocked, isFalse);
      expect(cache.readBiometricLock(), isFalse);
    });
  });

  group('_BiometricLockOverlay widget flow', () {
    testWidgets('locking shows overlay over PatientShell, unlock restores shell, sign-out returns to AuthScreen', (WidgetTester tester) async {
      final bio = FakeBiometricAuthClient(
        supported: true,
        authenticateResult: true,
      );
      final state = VabcAppState(
        startAuthenticated: true,
        biometricAuth: bio,
      );
      await state.toggleBiometricLock(true);

      await tester.pumpWidget(VictorioAbcApp(state: state));
      // Advance past returning-patient splash animation
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      // PatientShell visible initially
      expect(find.byKey(const ValueKey<String>('shell')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('biometric-lock')), findsNothing);

      // Lock app -> _BiometricLockOverlay appears
      state.lockApp();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('biometric-lock')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('shell')), findsNothing);

      // Tap unlock button -> restores PatientShell
      await tester.tap(find.byIcon(CupertinoIcons.lock_open_fill));
      await tester.pumpAndSettle();
      expect(state.isAppLocked, isFalse);
      expect(find.byKey(const ValueKey<String>('shell')), findsOneWidget);

      // Lock again and tap Sign Out fallback -> returns to AuthScreen
      state.lockApp();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('biometric-lock')), findsOneWidget);

      await tester.tap(find.text(state.strings.signOutPreview));
      await tester.pumpAndSettle();
      expect(state.isAuthenticated, isFalse);
      expect(find.byKey(const ValueKey<String>('auth')), findsOneWidget);
    });
  });

  group('deleteAccount() hardening', () {
    test('demo/offline reset clears alarms, cache, and biometric lock', () async {
      final cache = await LocalCacheService.createSafe(
        secureStore: MemorySecureKeyValueStore(),
      );
      final scheduler = FakeDoseReminderScheduler();
      final bio = FakeBiometricAuthClient(supported: true, authenticateResult: true);
      final state = VabcAppState(
        startAuthenticated: true,
        cache: cache,
        reminderScheduler: scheduler,
        biometricAuth: bio,
      );

      await state.toggleBiometricLock(true);
      expect(state.biometricLockDemo, isTrue);
      expect(cache!.readBiometricLock(), isTrue);

      final cancelsBefore = scheduler.cancelAllCalls;
      final ok = await state.deleteAccount();
      await Future<void>.delayed(Duration.zero);

      expect(ok, isTrue);
      expect(state.isAuthenticated, isFalse);
      expect(state.biometricLockDemo, isFalse);
      expect(state.isAppLocked, isFalse);
      expect(cache.readBiometricLock(), isNull);
      expect(scheduler.cancelAllCalls, greaterThan(cancelsBefore));
    });

    test('live failure preserves session and sets lastDeleteError', () async {
      final repo = FakeSupabaseRepository(
        fakeUser: _makeFakeUser('user-live-1'),
        deleteResult: (
          ok: false,
          errorMessage: 'Staff accounts must be deactivated by an administrator.',
        ),
      );
      final scheduler = FakeDoseReminderScheduler();
      final push = FakePushMessagingClient(token: 'live-fcm-token');
      final state = VabcAppState(
        repository: repo,
        reminderScheduler: scheduler,
        pushClient: push,
      );

      await state.bootstrap();
      expect(state.isAuthenticated, isTrue);

      final ok = await state.deleteAccount();
      expect(ok, isFalse);
      expect(repo.deletePatientAccountCalls, 1);
      expect(state.isAuthenticated, isTrue);
      expect(
        state.lastDeleteError,
        'Staff accounts must be deactivated by an administrator.',
      );
    });

    test('live success clears session, alarms, and deactivates push token', () async {
      final repo = FakeSupabaseRepository(
        fakeUser: _makeFakeUser('user-live-2'),
        deleteResult: (ok: true, errorMessage: null),
      );
      final scheduler = FakeDoseReminderScheduler();
      final push = FakePushMessagingClient(token: 'live-fcm-token-2');
      final state = VabcAppState(
        repository: repo,
        reminderScheduler: scheduler,
        pushClient: push,
      );

      await state.bootstrap();
      expect(state.isAuthenticated, isTrue);

      final cancelsBefore = scheduler.cancelAllCalls;
      final ok = await state.deleteAccount();
      expect(ok, isTrue);
      expect(repo.deactivateTokenCalls, 1);
      expect(repo.deletePatientAccountCalls, 1);
      expect(state.isAuthenticated, isFalse);
      expect(state.lastDeleteError, isNull);
      expect(scheduler.cancelAllCalls, greaterThan(cancelsBefore));
    });
  });

  group('Realtime notification handlers', () {
    test('handleRealtimeNotificationInsert deduplicates, updates unread count, and shows immediate notification; update toggles isRead', () async {
      final scheduler = FakeDoseReminderScheduler();
      final state = VabcAppState(
        startAuthenticated: true,
        reminderScheduler: scheduler,
      );

      final initialUnread = state.unreadNotificationsCount;
      const notif = AppNotification(
        id: 'NTF-RT-1',
        title: 'Day 3 PEP Reminder',
        body: 'Your Day 3 dose is due today.',
        timestampLabel: 'Just now',
        channels: <String>['In-App', 'Push'],
        isRead: false,
        isUrgent: true,
      );

      state.handleRealtimeNotificationInsert(notif);
      await Future<void>.delayed(Duration.zero);

      expect(state.unreadNotificationsCount, initialUnread + 1);
      expect(state.notifications.first.id, 'NTF-RT-1');
      expect(scheduler.immediateShows.length, 1);
      expect(scheduler.immediateShows.first.title, 'Day 3 PEP Reminder');
      expect(scheduler.immediateShows.first.isUrgent, isTrue);

      // Duplicate insert with same id must be ignored
      state.handleRealtimeNotificationInsert(notif);
      await Future<void>.delayed(Duration.zero);
      expect(state.unreadNotificationsCount, initialUnread + 1);
      expect(scheduler.immediateShows.length, 1);

      // Realtime update marks notification as read
      state.handleRealtimeNotificationUpdate(notif.copyWith(isRead: true));
      expect(state.unreadNotificationsCount, initialUnread);
      expect(
        state.notifications.firstWhere((n) => n.id == 'NTF-RT-1').isRead,
        isTrue,
      );
    });
  });
}
