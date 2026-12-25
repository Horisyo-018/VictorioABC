import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:victorio_abc_mobile/core/config/models.dart';
import 'package:victorio_abc_mobile/core/services/app_state.dart';
import 'package:victorio_abc_mobile/core/services/dose_reminder_service.dart';
import 'package:victorio_abc_mobile/core/services/push_messaging_service.dart';

class FakeDoseReminderScheduler implements DoseReminderScheduler {
  int initializeCalls = 0;
  int syncPlansCalls = 0;
  int cancelAllCalls = 0;
  List<ScheduledReminderPlan> lastPlans = <ScheduledReminderPlan>[];
  final List<({int id, String title, String body, String? payload, bool isUrgent})>
      immediateShows =
      <({int id, String title, String body, String? payload, bool isUrgent})>[];

  @override
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    initializeCalls += 1;
  }

  @override
  Future<void> syncPlans(List<ScheduledReminderPlan> plans) async {
    syncPlansCalls += 1;
    lastPlans = List<ScheduledReminderPlan>.from(plans);
  }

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
    lastPlans = <ScheduledReminderPlan>[];
  }
}

class FakePushMessagingClient implements PushMessagingClient {
  FakePushMessagingClient({this.initialToken = 'fake-fcm-token-1'});

  final String? initialToken;
  void Function(String token)? onTokenRefreshCallback;
  ForegroundPushCallback? onForegroundMessageCallback;
  bool disposed = false;

