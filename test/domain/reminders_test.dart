import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/reminders/domain/reminder_schedule.dart';
import 'package:voidfit/features/reminders/domain/reminder_settings.dart';

void main() {
  const planned = {
    1: PlannedDay('Chest', 5),
    3: PlannedDay('Legs', 1),
    5: PlannedDay('Empty', 0),
  };

  test('nothing is scheduled by default', () {
    expect(
      buildReminders(
        const ReminderSettings(),
        plannedDays: planned,
        hasChallenge: true,
      ),
      isEmpty,
    );
    expect(const ReminderSettings().anyEnabled, isFalse);
  });

  test('workout reminders: one weekly per planned day with exercises', () {
    final r = buildReminders(
      const ReminderSettings(workoutEnabled: true),
      plannedDays: planned,
      hasChallenge: false,
    );
    expect(r.map((x) => x.id), [101, 103]);
    expect(r.first.weekday, 1);
    expect(r.first.repeat, ReminderRepeat.weekly);
    expect(r.first.time, const ReminderTime(18, 0));
    expect(r.first.body, 'Chest today · 5 exercises planned.');
    expect(r.last.body, 'Legs today · 1 exercise planned.');
  });

  test('water reminders span the window at the interval', () {
    final r = buildReminders(
      const ReminderSettings(
        waterEnabled: true,
        waterStartHour: 9,
        waterEndHour: 21,
        waterIntervalHours: 3,
      ),
      plannedDays: const {},
      hasChallenge: false,
    );
    expect(r.map((x) => x.time.hour), [9, 12, 15, 18, 21]);
    expect(r.every((x) => x.repeat == ReminderRepeat.daily), isTrue);
    expect(r.map((x) => x.id).toSet(), hasLength(5));
  });

  test('water reminders are capped', () {
    final r = buildReminders(
      const ReminderSettings(
        waterEnabled: true,
        waterStartHour: 0,
        waterEndHour: 23,
        waterIntervalHours: 1,
      ),
      plannedDays: const {},
      hasChallenge: false,
    );
    expect(r, hasLength(12));
  });

  test('check-in reminder needs an active challenge', () {
    const s = ReminderSettings(checkInEnabled: true);
    expect(
      buildReminders(s, plannedDays: const {}, hasChallenge: false),
      isEmpty,
    );
    final r = buildReminders(s, plannedDays: const {}, hasChallenge: true);
    expect(r.single.id, 400);
    expect(r.single.weekday, DateTime.sunday);
  });

  test('ids never collide across kinds', () {
    final r = buildReminders(
      const ReminderSettings(
        workoutEnabled: true,
        waterEnabled: true,
        weighInEnabled: true,
        checkInEnabled: true,
      ),
      plannedDays: planned,
      hasChallenge: true,
    );
    expect(r.map((x) => x.id).toSet(), hasLength(r.length));
  });

  group('nextOccurrence', () {
    // Wednesday 16 Dec 2026, 09:00.
    final now = DateTime(2026, 12, 16, 9);
    ScheduledReminder daily(int h, int m) => ScheduledReminder(
      id: 1,
      title: '',
      body: '',
      time: ReminderTime(h, m),
      repeat: ReminderRepeat.daily,
    );
    ScheduledReminder weekly(int weekday, int h) => ScheduledReminder(
      id: 1,
      title: '',
      body: '',
      time: ReminderTime(h, 0),
      repeat: ReminderRepeat.weekly,
      weekday: weekday,
    );

    test('daily: later today, else tomorrow', () {
      expect(
        nextOccurrence(now, daily(18, 30)),
        DateTime(2026, 12, 16, 18, 30),
      );
      expect(nextOccurrence(now, daily(7, 0)), DateTime(2026, 12, 17, 7));
      expect(nextOccurrence(now, daily(9, 0)), DateTime(2026, 12, 17, 9));
    });

    test('weekly: this week if still ahead, else next week', () {
      expect(
        nextOccurrence(now, weekly(DateTime.wednesday, 18)),
        DateTime(2026, 12, 16, 18),
      );
      expect(
        nextOccurrence(now, weekly(DateTime.wednesday, 8)),
        DateTime(2026, 12, 23, 8),
      );
      expect(
        nextOccurrence(now, weekly(DateTime.friday, 8)),
        DateTime(2026, 12, 18, 8),
      );
      expect(
        nextOccurrence(now, weekly(DateTime.monday, 8)),
        DateTime(2026, 12, 21, 8),
      );
    });

    test('crosses month and year ends', () {
      final nye = DateTime(2026, 12, 31, 23, 30);
      expect(nextOccurrence(nye, daily(8, 0)), DateTime(2027, 1, 1, 8));
      expect(
        nextOccurrence(nye, weekly(DateTime.monday, 8)),
        DateTime(2027, 1, 4, 8),
      );
    });
  });

  group('settings json', () {
    test('round trips', () {
      const s = ReminderSettings(
        workoutEnabled: true,
        workoutTime: ReminderTime(6, 45),
        waterEnabled: true,
        waterStartHour: 8,
        waterEndHour: 20,
        waterIntervalHours: 2,
        weighInEnabled: true,
        weighInWeekday: 6,
        checkInEnabled: true,
        checkInWeekday: 5,
        checkInTime: ReminderTime(20, 15),
      );
      final back = ReminderSettings.fromJson(s.toJson());
      expect(back.toJson(), s.toJson());
    });

    test('garbage falls back to defaults', () {
      final s = ReminderSettings.fromJson({
        'workoutEnabled': 'yes',
        'workoutTime': [99, 5],
        'waterIntervalHours': 0,
        'weighInWeekday': 9,
        'waterStartHour': 20,
        'waterEndHour': 6,
      });
      const d = ReminderSettings();
      expect(s.workoutEnabled, d.workoutEnabled);
      expect(s.workoutTime, d.workoutTime);
      expect(s.waterIntervalHours, d.waterIntervalHours);
      expect(s.weighInWeekday, d.weighInWeekday);
      expect(s.waterStartHour, d.waterStartHour); // end < start rejected
      expect(s.waterEndHour, d.waterEndHour);
    });
  });
}
