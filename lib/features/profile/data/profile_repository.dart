import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';

class ProfileRepository {
  ProfileRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  SimpleSelectStatement<$UserProfilesTable, UserProfile> get _query =>
      _db.select(_db.userProfiles)
        ..where((p) => p.id.equals(AppDatabase.profileRowId));

  Stream<UserProfile> watchProfile() => _query.watchSingle();

  Future<UserProfile> getProfile() => _query.getSingle();

  /// Persists [profile]; `id` and `createdAt` are preserved.
  Future<void> saveProfile(UserProfile profile) async {
    final updated = profile.copyWith(updatedAt: _clock());
    await (_db.update(_db.userProfiles)
          ..where((p) => p.id.equals(AppDatabase.profileRowId)))
        .write(updated.toCompanion(false).copyWith(id: const Value.absent()));
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) =>
      ProfileRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final profileProvider = StreamProvider<UserProfile>(
  (ref) => ref.watch(profileRepositoryProvider).watchProfile(),
);
