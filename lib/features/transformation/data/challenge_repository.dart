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
