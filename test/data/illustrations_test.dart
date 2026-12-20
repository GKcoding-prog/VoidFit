import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/seed/exercise_seed.dart';
import 'package:voidfit/core/database/seed/exercise_seed_v3.dart';
import 'package:voidfit/core/database/seed/exercise_seed_v5.dart';
import 'package:voidfit/features/exercises/illustrations/exercise_photos.dart';
import 'package:voidfit/features/exercises/illustrations/figure.dart';
import 'package:voidfit/features/exercises/illustrations/kit_illustrations.dart';
import 'package:voidfit/features/exercises/illustrations/library.dart';
import 'package:voidfit/features/exercises/presentation/exercise_detail_screen.dart';

void main() {
  final seeds = [...exerciseSeeds, ...exerciseSeedsV3, ...exerciseSeedsV5];

  test('every built-in exercise has an illustration', () {
    final missing = [
      for (final s in seeds)
        if (illustrationFor(s.name) == null) s.name,
    ];
    expect(missing, isEmpty);
  });

  test('no illustration without a matching built-in', () {
    final names = {for (final s in seeds) s.name.toLowerCase()};
    expect(illustratedExercises.where((n) => !names.contains(n)), isEmpty);
  });

  test('built-in names are unique', () {
    final names = seeds.map((s) => s.name.toLowerCase()).toList();
    expect(names.toSet(), hasLength(names.length));
  });

  test('custom names have no illustration; lookup ignores case', () {
    expect(illustrationFor('My weird move'), isNull);
    expect(illustrationFor('  PUSH-UP '), isNotNull);
  });

  test('limbs keep their length through the animation', () {
    for (final name in illustratedExercises) {
      final m = illustrationFor(name)!;
      for (final t in [0.0, 0.3, 0.5, 1.0]) {
        final s = m.frame(t);
        expect(
          (s[Joint.elbowNear] - s[Joint.shoulder]).distance,
          closeTo(Bone.upperArm, 0.01),
          reason: '$name @ $t',
        );
        expect(
          (s[Joint.ankleNear] - s[Joint.kneeNear]).distance,
          closeTo(Bone.shin, 0.01),
          reason: '$name @ $t',
        );
      }
    }
  });

  test('every photo mapping points at both frames and a built-in', () {
    final names = {for (final s in seeds) s.name.toLowerCase()};
    for (final e in exercisePhotos.entries) {
      expect(names, contains(e.key));
      for (final i in [0, 1]) {
        expect(
          File('assets/exercises/${e.value}/$i.jpg').existsSync(),
          isTrue,
          reason: '${e.key} frame $i',
        );
      }
    }
  });

  test('every illustration-kit mapping is a built-in with real frames', () {
    final names = {for (final s in seeds) s.name.toLowerCase()};
    for (final e in kitSlugs.entries) {
      expect(names, contains(e.key));
      final kit = kitExerciseFor(e.key);
      expect(kit, isNotNull, reason: e.value);
      expect(kit!.frames, hasLength(3), reason: e.value);
    }
    // Most of the library uses the kit's drawings.
    expect(kitSlugs.length, greaterThanOrEqualTo(100));
  });

  test('library mixes bodyweight and gym exercises', () {
    final gym = seeds.where((s) => s.equipment.isGym).length;
    expect(gym, greaterThanOrEqualTo(40));
    expect(seeds.length - gym, greaterThanOrEqualTo(60));
    expect(ExerciseStyle.of(Equipment.cable), ExerciseStyle.gym);
    expect(ExerciseStyle.of(Equipment.rings), ExerciseStyle.bodyweight);
  });

  test('instructions split into steps', () {
    expect(instructionSteps('Stand tall. Lift it!  Lower slowly.'), [
      'Stand tall.',
      'Lift it!',
      'Lower slowly.',
    ]);
    expect(instructionSteps('Hold 30–45° then press'), [
      'Hold 30–45° then press',
    ]);
    expect(instructionSteps('  '), isEmpty);
  });
}
