import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../transformation/data/challenge_repository.dart';
import '../../workouts/data/plan_repository.dart';
import '../../workouts/domain/session_models.dart';
import '../domain/reminder_schedule.dart';
import '../domain/reminder_settings.dart';
import 'reminder_scheduler.dart';
import 'reminder_settings_store.dart';

/// Keeps the scheduled notifications in step with the settings, the active
/// plan's weekdays and the active challenge. Watch it once from the app root.
///
/// Notification permission is only ever requested from the settings screen;
/// here we just skip scheduling while it is not granted, so enabling a reminder
/// later schedules everything immediately.
final reminderSyncProvider = FutureProvider<void>((ref) async {
  final scheduler = ref.watch(reminderSchedulerProvider);
  if (!scheduler.isSupported) return;
  final settings =
      ref.watch(reminderSettingsProvider).value ?? const ReminderSettings();
  final plan = ref.watch(activePlanProvider).value;
  final challenge = ref.watch(activeChallengeProvider).value;
  final now = ref.read(clockProvider)();

  if (!settings.anyEnabled || !await scheduler.hasPermission()) {
    await scheduler.replaceAll(const [], now);
    return;
  }
  final planned = <int, PlannedDay>{
    for (final d in plan?.days ?? const <PlanDayDetail>[])
      if (d.day.weekday != null)
        d.day.weekday!: PlannedDay(d.day.name, d.exercises.length),
  };
  await scheduler.replaceAll(
    buildReminders(
      settings,
      plannedDays: planned,
      hasChallenge: challenge != null,
    ),
    now,
  );
});
