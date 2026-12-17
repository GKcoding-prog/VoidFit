import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/date_utils.dart';

class ChallengeRepository {
  ChallengeRepository(this._db);

  final AppDatabase _db;

  Stream<Challenge?> watchActiveChallenge() {
    final query = _db.select(_db.challenges)
      ..where((c) => c.isActive.equals(true))
      ..orderBy([(c) => OrderingTerm.desc(c.startDate)])
      ..limit(1);
    return query.watchSingleOrNull();
  }

  /// Check-ins of [challengeId], newest week first.
  Stream<List<ChallengeCheckIn>> watchCheckIns(int challengeId) {
    return (_db.select(_db.challengeCheckIns)
          ..where((c) => c.challengeId.equals(challengeId))
          ..orderBy([(c) => OrderingTerm.desc(c.weekNumber)]))
        .watch();
  }

  /// Creates or replaces the check-in for [week] of [challengeId].
  Future<void> saveCheckIn({
    required int challengeId,
    required int week,
    required DateTime at,
    int? feeling,
    String notes = '',
  }) {
    return _db
        .into(_db.challengeCheckIns)
        .insert(
          ChallengeCheckInsCompanion.insert(
            challengeId: challengeId,
            weekNumber: week,
            recordedAt: at,
            feeling: Value(feeling),
            notes: Value(notes.trim()),
          ),
          onConflict: DoUpdate(
            (old) => ChallengeCheckInsCompanion(
              recordedAt: Value(at),
              feeling: Value(feeling),
              notes: Value(notes.trim()),
            ),
            target: [
              _db.challengeCheckIns.challengeId,
              _db.challengeCheckIns.weekNumber,
            ],
          ),
        );
  }

  Future<void> deleteCheckIn(int id) =>
      (_db.delete(_db.challengeCheckIns)..where((c) => c.id.equals(id))).go();

  /// Starts a new challenge on [startDate]; any currently active challenge
  /// is deactivated in the same transaction (only one runs at a time).
  Future<int> startChallenge({
    required String name,
    required int weeks,
    required DateTime startDate,
  }) {
    return _db.transaction(() async {
      await (_db.update(_db.challenges)..where((c) => c.isActive.equals(true)))
          .write(const ChallengesCompanion(isActive: Value(false)));
      return _db
          .into(_db.challenges)
          .insert(
            ChallengesCompanion.insert(
              name: name,
              startDate: startDate.startOfDay,
              durationWeeks: weeks,
            ),
          );
    });
  }
}

final challengeRepositoryProvider = Provider<ChallengeRepository>(
  (ref) => ChallengeRepository(ref.watch(databaseProvider)),
);

final activeChallengeProvider = StreamProvider<Challenge?>(
  (ref) => ref.watch(challengeRepositoryProvider).watchActiveChallenge(),
);

final checkInsProvider = StreamProvider.family<List<ChallengeCheckIn>, int>(
  (ref, challengeId) =>
      ref.watch(challengeRepositoryProvider).watchCheckIns(challengeId),
);
