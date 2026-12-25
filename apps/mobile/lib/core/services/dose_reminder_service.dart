import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../config/models.dart';
import 'app_logger.dart';

const String vabcReminderChannelId = 'vabc_pep_reminders';
const String vabcReminderChannelName = 'PEP Dose & Visit Reminders';
const String vabcReminderChannelDescription =
    'Scheduled anti-rabies PEP dose alerts and clinic appointment reminders.';

bool _tzInitialized = false;

/// Initializes the IANA timezone database once and returns `Asia/Manila`.
tz.Location ensureManilaTimezone() {
  if (!_tzInitialized) {
    tz_data.initializeTimeZones();
    _tzInitialized = true;
  }
  return tz.getLocation('Asia/Manila');
}

/// Immutable local notification plan derived from PEP doses and appointments.
@immutable
class ScheduledReminderPlan {
  const ScheduledReminderPlan({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
    this.isUrgent = false,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledAt;
  final String payload;
  final bool isUrgent;
}

/// Pure function that builds deterministic Asia/Manila reminder plans.
List<ScheduledReminderPlan> buildReminderPlans({
  required bool enabled,
  required String leadTime,
  required List<PepDose> pepDoses,
  required List<ClinicAppointment> appointments,
  required PatientProfile patient,
  DateTime? now,
}) {
  if (!enabled) return const <ScheduledReminderPlan>[];

  final manila = ensureManilaTimezone();
  final referenceNow = now != null
      ? tz.TZDateTime.from(now, manila)
      : tz.TZDateTime.now(manila);
  final leadDuration = _parseLeadTime(leadTime);

  final plans = <ScheduledReminderPlan>[];
  final usedIds = <int>{};
  final seenKeys = <String>{};

  int nextUniqueId(String seed) {
    var candidate = _deterministicPositive32BitId(seed);
    while (usedIds.contains(candidate)) {
      candidate = (candidate + 1) & 0x7FFFFFFF;
      if (candidate == 0) candidate = 1;
    }
    usedIds.add(candidate);
    return candidate;
  }

  void tryAddPlan({
    required String dedupKey,
    required String idSeed,
    required String title,
    required String body,
    required tz.TZDateTime scheduledAt,
    required String payload,
    required bool isUrgent,
  }) {
    if (!scheduledAt.isAfter(referenceNow)) return;
    if (!seenKeys.add(dedupKey)) return;
    plans.add(
      ScheduledReminderPlan(
        id: nextUniqueId(idSeed),
        title: title,
        body: body,
        scheduledAt: scheduledAt,
        payload: payload,
        isUrgent: isUrgent,
      ),
    );
  }

  // 1. PEP Dose reminders (7:00 AM PHT on due date + lead-time before 08:30 AM clinic opening)
  for (final dose in pepDoses) {
    if (dose.status == PepDoseStatus.completed) continue;
    final dueDate = _resolveDoseDate(dose);
    if (dueDate == null) continue;

    final morningAlert = tz.TZDateTime(
      manila,
      dueDate.year,
      dueDate.month,
      dueDate.day,
      7,
      0,
    );
    final clinicOpen = tz.TZDateTime(
      manila,
      dueDate.year,
      dueDate.month,
      dueDate.day,
      8,
      30,
    );
    final leadAlert = clinicOpen.subtract(leadDuration);

    final doseTitle = 'PEP Dose ${dose.doseNumber} (${dose.dayLabel}) Due';
    final doseBody =
        'Present QR Pass ${patient.patientUid} at ${dose.branchCode} ${dose.branchName} or any active Victorio ABC branch.';
    final payload = 'pep_dose:${dose.doseNumber}:${dose.branchCode}';

    tryAddPlan(
      dedupKey: 'pep_7am|${dose.doseNumber}|${_isoDay(morningAlert)}',
      idSeed: 'pep_7am|${dose.doseNumber}|${dose.dayLabel}|${_isoDay(morningAlert)}',
      title: doseTitle,
      body: doseBody,
      scheduledAt: morningAlert,
      payload: payload,
      isUrgent: dose.status == PepDoseStatus.overdue ||
          dose.status == PepDoseStatus.dueToday,
    );

    tryAddPlan(
      dedupKey: 'pep_lead|${dose.doseNumber}|${_isoMinute(leadAlert)}',
      idSeed: 'pep_lead|${dose.doseNumber}|$leadTime|${_isoMinute(leadAlert)}',
      title: 'Upcoming PEP Dose ${dose.doseNumber} (${dose.dayLabel})',
      body:
          'Reminder ($leadTime before 08:30 AM clinic opening): Visit ${dose.branchCode} ${dose.branchName} with QR Pass ${patient.patientUid}.',
      scheduledAt: leadAlert,
      payload: payload,
      isUrgent: false,
    );
  }

  // 2. Clinic Appointment reminders (7:00 AM PHT on visit date + lead-time before slot)
  for (final apt in appointments) {
    final normalizedStatus = apt.status.trim().toLowerCase();
    if (normalizedStatus == 'completed' || normalizedStatus == 'cancelled') {
      continue;
    }
    final aptDate = _resolveAppointmentDate(apt);
    if (aptDate == null) continue;

    final (hour, minute) = _parseSlotTime(apt.timeSlot);
    final slotTime = tz.TZDateTime(
      manila,
      aptDate.year,
      aptDate.month,
      aptDate.day,
      hour,
      minute,
    );
    final morningAlert = tz.TZDateTime(
      manila,
      aptDate.year,
      aptDate.month,
      aptDate.day,
      7,
      0,
    );
    final leadAlert = slotTime.subtract(leadDuration);

    final payload = 'appointment:${apt.id}:${apt.branchCode}';

    tryAddPlan(
      dedupKey: 'apt_7am|${apt.id}|${_isoDay(morningAlert)}',
      idSeed: 'apt_7am|${apt.id}|${_isoDay(morningAlert)}',
      title: 'Clinic Visit Today · ${apt.branchCode} ${apt.branchName}',
      body:
          '${apt.visitType} at ${apt.timeSlot}. Present QR Pass ${patient.patientUid} at reception.',
      scheduledAt: morningAlert,
      payload: payload,
      isUrgent: true,
    );

    tryAddPlan(
      dedupKey: 'apt_lead|${apt.id}|${_isoMinute(leadAlert)}',
      idSeed: 'apt_lead|${apt.id}|$leadTime|${_isoMinute(leadAlert)}',
      title: 'Visit in $leadTime · ${apt.branchCode} ${apt.branchName}',
      body:
          '${apt.visitType} scheduled for ${apt.timeSlot}. Bring QR Pass ${patient.patientUid}.',
      scheduledAt: leadAlert,
      payload: payload,
      isUrgent: false,
    );
  }

  plans.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return List<ScheduledReminderPlan>.unmodifiable(plans);
}

Duration _parseLeadTime(String leadTime) {
  switch (leadTime.trim().toLowerCase()) {
    case '1h':
      return const Duration(hours: 1);
    case '1d':
      return const Duration(days: 1);
    case '3h':
    default:
      return const Duration(hours: 3);
  }
}

DateTime? _resolveDoseDate(PepDose dose) {
  if (dose.scheduledDate != null) {
    final d = dose.scheduledDate!;
    return DateTime(d.year, d.month, d.day);
  }
  return _parseLooseDateLabel(dose.scheduledDateLabel);
}

DateTime? _resolveAppointmentDate(ClinicAppointment apt) {
  if (apt.scheduledDate != null) {
    final d = apt.scheduledDate!;
    return DateTime(d.year, d.month, d.day);
  }
  return _parseLooseDateLabel(apt.dateLabel);
}

DateTime? _parseLooseDateLabel(String label) {
  final isoMatch = RegExp(r'(\d{4})-(\d{2})-(\d{2})').firstMatch(label);
  if (isoMatch != null) {
    final y = int.tryParse(isoMatch.group(1) ?? '');
    final m = int.tryParse(isoMatch.group(2) ?? '');
    final d = int.tryParse(isoMatch.group(3) ?? '');
    if (y != null && m != null && d != null) {
      return DateTime(y, m, d);
    }
  }

  const months = <String, int>{
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };
  final textMatch = RegExp(
    r'(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{1,2}),\s*(\d{4})',
    caseSensitive: false,
  ).firstMatch(label);
  if (textMatch != null) {
    final monKey = (textMatch.group(1) ?? '').toLowerCase();
    final month = months[monKey];
    final day = int.tryParse(textMatch.group(2) ?? '');
    final year = int.tryParse(textMatch.group(3) ?? '');
    if (month != null && day != null && year != null) {
      return DateTime(year, month, day);
    }
  }
  return null;
}

(int, int) _parseSlotTime(String slotLabel) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
      .firstMatch(slotLabel.trim());
  var hour = 8;
  var minute = 30;
  if (match != null) {
    hour = int.tryParse(match.group(1) ?? '8') ?? 8;
    minute = int.tryParse(match.group(2) ?? '30') ?? 30;
    final period = (match.group(3) ?? 'AM').toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
  }
  return (hour, minute);
}

String _isoDay(tz.TZDateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

String _isoMinute(tz.TZDateTime dt) =>
    '${_isoDay(dt)}T${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

int _deterministicPositive32BitId(String input) {
  var hash = 0x811c9dc5;
  for (var i = 0; i < input.length; i++) {
    hash ^= input.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  final positive = hash & 0x7FFFFFFF;
  return positive == 0 ? 1 : positive;
}

/// Abstract local notification scheduler interface for testability.
abstract class DoseReminderScheduler {
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  });
  Future<void> syncPlans(List<ScheduledReminderPlan> plans);
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isUrgent = false,
  });
  Future<void> cancelAll();
}

