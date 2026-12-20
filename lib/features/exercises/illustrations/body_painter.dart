import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/enums.dart';
import 'figure.dart';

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

/// Half-thickness of a body part along its length: (t, width) samples.
class _Profile {
  const _Profile(this.pts);
  final List<(double, double)> pts;

  double at(double t) {
    if (t <= pts.first.$1) return pts.first.$2;
    if (t >= pts.last.$1) return pts.last.$2;
    for (var i = 1; i < pts.length; i++) {
      if (t <= pts[i].$1) {
        final (t0, w0) = pts[i - 1];
        final (t1, w1) = pts[i];
        return w0 + (w1 - w0) * ((t - t0) / (t1 - t0));
      }
    }
    return pts.last.$2;
  }
}

/// A body segment laid out between [a] (t = 0) and [b] (t = 1). Points are
/// addressed by (t along, k across) where k = +1 is the front outline and
/// k = −1 the back outline.
class _Part {
  const _Part(this.a, this.b, this.n, this.front, this.back, {this.t0 = 0});

  final Offset a;
  final Offset b;

  /// Unit vector pointing to the front of this part.
  final Offset n;
  final _Profile front;
  final _Profile back;
  final double t0;

  Offset at(double t, double k) {
    final w = k >= 0 ? front.at(t) : back.at(t);
    return a + (b - a) * t + n * (k * w);
  }

