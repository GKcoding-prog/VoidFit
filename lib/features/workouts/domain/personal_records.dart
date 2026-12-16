/// One completed set, flattened with the context needed for record detection.
class SetPerformance {
  const SetPerformance({
    required this.sessionId,
    required this.exerciseId,
    required this.exerciseName,
    required this.performedAt,
    this.repetitions,
    this.durationSeconds,
    this.addedWeightKg = 0,
    this.assistanceWeightKg = 0,
  });

  final int sessionId;
  final int exerciseId;
  final String exerciseName;
  final DateTime performedAt;
  final int? repetitions;
  final int? durationSeconds;
  final double addedWeightKg;
  final double assistanceWeightKg;
}

/// What kind of best a record represents. Assisted sets never count as
/// records; bodyweight and weighted performances are tracked separately.
enum RecordKind {
  bodyweightReps('Max reps'),
  addedLoad('Max added load'),
  duration('Longest hold');

  const RecordKind(this.label);
  final String label;
}

class PersonalRecord {
  const PersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.kind,
    required this.value,
    required this.previousBest,
    required this.achievedAt,
    required this.sessionId,
  });

  final int exerciseId;
  final String exerciseName;
  final RecordKind kind;

  /// Reps, kilograms or seconds depending on [kind].
  final num value;
  final num previousBest;
  final DateTime achievedAt;
  final int sessionId;
}

({RecordKind kind, num value})? _measure(SetPerformance s) {
  if (s.assistanceWeightKg > 0) return null;
  if (s.durationSeconds != null && s.durationSeconds! > 0) {
    return (kind: RecordKind.duration, value: s.durationSeconds!);
  }
  if (s.repetitions == null || s.repetitions! <= 0) return null;
  if (s.addedWeightKg > 0) {
    return (kind: RecordKind.addedLoad, value: s.addedWeightKg);
  }
  return (kind: RecordKind.bodyweightReps, value: s.repetitions!);
}

/// Detects personal records across sessions.
///
/// A session sets a record when its best value for an (exercise, kind)
/// strictly exceeds the best of all *earlier* sessions. The first session
/// for an exercise establishes a baseline and is not itself a record.
/// Returns records newest first.
List<PersonalRecord> detectPersonalRecords(List<SetPerformance> sets) {
  // Session bests keyed by (sessionId, exerciseId, kind).
  final sessionBests = <(int, int, RecordKind), SetPerformance>{};
  final sessionValues = <(int, int, RecordKind), num>{};
  for (final s in sets) {
    final m = _measure(s);
    if (m == null) continue;
    final key = (s.sessionId, s.exerciseId, m.kind);
    final current = sessionValues[key];
    if (current == null || m.value > current) {
      sessionValues[key] = m.value;
      sessionBests[key] = s;
    }
  }

  final ordered = sessionValues.keys.toList()
    ..sort((a, b) {
      final byTime = sessionBests[a]!.performedAt.compareTo(
        sessionBests[b]!.performedAt,
      );
      return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
    });

  final allTimeBest = <(int, RecordKind), num>{};
  final records = <PersonalRecord>[];
  for (final key in ordered) {
    final perf = sessionBests[key]!;
    final value = sessionValues[key]!;
    final bestKey = (key.$2, key.$3);
    final previous = allTimeBest[bestKey];
    if (previous != null && value > previous) {
      records.add(
        PersonalRecord(
          exerciseId: perf.exerciseId,
          exerciseName: perf.exerciseName,
          kind: key.$3,
          value: value,
          previousBest: previous,
          achievedAt: perf.performedAt,
          sessionId: perf.sessionId,
        ),
      );
    }
    if (previous == null || value > previous) allTimeBest[bestKey] = value;
  }
  return records.reversed.toList();
}

/// The best value ever recorded for an (exercise, kind) pair.
class ExerciseBest {
  const ExerciseBest({
    required this.exerciseId,
    required this.exerciseName,
    required this.kind,
    required this.value,
    required this.achievedAt,
  });

  final int exerciseId;
  final String exerciseName;
  final RecordKind kind;
  final num value;

  /// When the best was first reached.
  final DateTime achievedAt;
}

/// All-time bests, sorted by exercise name then kind. Unlike
/// [detectPersonalRecords] this includes first-session baselines.
List<ExerciseBest> allTimeBests(List<SetPerformance> sets) {
  final bests = <(int, RecordKind), ExerciseBest>{};
  for (final s in sets) {
    final m = _measure(s);
    if (m == null) continue;
    final key = (s.exerciseId, m.kind);
    final current = bests[key];
    if (current == null ||
        m.value > current.value ||
        (m.value == current.value &&
            s.performedAt.isBefore(current.achievedAt))) {
      bests[key] = ExerciseBest(
        exerciseId: s.exerciseId,
        exerciseName: s.exerciseName,
        kind: m.kind,
        value: m.value,
        achievedAt: s.performedAt,
      );
    }
  }
  return bests.values.toList()..sort((a, b) {
    final byName = a.exerciseName.toLowerCase().compareTo(
      b.exerciseName.toLowerCase(),
    );
    return byName != 0 ? byName : a.kind.index.compareTo(b.kind.index);
  });
}