/// Concrete local notification scheduler backed by `flutter_local_notifications`.
class LocalDoseReminderService implements DoseReminderScheduler {
  LocalDoseReminderService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    ensureManilaTimezone();
    if (_initialized || !_isSupportedMobilePlatform) {
      _initialized = true;
      return;
    }

    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse resp) {
          onNotificationTap?.call(resp.payload);
        },
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        onNotificationTap?.call(launchDetails.notificationResponse?.payload);
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            vabcReminderChannelId,
            vabcReminderChannelName,
            description: vabcReminderChannelDescription,
            importance: Importance.high,
          ),
        );
        await androidPlugin?.requestNotificationsPermission();
      }
      _initialized = true;
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalDoseReminderService.initialize');
    }
  }

  NotificationDetails _details({required bool isUrgent}) {
    final androidDetails = AndroidNotificationDetails(
      vabcReminderChannelId,
      vabcReminderChannelName,
      channelDescription: vabcReminderChannelDescription,
      importance: isUrgent ? Importance.max : Importance.high,
      priority: isUrgent ? Priority.max : Priority.high,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  @override
  Future<void> syncPlans(List<ScheduledReminderPlan> plans) async {
    if (!_isSupportedMobilePlatform) return;
    if (!_initialized) {
      await initialize();
    }
    try {
      await _plugin.cancelAll();
      for (final plan in plans) {
        final details = _details(isUrgent: plan.isUrgent);
        try {
          await _plugin.zonedSchedule(
            id: plan.id,
            scheduledDate: plan.scheduledAt,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            title: plan.title,
            body: plan.body,
            payload: plan.payload,
          );
        } catch (error, stack) {
          AppLogger.capture(
            error,
            stack,
            tag: 'LocalDoseReminderService.zonedScheduleExact',
          );
          await _plugin.zonedSchedule(
            id: plan.id,
            scheduledDate: plan.scheduledAt,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: plan.title,
            body: plan.body,
            payload: plan.payload,
          );
        }
      }
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalDoseReminderService.syncPlans');
    }
  }

  @override
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isUrgent = false,
  }) async {
    if (!_isSupportedMobilePlatform) return;
    if (!_initialized) {
      await initialize();
    }
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(isUrgent: isUrgent),
        payload: payload,
      );
    } catch (error, stack) {
      AppLogger.capture(
        error,
        stack,
        tag: 'LocalDoseReminderService.showImmediate',
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_isSupportedMobilePlatform) return;
    try {
      await _plugin.cancelAll();
    } catch (error, stack) {
      AppLogger.capture(error, stack, tag: 'LocalDoseReminderService.cancelAll');
    }
  }
}
