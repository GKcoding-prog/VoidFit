import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/enums.dart';
import 'figure.dart';
import 'movement.dart';
import 'muscle_map.dart';

// ---------------------------------------------------------------------------
// Maths
// ---------------------------------------------------------------------------

/// A point or direction in 3D. x is right, y is down, z is toward the viewer
/// when the figure is seen from the side.
class V3 {
  const V3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;

  static const zero = V3(0, 0, 0);

  factory V3.of(Offset o, [double z = 0]) => V3(o.dx, o.dy, z);

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(dot(this));
  V3 get unit {
    final l = length;
    return l < 1e-9 ? const V3(0, 1, 0) : this * (1 / l);
  }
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
const _torsoSide = _Profile([
  (-0.18, 6.2),
  (0, 6.8),
  (0.35, 5.8),
  (0.6, 7.8),
  (0.8, 8.6),
  (0.93, 6.6),
  (1, 4.4),
]);
const _upperArmFront = _Profile([(0, 4.1), (0.4, 4.7), (1, 3.1)]);
const _upperArmBack = _Profile([(0, 4), (0.45, 4), (1, 3)]);
const _forearmFront = _Profile([(0, 3.3), (0.3, 3.5), (1, 2.1)]);
const _forearmBack = _Profile([(0, 3.1), (0.3, 3.2), (1, 2)]);
const _thighFront = _Profile([(0, 6.6), (0.35, 7.8), (0.85, 5.6), (1, 4.8)]);
const _thighBack = _Profile([(0, 7), (0.4, 6.6), (1, 4.6)]);
const _shinFront = _Profile([(0, 4.1), (0.5, 3.2), (1, 2.4)]);
const _shinBack = _Profile([(0, 4.3), (0.3, 5.3), (0.7, 3.2), (1, 2.3)]);
const _neck = _Profile([(0, 3.1), (1, 2.8)]);
const _shoeUp = _Profile([(0, 2.5), (0.5, 2.5), (1, 1.4)]);
const _shoeSole = _Profile([(0, 1.7), (0.5, 1.7), (1, 1.5)]);

const _skin = Color(0xFFD39A74);
const _shorts = Color(0xFF1F2A44);
const _hair = Color(0xFF2A1D18);
const _shoe = Color(0xFFEDEDF3);
const _sole = Color(0xFF2B2B33);

// ---------------------------------------------------------------------------
// Mesh
// ---------------------------------------------------------------------------

class _Mesh {
  final pos = <V3>[];
  final nrm = <V3>[];
  final col = <Color>[];
  final idx = <int>[];

  int vertex(V3 p, V3 n, Color c) {
    pos.add(p);
    nrm.add(n);
    col.add(c);
    return pos.length - 1;
  }

  void tri(int a, int b, int c) => idx
    ..add(a)
    ..add(b)
    ..add(c);

  /// A tapered, elliptical tube from [a] to [b]. [front] picks which way the
  /// "front" profile faces; the side profile defaults to the average of the
  /// front and back widths.
  void tube(
    V3 a,
    V3 b,
    V3 front,
    _Profile fr,
    _Profile bk,
    Color Function(double t, double c, double s) color, {
    _Profile? side,
    double sideScale = 0.92,
    double t0 = 0,
    int rings = 10,
    int seg = 14,
  }) {
    final u = (b - a).unit;
    final f = (front - u * front.dot(u)).unit;
    final s = u.cross(f);
    final firstRing = pos.length;
    for (var i = 0; i <= rings; i++) {
      final t = t0 + (1 - t0) * i / rings;
      final center = a + (b - a) * t;
      for (var j = 0; j < seg; j++) {
        final th = 2 * math.pi * j / seg;
        final c = math.cos(th);
        final sn = math.sin(th);
        final w = c >= 0 ? fr.at(t) : bk.at(t);
        final sw = side?.at(t) ?? (fr.at(t) + bk.at(t)) / 2 * sideScale;
        final off = f * (c * w) + s * (sn * sw);
        final n = (f * (c / w) + s * (sn / sw)).unit;
        vertex(center + off, n, color(t, c, sn));
      }
    }
    for (var i = 0; i < rings; i++) {
      for (var j = 0; j < seg; j++) {
        final j2 = (j + 1) % seg;
        final p0 = firstRing + i * seg + j;
        final p1 = firstRing + i * seg + j2;
        final p2 = firstRing + (i + 1) * seg + j;
        final p3 = firstRing + (i + 1) * seg + j2;
        tri(p0, p1, p2);
        tri(p1, p3, p2);
      }
    }
    // Close both ends.
    for (final (ring, dir) in [(0, -1.0), (rings, 1.0)]) {
      final t = t0 + (1 - t0) * ring / rings;
      final center = a + (b - a) * t;
      final c0 = vertex(center, u * dir, color(t, 0, 0));
      for (var j = 0; j < seg; j++) {
        final j2 = (j + 1) % seg;
        final p1 = firstRing + ring * seg + j;
        final p2 = firstRing + ring * seg + j2;
        if (dir > 0) {
          tri(c0, p1, p2);
        } else {
          tri(c0, p2, p1);
        }
      }
    }
  }

