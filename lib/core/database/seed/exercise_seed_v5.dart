import '../../constants/enums.dart';
import 'exercise_seed.dart';

/// Gym exercises added to the built-in library in schema v5 (barbell,
/// dumbbell, kettlebell, cable and machine work), so plans can mix them with
/// bodyweight training. Upgrades insert any that are not already present,
/// matched by name case-insensitively, like the v3 additions.
const List<ExerciseSeed> exerciseSeedsV5 = [
  // ── Chest ──────────────────────────────────────────────────────────────
  ExerciseSeed(
    name: 'Barbell bench press',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.triceps, MuscleGroup.shoulders],
    equipment: Equipment.barbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Lie on the bench with your eyes under the bar and feet flat on the floor. '
        'Grip slightly wider than shoulders, squeeze the shoulder blades together and unrack. '
        'Lower the bar under control to the middle of the chest with elbows at about 45°. '
        'Press back up until the arms are straight, keeping the hips on the bench.',
  ),
  ExerciseSeed(
    name: 'Incline barbell bench press',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.shoulders, MuscleGroup.triceps],
    equipment: Equipment.barbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Set the bench to 30–45° and lie back with feet planted. '
        'Unrack the bar over the upper chest with a grip slightly wider than shoulders. '
        'Lower it to just below the collarbones. '
        'Press up and slightly back until the arms are straight.',
  ),
  ExerciseSeed(
    name: 'Dumbbell bench press',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.triceps, MuscleGroup.shoulders],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Lie on a flat bench holding a dumbbell over each shoulder. '
        'Lower the weights to the sides of the chest, elbows about 45° from the body. '
        'Feel a stretch across the chest at the bottom. '
        'Press the dumbbells back up and slightly together.',
  ),
  ExerciseSeed(
    name: 'Incline dumbbell press',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.shoulders, MuscleGroup.triceps],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Set the bench to 30–45° and sit back with a dumbbell at each shoulder. '
        'Press the weights up over the upper chest. '
        'Lower slowly until the elbows are just below the bench line. '
        'Press back up without letting the dumbbells clash.',
  ),
  ExerciseSeed(
    name: 'Dumbbell fly',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.shoulders],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Lie on a flat bench with the dumbbells above the chest, palms facing each other. '
        'Keep a soft bend in the elbows and open the arms wide in an arc. '
        'Stop when you feel a deep chest stretch, level with the bench. '
        'Squeeze the chest to bring the weights back together.',
  ),
  ExerciseSeed(
    name: 'Cable crossover',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.shoulders],
    equipment: Equipment.cable,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Set both pulleys high and take a handle in each hand. '
        'Step forward into a staggered stance with a slight forward lean. '
        'With soft elbows, sweep the hands down and together in front of the hips. '
        'Return slowly until the chest is stretched.',
  ),
  ExerciseSeed(
    name: 'Machine chest press',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.triceps, MuscleGroup.shoulders],
    equipment: Equipment.machine,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Adjust the seat so the handles line up with the middle of the chest. '
        'Sit tall with the back against the pad. '
        'Press the handles forward until the arms are almost straight. '
        'Return slowly until you feel a stretch in the chest.',
  ),
  ExerciseSeed(
    name: 'Pec deck fly',
    primary: MuscleGroup.chest,
    secondary: [MuscleGroup.shoulders],
    equipment: Equipment.machine,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit with the back flat against the pad and the handles at chest height. '
        'With a slight bend in the elbows, bring the handles together in front of you. '
        'Squeeze the chest for a moment. '
        'Open the arms slowly until the chest is stretched.',
  ),
  ExerciseSeed(
    name: 'Close-grip bench press',
    primary: MuscleGroup.triceps,
    secondary: [MuscleGroup.chest, MuscleGroup.shoulders],
    equipment: Equipment.barbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Lie on the bench and grip the bar about shoulder width apart. '
        'Lower it to the lower chest, keeping the elbows close to the body. '
        'Press back up until the arms lock out.',
  ),

  // ── Back ───────────────────────────────────────────────────────────────
  ExerciseSeed(
    name: 'Deadlift',
    primary: MuscleGroup.lowerBack,
    secondary: [
      MuscleGroup.glutes,
      MuscleGroup.hamstrings,
      MuscleGroup.upperBack,
      MuscleGroup.forearms,
    ],
    equipment: Equipment.barbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.intermediate,
    instructions:
        'Stand with the mid-foot under the bar, feet hip width apart. '
        'Hinge down and grip the bar just outside the legs, shins touching it. '
        'Brace the core, flatten the back and pull the slack out of the bar. '
        'Push the floor away and stand up tall, keeping the bar against the legs. '
        'Lower it by pushing the hips back first.',
  ),
  ExerciseSeed(
    name: 'Barbell row',
    primary: MuscleGroup.upperBack,
    secondary: [MuscleGroup.lats, MuscleGroup.biceps, MuscleGroup.rearDelts],
    equipment: Equipment.barbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.intermediate,
    instructions:
        'Hold the bar with an overhand grip and hinge forward until the torso is at about 45°. '
        'Keep the back flat and the knees soft. '
        'Row the bar to the lower ribs, driving the elbows back. '
        'Lower it under control without standing up.',
  ),
  ExerciseSeed(
    name: 'One-arm dumbbell row',
    primary: MuscleGroup.lats,
    secondary: [
      MuscleGroup.upperBack,
      MuscleGroup.biceps,
      MuscleGroup.rearDelts,
    ],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Put one knee and hand on a bench, back flat and parallel to the floor. '
        'Let the dumbbell hang straight down from the shoulder. '
        'Pull it towards the hip, keeping the elbow close to the body. '
        'Lower it fully and repeat, then switch sides.',
  ),
  ExerciseSeed(
    name: 'Lat pulldown',
    primary: MuscleGroup.lats,
    secondary: [MuscleGroup.upperBack, MuscleGroup.biceps],
    equipment: Equipment.cable,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit with the thighs locked under the pads and grip the bar slightly wider than shoulders. '
        'Lean back a little and lift the chest. '
        'Pull the bar to the upper chest, driving the elbows down. '
        'Let it rise slowly until the arms are straight.',
  ),
  ExerciseSeed(
    name: 'Seated cable row',
    primary: MuscleGroup.upperBack,
    secondary: [MuscleGroup.lats, MuscleGroup.biceps, MuscleGroup.rearDelts],
    equipment: Equipment.cable,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit with feet on the platform, knees slightly bent and the handle in both hands. '
        'Sit tall with the arms straight. '
        'Row the handle to the stomach, squeezing the shoulder blades together. '
        'Return slowly, letting the shoulders reach forward.',
  ),
  ExerciseSeed(
    name: 'T-bar row',
    primary: MuscleGroup.upperBack,
    secondary: [MuscleGroup.lats, MuscleGroup.biceps, MuscleGroup.lowerBack],
    equipment: Equipment.barbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.intermediate,
    instructions:
        'Straddle the bar and hinge forward with a flat back, holding the handle. '
        'Keep the chest up and the knees soft. '
        'Row the weight to the chest. '
        'Lower it under control until the arms are straight.',
  ),
  ExerciseSeed(
    name: 'Straight-arm pulldown',
    primary: MuscleGroup.lats,
    secondary: [MuscleGroup.triceps, MuscleGroup.abs],
    equipment: Equipment.cable,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Face a high pulley holding a bar or rope with straight arms. '
        'Hinge slightly forward and brace. '
        'Sweep the hands down to the thighs, keeping the arms straight. '
        'Let them rise back to eye level slowly.',
  ),
  ExerciseSeed(
    name: 'Cable face pull',
    primary: MuscleGroup.rearDelts,
    secondary: [MuscleGroup.upperBack, MuscleGroup.shoulders],
    equipment: Equipment.cable,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Set a rope at upper-chest height and hold an end in each hand. '
        'Step back until the arms are straight. '
        'Pull the rope towards your face, spreading the hands and lifting the elbows high. '
        'Pause, then return slowly.',
  ),
  ExerciseSeed(
    name: 'Barbell shrug',
    primary: MuscleGroup.upperBack,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.barbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand tall holding the bar in front of the thighs, arms straight. '
        'Lift the shoulders straight up towards the ears. '
        'Hold for a second at the top. '
        'Lower slowly without rolling the shoulders.',
  ),

  // ── Shoulders ──────────────────────────────────────────────────────────
  ExerciseSeed(
    name: 'Overhead press',
    primary: MuscleGroup.shoulders,
    secondary: [MuscleGroup.triceps, MuscleGroup.upperBack, MuscleGroup.abs],
    equipment: Equipment.barbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Stand with the bar on the front of the shoulders, hands just outside shoulder width. '
        'Brace the core and squeeze the glutes. '
        'Press the bar straight up, moving the head back slightly to let it pass. '
        'Lock out overhead with the bar over the mid-foot, then lower to the shoulders.',
  ),
  ExerciseSeed(
    name: 'Seated dumbbell shoulder press',
    primary: MuscleGroup.shoulders,
    secondary: [MuscleGroup.triceps],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit on an upright bench with a dumbbell at each shoulder, palms forward. '
        'Press the weights overhead until the arms are straight. '
        'Lower them back to ear height under control.',
  ),
  ExerciseSeed(
    name: 'Arnold press',
    primary: MuscleGroup.shoulders,
    secondary: [MuscleGroup.triceps],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Sit holding the dumbbells in front of the shoulders, palms facing you. '
        'Press up while rotating the palms to face forward. '
        'Finish with the arms straight overhead. '
        'Reverse the rotation as you lower.',
  ),
  ExerciseSeed(
    name: 'Dumbbell lateral raise',
    primary: MuscleGroup.shoulders,
    secondary: [MuscleGroup.upperBack],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand with a dumbbell in each hand at your sides. '
        'With a slight bend in the elbows, raise the arms out to the sides. '
        'Stop at shoulder height, leading with the elbows. '
        'Lower slowly.',
  ),
  ExerciseSeed(
    name: 'Dumbbell front raise',
    primary: MuscleGroup.shoulders,
    secondary: [MuscleGroup.chest],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand holding the dumbbells in front of the thighs. '
        'Raise them forward with straight arms to shoulder height. '
        'Pause, then lower under control without swinging.',
  ),
  ExerciseSeed(
    name: 'Reverse dumbbell fly',
    primary: MuscleGroup.rearDelts,
    secondary: [MuscleGroup.upperBack],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Hinge forward until the torso is nearly parallel to the floor, dumbbells hanging below the chest. '
        'With soft elbows, raise the arms out to the sides. '
        'Squeeze the shoulder blades at the top. '
        'Lower slowly.',
  ),

  // ── Arms ───────────────────────────────────────────────────────────────
  ExerciseSeed(
    name: 'Barbell curl',
    primary: MuscleGroup.biceps,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.barbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand holding the bar with an underhand grip at shoulder width. '
        'Keep the elbows pinned to your sides. '
        'Curl the bar up to the shoulders without leaning back. '
        'Lower it slowly until the arms are straight.',
  ),
  ExerciseSeed(
    name: 'Dumbbell curl',
    primary: MuscleGroup.biceps,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand with a dumbbell in each hand, palms facing forward. '
        'Curl the weights up, keeping the elbows still. '
        'Squeeze at the top. '
        'Lower slowly to full extension.',
  ),
  ExerciseSeed(
    name: 'Hammer curl',
    primary: MuscleGroup.biceps,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Hold the dumbbells at your sides with palms facing each other. '
        'Curl them up while keeping the palms facing in. '
        'Lower under control.',
  ),
  ExerciseSeed(
    name: 'Preacher curl',
    primary: MuscleGroup.biceps,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.barbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit at the preacher bench with the backs of the upper arms flat on the pad. '
        'Hold the bar with an underhand grip. '
        'Curl it up towards the shoulders. '
        'Lower slowly until the arms are almost straight.',
  ),
  ExerciseSeed(
    name: 'Cable curl',
    primary: MuscleGroup.biceps,
    secondary: [MuscleGroup.forearms],
    equipment: Equipment.cable,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Face a low pulley holding a straight bar with an underhand grip. '
        'Keep the elbows at your sides and curl the bar to the shoulders. '
        'Lower it slowly against the cable.',
  ),
  ExerciseSeed(
    name: 'Cable triceps pushdown',
    primary: MuscleGroup.triceps,
    secondary: [],
    equipment: Equipment.cable,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Face a high pulley holding a bar or rope, elbows tucked at your sides. '
        'Push the handle down until the arms are straight. '
        'Squeeze the triceps. '
        'Let it rise until the forearms pass parallel, keeping the elbows still.',
  ),
  ExerciseSeed(
    name: 'Skull crusher',
    primary: MuscleGroup.triceps,
    secondary: [],
    equipment: Equipment.barbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.intermediate,
    instructions:
        'Lie on a bench holding a bar or EZ bar over the chest with straight arms. '
        'Bend only at the elbows to lower it towards the forehead. '
        'Keep the upper arms still. '
        'Extend the arms back to the start.',
  ),
  ExerciseSeed(
    name: 'Overhead dumbbell triceps extension',
    primary: MuscleGroup.triceps,
    secondary: [],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.push,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit or stand holding one dumbbell overhead with both hands. '
        'Lower it behind the head by bending the elbows. '
        'Keep the elbows pointing up. '
        'Extend the arms to lift it back overhead.',
  ),
  ExerciseSeed(
    name: 'Dumbbell wrist curl',
    primary: MuscleGroup.forearms,
    secondary: [],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.pull,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit with the forearms on the thighs, palms up, wrists just past the knees. '
        'Let the dumbbells roll down towards the fingers. '
        'Curl the wrists up as high as possible. '
        'Lower slowly.',
  ),
  ExerciseSeed(
    name: "Farmer's carry",
    primary: MuscleGroup.forearms,
    secondary: [MuscleGroup.upperBack, MuscleGroup.abs, MuscleGroup.glutes],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.other,
    difficulty: Difficulty.beginner,
    tracking: TrackingType.duration,
    instructions:
        'Pick up a heavy dumbbell or kettlebell in each hand. '
        'Stand tall with the shoulders back and the core braced. '
        'Walk with short, steady steps for the set time. '
        'Set the weights down with a flat back.',
  ),

  // ── Legs ───────────────────────────────────────────────────────────────
  ExerciseSeed(
    name: 'Barbell back squat',
    primary: MuscleGroup.quads,
    secondary: [
      MuscleGroup.glutes,
      MuscleGroup.hamstrings,
      MuscleGroup.lowerBack,
    ],
    equipment: Equipment.barbell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.intermediate,
    instructions:
        'Rest the bar on the upper back and grip it just outside the shoulders. '
        'Stand with feet shoulder width apart, toes slightly out. '
        'Brace and sit down between the heels until the thighs are at least parallel. '
        'Drive up through the whole foot, keeping the chest up.',
  ),
  ExerciseSeed(
    name: 'Front squat',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.abs, MuscleGroup.upperBack],
    equipment: Equipment.barbell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.advanced,
    instructions:
        'Rest the bar on the front of the shoulders with the elbows high. '
        'Keep the torso upright and squat down until the thighs pass parallel. '
        'Keep the elbows up throughout. '
        'Stand back up driving through the mid-foot.',
  ),
  ExerciseSeed(
    name: 'Goblet squat',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.abs],
    equipment: Equipment.kettlebell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Hold a kettlebell or dumbbell against the chest with both hands. '
        'Squat down between the knees, keeping the chest tall. '
        'Go as deep as you can with a flat back. '
        'Stand back up.',
  ),
  ExerciseSeed(
    name: 'Leg press',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    equipment: Equipment.machine,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit in the machine with the feet shoulder width apart on the platform. '
        'Release the safeties and lower the platform until the knees reach about 90°. '
        'Keep the lower back on the pad. '
        'Press back up without locking the knees.',
  ),
  ExerciseSeed(
    name: 'Romanian deadlift',
    primary: MuscleGroup.hamstrings,
    secondary: [MuscleGroup.glutes, MuscleGroup.lowerBack],
    equipment: Equipment.barbell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.intermediate,
    instructions:
        'Stand holding the bar at the hips with soft knees. '
        'Push the hips back and slide the bar down the thighs, keeping the back flat. '
        'Stop when you feel a strong hamstring stretch, around mid-shin. '
        'Drive the hips forward to stand up.',
  ),
  ExerciseSeed(
    name: 'Leg extension',
    primary: MuscleGroup.quads,
    secondary: [],
    equipment: Equipment.machine,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Sit with the back against the pad and the ankles under the roller. '
        'Straighten the knees to lift the weight. '
        'Squeeze the quads at the top. '
        'Lower slowly.',
  ),
  ExerciseSeed(
    name: 'Lying leg curl',
    primary: MuscleGroup.hamstrings,
    secondary: [MuscleGroup.calves],
    equipment: Equipment.machine,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Lie face down with the roller just above the heels. '
        'Curl the heels towards the glutes, keeping the hips on the pad. '
        'Lower under control until the legs are straight.',
  ),
  ExerciseSeed(
    name: 'Barbell hip thrust',
    primary: MuscleGroup.glutes,
    secondary: [MuscleGroup.hamstrings],
    equipment: Equipment.barbell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.intermediate,
    instructions:
        'Sit with the upper back against a bench and a padded bar over the hips. '
        'Plant the feet so the shins are vertical at the top. '
        'Drive the hips up until the body is flat from shoulders to knees. '
        'Squeeze the glutes, then lower.',
  ),
  ExerciseSeed(
    name: 'Dumbbell lunge',
    primary: MuscleGroup.quads,
    secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    equipment: Equipment.dumbbell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand holding a dumbbell in each hand at your sides. '
        'Step forward and lower until both knees are at about 90°. '
        'Push through the front heel to return. '
        'Alternate legs.',
  ),
  ExerciseSeed(
    name: 'Machine calf raise',
    primary: MuscleGroup.calves,
    secondary: [],
    equipment: Equipment.machine,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand with the balls of the feet on the platform and the shoulders under the pads. '
        'Lower the heels for a full stretch. '
        'Rise as high as you can onto the toes. '
        'Pause, then lower slowly.',
  ),
  ExerciseSeed(
    name: 'Kettlebell swing',
    primary: MuscleGroup.glutes,
    secondary: [
      MuscleGroup.hamstrings,
      MuscleGroup.lowerBack,
      MuscleGroup.shoulders,
    ],
    equipment: Equipment.kettlebell,
    category: ExerciseCategory.legs,
    difficulty: Difficulty.intermediate,
    instructions:
        'Stand with feet wider than hips, kettlebell held in both hands. '
        'Hike it back between the legs by hinging at the hips. '
        'Snap the hips forward to float the bell to chest height. '
        'Let it fall back into the next hinge.',
  ),

  // ── Core ───────────────────────────────────────────────────────────────
  ExerciseSeed(
    name: 'Cable crunch',
    primary: MuscleGroup.abs,
    secondary: [],
    equipment: Equipment.cable,
    category: ExerciseCategory.core,
    difficulty: Difficulty.beginner,
    instructions:
        'Kneel facing a high pulley holding a rope beside your head. '
        'Keep the hips still and crunch the ribs down towards the thighs. '
        'Squeeze the abs. '
        'Return slowly.',
  ),
  ExerciseSeed(
    name: 'Ab wheel rollout',
    primary: MuscleGroup.abs,
    secondary: [MuscleGroup.lats, MuscleGroup.shoulders],
    equipment: Equipment.other,
    category: ExerciseCategory.core,
    difficulty: Difficulty.intermediate,
    instructions:
        'Kneel holding the ab wheel under the shoulders. '
        'Brace and roll forward as far as you can without the lower back sagging. '
        'Pull the wheel back under you using the abs.',
  ),
  ExerciseSeed(
    name: 'Cable woodchopper',
    primary: MuscleGroup.abs,
    secondary: [MuscleGroup.shoulders],
    equipment: Equipment.cable,
    category: ExerciseCategory.core,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand side-on to a high pulley holding the handle with both hands. '
        'Pull it diagonally down across the body to the opposite hip. '
        'Turn through the torso and pivot the back foot. '
        'Return slowly and finish all reps before switching sides.',
  ),
  ExerciseSeed(
    name: 'Pallof press',
    primary: MuscleGroup.abs,
    secondary: [MuscleGroup.shoulders],
    equipment: Equipment.cable,
    category: ExerciseCategory.core,
    difficulty: Difficulty.beginner,
    instructions:
        'Stand side-on to a pulley at chest height, handle held at the chest. '
        'Press it straight out in front of you. '
        'Resist the cable pulling you round. '
        'Bring it back to the chest and repeat.',
  ),
];
