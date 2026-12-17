import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/transformation/data/challenge_repository.dart';
import 'package:voidfit/features/transformation/domain/challenge_progress.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late ChallengeRepository repo;
  late int challengeId;
  final t = DateTime(2026, 12, 16, 9);

  setUp(() async {
    db = testDatabase();
    repo = ChallengeRepository(db);
    challengeId = await repo.startChallenge(
      name: '7-week',
      weeks: 7,
      startDate: DateTime(2026, 12, 14),
    );
  });
  tearDown(() => db.close());

  test('one check-in per week: saving again replaces it', () async {
    await repo.saveCheckIn(
      challengeId: challengeId,
      week: 1,
      at: t,
      feeling: 3,
      notes: ' first draft ',
    );
    await repo.saveCheckIn(
      challengeId: challengeId,
      week: 1,
      at: t.add(const Duration(days: 1)),
      feeling: 5,
      notes: 'Final',
    );
    final list = await repo.watchCheckIns(challengeId).first;
    expect(list, hasLength(1));
    expect(list.single.feeling, 5);
    expect(list.single.notes, 'Final');
    expect(list.single.recordedAt, t.add(const Duration(days: 1)));
  });

  test('newest week first; feeling and notes are optional', () async {
    for (final w in [1, 3, 2]) {
      await repo.saveCheckIn(challengeId: challengeId, week: w, at: t);
    }
    final list = await repo.watchCheckIns(challengeId).first;
    expect(list.map((c) => c.weekNumber), [3, 2, 1]);
    expect(list.first.feeling, isNull);
    expect(list.first.notes, '');
  });

  test('constraints reject week 0 and feeling outside 1..5', () async {
    expect(
      repo.saveCheckIn(challengeId: challengeId, week: 0, at: t),
      throwsA(isA<Exception>()),
    );
    expect(
      repo.saveCheckIn(challengeId: challengeId, week: 1, at: t, feeling: 6),
      throwsA(isA<Exception>()),
    );
  });

  test('check-ins are removed with their challenge', () async {
    await repo.saveCheckIn(challengeId: challengeId, week: 1, at: t);
    await (db.delete(
      db.challenges,
    )..where((c) => c.id.equals(challengeId))).go();
    expect(await db.select(db.challengeCheckIns).get(), isEmpty);
  });

  test('deleteCheckIn removes only that one', () async {
    await repo.saveCheckIn(challengeId: challengeId, week: 1, at: t);
    await repo.saveCheckIn(challengeId: challengeId, week: 2, at: t);
    final first = (await repo.watchCheckIns(challengeId).first).last;
    await repo.deleteCheckIn(first.id);
    expect(
      (await repo.watchCheckIns(challengeId).first).map((c) => c.weekNumber),
      [2],
    );
  });

  test('challenge week boundaries', () {
    final start = DateTime(2026, 12, 14);
    expect(challengeWeekStart(start, 1), DateTime(2026, 12, 14));
    expect(challengeWeekStart(start, 3), DateTime(2026, 12, 28));
    expect(isInChallengeWeek(start, 1, DateTime(2026, 12, 20, 23)), isTrue);
    expect(isInChallengeWeek(start, 1, DateTime(2026, 12, 21)), isFalse);
    expect(isInChallengeWeek(start, 2, DateTime(2026, 12, 21)), isTrue);
  });
}
