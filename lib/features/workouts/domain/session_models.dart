import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';

/// Default rest when a session wasn't started from a plan day.
const int defaultRestSeconds = 120;

/// The load of a set expressed in the log's [LoadMode]: added weight for
/// weighted work, assistance for assisted work, nothing for bodyweight.
double loadOf(ExerciseSet set, LoadMode mode) => switch (mode) {
  LoadMode.bodyweight => 0,
  LoadMode.weighted => set.addedWeightKg,
  LoadMode.assisted => set.assistanceWeightKg,
};

/// An exercise within a session, with its sets and the previous performance.
class LoggedExercise {
  const LoggedExercise({
    required this.log,
    required this.exercise,
    required this.sets,
    required this.previousSets,
    required this.restSeconds,
    this.targetRepsMin,
    this.targetRepsMax,
  });

  final ExerciseLog log;
  final Exercise exercise;

  /// Ordered by set number.
  final List<ExerciseSet> sets;

  /// Completed sets of the most recent *other* finished session that included
  /// this exercise (empty if never performed).
  final List<ExerciseSet> previousSets;
  final int restSeconds;
  final int? targetRepsMin;
  final int? targetRepsMax;

  bool get isDuration => exercise.trackingType == TrackingType.duration;
  LoadMode get loadMode => log.loadMode;
}

class SessionDetail {
  const SessionDetail({required this.session, required this.exercises});

  final WorkoutSession session;
  final List<LoggedExercise> exercises;

  bool get isActive => session.completedAt == null;

  SessionTotals get totals => computeTotals(exercises);
}

class SessionTotals {
  const SessionTotals({
    required this.completedSets,
    required this.totalReps,
    required this.totalHoldSeconds,
    required this.addedLoadVolumeKg,
  });

  final int completedSets;
  final int totalReps;
  final int totalHoldSeconds;

  /// Σ reps × added kg over weighted sets only. Bodyweight is deliberately
  /// excluded: there is no honest way to attribute a fraction of body mass to
  /// each movement, so no such number is invented.
  final double addedLoadVolumeKg;
}

SessionTotals computeTotals(List<LoggedExercise> exercises) {
  var sets = 0;
  var reps = 0;
  var hold = 0;
  var volume = 0.0;
  for (final e in exercises) {
    for (final s in e.sets.where((s) => s.completed)) {
      sets++;
      reps += s.repetitions ?? 0;
      hold += s.durationSeconds ?? 0;
      if (e.loadMode == LoadMode.weighted) {
        volume += (s.repetitions ?? 0) * s.addedWeightKg;
      }
    }
  }
  return SessionTotals(
    completedSets: sets,
    totalReps: reps,
    totalHoldSeconds: hold,
    addedLoadVolumeKg: volume,
  );
}

/// A finished session in the history list.
class SessionSummary {
  const SessionSummary({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.completedAt,
    required this.duration,
    required this.exerciseCount,
    required this.completedSets,
    required this.totalReps,
  });

  final int id;
  final String name;
  final DateTime startedAt;
  final DateTime completedAt;
  final Duration duration;
  final int exerciseCount;
  final int completedSets;
  final int totalReps;
}

/// A plan day with its exercises, for editors and the start sheet.
class PlanDayDetail {
  const PlanDayDetail({required this.day, required this.exercises});
  final WorkoutDay day;
  final List<PlannedExercise> exercises;
}

class PlannedExercise {
  const PlannedExercise({required this.entry, required this.exercise});
  final WorkoutDayExercise entry;
  final Exercise exercise;
}

class PlanDetail {
  const PlanDetail({required this.plan, required this.days});
  final WorkoutPlan plan;
  final List<PlanDayDetail> days;
}

class PlanSummary {
  const PlanSummary({
    required this.plan,
    required this.dayCount,
    required this.scheduledDayCount,
  });
  final WorkoutPlan plan;
  final int dayCount;
  final int scheduledDayCount;
}

/// Thrown when starting a session while another one is still in progress.
class ActiveSessionExistsException implements Exception {
  const ActiveSessionExistsException(this.sessionId);
  final int sessionId;
}
