import 'reminder_settings.dart';

enum ReminderRepeat { daily, weekly }

/// A recurring notification, independent of any notification plugin.
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.repeat,
    this.weekday,
  });

  /// Stable per purpose (workout 100+weekday, water 200+n, weigh-in 300,
  /// check-in 400) so rescheduling replaces rather than duplicates.
  final int id;
  final String title;
  final String body;
  final ReminderTime time;
  final ReminderRepeat repeat;

  /// ISO weekday; set when [repeat] is weekly.
  final int? weekday;
}

/// A training day planned for a weekday.
class PlannedDay {
  const PlannedDay(this.name, this.exerciseCount);
  final String name;
  final int exerciseCount;
}

const _maxWaterReminders = 12;

/// Every notification that should currently be scheduled.
///
/// [plannedDays] maps ISO weekday to the active plan's day; days with no
/// exercises produce no reminder. Check-in reminders only exist while a
/// challenge is running ([hasChallenge]).
List<ScheduledReminder> buildReminders(
  ReminderSettings s, {
  required Map<int, PlannedDay> plannedDays,
  required bool hasChallenge,
}) {
  final out = <ScheduledReminder>[];

  if (s.workoutEnabled) {
    for (final e in plannedDays.entries) {
      final day = e.value;
      if (day.exerciseCount == 0) continue;
      out.add(
        ScheduledReminder(
          id: 100 + e.key,
          title: 'Time to train',
          body:
              '${day.name} today · ${day.exerciseCount} '
              '${day.exerciseCount == 1 ? 'exercise' : 'exercises'} planned.',
          time: s.workoutTime,
          repeat: ReminderRepeat.weekly,
          weekday: e.key,
        ),
      );
    }
  }

  if (s.waterEnabled) {
    var n = 0;
    for (
      var hour = s.waterStartHour;
      hour <= s.waterEndHour && n < _maxWaterReminders;
      hour += s.waterIntervalHours
    ) {
      out.add(
        ScheduledReminder(
          id: 200 + n,
          title: 'Drink some water',
          body: 'Keep up with your daily water target.',
          time: ReminderTime(hour, 0),
          repeat: ReminderRepeat.daily,
        ),
      );
      n++;
    }
  }

  if (s.weighInEnabled) {
    out.add(
      ScheduledReminder(
        id: 300,
        title: 'Weigh-in',
        body: 'Log your weight to keep your trend up to date.',
        time: s.weighInTime,
        repeat: ReminderRepeat.weekly,
        weekday: s.weighInWeekday,
      ),
    );
  }

  if (s.checkInEnabled && hasChallenge) {
    out.add(
      ScheduledReminder(
        id: 400,
        title: 'Weekly check-in',
        body: 'How did this week go? Take a minute to reflect.',
        time: s.checkInTime,
        repeat: ReminderRepeat.weekly,
        weekday: s.checkInWeekday,
      ),
    );
  }
  return out;
}

/// First moment at or after [now] that [r] fires, in local wall-clock time.
/// A reminder at exactly [now] counts as already fired.
DateTime nextOccurrence(DateTime now, ScheduledReminder r) {
  var candidate = DateTime(
    now.year,
    now.month,
    now.day,
    r.time.hour,
    r.time.minute,
  );
  if (r.repeat == ReminderRepeat.weekly) {
    final ahead = (r.weekday! - candidate.weekday) % 7;
    candidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day + ahead,
      r.time.hour,
      r.time.minute,
    );
    if (!candidate.isAfter(now)) {
      candidate = DateTime(
        candidate.year,
        candidate.month,
        candidate.day + 7,
        r.time.hour,
        r.time.minute,
      );
    }
  } else if (!candidate.isAfter(now)) {
    candidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day + 1,
      r.time.hour,
      r.time.minute,
    );
  }
  return candidate;
}