  @override
  Future<String?> initializeAndGetToken({
    required void Function(String token) onTokenRefresh,
    required ForegroundPushCallback onForegroundMessage,
    void Function(String? payload)? onNotificationTap,
  }) async {
    onTokenRefreshCallback = onTokenRefresh;
    onForegroundMessageCallback = onForegroundMessage;
    return initialToken;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

PatientProfile _testPatient() {
  return const PatientProfile(
    patientUid: 'VABC-2026-00481',
    fullName: 'Maria Santos',
    phone: '+63 917 555 0148',
    email: 'maria.santos@example.ph',
    barangay: 'Poblacion',
    municipality: 'Baliwag, Bulacan',
    homeBranchCode: 'VABC-BLW',
    homeBranchName: 'Baliwag',
  );
}

void main() {
  group('buildReminderPlans', () {
    test('calculates 7:00 AM PHT and 1h, 3h, 1d lead times accurately', () {
      final manila = ensureManilaTimezone();
      // Fixed reference time: 2030-01-10 00:00:00 PHT
      final now = tz.TZDateTime(manila, 2030, 1, 10, 0, 0);
      final dueDate = DateTime(2030, 1, 15);

      final doses = <PepDose>[
        PepDose(
          doseNumber: 2,
          dayLabel: 'Day 3',
          scheduledDateLabel: 'Jan 15, 2030',
          status: PepDoseStatus.upcoming,
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          administeredBy: null,
          channels: const <String>['Push', 'Email'],
          scheduledDate: dueDate,
        ),
      ];

      final appointments = <ClinicAppointment>[
        ClinicAppointment(
          id: 'APT-101',
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          visitType: 'PEP Follow-Up',
          dateLabel: 'Jan 15, 2030',
          timeSlot: '01:30 PM',
          status: 'Booked',
          scheduledDate: dueDate,
        ),
      ];

      for (final entry in <(String, Duration)>[
        ('1h', const Duration(hours: 1)),
        ('3h', const Duration(hours: 3)),
        ('1d', const Duration(days: 1)),
      ]) {
        final leadStr = entry.$1;
        final leadDur = entry.$2;
        final plans = buildReminderPlans(
          enabled: true,
          leadTime: leadStr,
          pepDoses: doses,
          appointments: appointments,
          patient: _testPatient(),
          now: now,
        );

        expect(plans.length, 4, reason: '2 PEP + 2 Apt alarms for $leadStr');

        final pep7am = tz.TZDateTime(manila, 2030, 1, 15, 7, 0);
        final pepLead =
            tz.TZDateTime(manila, 2030, 1, 15, 8, 30).subtract(leadDur);
        final apt7am = tz.TZDateTime(manila, 2030, 1, 15, 7, 0);
        final aptLead =
            tz.TZDateTime(manila, 2030, 1, 15, 13, 30).subtract(leadDur);

        expect(
          plans.map((p) => p.scheduledAt).toList(),
          containsAll(<tz.TZDateTime>[pep7am, pepLead, apt7am, aptLead]),
        );
      }
    });

    test('skips completed doses, completed/cancelled appointments, and past alerts', () {
      final manila = ensureManilaTimezone();
      // Fixed reference time: 2030-01-15 07:30:00 PHT
      // Any 7:00 AM PHT alert on 2030-01-15 is in the past and must be skipped,
      // while a 1h lead before 01:30 PM (12:30 PM) is still in the future.
      final now = tz.TZDateTime(manila, 2030, 1, 15, 7, 30);

      final doses = <PepDose>[
        PepDose(
          doseNumber: 1,
          dayLabel: 'Day 0',
          scheduledDateLabel: 'Jan 12, 2030',
          status: PepDoseStatus.completed,
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          administeredBy: 'Dr. Cruz',
          channels: const <String>['Push'],
          scheduledDate: DateTime(2030, 1, 12),
        ),
        PepDose(
          doseNumber: 2,
          dayLabel: 'Day 3',
          scheduledDateLabel: 'Jan 15, 2030',
          status: PepDoseStatus.dueToday,
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          administeredBy: null,
          channels: const <String>['Push'],
          scheduledDate: DateTime(2030, 1, 15),
        ),
      ];

      final appointments = <ClinicAppointment>[
        ClinicAppointment(
          id: 'APT-CANCELLED',
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          visitType: 'Consultation',
          dateLabel: 'Jan 20, 2030',
          timeSlot: '10:00 AM',
          status: 'Cancelled',
          scheduledDate: DateTime(2030, 1, 20),
        ),
        ClinicAppointment(
          id: 'APT-COMPLETED',
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          visitType: 'Consultation',
          dateLabel: 'Jan 20, 2030',
          timeSlot: '10:00 AM',
          status: 'Completed',
          scheduledDate: DateTime(2030, 1, 20),
        ),
        ClinicAppointment(
          id: 'APT-TODAY',
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          visitType: 'Booster',
          dateLabel: 'Jan 15, 2030',
          timeSlot: '01:30 PM',
          status: 'Booked',
          scheduledDate: DateTime(2030, 1, 15),
        ),
      ];

      final plans = buildReminderPlans(
        enabled: true,
        leadTime: '1h',
        pepDoses: doses,
        appointments: appointments,
        patient: _testPatient(),
        now: now,
      );

      // Only the 12:30 PM lead alert for APT-TODAY is after 07:30 AM.
      expect(plans.length, 1);
      expect(plans.first.payload, 'appointment:APT-TODAY:VABC-BLW');
      expect(plans.first.scheduledAt, tz.TZDateTime(manila, 2030, 1, 15, 12, 30));
    });

    test('produces deterministic unique positive 32-bit IDs and empty when disabled', () {
      final manila = ensureManilaTimezone();
      final now = tz.TZDateTime(manila, 2030, 1, 10, 0, 0);
      final doses = <PepDose>[
        PepDose(
          doseNumber: 2,
          dayLabel: 'Day 3',
          scheduledDateLabel: 'Jan 15, 2030',
          status: PepDoseStatus.upcoming,
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          administeredBy: null,
          channels: const <String>['Push'],
          scheduledDate: DateTime(2030, 1, 15),
        ),
        PepDose(
          doseNumber: 3,
          dayLabel: 'Day 7',
          scheduledDateLabel: 'Jan 19, 2030',
          status: PepDoseStatus.upcoming,
          branchCode: 'VABC-BLW',
          branchName: 'Baliwag',
          administeredBy: null,
          channels: const <String>['Push'],
          scheduledDate: DateTime(2030, 1, 19),
        ),
      ];

      final disabledPlans = buildReminderPlans(
        enabled: false,
        leadTime: '3h',
        pepDoses: doses,
        appointments: const <ClinicAppointment>[],
        patient: _testPatient(),
        now: now,
      );
      expect(disabledPlans, isEmpty);

      final firstRun = buildReminderPlans(
        enabled: true,
        leadTime: '3h',
        pepDoses: doses,
        appointments: const <ClinicAppointment>[],
        patient: _testPatient(),
        now: now,
      );
      final secondRun = buildReminderPlans(
        enabled: true,
        leadTime: '3h',
        pepDoses: doses,
        appointments: const <ClinicAppointment>[],
        patient: _testPatient(),
        now: now,
      );

      final ids1 = firstRun.map((p) => p.id).toList();
      final ids2 = secondRun.map((p) => p.id).toList();
      expect(ids1, ids2);
      expect(ids1.toSet().length, ids1.length);
      for (final id in ids1) {
        expect(id, greaterThan(0));
        expect(id, lessThanOrEqualTo(0x7FFFFFFF));
      }
    });
  });

  group('PepDose.fromSupabase', () {
    test('parses administered, overdue, dueToday, upcoming, and branch lookup', () {
      const branches = <ClinicBranch>[
        ClinicBranch(
          id: 'branch-blw',
          code: 'VABC-BLW',
          name: 'Baliwag',
          area: 'Baliwag',
          municipality: 'Baliwag, Bulacan',
          address: 'Baliwag, Bulacan',
          hours: '8:00 AM - 5:00 PM',
          contactNo: '0917',
          status: BranchStatus.active,
          availableSlots: <String>['08:30 AM'],
          lat: 14.95,
          lng: 120.90,
        ),
      ];

      final completed = PepDose.fromSupabase(
        <String, dynamic>{
          'dose_day': 0,
          'dose_number': 1,
          'scheduled_date': '2026-01-01',
          'administered_at': '2026-01-01T09:00:00Z',
          'administered_by': 'Nurse Ana',
          'branch_id': 'branch-blw',
          'status': 'scheduled',
        },
        branches: branches,
      );
      expect(completed.status, PepDoseStatus.completed);
      expect(completed.dayLabel, 'Day 0');
      expect(completed.branchCode, 'VABC-BLW');
      expect(completed.branchName, 'Baliwag');
      expect(completed.scheduledDate, DateTime(2026, 1, 1));

      final overdue = PepDose.fromSupabase(<String, dynamic>{
        'dose_day': 3,
        'dose_number': 2,
        'scheduled_date': '2020-05-01',
        'status': 'scheduled',
      });
      expect(overdue.status, PepDoseStatus.overdue);

      final now = DateTime.now();
      final todayIso =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final dueToday = PepDose.fromSupabase(<String, dynamic>{
        'dose_day': 7,
        'dose_number': 3,
        'scheduled_date': todayIso,
        'status': 'scheduled',
      });
      expect(dueToday.status, PepDoseStatus.dueToday);

      final upcoming = PepDose.fromSupabase(<String, dynamic>{
        'dose_day': 28,
        'dose_number': 4,
        'scheduled_date': '2035-12-31',
        'status': 'scheduled',
      });
      expect(upcoming.status, PepDoseStatus.upcoming);
    });
  });

  group('VabcAppState Phase 3 reminder integration', () {
    test('booking PEP Day 0 + follow-ups reschedules alarms, cancel removes, lead-time & toggle update', () async {
      final scheduler = FakeDoseReminderScheduler();
      final push = FakePushMessagingClient(initialToken: 'fcm-test-token');
      final state = VabcAppState(
        startAuthenticated: true,
        reminderScheduler: scheduler,
        pushClient: push,
      );

      await state.bootstrap();
      expect(scheduler.initializeCalls, 1);
      expect(state.activePushToken, 'fcm-test-token');

      // Foreground push triggers immediate local notification
      push.onForegroundMessageCallback?.call(
        title: 'Urgent Dose',
        body: 'Visit today',
        payload: 'pep_dose:2:VABC-BLW',
        isUrgent: true,
      );
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.immediateShows.length, 1);
      expect(scheduler.immediateShows.first.isUrgent, isTrue);

      final baselineCount = state.scheduledLocalAlarmCount;
      final futureDay0 = DateTime.now().add(const Duration(days: 30));
      final booked = await state.bookAppointment(
        branch: state.branches.first,
        visitType: 'Anti-Rabies PEP Day 0',
        dateLabel: 'Future Day 0',
        timeSlot: '10:00 AM',
        scheduledDate: futureDay0,
        autoSchedulePepFollowUps: true,
      );
      expect(booked, isTrue);
      await Future<void>.delayed(Duration.zero);

      // Day 0 + Day 3 + Day 7 + Day 28 = 4 appointments * 2 alarms each = +8 alarms
      expect(state.scheduledLocalAlarmCount, baselineCount + 8);
      final afterBookingCount = state.scheduledLocalAlarmCount;

      // Cancel the newly booked Day 0 appointment -> removes its 2 alarms
      final newestApt = state.appointments.first;
      state.cancelAppointment(newestApt.id);
      await Future<void>.delayed(Duration.zero);
      expect(state.scheduledLocalAlarmCount, afterBookingCount - 2);

      // Change lead time from 3h to 1h -> reschedules plans with updated lead time
      final syncsBeforeLead = scheduler.syncPlansCalls;
      state.setReminderLeadTime('1h');
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.syncPlansCalls, greaterThan(syncsBeforeLead));
      expect(
        scheduler.lastPlans.any((p) => p.title.contains('1h')),
        isTrue,
      );

      // Toggle PEP reminders off -> calls cancelAll() and sets count to 0
      final cancelsBeforeToggle = scheduler.cancelAllCalls;
      state.togglePepReminders(false);
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.cancelAllCalls, greaterThan(cancelsBeforeToggle));
      expect(state.scheduledLocalAlarmCount, 0);

      // Toggle back on -> reschedules
      state.togglePepReminders(true);
      await Future<void>.delayed(Duration.zero);
      expect(state.scheduledLocalAlarmCount, greaterThan(0));
    });

    test('signOut and deleteAccount clear local alarms', () async {
      final scheduler = FakeDoseReminderScheduler();
      final push = FakePushMessagingClient(initialToken: 'fcm-token-xyz');
      final state = VabcAppState(
        startAuthenticated: true,
        reminderScheduler: scheduler,
        pushClient: push,
      );

      await state.bootstrap();
      await state.bookAppointment(
        branch: state.branches.first,
        visitType: 'Rabies Vaccination',
        dateLabel: 'Future Visit',
        timeSlot: '01:30 PM',
        scheduledDate: DateTime.now().add(const Duration(days: 14)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(state.scheduledLocalAlarmCount, greaterThan(0));

      final cancelsBeforeSignOut = scheduler.cancelAllCalls;
      await state.signOut();
      expect(state.isAuthenticated, isFalse);
      expect(state.scheduledLocalAlarmCount, 0);
      expect(scheduler.cancelAllCalls, greaterThan(cancelsBeforeSignOut));

      // Re-authenticate via demo preview and verify deleteAccount() also clears alarms
      final state2 = VabcAppState(
        startAuthenticated: true,
        reminderScheduler: scheduler,
        pushClient: push,
      );
      await state2.bootstrap();
      await state2.bookAppointment(
        branch: state2.branches.first,
        visitType: 'Rabies Vaccination',
        dateLabel: 'Future Visit',
        timeSlot: '01:30 PM',
        scheduledDate: DateTime.now().add(const Duration(days: 14)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(state2.scheduledLocalAlarmCount, greaterThan(0));

      final cancelsBeforeDelete = scheduler.cancelAllCalls;
      state2.deleteAccount();
      await Future<void>.delayed(Duration.zero);
      expect(state2.isAuthenticated, isFalse);
      expect(state2.scheduledLocalAlarmCount, 0);
      expect(scheduler.cancelAllCalls, greaterThan(cancelsBeforeDelete));
    });
  });
}
