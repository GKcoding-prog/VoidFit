import 'package:material_ui/material_ui.dart';
import 'package:workout_flutter_guide/workout_flutter_guide.dart'
    show ExerciseAnimation, ExerciseFrameImage;

import '../../../app/theme/app_colors.dart';
import 'exercise_photos.dart';
import 'figure3d.dart';
import 'kit_illustrations.dart';
import 'library.dart';
import 'muscle_map.dart';

/// Which kind of picture an exercise gets.
enum IllustrationKind { kit, photo, figure, none }

/// How an exercise is shown: the illustration kit's animated drawing when it
/// has the exercise, else a real photo, else a 3D model you can drag to turn.
/// Renders nothing for exercises without any (e.g. custom ones).
class ExerciseIllustration extends StatefulWidget {
  const ExerciseIllustration({
    super.key,
    required this.exerciseName,
    this.animate = true,
    this.thumbnail = false,
    this.muscles = MuscleMap.empty,
  });

  final String exerciseName;
  final bool animate;

  /// Compact, static rendering for list tiles.
  final bool thumbnail;

  /// Muscles to highlight on the 3D body.
  final MuscleMap muscles;

  static bool has(String exerciseName) =>
      kindOf(exerciseName) != IllustrationKind.none;

  static IllustrationKind kindOf(String exerciseName) {
    if (kitExerciseFor(exerciseName) != null) return IllustrationKind.kit;
    if (photoFolderFor(exerciseName) != null) return IllustrationKind.photo;
    if (illustrationFor(exerciseName) != null) return IllustrationKind.figure;
    return IllustrationKind.none;
  }

  @override
  State<ExerciseIllustration> createState() => _ExerciseIllustrationState();
}

class _ExerciseIllustrationState extends State<ExerciseIllustration>
    with TickerProviderStateMixin {
  /// The movement itself, start pose to end pose and back.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.12, 0.88, curve: Curves.easeInOut),
  );

  /// A slow sway of the camera so the 3D shows without touching it.
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  /// Camera angle: a resting three-quarter view, plus whatever the user drags.
  final _drag = ValueNotifier<double>(0);
  final _yaw = ValueNotifier<double>(24);

  @override
  void initState() {
    super.initState();
    _sway.addListener(_updateYaw);
    _drag.addListener(_updateYaw);
  }

  void _updateYaw() {
    final sway = widget.thumbnail ? 0.0 : 20 * _wave(_sway.value);
    _yaw.value = 24 + _drag.value + sway;
  }

  /// Smooth −1…1…−1 over one cycle.
  double _wave(double t) => (t < 0.5 ? t : 1 - t) * 4 - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ExerciseIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final movement = illustrationFor(widget.exerciseName);
    final kind = ExerciseIllustration.kindOf(widget.exerciseName);
    final photo = kind != IllustrationKind.figure;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final live = widget.animate && !widget.thumbnail && !reduceMotion;
    final run =
        live &&
        (kind == IllustrationKind.photo ||
            (kind == IllustrationKind.figure &&
                movement != null &&
                !movement.isHold));
    if (run && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!run) {
      _controller
        ..stop()
        ..value = 1;
    }
    if (live && !photo && !_sway.isAnimating) {
      _sway.repeat();
    } else if (!live || photo) {
      _sway
        ..stop()
        ..value = 0;
      _updateYaw();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _sway.dispose();
    _drag.dispose();
    _yaw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kit = kitExerciseFor(widget.exerciseName);
    if (kit != null) {
      final label = 'Illustration of ${widget.exerciseName}';
      // Frame 2 is the mid-movement pose; it reads best as a still.
      if (widget.thumbnail) {
        return ExerciseFrameImage(
          exercise: kit,
          frame: 2,
          color: AppColors.textPrimary,
          semanticLabel: label,
        );
      }
      return ExerciseAnimation(
        exercise: kit,
        playing: widget.animate,
        frameDuration: const Duration(milliseconds: 400),
        color: AppColors.textPrimary,
        semanticLabel: label,
      );
    }
    final folder = photoFolderFor(widget.exerciseName);
    if (folder != null) return _photo(folder);
    final movement = illustrationFor(widget.exerciseName);
    if (movement == null) return const SizedBox.shrink();
    final canvas = CustomPaint(
      painter: Figure3DPainter(
        movement,
        progress: _curve,
        yaw: _yaw,
        muscles: widget.muscles,
        thin: widget.thumbnail,
      ),
      size: Size.infinite,
    );
    return Semantics(
      image: true,
      label: '3D model of ${widget.exerciseName}',
      child: widget.thumbnail
          ? canvas
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (d) => _drag.value += d.delta.dx * 0.6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  canvas,
                  const Positioned(
                    right: 4,
                    top: 4,
                    child: Icon(
                      Icons.threed_rotation,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// Real photos: the start frame, fading to the end frame and back.
  Widget _photo(String folder) {
    final width = widget.thumbnail ? 160 : 900;
    Widget frame(int i) => Image.asset(
      'assets/exercises/$folder/$i.jpg',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: width,
      gaplessPlayback: true,
      semanticLabel: i == 0 ? 'Photo of ${widget.exerciseName}' : null,
      excludeFromSemantics: i != 0,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.thumbnail ? 6 : 12),
      child: widget.thumbnail
          ? frame(0)
          : Stack(
              fit: StackFit.expand,
              children: [
                frame(0),
                FadeTransition(opacity: _curve, child: frame(1)),
              ],
            ),
    );
  }
}