  /// An ellipsoid with axes [ax], [ay], [az] and radii [rx], [ry], [rz].
  void ellipsoid(
    V3 center,
    V3 ax,
    V3 ay,
    V3 az,
    double rx,
    double ry,
    double rz,
    Color Function(V3 dir) color, {
    int rings = 8,
    int seg = 12,
  }) {
    final first = pos.length;
    for (var i = 0; i <= rings; i++) {
      final phi = math.pi * i / rings;
      for (var j = 0; j < seg; j++) {
        final th = 2 * math.pi * j / seg;
        final d = V3(
          math.sin(phi) * math.cos(th),
          math.cos(phi),
          math.sin(phi) * math.sin(th),
        );
        final p = center + ax * (d.x * rx) + ay * (d.y * ry) + az * (d.z * rz);
        final n = (ax * (d.x / rx) + ay * (d.y / ry) + az * (d.z / rz)).unit;
        vertex(p, n, color(d));
      }
    }
    for (var i = 0; i < rings; i++) {
      for (var j = 0; j < seg; j++) {
        final j2 = (j + 1) % seg;
        final p0 = first + i * seg + j;
        final p1 = first + i * seg + j2;
        final p2 = first + (i + 1) * seg + j;
        final p3 = first + (i + 1) * seg + j2;
        tri(p0, p1, p2);
        tri(p1, p3, p2);
      }
    }
  }

  void sphere(V3 center, double r, Color color) => ellipsoid(
    center,
    const V3(1, 0, 0),
    const V3(0, 1, 0),
    const V3(0, 0, 1),
    r,
    r,
    r,
    (_) => color,
    rings: 6,
    seg: 10,
  );
}

// ---------------------------------------------------------------------------
// The figure
// ---------------------------------------------------------------------------

/// Builds a posed 3D body from a 2D side-view skeleton.
class _BodyBuilder {
  _BodyBuilder(this.s, this.muscles) : f = _facing(s);

  final Skeleton s;
  final MuscleMap muscles;
  final double f;
  final mesh = _Mesh();

  static const _shoulderZ = 8.4;
  static const _hipZ = 5.2;

  static V3 _perp(Offset d, double f, [double z = 0]) =>
      V3(d.dy * f, -d.dx * f, z);

  static Offset _unit2(Offset v) {
    final d = v.distance;
    return d < 1e-6 ? const Offset(0, 1) : v / d;
  }

