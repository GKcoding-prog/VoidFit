import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/reminders/data/reminder_scheduler.dart';
import 'package:voidfit/features/reminders/domain/reminder_schedule.dart';

/// Fresh in-memory database, seeded exactly like a first launch.
AppDatabase testDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

/// Records what would be scheduled, without touching the platform plugin.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({this.granted = true});

  bool granted;
  int permissionRequests = 0;
  int tests = 0;
  List<ScheduledReminder> scheduled = const [];

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<void> replaceAll(
    List<ScheduledReminder> reminders,
    DateTime now,
  ) async {
    scheduled = reminders;
  }

  @override
  Future<void> showTest() async => tests++;
}
