import '../../../core/constants/enums.dart';

/// How hard an exercise works a muscle.
enum MuscleLoad { none, secondary, primary }

/// Which muscles an exercise works, for highlighting on the body.
class MuscleMap {
  const MuscleMap({this.primary = const {}, this.secondary = const {}});
  final Set<MuscleGroup> primary;
  final Set<MuscleGroup> secondary;

  static const empty = MuscleMap();

  MuscleLoad of(MuscleGroup m) => primary.contains(m)
      ? MuscleLoad.primary
      : secondary.contains(m)
      ? MuscleLoad.secondary
      : MuscleLoad.none;

  @override
  bool operator ==(Object other) =>
      other is MuscleMap &&
      other.primary.length == primary.length &&
      other.secondary.length == secondary.length &&
      other.primary.containsAll(primary) &&
      other.secondary.containsAll(secondary);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(primary),
    Object.hashAllUnordered(secondary),
  );
}
