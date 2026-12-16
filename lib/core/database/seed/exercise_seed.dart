import '../../constants/enums.dart';

/// Reference definition for a built-in library exercise.
class ExerciseSeed {
  const ExerciseSeed({
    required this.name,
    required this.primary,
    this.secondary = const [],
    required this.equipment,
    required this.category,
    required this.difficulty,
    this.tracking = TrackingType.reps,
    required this.instructions,
  });

  final String name;
  final MuscleGroup primary;
  final List<MuscleGroup> secondary;
  final Equipment equipment;
  final ExerciseCategory category;
  final Difficulty difficulty;
  final TrackingType tracking;
  final String instructions;
}

/// Built-in calisthenics library. This is reference content, not user data.
const List<ExerciseSeed> exerciseSeeds = [
  ExerciseSeed(
    name: 'Pull-up',
    primary: MuscleGroup.lats,
    secondary: [
      MuscleGroup.upperBack,
      MuscleGroup.biceps,
      MuscleGroup.forearms,
    ],
    equipment: Equipment.pullUpBar,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.intermediate,
    instructions:
        'Hang from the bar with an overhand grip slightly wider than shoulders. '
        'Depress the shoulder blades, then pull until the chin clears the bar. '
        'Lower under control to a full dead hang.',
  ),
  ExerciseSeed(
    name: 'Chin-up',
    primary: MuscleGroup.lats,
    secondary: [MuscleGroup.biceps, MuscleGroup.upperBack],
    equipment: Equipment.pullUpBar,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.intermediate,
    instructions:
        'Hang with a shoulder-width underhand grip. Pull the chest toward the '
        'bar, keeping elbows close to the body, then lower to a full hang.',
  ),
  ExerciseSeed(
    name: 'Wide-grip pull-up',
    primary: MuscleGroup.lats,
    secondary: [MuscleGroup.upperBack, MuscleGroup.rearDelts],
    equipment: Equipment.pullUpBar,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.advanced,
    instructions:
        'Take an overhand grip about 1.5× shoulder width. Pull with the elbows '
        'driving down and out until the chin clears the bar. Lower fully.',
  ),
  ExerciseSeed(
    name: 'Scapular pull-up',
    primary: MuscleGroup.upperBack,
    secondary: [MuscleGroup.lats],
    equipment: Equipment.pullUpBar,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'From a dead hang with straight arms, pull the shoulder blades down and '
        'back to lift the body slightly. Pause, then relax back to the hang.',
  ),
  ExerciseSeed(
    name: 'Inverted row',
    primary: MuscleGroup.upperBack,
    secondary: [MuscleGroup.lats, MuscleGroup.rearDelts, MuscleGroup.biceps],
    equipment: Equipment.lowBar,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Lie under a bar or sturdy table with the body straight and heels on '
        'the floor. Pull the chest to the bar, squeeze the shoulder blades, '
        'and lower with control. Lower the bar or elevate the feet to progress.',
  ),
  ExerciseSeed(
    name: 'Push-up',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.triceps, MuscleGroup.shoulders, MuscleGroup.abs],
    equipment: Equipment.none,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Hands slightly wider than shoulders, body in a straight line. Lower '
        'until the chest nearly touches the floor, elbows around 45°, then '
        'press back up to full lockout.',
  ),
  ExerciseSeed(
    name: 'Diamond push-up',
    primary: MuscleGroup.triceps,
    secondary: [MuscleGroup.chest, MuscleGroup.shoulders],
    equipment: Equipment.none,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Place the hands together under the chest with thumbs and index '
        'fingers forming a diamond. Lower the chest to the hands, keeping '
        'elbows tucked, and press back up.',
  ),
  ExerciseSeed(
    name: 'Decline push-up',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.shoulders, MuscleGroup.triceps],
    equipment: Equipment.bench,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Place the feet on a bench or box and hands on the floor. Keep the '
        'body rigid, lower the upper chest toward the floor and press up.',
  ),
  ExerciseSeed(
    name: 'Pike push-up',
    primary: MuscleGroup.shoulders,
    secondary: [MuscleGroup.triceps, MuscleGroup.upperBack],
    equipment: Equipment.none,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Start in a downward-dog position with hips high. Bend the elbows to '
        'bring the head toward the floor in front of the hands, then press '
        'back up. Elevate the feet to increase difficulty.',
  ),
  ExerciseSeed(
    name: 'Dip',
    primary: MuscleGroup.triceps,
    secondary: [MuscleGroup.chest, MuscleGroup.shoulders],
    equipment: Equipment.dipStation,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Support yourself on parallel bars with locked arms. Lower until the '
        'shoulders are just below the elbows, leaning slightly forward, then '
        'press back to lockout.',
  ),
  ExerciseSeed(
    name: 'Plank',
    primary: MuscleGroup.abs,
    secondary: [
      MuscleGroup.lowerBack,
      MuscleGroup.shoulders,
      MuscleGroup.glutes,
    ],
    equipment: Equipment.none,
    category: ExerciseCategory.core,
    difficulty: Difficulty.beginner,
    tracking: TrackingType.duration,
    instructions:
        'Support the body on forearms and toes with elbows under shoulders. '
        'Brace the abdominals and squeeze the glutes; hold a straight line '
        'from head to heels without letting the hips sag.',
  ),
  ExerciseSeed(
    name: 'Hanging leg raise',
    primary: MuscleGroup.abs,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.pullUpBar,
    category: ExerciseCategory.core,
    difficulty: Difficulty.intermediate,
    instructions:
        'Hang from the bar with shoulders engaged. Raise the legs by curling '
        'the pelvis upward until the legs are at least parallel to the floor. '
        'Lower slowly without swinging.',
  ),
  ExerciseSeed(
    name: 'Bodyweight squat',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    equipment: Equipment.none,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand with feet shoulder-width apart. Sit the hips back and down, '
        'keeping the chest up and knees tracking over the toes, to at least '
        'parallel. Drive back up through the whole foot.',
  ),
  ExerciseSeed(
    name: 'Bulgarian split squat',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    equipment: Equipment.bench,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.intermediate,
    instructions:
        'Place the rear foot on a bench behind you. Lower the back knee toward '
        'the floor while keeping the front shin fairly vertical, then drive up '
        'through the front foot. Complete all reps, then switch legs.',
  ),
  ExerciseSeed(
    name: 'Lunge',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    equipment: Equipment.none,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Step forward and lower until both knees are bent around 90°. Push '
        'back to standing and alternate legs.',
  ),
  ExerciseSeed(
    name: 'Calf raise',
    primary: MuscleGroup.calves,
    equipment: Equipment.none,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand on the edge of a step with heels hanging off. Rise onto the '
        'balls of the feet, pause at the top, and lower the heels below the '
        'step for a full stretch. Use one leg to progress.',
  ),
];