  static double _facing(Skeleton s) {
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

  Color _tint(Color base, MuscleLoad l) => switch (l) {
    MuscleLoad.primary => Color.lerp(base, AppColors.accent, 0.68)!,
    MuscleLoad.secondary => Color.lerp(base, AppColors.accent, 0.36)!,
    MuscleLoad.none => base,
  };

  Color _shade(Color c, double k) => Color.from(
    alpha: 1,
    red: (c.r * k).clamp(0, 1),
    green: (c.g * k).clamp(0, 1),
    blue: (c.b * k).clamp(0, 1),
  );

  MuscleLoad _max(MuscleLoad a, MuscleLoad b) => a.index >= b.index ? a : b;

  _Mesh build() {
    final torsoFront = _perp(_unit2(s[Joint.hip] - s[Joint.shoulder]), f);
    _torso(torsoFront);
    _traps(torsoFront);
    _head();
    for (final far in [true, false]) {
      _leg(far: far);
      _arm(far: far, torsoFront: torsoFront);
    }
    return mesh;
  }

  // --- Trunk --------------------------------------------------------------

  void _torso(V3 front) {
    final m = muscles;
    final back = m.of(MuscleGroup.back);
    Color color(double t, double c, double sn) {
      var base = _skin;
      var load = MuscleLoad.none;
      if (t < 0.09) {
        base = _shorts;
        if (c < -0.1) load = m.of(MuscleGroup.glutes);
      } else if (c < -0.1) {
        if (t < 0.2) {
          load = m.of(MuscleGroup.glutes);
        } else if (t < 0.4) {
          load = m.of(MuscleGroup.lowerBack);
        } else if (t < 0.78) {
          load = _max(m.of(MuscleGroup.lats), back);
        } else {
          load = _max(m.of(MuscleGroup.upperBack), back);
        }
      } else if (c > 0.15) {
        if (t < 0.52) {
          load = m.of(MuscleGroup.abs);
        } else if (t < 0.94) {
          load = m.of(MuscleGroup.chest);
        }
      }
      var k = 1.0;
      if (t >= 0.1 && t < 0.52 && c > 0.25) {
        // Cuts between the abs and the centre line.
        for (final cut in const [0.15, 0.27, 0.39, 0.5]) {
          final d = (t - cut).abs();
          if (d < 0.03) k -= 0.42 * (1 - d / 0.03);
        }
        if (sn.abs() < 0.16 && c > 0.5) k -= 0.26;
      }
      if (c > 0.3 && sn.abs() < 0.9 && (t - 0.6).abs() < 0.025) {
        k -= 0.3; // lower edge of the pecs
      }
      if (c < -0.8 && sn.abs() < 0.16 && t > 0.1) k -= 0.18; // spine groove
      if (t > 0.07 && t < 0.11) k -= 0.15; // waistband
      return _shade(_tint(base, load), k);
    }

    mesh.tube(
      V3.of(s[Joint.hip]),
      V3.of(s[Joint.shoulder]),
      front,
      _torsoFront,
      _torsoBack,
      color,
      side: _torsoSide,
      t0: -0.18,
      rings: 20,
      seg: 20,
    );
  }

  /// The trapezius: a yoke from the neck out over both shoulders.
  void _traps(V3 front) {
    final m = muscles;
    final load = _max(m.of(MuscleGroup.upperBack), m.of(MuscleGroup.back));
    mesh.ellipsoid(
      V3.of(s[Joint.shoulder]) + const V3(0, 0, 0),
      front,
      const V3(0, -1, 0),
      const V3(0, 0, 1),
      4.6,
      4.0,
      9.2,
      (d) => _shade(_tint(_skin, d.x < 0.1 ? load : MuscleLoad.none), 1),
      rings: 8,
      seg: 14,
    );
  }

  // --- Head ---------------------------------------------------------------

  void _head() {
    final shoulder = V3.of(s[Joint.shoulder]);
    final head = V3.of(s[Joint.head]);
    final up = (head - shoulder).unit;
    final fr = V3(-up.y * f, up.x * f, 0).unit;
    const side = V3(0, 0, 1);

    mesh.tube(
      shoulder + up * 1,
      head - up * 3.5,
      fr,
      _neck,
      _neck,
      (t, c, sn) => _shade(_skin, 0.94),
      rings: 3,
      seg: 10,
    );
    mesh.ellipsoid(
      head,
      fr,
      up,
      side,
      5.9,
      6.7,
      5.3,
      (d) {
        // d.x: toward the face, d.y: up, d.z: sideways.
        final top = d.y > 0.25 && d.x < 0.65;
        final back = d.x < -0.35 && d.y > -0.45;
        return (top || back) ? _hair : _skin;
      },
      rings: 10,
      seg: 14,
    );
    // Jaw and chin.
    mesh.ellipsoid(
      head + fr * 1.6 - up * 4.1,
      fr,
      up,
      side,
      3.6,
      2.6,
      3.6,
      (_) => _skin,
      rings: 5,
      seg: 8,
    );
    // Nose, eyes, brow and ears.
    mesh.sphere(head + fr * 5.9 - up * 1, 1.15, _shade(_skin, 0.97));
    for (final z in const [-2.1, 2.1]) {
      mesh.sphere(
        head + fr * 5.0 + up * 0.9 + side * z,
        0.75,
        const Color(0xFF1A1210),
      );
      mesh.ellipsoid(
        head + fr * 4.6 + up * 2.3 + side * z,
        fr,
        up,
        side,
        0.9,
        0.4,
        1.6,
        (_) => _hair,
        rings: 3,
        seg: 6,
      );
    }
    for (final z in const [-5.1, 5.1]) {
      mesh.ellipsoid(
        head - fr * 0.2 - up * 0.5 + side * z,
        fr,
        up,
        side,
        1.0,
        1.9,
        0.7,
        (_) => _shade(_skin, 0.85),
        rings: 4,
        seg: 8,
      );
    }
  }

  // --- Arms ---------------------------------------------------------------

  void _arm({required bool far, required V3 torsoFront}) {
    final z = far ? -_shoulderZ : _shoulderZ;
    final shoulder = V3.of(s[Joint.shoulder], z);
    final elbow = V3.of(s[far ? Joint.elbowFar : Joint.elbowNear], z);
    final hand = V3.of(s[far ? Joint.handFar : Joint.handNear], z);
    final k = far ? 0.82 : 1.0;
    final m = muscles;

    final upper = (elbow - shoulder).unit;
    final lower = (hand - elbow).unit;
    final fold = lower - upper * lower.dot(upper);
    final n = fold.length > 0.3
        ? fold.unit
        : _perp(_unit2(Offset(upper.x, upper.y)), f);

    // Forearm and hand.
    mesh.tube(
      elbow,
      hand,
      n,
      _forearmFront,
      _forearmBack,
      (t, c, sn) {
        var col = _tint(_skin, m.of(MuscleGroup.forearms));
        if (t < 0.5 && c > 0.4) col = _shade(col, 1.04);
        return _shade(col, k);
      },
      rings: 6,
      seg: 10,
    );
    final handDir = lower;
    mesh.ellipsoid(
      hand + handDir * 1.4,
      handDir,
      n,
      handDir.cross(n),
      3.0,
      1.9,
      2.4,
      (_) => _shade(_skin, k),
      rings: 5,
      seg: 8,
    );
    mesh.sphere(
      elbow,
      3.0,
      _shade(Color.lerp(_skin, const Color(0xFF8E563C), 0.18)!, k),
    );

    // Upper arm.
    mesh.tube(
      shoulder,
      elbow,
      n,
      _upperArmFront,
      _upperArmBack,
      (t, c, sn) {
        var load = MuscleLoad.none;
        if (c > 0.12) {
          load = m.of(MuscleGroup.biceps);
        } else if (c < -0.12) {
          load = m.of(MuscleGroup.triceps);
        }
        var shade = 1.0;
        if (c.abs() < 0.12 && t > 0.1 && t < 0.95) shade -= 0.14;
        return _shade(_tint(_skin, load), shade * k);
      },
      rings: 8,
      seg: 12,
    );

    // Deltoid: front half = shoulders, back half = rear deltoids.
    mesh.ellipsoid(
      shoulder,
      torsoFront,
      V3(0, -1, 0),
      const V3(0, 0, 1),
      4.9,
      5.2,
      4.8,
      (d) {
        final load = d.x >= 0
            ? m.of(MuscleGroup.shoulders)
            : m.of(MuscleGroup.rearDelts);
        return _shade(_tint(_skin, load), k);
      },
      rings: 8,
      seg: 12,
    );
  }

  // --- Legs ---------------------------------------------------------------

  void _leg({required bool far}) {
    final z = far ? -_hipZ : _hipZ;
    final hip = V3.of(s[Joint.hip], z);
    final knee = V3.of(s[far ? Joint.kneeFar : Joint.kneeNear], z);
    final ankle = V3.of(s[far ? Joint.ankleFar : Joint.ankleNear], z);
    final toe = V3.of(s[far ? Joint.toeFar : Joint.toeNear], z);
    final k = far ? 0.82 : 1.0;
    final m = muscles;

    final thighN = _perp(
      _unit2(s[far ? Joint.kneeFar : Joint.kneeNear] - s[Joint.hip]),
      f,
    );
    final shinDir = (ankle - knee).unit;
    final shinN = _perp(
      _unit2(
        s[far ? Joint.ankleFar : Joint.ankleNear] -
            s[far ? Joint.kneeFar : Joint.kneeNear],
      ),
      f,
    );

    // Shoe: its sole faces the way the shin runs (toward the floor).
    final footDir = (toe - ankle).unit;
    var sole = V3(-footDir.y, footDir.x, 0);
    if (sole.dot(shinDir) < 0) sole = sole * -1;
    mesh.tube(
      ankle - footDir * 2.4,
      toe + footDir * 1.4,
      sole * -1,
      _shoeUp,
      _shoeSole,
      (t, c, sn) => c < -0.55 ? _shade(_sole, k) : _shade(_shoe, k),
      rings: 4,
      seg: 10,
    );

    // Shin and calf.
    mesh.tube(
      knee,
      ankle,
      shinN,
      _shinFront,
      _shinBack,
      (t, c, sn) {
        var load = MuscleLoad.none;
        if (c < -0.1 && t > 0.06 && t < 0.8) load = m.of(MuscleGroup.calves);
        var shade = 1.0;
        if (c > 0.6 && sn.abs() < 0.3) shade += 0.05; // shin crest
        if (c < -0.1 && t > 0.1 && t < 0.4 && sn.abs() < 0.12) shade -= 0.1;
        return _shade(_tint(_skin, load), shade * k);
      },
      rings: 8,
      seg: 12,
    );
    mesh.sphere(
      knee,
      3.9,
      _shade(Color.lerp(_skin, const Color(0xFF8E563C), 0.15)!, k),
    );

    // Thigh with shorts down to mid-thigh.
    mesh.tube(
      hip,
      knee,
      thighN,
      _thighFront,
      _thighBack,
      (t, c, sn) {
        var load = MuscleLoad.none;
        if (c > 0.1) {
          load = m.of(MuscleGroup.quads);
        } else if (c < -0.1) {
          load = m.of(MuscleGroup.hamstrings);
        }
        final base = t < 0.52 ? _shorts : _skin;
        var shade = 1.0;
        if (t >= 0.5 && t < 0.54) shade -= 0.25; // hem
        if (t >= 0.52 && c > 0.3 && sn.abs() < 0.25) shade += 0.04;
        if (c < -0.2 && c > -0.5 && t > 0.55) shade -= 0.1;
        return _shade(_tint(base, load), shade * k);
      },
      rings: 12,
      seg: 14,
    );
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

/// A flat, lit polygon in 3D (for props such as benches and boxes).
class _Poly {
  _Poly(this.pts, this.color, this.normal);
  final List<V3> pts;
  final Color color;
  final V3 normal;
}

/// Renders a [Movement] as a rotatable, lit 3D figure on a floor.
class Figure3DPainter extends CustomPainter {
  Figure3DPainter(
    this.movement, {
    required this.progress,
    required this.yaw,
    this.muscles = MuscleMap.empty,
    this.thin = false,
  }) : super(repaint: Listenable.merge([progress, yaw]));

  final Movement movement;
  final Animation<double> progress;

  /// View rotation about the vertical axis, in degrees.
  final ValueListenable<double> yaw;
  final MuscleMap muscles;
  final bool thin;

  static const _pitch = 0.24;
  static final _light = const V3(-0.45, -0.55, 0.72).unit;
  static final _half = (_light + const V3(0, 0, 1)).unit;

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
        add(e.value, e.key == Joint.head ? Bone.headRadius + 1 : 4);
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

  // --- Projection ---------------------------------------------------------

  late Size _size;
  late double _scale;
  late Offset _pivot;
  late double _cy, _sy, _cp, _sp;

  /// Rotates a world point into view space (x right, y down, z to viewer).
  V3 _view(V3 p) {
    final x1 = p.x - _pivot.dx;
    final y1 = p.y - _pivot.dy;
    final x2 = x1 * _cy + p.z * _sy;
    final z2 = -x1 * _sy + p.z * _cy;
    return V3(x2, y1 * _cp + z2 * _sp, z2 * _cp - y1 * _sp);
  }

  V3 _viewDir(V3 n) {
    final x2 = n.x * _cy + n.z * _sy;
    final z2 = -n.x * _sy + n.z * _cy;
    return V3(x2, n.y * _cp + z2 * _sp, z2 * _cp - n.y * _sp);
  }

  Offset _screen(V3 v) {
    final w = 1 + v.z * 0.0011;
    return Offset(
      _size.width / 2 + v.x * _scale * w,
      _size.height / 2 + v.y * _scale * w,
    );
  }

  Offset _proj(V3 p) => _screen(_view(p));

  Color _lit(Color base, V3 n) {
    final d = math.max(0.0, n.dot(_light));
    final rim = math.pow(1 - math.max(0.0, n.z), 3).toDouble();
    final spec = math.pow(math.max(0.0, n.dot(_half)), 22).toDouble() * 0.16;
    final k = 0.36 + 0.8 * d;
    double ch(double v) => (v * k + rim * 0.07 + spec).clamp(0.0, 1.0);
    return Color.from(
      alpha: 1,
      red: ch(base.r),
      green: ch(base.g),
      blue: ch(base.b),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _size = size;
    final bounds = _bounds().inflate(6);
    _pivot = bounds.center;
    // Leave room for depth when the figure is turned.
    final w = bounds.width + 8;
    final h = bounds.height + 10;
    _scale = math.min(size.width / w, size.height / h);
    final a = yaw.value * math.pi / 180;
    _cy = math.cos(a);
    _sy = math.sin(a);
    _cp = math.cos(_pitch);
    _sp = math.sin(_pitch);

    final s = movement.frame(progress.value);
    final floorY = _floorY();

    _drawFloor(canvas, bounds, floorY, s);
    final facesFirst = <_Poly>[];
    _fixedProps(canvas, facesFirst, s);
    _drawBody(canvas, s);
    _movingProps(canvas, s);
  }

  double _floorY() {
    for (final p in movement.props) {
      if (p is Floor) return p.y;
    }
    return 0;
  }

  // --- Floor and shadow ---------------------------------------------------

  void _drawFloor(Canvas canvas, Rect b, double y, Skeleton s) {
    const depth = 30.0;
    final x0 = b.left - 10;
    final x1 = b.right + 10;
    final corners = [
      V3(x0, y, -depth),
      V3(x1, y, -depth),
      V3(x1, y, depth),
      V3(x0, y, depth),
    ];
    final pts = [for (final c in corners) _proj(c)];
    canvas.drawPath(
      Path()..addPolygon(pts, true),
      Paint()
        ..shader = ui.Gradient.linear(pts[0], pts[3], [
          const Color(0xFF1F1F27),
          const Color(0xFF2B2B35),
        ]),
    );
    final grid = Paint()
      ..strokeWidth = 0.7
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.06);
    for (var x = (x0 / 10).ceil() * 10.0; x <= x1; x += 10) {
      canvas.drawLine(_proj(V3(x, y, -depth)), _proj(V3(x, y, depth)), grid);
    }
    for (var z = -depth; z <= depth; z += 10) {
      canvas.drawLine(_proj(V3(x0, y, z)), _proj(V3(x1, y, z)), grid);
    }

    // Soft contact shadow under the figure.
    final cx = (s[Joint.hip].dx + s[Joint.head].dx) / 2;
    final shadow = Path();
    const steps = 28;
    final rx = math.max(
      14.0,
      (s[Joint.toeNear].dx - s[Joint.head].dx).abs() / 2.2,
    );
    for (var i = 0; i < steps; i++) {
      final th = 2 * math.pi * i / steps;
      final p = _proj(V3(cx + math.cos(th) * rx, y, math.sin(th) * 10));
      i == 0 ? shadow.moveTo(p.dx, p.dy) : shadow.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      shadow..close(),
      Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.4)
        ..maskFilter = ui.MaskFilter.blur(BlurStyle.normal, 3.2 * _scale),
    );
  }

  // --- Props --------------------------------------------------------------

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * _scale
    ..strokeCap = StrokeCap.round;

  void _fixedProps(Canvas canvas, List<_Poly> polys, Skeleton s) {
    const metal = Color(0xFFB9BCC6);
    const frame = Color(0xFF5A5C68);
    const blockHalf = 9.0;
    for (final p in movement.props) {
      switch (p) {
        case Block(:final points):
          final front = [for (final q in points) V3(q.dx, q.dy, blockHalf)];
          final backFace = [for (final q in points) V3(q.dx, q.dy, -blockHalf)];
          polys
            ..add(_Poly(front, const Color(0xFF6B6D7A), const V3(0, 0, 1)))
            ..add(_Poly(backFace, const Color(0xFF6B6D7A), const V3(0, 0, -1)));
          for (var i = 0; i < points.length; i++) {
            final q0 = points[i];
            final q1 = points[(i + 1) % points.length];
            final e = q1 - q0;
            final nrm = V3(e.dy, -e.dx, 0).unit;
            polys.add(
              _Poly(
                [
                  V3(q0.dx, q0.dy, blockHalf),
                  V3(q1.dx, q1.dy, blockHalf),
                  V3(q1.dx, q1.dy, -blockHalf),
                  V3(q0.dx, q0.dy, -blockHalf),
                ],
                const Color(0xFF6B6D7A),
                nrm,
              ),
            );
          }
        case Line(:final a, :final b):
          polys.add(
            _Poly(
              [
                V3(a.dx, a.dy, -14),
                V3(b.dx, b.dy, -14),
                V3(b.dx, b.dy, 14),
                V3(a.dx, a.dy, 14),
              ],
              const Color(0xFF50525E),
              V3(a.dy - b.dy, b.dx - a.dx, 0).unit,
            ),
          );
        case Bar(:final at, :final postTo):
          const half = 22.0;
          final l = _proj(V3(at.dx, at.dy, -half));
          final r = _proj(V3(at.dx, at.dy, half));
          final end = postTo ?? (at.dy - 12);
          for (final z in const [-half, half]) {
            canvas.drawLine(
              _proj(V3(at.dx, at.dy, z)),
              _proj(V3(at.dx, end, z)),
              _stroke(frame, 2.2),
            );
          }
          canvas
            ..drawLine(l, r, _stroke(const Color(0xFF2A2B33), 3.2))
            ..drawLine(l, r, _stroke(metal, 2.4));
        case Cable() || Held() || Between() || Platform() || Floor():
          break;
      }
    }
    // Draw prop polygons far to near.
    final sorted = [
      for (final p in polys)
        (p, [for (final q in p.pts) _view(q)], _viewDir(p.normal)),
    ]..removeWhere((e) => e.$3.z < -0.02);
    sorted.sort((a, b) {
      double d(List<V3> v) => v.fold(0.0, (t, e) => t + e.z) / v.length;
      return d(a.$2).compareTo(d(b.$2));
    });
    for (final (poly, v, n) in sorted) {
      final path = Path()..addPolygon([for (final q in v) _screen(q)], true);
      canvas
        ..drawPath(path, Paint()..color = _lit(poly.color, n))
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6
            ..color = const Color(0xFF000000).withValues(alpha: 0.35),
        );
    }
  }

  void _movingProps(Canvas canvas, Skeleton s) {
    const metal = Color(0xFFC9CBD3);
    V3 jointAt(Joint j) {
      final far =
          j == Joint.handFar || j == Joint.elbowFar || j == Joint.ankleFar;
      final isArm =
          j == Joint.handNear ||
          j == Joint.handFar ||
          j == Joint.elbowNear ||
          j == Joint.elbowFar;
      final z = isArm ? (far ? -8.4 : 8.4) : (far ? -5.2 : 5.2);
      return V3.of(s[j], z);
    }

    V3 handsMid() => (jointAt(Joint.handNear) + jointAt(Joint.handFar)) * 0.5;

    void disc(V3 c, double r, Color color) {
      final pts = <Offset>[
        for (var i = 0; i < 24; i++)
          _proj(
            V3(
              c.x + math.cos(i * math.pi / 12) * r,
              c.y + math.sin(i * math.pi / 12) * r,
              c.z,
            ),
          ),
      ];
      final path = Path()..addPolygon(pts, true);
      final n = _viewDir(const V3(0, 0, 1));
      canvas
        ..drawPath(path, Paint()..color = _lit(color, n.z >= 0 ? n : n * -1))
        ..drawPath(
          path,
          _stroke(const Color(0xFF000000).withValues(alpha: 0.4), 0.4),
        );
    }

    void rod(V3 a, V3 b, double w, Color c) {
      canvas
        ..drawLine(
          _proj(a),
          _proj(b),
          _stroke(const Color(0xFF1B1C22), w + 0.9),
        )
        ..drawLine(_proj(a), _proj(b), _stroke(c, w));
    }

    void ball(V3 c, double r, Color color) {
      final p = _proj(c);
      final rad = r * _scale;
      canvas.drawCircle(
        p,
        rad,
        Paint()
          ..shader = ui.Gradient.radial(
            p + Offset(-rad * 0.35, -rad * 0.4),
            rad * 1.5,
            [
              Color.lerp(color, Colors.white, 0.5)!,
              color,
              Color.lerp(color, Colors.black, 0.6)!,
            ],
            const [0, 0.5, 1],
          ),
      );
    }

    for (final p in movement.props) {
      switch (p) {
        case Cable(
          :final anchor,
          :final joint,
          :final pulley,
          :final band,
          :final both,
        ):
          final end = both ? handsMid() : jointAt(joint);
          final a = V3.of(anchor);
          canvas.drawLine(
            _proj(a),
            _proj(end),
            _stroke(
              band ? const Color(0xFFE9A53B) : const Color(0xFF9A9CA8),
              band ? 1.6 : 0.9,
            ),
          );
          if (pulley) ball(a, 2.2, const Color(0xFF8A8C98));
        case Between(:final a, :final b, :final band):
          rod(
            jointAt(a),
            jointAt(b),
            band ? 1.5 : 2.6,
            band ? const Color(0xFFE9A53B) : metal,
          );
        case Platform(:final joint, :final angle, :final length, :final offset):
          final c = jointAt(joint) + V3.of(offset);
          final h = heading(angle, length / 2);
          final a = c - V3.of(h);
          final b = c + V3.of(h);
          rod(a - const V3(0, 0, 7), b - const V3(0, 0, 7), 3, metal);
          rod(a + const V3(0, 0, 7), b + const V3(0, 0, 7), 3, metal);
        case Held(:final load, :final joint, :final offset, :final both):
          final c = (both ? handsMid() : jointAt(joint)) + V3.of(offset);
          switch (load) {
            case Load.barbell:
              rod(c - const V3(0, 0, 25), c + const V3(0, 0, 25), 1.6, metal);
              for (final z in const [-19.0, -21.5, 19.0, 21.5]) {
                disc(c + V3(0, 0, z), 9, const Color(0xFF3B3D48));
              }
            case Load.dumbbell:
              rod(c - const V3(0, 0, 5), c + const V3(0, 0, 5), 1.4, metal);
              for (final z in const [-4.5, 4.5]) {
                disc(c + V3(0, 0, z), 3.6, const Color(0xFF3B3D48));
              }
            case Load.kettlebell:
              ball(c + const V3(0, 5, 0), 5, const Color(0xFF3B3D48));
              rod(
                c + const V3(-2.2, 1, 0),
                c + const V3(2.2, 1, 0),
                1.2,
                const Color(0xFF3B3D48),
              );
            case Load.handle:
              rod(c - const V3(0, 0, 3), c + const V3(0, 0, 3), 1.5, metal);
            case Load.ring:
              final pts = [
                for (var i = 0; i < 20; i++)
                  _proj(
                    V3(
                      c.x + math.cos(i * math.pi / 10) * 3.4,
                      c.y + math.sin(i * math.pi / 10) * 3.4,
                      c.z,
                    ),
                  ),
              ];
              canvas.drawPath(
                Path()..addPolygon(pts, true),
                _stroke(const Color(0xFFD9B27A), 1.3),
              );
            case Load.wheel:
              disc(c, 5, const Color(0xFF3B3D48));
            case Load.roller:
              rod(
                c - const V3(0, 0, 6),
                c + const V3(0, 0, 6),
                3.6,
                const Color(0xFF3B3D48),
              );
          }
        case Block() || Line() || Bar() || Floor():
          break;
      }
    }
  }

  // --- Body ---------------------------------------------------------------

  void _drawBody(Canvas canvas, Skeleton s) {
    final mesh = _BodyBuilder(s, muscles).build();
    final n = mesh.pos.length;
    final views = List<V3>.generate(n, (i) => _view(mesh.pos[i]));
    final normals = List<V3>.generate(n, (i) => _viewDir(mesh.nrm[i]));

    final tris = <(int, double)>[];
    for (var i = 0; i < mesh.idx.length; i += 3) {
      final a = mesh.idx[i];
      final b = mesh.idx[i + 1];
      final c = mesh.idx[i + 2];
      final nz = (normals[a].z + normals[b].z + normals[c].z) / 3;
      if (nz < -0.05) continue; // back-facing
      tris.add((i, (views[a].z + views[b].z + views[c].z) / 3));
    }
    tris.sort((a, b) => a.$2.compareTo(b.$2));

    final positions = Float32List(n * 2);
    final colors = Int32List(n);
    for (var i = 0; i < n; i++) {
      final p = _screen(views[i]);
      positions[i * 2] = p.dx;
      positions[i * 2 + 1] = p.dy;
      colors[i] = _lit(mesh.col[i], normals[i]).toARGB32();
    }
    final indices = Uint16List(tris.length * 3);
    for (var i = 0; i < tris.length; i++) {
      indices[i * 3] = mesh.idx[tris[i].$1];
      indices[i * 3 + 1] = mesh.idx[tris[i].$1 + 1];
      indices[i * 3 + 2] = mesh.idx[tris[i].$1 + 2];
    }
    canvas.drawVertices(
      ui.Vertices.raw(
        ui.VertexMode.triangles,
        positions,
        colors: colors,
        indices: indices,
      ),
      BlendMode.dst,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(Figure3DPainter old) =>
      old.movement != movement || old.muscles != muscles || old.thin != thin;
}
