import 'dart:math' as math;
import 'dart:ui' as ui;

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

  Path region(double ta, double tb, double ka, double kb, {int steps = 12}) {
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

  Path get outline => region(t0, 1, -1, 1, steps: 16);

  /// A smooth open curve through (t, k) pairs.
  Path curve(List<(double, double)> pts) {
    final o = [for (final (t, k) in pts) at(t, k)];
    final p = Path()..moveTo(o.first.dx, o.first.dy);
    if (o.length == 2) return p..lineTo(o.last.dx, o.last.dy);
    for (var i = 1; i < o.length - 1; i++) {
      final end = i == o.length - 2 ? o.last : (o[i] + o[i + 1]) / 2;
      p.quadraticBezierTo(o[i].dx, o[i].dy, end.dx, end.dy);
    }
    return p;
  }
}

const _torsoFront = _Profile([
  (-0.18, 3.8),
  (0, 5.2),
  (0.15, 5.4),
  (0.35, 5),
  (0.55, 7),
  (0.72, 8.6),
  (0.88, 7),
  (1, 4.4),
]);
const _torsoBack = _Profile([
  (-0.18, 5.2),
  (-0.05, 7.6),
  (0.1, 6.4),
  (0.35, 5),
  (0.6, 6),
  (0.85, 6.8),
  (1, 4.6),
]);
const _upperArmFront = _Profile([(0, 4.1), (0.4, 4.7), (1, 3.1)]);
const _upperArmBack = _Profile([(0, 4), (0.45, 4), (1, 3)]);
const _forearmFront = _Profile([(0, 3.3), (0.3, 3.5), (1, 2.1)]);
const _forearmBack = _Profile([(0, 3.1), (0.3, 3.2), (1, 2)]);
const _thighFront = _Profile([(0, 6.6), (0.35, 7.8), (0.85, 5.6), (1, 4.8)]);
const _thighBack = _Profile([(0, 7), (0.4, 6.6), (1, 4.6)]);
const _shinFront = _Profile([(0, 4.1), (0.5, 3.2), (1, 2.4)]);
const _shinBack = _Profile([(0, 4.3), (0.3, 5.3), (0.7, 3.2), (1, 2.3)]);

const _ink = Color(0xFF3A2218);

/// Draws the figure as a shaded, muscular body, tinting the muscles in a
/// [MuscleMap].
class BodyPainter {
  const BodyPainter({
    this.skin = const Color(0xFFD39A74),
    this.skinLight = const Color(0xFFF0BE9A),
    this.skinDark = const Color(0xFF8E563C),
    this.shorts = const Color(0xFF1F2A44),
    this.shoe = const Color(0xFFECECF2),
    this.hair = const Color(0xFF2A1D18),
    this.worked = AppColors.accent,
  });

