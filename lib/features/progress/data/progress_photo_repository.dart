import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';

/// Progress photos. Image files live in an app-private directory; the
/// database stores only paths relative to it, so a restored backup or a
/// changed app directory still resolves.
class ProgressPhotoRepository {
  ProgressPhotoRepository(this._db, this._photoDir);

  final AppDatabase _db;
  final Future<Directory> Function() _photoDir;

  static const folderName = 'progress_photos';

  /// All photos, newest first.
  Stream<List<ProgressPhoto>> watchPhotos() {
    final query = _db.select(_db.progressPhotos)
      ..orderBy([
        (p) => OrderingTerm.desc(p.recordedAt),
        (p) => OrderingTerm.desc(p.id),
      ]);
    return query.watch();
  }

  /// Copies [source] into the photo directory and records it.
  Future<int> addPhoto({
    required File source,
    required PhotoView view,
    required DateTime recordedAt,
    int? challengeId,
    int weekNumber = 0,
    String notes = '',
  }) async {
    final dir = await _photoDir();
    await dir.create(recursive: true);
    final ext = _extension(source.path);
    final name = '${recordedAt.millisecondsSinceEpoch}_${view.name}$ext';
    final copy = await source.copy('${dir.path}/$name');
    try {
      return await _db
          .into(_db.progressPhotos)
          .insert(
            ProgressPhotosCompanion.insert(
              recordedAt: recordedAt,
              weekNumber: weekNumber,
              viewType: view,
              imagePath: name,
              challengeId: Value(challengeId),
              notes: Value(notes),
            ),
          );
    } catch (_) {
      await copy.delete().catchError((_) => copy);
      rethrow;
    }
  }

  /// Removes the record, then its file. A missing file is not an error.
  Future<void> deletePhoto(ProgressPhoto photo) async {
    await (_db.delete(
      _db.progressPhotos,
    )..where((p) => p.id.equals(photo.id))).go();
    final file = await fileFor(photo);
    if (await file.exists()) await file.delete();
  }

  Future<File> fileFor(ProgressPhoto photo) async =>
      File('${(await _photoDir()).path}/${photo.imagePath}');

  static String _extension(String path) {
    final slash = path.lastIndexOf(RegExp(r'[/\\]'));
    final dot = path.lastIndexOf('.');
    if (dot <= slash || path.length - dot > 6) return '.jpg';
    return path.substring(dot).toLowerCase();
  }
}

Future<Directory> _defaultPhotoDir() async {
  final docs = await getApplicationDocumentsDirectory();
  return Directory('${docs.path}/${ProgressPhotoRepository.folderName}');
}

/// The photo directory. Overridden in tests.
final photoDirectoryProvider = Provider<Future<Directory> Function()>(
  (ref) => _defaultPhotoDir,
);

/// Resolved photo directory path, for building image file paths in widgets.
final photoDirectoryPathProvider = FutureProvider<String>(
  (ref) async => (await ref.watch(photoDirectoryProvider)()).path,
);

final progressPhotoRepositoryProvider = Provider<ProgressPhotoRepository>(
  (ref) => ProgressPhotoRepository(
    ref.watch(databaseProvider),
    ref.watch(photoDirectoryProvider),
  ),
);

final progressPhotosProvider = StreamProvider<List<ProgressPhoto>>(
  (ref) => ref.watch(progressPhotoRepositoryProvider).watchPhotos(),
);
