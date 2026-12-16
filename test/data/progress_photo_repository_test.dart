import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/progress/data/progress_photo_repository.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late Directory tmp;
  late ProgressPhotoRepository repo;
  final now = DateTime(2026, 12, 16, 9);

  setUp(() async {
    db = testDatabase();
    tmp = await Directory.systemTemp.createTemp('voidfit_photos');
    repo = ProgressPhotoRepository(
      db,
      () async => Directory('${tmp.path}/photos'),
    );
  });
  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<File> source(String name) async =>
      File('${tmp.path}/$name')..writeAsBytesSync([1, 2, 3]);

  test('copies the file and stores a relative path', () async {
    await repo.addPhoto(
      source: await source('IMG_1.JPG'),
      view: PhotoView.sideRelaxed,
      recordedAt: now,
      weekNumber: 3,
    );
    final photo = (await repo.watchPhotos().first).single;
    expect(photo.imagePath, '${now.millisecondsSinceEpoch}_sideRelaxed.jpg');
    expect(photo.weekNumber, 3);
    expect(await (await repo.fileFor(photo)).readAsBytes(), [1, 2, 3]);
  });

  test('lists newest first and delete removes the file', () async {
    await repo.addPhoto(
      source: await source('a.png'),
      view: PhotoView.frontRelaxed,
      recordedAt: now.subtract(const Duration(days: 7)),
    );
    await repo.addPhoto(
      source: await source('b'),
      view: PhotoView.frontRelaxed,
      recordedAt: now,
    );
    final photos = await repo.watchPhotos().first;
    expect(photos.first.recordedAt, now);
    expect(photos.first.imagePath, endsWith('.jpg'));
    expect(photos.last.imagePath, endsWith('.png'));

    final file = await repo.fileFor(photos.first);
    await repo.deletePhoto(photos.first);
    expect(await file.exists(), isFalse);
    expect(await repo.watchPhotos().first, hasLength(1));
  });
}
