import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import 'body_painter.dart';
import 'exercise_photos.dart';
import 'figure.dart';
import 'library.dart';
import 'movement.dart';

/// Animated side-view drawing of how an exercise is performed. Renders
/// nothing for exercises without an illustration (e.g. custom ones).
class ExerciseIllustration extends StatefulWidget {
  const ExerciseIllustration({
    super.key,
    required this.exerciseName,
    this.animate = true,
    this.thumbnail = false,
    this.muscles = MuscleMap.empty,
  });

  final String exerciseName;

  /// Muscles to highlight on the body.
  final MuscleMap muscles;
  final bool animate;

  /// Compact, static rendering for list tiles.
  final bool thumbnail;

  static bool has(String exerciseName) =>
      photoFolderFor(exerciseName) != null ||
      illustrationFor(exerciseName) != null;

  @override
  State<ExerciseIllustration> createState() => _ExerciseIllustrationState();
}

class _ExerciseIllustrationState extends State<ExerciseIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.12, 0.88, curve: Curves.easeInOut),
  );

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
    final photo = photoFolderFor(widget.exerciseName) != null;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final run =
        widget.animate &&
        !widget.thumbnail &&
        !reduceMotion &&
        (photo || (movement != null && !movement.isHold));
    if (run && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!run) {
      _controller
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final folder = photoFolderFor(widget.exerciseName);
    if (folder != null) return _photo(folder);
    final movement = illustrationFor(widget.exerciseName);
    if (movement == null) return const SizedBox.shrink();
    return Semantics(
      image: true,
      label: 'Illustration of ${widget.exerciseName}',
      child: CustomPaint(
        painter: IllustrationPainter(
          movement,
          progress: _curve,
          thin: widget.thumbnail,
          muscles: widget.muscles,
        ),
        size: Size.infinite,
      ),
    );
  }
}

extension on _ExerciseIllustrationState {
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

class IllustrationPainter extends CustomPainter {
  IllustrationPainter(
    this.movement, {
    required this.progress,
    this.thin = false,
    this.muscles = MuscleMap.empty,
    this.scenery = AppColors.textTertiary,
    this.load = const Color(0xFFC9CBD3),
  }) : super(repaint: progress);

  final Movement movement;
  final Animation<double> progress;
  final bool thin;
  final MuscleMap muscles;
  final Color scenery;
  final Color load;

  static const _body = BodyPainter();