  Path region(double ta, double tb, double ka, double kb, {int steps = 10}) {
    final p = Path();
    for (var i = 0; i <= steps; i++) {
      final o = at(ta + (tb - ta) * i / steps, kb);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    for (var i = steps; i >= 0; i--) {
      final o = at(ta + (tb - ta) * i / steps, ka);
      p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  Path get outline => region(t0, 1, -1, 1, steps: 14);
}

const _torsoFront = _Profile([
  (-0.18, 3.6),
  (0, 5),
  (0.15, 5.2),
  (0.35, 4.6),
  (0.55, 6.2),
  (0.72, 7.6),
  (0.88, 6.4),
  (1, 4),
]);
const _torsoBack = _Profile([
  (-0.18, 5),
  (-0.05, 7.2),
  (0.1, 6.2),
  (0.35, 4.8),
  (0.6, 5.6),
  (0.85, 6.2),
  (1, 4.4),
]);
const _upperArmFront = _Profile([(0, 3.9), (0.4, 4.1), (1, 3)]);
const _upperArmBack = _Profile([(0, 3.8), (0.45, 3.6), (1, 2.9)]);
const _forearmFront = _Profile([(0, 3.1), (0.3, 3.3), (1, 2.1)]);
const _forearmBack = _Profile([(0, 3), (0.3, 3.1), (1, 2)]);
const _thighFront = _Profile([(0, 6.2), (0.35, 7.2), (1, 4.6)]);
const _thighBack = _Profile([(0, 6.6), (0.4, 6.3), (1, 4.4)]);
const _shinFront = _Profile([(0, 4), (0.5, 3.2), (1, 2.4)]);
const _shinBack = _Profile([(0, 4.2), (0.3, 4.9), (0.7, 3.2), (1, 2.3)]);

/// Draws the figure as a shaded body, tinting the muscles in a [MuscleMap].
class BodyPainter {
  const BodyPainter({
    this.skin = const Color(0xFF4B4B57),
    this.farSkin = const Color(0xFF2F2F38),
    this.shoe = const Color(0xFFB9BAC4),
    this.hair = const Color(0xFF22222A),
    this.worked = AppColors.accent,
  });

  final Color skin;
  final Color farSkin;
  final Color shoe;
  final Color hair;
  final Color worked;

  /// Perpendicular of [d] that points to the front of a figure facing [f],
  /// for a bone running "downward" (shoulder→hip, hip→knee, shoulder→elbow).
  static Offset _perp(Offset d, double f) => Offset(d.dy * f, -d.dx * f);

  static Offset _unit(Offset v) {
    final d = v.distance;
    return d < 1e-6 ? const Offset(0, 1) : v / d;
  }

  /// +1 when the figure faces right on screen, −1 when it faces left.
  static double facing(Skeleton s) {
    final hip = s[Joint.hip];
    final v = s[Joint.ankleNear] - hip;
    final k = s[Joint.kneeNear] - hip;
    final kneeSide = v.dx * k.dy - v.dy * k.dx;
    if (v.distance > 1 && kneeSide.abs() / v.distance > 2) {
      return kneeSide < 0 ? 1 : -1;
    }
    final shin = s[Joint.ankleNear] - s[Joint.kneeNear];
    final foot = s[Joint.toeNear] - s[Joint.ankleNear];
    final footSide = shin.dx * foot.dy - shin.dy * foot.dx;
    if (shin.distance > 1 && footSide.abs() / shin.distance > 1) {
      return footSide < 0 ? 1 : -1;
    }
    return 1;
  }

  void paint(Canvas canvas, Skeleton s, MuscleMap muscles) {
    final f = facing(s);
    final torsoN = _perp(_unit(s[Joint.hip] - s[Joint.shoulder]), f);
    final torso = _Part(
      s[Joint.hip],
      s[Joint.shoulder],
      torsoN,
      _torsoFront,
      _torsoBack,
      t0: -0.18,
    );

    // Far side first, then the trunk, then the near side.
    _leg(canvas, s, f, muscles, far: true);
    _arm(canvas, s, f, muscles, far: true, torsoN: torsoN);
    _drawTorso(canvas, torso, muscles);
    _head(canvas, s, f);
    _leg(canvas, s, f, muscles, far: false);
    _arm(canvas, s, f, muscles, far: false, torsoN: torsoN);
  }

  // --- Shared drawing -----------------------------------------------------

  Color _tint(MuscleLoad l, {required bool far}) {
    final a = switch (l) {
      MuscleLoad.primary => 0.95,
      MuscleLoad.secondary => 0.5,
      MuscleLoad.none => 0.0,
    };
    return worked.withValues(alpha: far ? a * 0.6 : a);
  }

  void _base(Canvas canvas, Path outline, {required bool far}) {
    canvas
      ..drawPath(outline, Paint()..color = far ? farSkin : skin)
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.background.withValues(alpha: far ? 0.5 : 0.7),
      );
  }

  void _muscle(
    Canvas canvas,
    Path region,
    MuscleLoad load, {
    required bool far,
  }) {
    if (load != MuscleLoad.none) {
      canvas.drawPath(region, Paint()..color = _tint(load, far: far));
    }
    canvas.drawPath(
      region,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.35
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.background.withValues(alpha: far ? 0.25 : 0.4),
    );
  }

  // --- Trunk --------------------------------------------------------------

  void _drawTorso(Canvas canvas, _Part t, MuscleMap m) {
    _base(canvas, t.outline, far: false);
    final back = m.of(MuscleGroup.back);
    MuscleLoad max(MuscleLoad a, MuscleLoad b) => a.index >= b.index ? a : b;

    _muscle(
      canvas,
      t.region(-0.18, 0.2, -1, -0.02),
      m.of(MuscleGroup.glutes),
      far: false,
    );
    _muscle(
      canvas,
      t.region(0.2, 0.4, -1, -0.02),
      m.of(MuscleGroup.lowerBack),
      far: false,
    );
    _muscle(
      canvas,
      t.region(0.4, 0.8, -1, -0.02),
      max(m.of(MuscleGroup.lats), back),
      far: false,
    );
    _muscle(
      canvas,
      t.region(0.78, 1, -1, -0.02, steps: 5),
      max(m.of(MuscleGroup.upperBack), back),
      far: false,
    );
    _muscle(
      canvas,
      t.region(0.02, 0.52, 0.02, 1),
      m.of(MuscleGroup.abs),
      far: false,
    );
    _muscle(
      canvas,
      t.region(0.52, 0.94, 0.02, 1),
      m.of(MuscleGroup.chest),
      far: false,
    );
  }

  // --- Head ---------------------------------------------------------------

  void _head(Canvas canvas, Skeleton s, double f) {
    final shoulder = s[Joint.shoulder];
    final head = s[Joint.head];
    final up = _unit(head - shoulder);
    final front = _perp(-up, f);

    canvas.drawLine(
      shoulder,
      head,
      Paint()
        ..color = skin
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round,
    );

    // Skull, longer along the neck axis.
    canvas
      ..save()
      ..translate(head.dx, head.dy)
      ..rotate(math.atan2(up.dy, up.dx) + math.pi / 2)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: Bone.headRadius * 1.75,
          height: Bone.headRadius * 2.2,
        ),
        Paint()..color = skin,
      )
      ..restore();

    // A nose and hair on the back of the head show which way it faces.
    canvas
      ..drawCircle(
        head + front * (Bone.headRadius * 0.85) + up * 0.4,
        1.1,
        Paint()..color = skin,
      )
      ..drawCircle(
        head - front * 2.2 + up * 2,
        Bone.headRadius * 0.62,
        Paint()..color = hair,
      );
  }

