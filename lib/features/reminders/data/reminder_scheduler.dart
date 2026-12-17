import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder_schedule.dart';

/// Schedules recurring local notifications. An interface so the rest of the
/// app (and its tests) never touch the platform plugin.
abstract class ReminderScheduler {
  /// Whether this platform can schedule reminders at all (not in the browser).
  bool get isSupported;

  /// Asks the OS for notification permission. True if granted.
  Future<bool> requestPermission();

  /// Whether notifications are currently allowed.
  Future<bool> hasPermission();

  /// Makes exactly [reminders] the scheduled set: anything else is cancelled.
  Future<void> replaceAll(List<ScheduledReminder> reminders, DateTime now);

  /// Shows a notification immediately, to let the user confirm they work.
  Future<void> showTest();
}

/// Used where reminders are not possible (web) and as a safe default.
class UnsupportedReminderScheduler implements ReminderScheduler {
  const UnsupportedReminderScheduler();

  @override
  bool get isSupported => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<bool> hasPermission() async => false;
  @override
  Future<void> replaceAll(
    List<ScheduledReminder> reminders,
    DateTime now,
  ) async {}
  @override
  Future<void> showTest() async {}
}

class LocalNotificationScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _init;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Workout, water, weigh-in and check-in reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _ensureInit() => _init ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Unknown zone: fall back to UTC rather than failing to schedule.
      tz.setLocalLocation(tz.UTC);
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is requested when the user turns a reminder on, not here.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  bool get isSupported => !kIsWeb;

  @override
  Future<bool> requestPermission() async {
    await _ensureInit();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> hasPermission() async {
    await _ensureInit();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final p = await ios?.checkPermissions();
    return p?.isEnabled ?? false;
  }

  @override
  Future<void> replaceAll(
    List<ScheduledReminder> reminders,
    DateTime now,
  ) async {
    await _ensureInit();
    await _plugin.cancelAll();
    for (final r in reminders) {
      final at = nextOccurrence(now, r);
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: tz.TZDateTime(
          tz.local,
          at.year,
          at.month,
          at.day,
          at.hour,
          at.minute,
        ),
        notificationDetails: _details,
        // Inexact: no special alarm permission, may fire a few minutes late
        // under battery saver — fine for reminders.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: r.repeat == ReminderRepeat.weekly
            ? DateTimeComponents.dayOfWeekAndTime
            : DateTimeComponents.time,
      );
    }
  }

  @override
  Future<void> showTest() async {
    await _ensureInit();
    await _plugin.show(
      id: 999,
      title: 'VOIDFIT reminders are on',
      body: 'This is what your reminders will look like.',
      notificationDetails: _details,
    );
  }
}

/// Platform scheduler; overridden with a fake in tests.
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => kIsWeb
      ? const UnsupportedReminderScheduler()
      : LocalNotificationScheduler(),
);