  /// World-space box covering every frame and fixed prop.
  Rect _bounds() {
    var r = Rect.zero;
    var first = true;
    void add(Offset p, [double pad = 0]) {
      final b = Rect.fromCircle(center: p, radius: pad);
      r = first ? b : r.expandToInclude(b);
      first = false;
    }

    for (final t in const [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final s = movement.frame(t);
      for (final e in s.joints.entries) {
        add(e.value, e.key == Joint.head ? Bone.headRadius + 1 : 3);
      }
      for (final p in movement.props) {
        if (p is Held) add(_heldAt(p, s), p.load == Load.barbell ? 10 : 5);
        if (p is Platform) {
          final c = s[p.joint] + p.offset;
          add(c + heading(p.angle, p.length / 2), 2);
          add(c - heading(p.angle, p.length / 2), 2);
        }
      }
    }
    for (final p in movement.props) {
      switch (p) {
        case Bar(:final at, :final postTo):
          add(at, 3);
          if (postTo == null) add(at + const Offset(0, -12));
          if (postTo != null) add(Offset(at.dx, postTo));
        case Block(:final points):
          for (final q in points) {
            add(q);
          }
        case Line(:final a, :final b):
          add(a);
          add(b);
        case Cable(:final anchor):
          add(anchor, 3);
        case Floor(:final y):
          add(Offset(r.center.dx, y), 1);
        case Held() || Platform() || Between():
          break;
      }
    }
    return r;
  }

  Offset _heldAt(Held h, Skeleton s) =>
      (h.both ? s.hands : s[h.joint]) + h.offset;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _bounds().inflate(4);
    final scale = (size.width / bounds.width).clamp(
      0.0,
      size.height / bounds.height,
    );
    final dx = (size.width - bounds.width * scale) / 2 - bounds.left * scale;
    final dy = (size.height - bounds.height * scale) / 2 - bounds.top * scale;
    canvas
      ..save()
      ..translate(dx, dy)
      ..scale(scale);

    final s = movement.frame(progress.value);
    final w = thin ? 1.25 : 1.0;
    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = scenery.withValues(alpha: 0.55);
    final sceneryLine = stroke(scenery, 1.6);

    // Fixed scenery.
    for (final p in movement.props) {
      switch (p) {
        case Floor(:final y):
          final left = (-dx / scale) - 10;
          final right = (size.width - dx) / scale + 10;
          canvas.drawLine(
            Offset(left, y + 0.8),
            Offset(right, y + 0.8),
            sceneryLine,
          );
        case Block(:final points):
          canvas.drawPath(Path()..addPolygon(points, true), fill);
        case Line(:final a, :final b):
          canvas.drawLine(a, b, stroke(scenery, 2.5));
        case Bar(:final at, :final postTo):
          if (postTo != null) {
            canvas.drawLine(at, Offset(at.dx, postTo), stroke(scenery, 2));
          }
          if (postTo == null) {
            // Overhead bar: show its mount so it reads as a bar, not a dot.
            canvas.drawLine(
              at,
              at + const Offset(0, -12),
              stroke(scenery, 1.6),
            );
          }
          canvas.drawCircle(at, 3.2, Paint()..color = scenery);
        case Cable(
          :final anchor,
          :final joint,
          :final pulley,
          :final band,
          :final both,
        ):
          final end = both ? s.hands : s[joint];
          canvas.drawLine(
            anchor,
            end,
            stroke(
              band ? load.withValues(alpha: 0.8) : scenery,
              band ? 1.8 : 1.0,
            ),
          );
          if (pulley) {
            canvas.drawCircle(anchor, 2.2, Paint()..color = scenery);
          }
        case Held() || Platform() || Between():
          break;
      }
    }

    _body.paint(canvas, s, muscles);

    // Moving equipment in front.
    final loadFill = Paint()..color = load;
    for (final p in movement.props) {
      switch (p) {
        case Held():
          final c = _heldAt(p, s);
          switch (p.load) {
            case Load.barbell:
              // See-through so the arms and muscles behind it stay visible.
              canvas
                ..drawCircle(
                  c,
                  9,
                  Paint()..color = load.withValues(alpha: 0.55),
                )
                ..drawCircle(c, 9, stroke(load, 1.2))
                ..drawCircle(c, 1.6, Paint()..color = load);
            case Load.dumbbell:
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  Rect.fromCenter(center: c, width: 9, height: 7),
                  const Radius.circular(2),
                ),
                loadFill,
              );
            case Load.kettlebell:
              canvas
                ..drawCircle(c + const Offset(0, 5), 5, loadFill)
                ..drawCircle(c + const Offset(0, 1), 2.4, stroke(load, 1.4));
            case Load.handle:
              canvas.drawCircle(c, 2.2, loadFill);
            case Load.ring:
              canvas.drawCircle(c, 3, stroke(load, 1.4));
            case Load.wheel:
              canvas
                ..drawCircle(c, 5, loadFill)
                ..drawCircle(c, 1.4, Paint()..color = AppColors.background);
            case Load.roller:
              canvas.drawCircle(c, 3.6, loadFill);
          }
        case Platform(:final joint, :final angle, :final length, :final offset):
          final c = s[joint] + offset;
          final h = heading(angle, length / 2);
          canvas.drawLine(c - h, c + h, stroke(load, 3.2));
        case Between(:final a, :final b, :final band):
          canvas.drawLine(
            s[a],
            s[b],
            stroke(band ? load.withValues(alpha: 0.8) : load, band ? 1.8 : 3),
          );
        default:
          break;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(IllustrationPainter old) =>
      old.movement != movement || old.thin != thin || old.muscles != muscles;
}