  final Color skin;
  final Color skinLight;
  final Color skinDark;
  final Color shorts;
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
    _torso(canvas, torso, muscles);
    _leg(canvas, s, f, muscles, far: false);
    _head(canvas, s, f);
    _arm(canvas, s, f, muscles, far: false, torsoN: torsoN);
  }

  // --- Shared drawing -----------------------------------------------------

  Color _dim(Color c, bool far) =>
      far ? Color.lerp(c, const Color(0xFF000000), 0.38)! : c;

  /// Skin shaded across a part: lit on the front, shadowed at the back.
  Paint _skinPaint(_Part p, {required bool far, double at = 0.5}) =>
      Paint()
        ..shader = ui.Gradient.linear(
          p.at(at, 1),
          p.at(at, -1),
          [_dim(skinLight, far), _dim(skin, far), _dim(skinDark, far)],
          const [0, 0.42, 1],
        );

  Paint _clothPaint(Offset lit, Offset shade, {required bool far}) =>
      Paint()
        ..shader = ui.Gradient.linear(
          lit,
          shade,
          [
            _dim(Color.lerp(shorts, Colors.white, 0.14)!, far),
            _dim(shorts, far),
            _dim(Color.lerp(shorts, Colors.black, 0.4)!, far),
          ],
          const [0, 0.5, 1],
        );

  void _outline(Canvas canvas, Path path, {bool far = false, double w = 0.55}) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = _dim(_ink, far).withValues(alpha: 0.9),
    );
  }

  void _tint(Canvas canvas, Path region, MuscleLoad load, {required bool far}) {
    if (load == MuscleLoad.none) return;
    final a = load == MuscleLoad.primary ? 0.66 : 0.36;
    canvas.drawPath(
      region,
      Paint()
        ..color = worked.withValues(alpha: far ? a * 0.6 : a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9),
    );
  }

  /// A soft crease between muscles.
  void _crease(
    Canvas canvas,
    Path line, {
    required bool far,
    double w = 0.55,
    double a = 0.5,
  }) {
    canvas
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 2.6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8)
          ..color = _dim(skinDark, far).withValues(alpha: a * 0.45),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..color = _dim(const Color(0xFF5A3322), far).withValues(alpha: a),
      );
  }

  /// A soft highlight along the belly of a muscle.
  void _sheen(Canvas canvas, Path line, {required bool far, double w = 1.4}) {
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9)
        ..color = _dim(skinLight, far).withValues(alpha: far ? 0.2 : 0.45),
    );
  }

  // --- Trunk --------------------------------------------------------------

  void _torso(Canvas canvas, _Part t, MuscleMap m) {
    const far = false;
    final path = t.outline;
    canvas.drawPath(path, _skinPaint(t, far: far, at: 0.6));
    canvas
      ..save()
      ..clipPath(path);

    MuscleLoad max(MuscleLoad a, MuscleLoad b) => a.index >= b.index ? a : b;
    final back = m.of(MuscleGroup.back);

    _tint(
      canvas,
      t.region(-0.18, 0.2, -1, -0.02),
      m.of(MuscleGroup.glutes),
      far: far,
    );
    _tint(
      canvas,
      t.region(0.2, 0.4, -1, -0.02),
      m.of(MuscleGroup.lowerBack),
      far: far,
    );
    _tint(
      canvas,
      t.region(0.4, 0.8, -1, -0.02),
      max(m.of(MuscleGroup.lats), back),
      far: far,
    );
    _tint(
      canvas,
      t.region(0.78, 1, -1, -0.02, steps: 6),
      max(m.of(MuscleGroup.upperBack), back),
      far: far,
    );
    _tint(
      canvas,
      t.region(0.1, 0.52, 0.02, 1),
      m.of(MuscleGroup.abs),
      far: far,
    );
    _tint(
      canvas,
      t.region(0.52, 0.94, 0.02, 1),
      m.of(MuscleGroup.chest),
      far: far,
    );

    // Chest: the lower edge of the pec and a sheen on its belly.
    _crease(
      canvas,
      t.curve(const [(0.9, 0.7), (0.72, 0.92), (0.6, 0.96)]),
      far: far,
    );
    _crease(
      canvas,
      t.curve(const [(0.9, 0.5), (0.7, 0.62), (0.58, 0.55), (0.55, 0.3)]),
      far: far,
      a: 0.35,
    );
    _sheen(canvas, t.curve(const [(0.85, 0.7), (0.74, 0.76)]), far: far);

    // Abs: centre line plus the horizontal cuts of the six-pack.
    _crease(
      canvas,
      t.curve(const [(0.52, 0.86), (0.28, 0.86), (0.06, 0.9)]),
      far: far,
      a: 0.4,
    );
    for (final r in const [0.14, 0.26, 0.38, 0.49]) {
      _crease(canvas, t.curve([(r, 0.98), (r + 0.01, 0.55)]), far: far, a: 0.4);
      _sheen(
        canvas,
        t.curve([(r + 0.06, 0.9), (r + 0.06, 0.62)]),
        far: far,
        w: 1.2,
      );
    }
    // Serratus along the ribs and the lat sweep on the back.
    for (final r in const [0.56, 0.64, 0.72]) {
      _crease(
        canvas,
        t.curve([(r, 0.15), (r + 0.05, -0.2)]),
        far: far,
        a: 0.3,
        w: 0.4,
      );
    }
    _crease(
      canvas,
      t.curve(const [(0.84, -0.9), (0.62, -0.5), (0.4, -0.7)]),
      far: far,
      a: 0.35,
    );
    _crease(
      canvas,
      t.curve(const [(0.2, -0.95), (0.12, -0.5)]),
      far: far,
      a: 0.3,
    );
    _sheen(canvas, t.curve(const [(0.7, -0.6), (0.5, -0.5)]), far: far);

    canvas.restore();
    // Shorts over the hips.
    final waist = t.region(-0.18, 0.09, -1.04, 1.04);
    canvas
      ..drawPath(waist, _clothPaint(t.at(0, 1), t.at(0, -1), far: far))
      ..drawPath(
        t.curve(const [(0.09, -1.04), (0.09, 1.04)]),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Color.lerp(shorts, Colors.white, 0.25)!,
      );
    _outline(canvas, waist);
    _outline(canvas, path);
  }

  // --- Head ---------------------------------------------------------------

  void _head(Canvas canvas, Skeleton s, double f) {
    final shoulder = s[Joint.shoulder];
    final head = s[Joint.head];
    final up = _unit(head - shoulder);
    final front = _perp(-up, f);

    // Neck and the slope of the trapezius into the shoulder.
    Offset p(Offset base, Offset a, double ka, Offset b, double kb) =>
        base + a * ka + b * kb;
    final pts = [
      p(head, up, -4, front, 2.6),
      p(shoulder, front, 3.4, up, -1),
      p(shoulder, front, -6.2, up, -1),
      p(head, up, -4, front, -3),
    ];
    final trap = Path()..addPolygon(pts, true);
    canvas.drawPath(
      trap,
      Paint()
        ..shader = ui.Gradient.linear(
          head + front * 3,
          head - front * 3,
          [skinLight, skin, skinDark],
          const [0, 0.45, 1],
        ),
    );

    canvas
      ..save()
      ..translate(head.dx, head.dy)
      ..rotate(math.atan2(up.dy, up.dx) + math.pi / 2);

    // Skull and jaw in local coordinates (−y up the neck).
    const hr = Bone.headRadius;
    final fx = f;
    final skull = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: hr * 1.75,
          height: hr * 2.1,
        ),
      );
    final jaw = Path()
      ..moveTo(fx * hr * 0.1, hr * 0.7)
      ..quadraticBezierTo(fx * hr * 0.75, hr * 1.1, fx * hr * 0.9, hr * 0.25)
      ..lineTo(-fx * hr * 0.6, hr * 0.2)
      ..close();
    final face = Paint()
      ..shader = ui.Gradient.linear(
        Offset(fx * hr, 0),
        Offset(-fx * hr, 0),
        [skinLight, skin, skinDark],
        const [0, 0.5, 1],
      );
    canvas
      ..drawPath(skull, face)
      ..drawPath(jaw, face)
      // Nose, brow, eye, mouth and ear.
      ..drawPath(
        Path()
          ..moveTo(fx * hr * 0.82, -hr * 0.05)
          ..lineTo(fx * hr * 1.12, hr * 0.32)
          ..lineTo(fx * hr * 0.8, hr * 0.38)
          ..close(),
        Paint()..color = skin,
      )
      ..drawLine(
        Offset(fx * hr * 0.35, -hr * 0.42),
        Offset(fx * hr * 0.8, -hr * 0.34),
        Paint()
          ..color = hair
          ..strokeWidth = 0.85
          ..strokeCap = StrokeCap.round,
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(fx * hr * 0.55, -hr * 0.18),
          width: 1.3,
          height: 0.8,
        ),
        Paint()..color = const Color(0xFF1A1210),
      )
      ..drawLine(
        Offset(fx * hr * 0.35, hr * 0.62),
        Offset(fx * hr * 0.75, hr * 0.6),
        Paint()
          ..color = skinDark
          ..strokeWidth = 0.5
          ..strokeCap = StrokeCap.round,
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(-fx * hr * 0.15, hr * 0.12),
          width: 1.5,
          height: 2.4,
        ),
        Paint()..color = skinDark.withValues(alpha: 0.9),
      );

    // Short hair: cap over the top and back of the skull.
    final hairPath = Path()
      ..moveTo(fx * hr * 0.78, -hr * 0.55)
      ..quadraticBezierTo(fx * hr * 0.5, -hr * 1.18, -fx * hr * 0.2, -hr * 1.08)
      ..quadraticBezierTo(-fx * hr * 1.0, -hr * 0.9, -fx * hr * 0.92, hr * 0.15)
      ..lineTo(-fx * hr * 0.55, -hr * 0.1)
      ..quadraticBezierTo(
        -fx * hr * 0.1,
        -hr * 0.55,
        fx * hr * 0.25,
        -hr * 0.62,
      )
      ..close();
    canvas
      ..drawPath(hairPath, Paint()..color = hair)
      ..drawPath(
        skull,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..color = _ink.withValues(alpha: 0.7),
      )
      ..restore();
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

    // Forearm.
    canvas.drawPath(fore.outline, _skinPaint(fore, far: far));
    canvas
      ..save()
      ..clipPath(fore.outline);
    _tint(
      canvas,
      fore.region(0.04, 1, -1, 1, steps: 8),
      m.of(MuscleGroup.forearms),
      far: far,
    );
    _crease(
      canvas,
      fore.curve(const [(0.08, 0.5), (0.45, 0.3), (0.95, 0.15)]),
      far: far,
      a: 0.35,
      w: 0.4,
    );
    _sheen(canvas, fore.curve(const [(0.15, 0.2), (0.6, 0.1)]), far: far, w: 1);
    canvas.restore();
    _outline(canvas, fore.outline, far: far);
    _hand(canvas, hand, lower, n, far: far);

    // Upper arm: biceps and triceps.
    canvas.drawPath(up.outline, _skinPaint(up, far: far));
    canvas
      ..save()
      ..clipPath(up.outline);
    _tint(
      canvas,
      up.region(0.08, 0.96, 0.02, 1),
      m.of(MuscleGroup.biceps),
      far: far,
    );
    _tint(
      canvas,
      up.region(0.08, 0.96, -1, -0.02),
      m.of(MuscleGroup.triceps),
      far: far,
    );
    _crease(
      canvas,
      up.curve(const [(0.12, 0.05), (0.55, 0.0), (0.95, 0.05)]),
      far: far,
      a: 0.45,
    );
    _crease(
      canvas,
      up.curve(const [(0.22, -0.2), (0.6, -0.45), (0.9, -0.15)]),
      far: far,
      a: 0.3,
      w: 0.4,
    );
    _sheen(
      canvas,
      up.curve(const [(0.25, 0.6), (0.5, 0.7), (0.75, 0.45)]),
      far: far,
    );
    canvas.restore();
    _outline(canvas, up.outline, far: far);

    // Elbow.
    canvas.drawCircle(
      elbow,
      2.9,
      Paint()..color = _dim(Color.lerp(skin, skinDark, 0.25)!, far),
    );

    // Deltoid: front half = shoulders, back half = rear deltoids.
    const r = 4.5;
    Path half(double sign) {
      final start = math.atan2(torsoN.dy, torsoN.dx);
      final p = Path()..moveTo(shoulder.dx, shoulder.dy);
      for (var i = 0; i <= 12; i++) {
        final a = start + sign * (-math.pi / 2 + math.pi * i / 12);
        p.lineTo(shoulder.dx + math.cos(a) * r, shoulder.dy + math.sin(a) * r);
      }
      return p..close();
    }

    canvas.drawCircle(
      shoulder,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          shoulder + torsoN * 2 - const Offset(0, 1.5),
          r * 1.4,
          [_dim(skinLight, far), _dim(skin, far), _dim(skinDark, far)],
          const [0, 0.55, 1],
        ),
    );
    _tint(canvas, half(1), m.of(MuscleGroup.shoulders), far: far);
    _tint(canvas, half(-1), m.of(MuscleGroup.rearDelts), far: far);
    // Separation between the deltoid and the arm.
    _crease(
      canvas,
      Path()
        ..moveTo(shoulder.dx - torsoN.dx * 0.5, shoulder.dy - torsoN.dy * 0.5)
        ..lineTo(shoulder.dx + upper.dx * 4.6, shoulder.dy + upper.dy * 4.6),
      far: far,
      a: 0.3,
      w: 0.4,
    );
    canvas.drawCircle(
      shoulder,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = _dim(_ink, far).withValues(alpha: 0.8),
    );
  }

  void _hand(
    Canvas canvas,
    Offset hand,
    Offset dir,
    Offset n, {
    required bool far,
  }) {
    final c = hand + dir * 0.8;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(math.atan2(dir.dy, dir.dx))
      ..drawOval(
        Rect.fromCenter(center: const Offset(0.6, 0), width: 5.2, height: 3.8),
        Paint()..color = _dim(skin, far),
      )
      ..drawOval(
        Rect.fromCenter(
          center: const Offset(0.4, 1.6),
          width: 2.8,
          height: 1.6,
        ),
        Paint()..color = _dim(skinLight, far),
      )
      ..restore();
    // Knuckle line.
    canvas.drawLine(
      c + dir * 2.4 + n * 1.4,
      c + dir * 2.4 - n * 1.4,
      Paint()
        ..color = _dim(skinDark, far).withValues(alpha: 0.7)
        ..strokeWidth = 0.35,
    );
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

    final thighN = _perp(_unit(knee - hip), f);
    final thigh = _Part(hip, knee, thighN, _thighFront, _thighBack);
    final shin = _Part(
      knee,
      ankle,
      _perp(_unit(ankle - knee), f),
      _shinFront,
      _shinBack,
    );

    _shoe(canvas, ankle, toe, _unit(ankle - knee), far: far);

    // Shin and calf.
    canvas.drawPath(shin.outline, _skinPaint(shin, far: far));
    canvas
      ..save()
      ..clipPath(shin.outline);
    _tint(
      canvas,
      shin.region(0.06, 0.8, -1, -0.02),
      m.of(MuscleGroup.calves),
      far: far,
    );
    _crease(
      canvas,
      shin.curve(const [(0.1, -0.2), (0.3, -0.75), (0.6, -0.5), (0.85, -0.2)]),
      far: far,
      a: 0.4,
      w: 0.45,
    );
    _crease(
      canvas,
      shin.curve(const [(0.1, 0.78), (0.6, 0.6), (0.95, 0.4)]),
      far: far,
      a: 0.35,
      w: 0.4,
    );
    _sheen(
      canvas,
      shin.curve(const [(0.15, -0.5), (0.4, -0.55)]),
      far: far,
      w: 1.1,
    );
    canvas.restore();
    _outline(canvas, shin.outline, far: far);

    // Knee.
    canvas
      ..drawCircle(
        knee,
        3.7,
        Paint()..color = _dim(Color.lerp(skin, skinDark, 0.18)!, far),
      )
      ..drawCircle(
        knee + thighN * 2.4,
        1.9,
        Paint()..color = _dim(skinLight, far).withValues(alpha: 0.8),
      );

    // Thigh.
    canvas.drawPath(thigh.outline, _skinPaint(thigh, far: far));
    canvas
      ..save()
      ..clipPath(thigh.outline);
    _tint(
      canvas,
      thigh.region(0.06, 0.96, 0.02, 1),
      m.of(MuscleGroup.quads),
      far: far,
    );
    _tint(
      canvas,
      thigh.region(0.06, 0.96, -1, -0.02),
      m.of(MuscleGroup.hamstrings),
      far: far,
    );
    _crease(
      canvas,
      thigh.curve(const [(0.18, 0.55), (0.55, 0.35), (0.92, 0.2)]),
      far: far,
      a: 0.4,
    );
    _crease(
      canvas,
      thigh.curve(const [(0.3, -0.1), (0.6, 0.1), (0.9, 0.55)]),
      far: far,
      a: 0.3,
      w: 0.4,
    );
    _crease(
      canvas,
      thigh.curve(const [(0.1, -0.35), (0.55, -0.3), (0.95, -0.2)]),
      far: far,
      a: 0.4,
    );
    _sheen(
      canvas,
      thigh.curve(const [(0.2, 0.75), (0.5, 0.8), (0.8, 0.55)]),
      far: far,
      w: 1.8,
    );

    canvas.restore();
    // Shorts reach about halfway down the thigh.
    final hem = thigh.region(0, 0.5, -1.05, 1.05);
    canvas.drawPath(
      hem,
      _clothPaint(thigh.at(0.25, 1), thigh.at(0.25, -1), far: far),
    );
    _crease(
      canvas,
      thigh.curve(const [(0.15, 0.7), (0.4, 0.4), (0.48, 0.1)]),
      far: far,
      a: 0.25,
      w: 0.4,
    );
    canvas.drawLine(
      thigh.at(0.5, 1.05),
      thigh.at(0.5, -1.05),
      Paint()
        ..strokeWidth = 0.9
        ..color = _dim(Color.lerp(shorts, Colors.white, 0.3)!, far),
    );
    _outline(canvas, hem, far: far, w: 0.45);
    _outline(canvas, thigh.outline, far: far);
  }

  void _shoe(
    Canvas canvas,
    Offset ankle,
    Offset toe,
    Offset shinDir, {
    required bool far,
  }) {
    final dir = toe - ankle;
    final len = dir.distance;
    if (len < 1e-3) return;
    final u = dir / len;
    // The sole faces away from the shin.
    var sole = Offset(-u.dy, u.dx);
    if (sole.dx * shinDir.dx + sole.dy * shinDir.dy < 0) sole = -sole;
    final heel = ankle - u * 2.2;
    final tip = toe + u * 1.6;
    final upperPath = Path()
      ..moveTo(heel.dx - sole.dx * 0.4, heel.dy - sole.dy * 0.4)
      ..lineTo(heel.dx - sole.dx * 3.4, heel.dy - sole.dy * 3.4)
      ..lineTo(ankle.dx - sole.dx * 3.6 + u.dx, ankle.dy - sole.dy * 3.6 + u.dy)
      ..quadraticBezierTo(
        tip.dx - sole.dx * 2.6,
        tip.dy - sole.dy * 2.6,
        tip.dx + sole.dx * 0.6,
        tip.dy + sole.dy * 0.6,
      )
      ..lineTo(tip.dx + sole.dx * 1.6, tip.dy + sole.dy * 1.6)
      ..lineTo(heel.dx + sole.dx * 1.6, heel.dy + sole.dy * 1.6)
      ..close();
    canvas
      ..drawPath(
        upperPath,
        Paint()
          ..shader = ui.Gradient.linear(heel - sole * 3, heel + sole * 1.6, [
            _dim(shoe, far),
            _dim(Color.lerp(shoe, Colors.black, 0.25)!, far),
          ]),
      )
      ..drawLine(
        heel + sole * 1.1,
        tip + sole * 1.1,
        Paint()
          ..color = _dim(const Color(0xFF2B2B33), far)
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        ankle + u * 1.2 - sole * 1.9,
        ankle + u * 3.4 - sole * 1.0,
        Paint()
          ..color = _dim(worked, far)
          ..strokeWidth = 0.7
          ..strokeCap = StrokeCap.round,
      );
    _outline(canvas, upperPath, far: far, w: 0.45);
  }
}
