import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/workouts/domain/personal_records.dart';

SetPerformance s(
  int session,
  int day, {
  int exercise = 1,
  int? reps,
  int? seconds,
  double added = 0,
  double assist = 0,
}) => SetPerformance(
  sessionId: session,
  exerciseId: exercise,
  exerciseName: 'Ex $exercise',
  performedAt: DateTime(2026, 12, day),
  repetitions: reps,
  durationSeconds: seconds,
  addedWeightKg: added,
  assistanceWeightKg: assist,
);

void main() {
  test('first session is a baseline, not a record', () {
    expect(detectPersonalRecords([s(1, 1, reps: 8)]), isEmpty);
  });

  test('beating the previous best is a record; equalling is not', () {
    final records = detectPersonalRecords([
      s(1, 1, reps: 8),
      s(1, 1, reps: 6),
      s(2, 3, reps: 8),
      s(3, 5, reps: 9),
    ]);
    expect(records, hasLength(1));
    expect(records.single.value, 9);
    expect(records.single.previousBest, 8);
    expect(records.single.kind, RecordKind.bodyweightReps);
  });

  test('one record per session even with several improving sets', () {
    final records = detectPersonalRecords([
      s(1, 1, reps: 5),
      s(2, 2, reps: 6),
      s(2, 2, reps: 7),
    ]);
    expect(records, hasLength(1));
    expect(records.single.value, 7);
  });

  test('assisted sets never count; weighted tracked separately', () {
    final records = detectPersonalRecords([
      s(1, 1, reps: 8),
      s(2, 2, reps: 12, assist: 20),
      s(2, 2, reps: 5, added: 5),
      s(3, 3, reps: 5, added: 7.5),
    ]);
    expect(records, hasLength(1));
    expect(records.single.kind, RecordKind.addedLoad);
    expect(records.single.value, 7.5);
  });

  test('tracks holds by duration and orders newest first', () {
    final records = detectPersonalRecords([
      s(1, 1, exercise: 2, seconds: 45),
      s(1, 1, reps: 5),
      s(2, 2, exercise: 2, seconds: 60),
      s(3, 4, reps: 6),
    ]);
    expect(records.map((r) => r.exerciseId), [1, 2]);
    expect(records.last.kind, RecordKind.duration);
  });
}