  // --- Arms ---------------------------------------------------------------

  void _arm(
    Canvas canvas,
    Skeleton s,
    double f,
    MuscleMap m, {
    required bool far,
    required Offset torsoN,
  }) {
    final shoulder = s[Joint.shoulder];
    final elbow = s[far ? Joint.elbowFar : Joint.elbowNear];
    final hand = s[far ? Joint.handFar : Joint.handNear];
    final upper = _unit(elbow - shoulder);
    final lower = _unit(hand - elbow);

    // Biceps sit on the side the forearm folds toward; when the arm is
    // straight fall back on the arm's natural orientation.
    final along = lower.dx * upper.dx + lower.dy * upper.dy;
    final fold = lower - upper * along;
    final n = fold.distance > 0.3 ? _unit(fold) : _perp(upper, f);

    final up = _Part(shoulder, elbow, n, _upperArmFront, _upperArmBack);
    final fore = _Part(elbow, hand, n, _forearmFront, _forearmBack);
    final skinPaint = Paint()..color = far ? farSkin : skin;

    _base(canvas, fore.outline, far: far);
    _muscle(
      canvas,
      fore.region(0.04, 1, -1, 1, steps: 8),
      m.of(MuscleGroup.forearms),
      far: far,
    );
    canvas.drawCircle(hand, 2.4, skinPaint);

    _base(canvas, up.outline, far: far);
    _muscle(
      canvas,
      up.region(0.06, 0.96, 0.02, 1),
      m.of(MuscleGroup.biceps),
      far: far,
    );
    _muscle(
      canvas,
      up.region(0.06, 0.96, -1, -0.02),
      m.of(MuscleGroup.triceps),
      far: far,
    );
    canvas.drawCircle(elbow, 3, skinPaint);

    // Deltoid: front half = shoulders, back half = rear deltoids.
    const r = 5.4;
    Path half(double sign) {
      final start = math.atan2(torsoN.dy, torsoN.dx);
      final p = Path()..moveTo(shoulder.dx, shoulder.dy);
      for (var i = 0; i <= 10; i++) {
        final a = start + sign * (-math.pi / 2 + math.pi * i / 10);
        p.lineTo(shoulder.dx + math.cos(a) * r, shoulder.dy + math.sin(a) * r);
      }
      return p..close();
    }

    canvas.drawCircle(shoulder, r, skinPaint);
    _muscle(canvas, half(1), m.of(MuscleGroup.shoulders), far: far);
    _muscle(canvas, half(-1), m.of(MuscleGroup.rearDelts), far: far);
  }

  // --- Legs ---------------------------------------------------------------

  void _leg(
    Canvas canvas,
    Skeleton s,
    double f,
    MuscleMap m, {
    required bool far,
  }) {
    final hip = s[Joint.hip];
    final knee = s[far ? Joint.kneeFar : Joint.kneeNear];
    final ankle = s[far ? Joint.ankleFar : Joint.ankleNear];
    final toe = s[far ? Joint.toeFar : Joint.toeNear];

    final thigh = _Part(
      hip,
      knee,
      _perp(_unit(knee - hip), f),
      _thighFront,
      _thighBack,
    );
    final shin = _Part(
      knee,
      ankle,
      _perp(_unit(ankle - knee), f),
      _shinFront,
      _shinBack,
    );

    // Shoe: heel just behind the ankle out to the toe.
    canvas.drawLine(
      ankle - (toe - ankle) * 0.3,
      toe,
      Paint()
        ..color = far ? shoe.withValues(alpha: 0.55) : shoe
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );

    _base(canvas, shin.outline, far: far);
    _muscle(
      canvas,
      shin.region(0.06, 0.8, -1, -0.02),
      m.of(MuscleGroup.calves),
      far: far,
    );
    canvas.drawCircle(knee, 3.6, Paint()..color = far ? farSkin : skin);

    _base(canvas, thigh.outline, far: far);
    _muscle(
      canvas,
      thigh.region(0.06, 0.96, 0.02, 1),
      m.of(MuscleGroup.quads),
      far: far,
    );
    _muscle(
      canvas,
      thigh.region(0.06, 0.96, -1, -0.02),
      m.of(MuscleGroup.hamstrings),
      far: far,
    );
  }
}
