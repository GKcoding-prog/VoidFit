import 'dart:math' as math;
import 'dart:ui' show Offset, lerpDouble;

/// Segment lengths of the illustration figure, in world units. The figure is
/// about 95 units tall standing; the world's y axis points down and the floor
/// is usually at y = 0.
abstract final class Bone {
  static const double torso = 30;
  static const double neck = 5;
  static const double headRadius = 6.5;
  static const double upperArm = 15;
  static const double forearm = 14;
  static const double thigh = 21;
  static const double shin = 21;
  static const double foot = 7;
  static const double arm = upperArm + forearm;
  static const double leg = thigh + shin;
}

double _toRad(double deg) => deg * math.pi / 180;
double _toDeg(double rad) => rad * 180 / math.pi;

/// Unit-length vector pointing at [deg] degrees (0 = right, 90 = down).
Offset heading(double deg, [double length = 1]) =>
    Offset(math.cos(_toRad(deg)) * length, math.sin(_toRad(deg)) * length);

/// Direction of [v] in degrees.
double angleOf(Offset v) => _toDeg(math.atan2(v.dy, v.dx));

double _lerpAngle(double a, double b, double t) {
  var d = (b - a) % 360;
  if (d > 180) d -= 360;
  if (d < -180) d += 360;
  return a + d * t;
}

/// How a two-segment limb is posed: either directly by the absolute angles of
/// its segments, or by a target point solved with inverse kinematics.
sealed class LimbSpec {
  const LimbSpec();
}

/// Absolute angles (degrees) of the upper and lower segments.
class Limb extends LimbSpec {
  const Limb(this.upper, this.lower);
  final double upper;
  final double lower;

  static Limb lerp(Limb a, Limb b, double t) =>
      Limb(_lerpAngle(a.upper, b.upper, t), _lerpAngle(a.lower, b.lower, t));
}

/// Reach for [target] (hand or ankle). [bend] picks which side the middle
/// joint goes: +1 turns it clockwise from the root→target line, −1 the other
/// way. Out-of-reach targets are reached for with a straight limb.
class To extends LimbSpec {
  const To(this.target, {this.bend});
  final Offset target;
  final int? bend;
}

Limb solveLimb(Offset root, Offset target, double l1, double l2, int bend) {
  final d = target - root;
  final dist = d.distance.clamp((l1 - l2).abs() + 0.01, l1 + l2 - 0.0001);
  final phi = math.atan2(d.dy, d.dx);
  final cosA = ((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)).clamp(
    -1.0,
    1.0,
  );
  final upper = phi + bend * math.acos(cosA);
  final mid = root + Offset(math.cos(upper), math.sin(upper)) * l1;
  final end = root + Offset(math.cos(phi), math.sin(phi)) * dist;
  return Limb(_toDeg(upper), angleOf(end - mid));
}

/// A full-body pose in forward-kinematic form. "Near" limbs face the viewer;
/// "far" limbs are drawn behind and default to the near ones.
class Pose {
  const Pose._({
    required this.hip,
    required this.torso,
    required this.neck,
    required this.shrug,
    required this.armNear,
    required this.armFar,
    required this.legNear,
    required this.legFar,
    required this.footNear,
    required this.footFar,
  });

  /// Builds a pose. Limbs given as [To] are solved against the shoulder / hip
  /// of this pose. [footNear]/[footFar] are absolute foot angles.
  factory Pose({
    required Offset hip,
    required double torso,
    double neck = 0,
    double shrug = 0,
    required LimbSpec arm,
    LimbSpec? armFar,
    required LimbSpec leg,
    LimbSpec? legFar,
    double foot = 0,
    double? footFar,
  }) {
    final shoulder = hip + heading(torso, Bone.torso + shrug);
    Limb arms(LimbSpec s) => switch (s) {
      Limb l => l,
      To t => solveLimb(
        shoulder,
        t.target,
        Bone.upperArm,
        Bone.forearm,
        t.bend ?? 1,
      ),
    };
    Limb legs(LimbSpec s) => switch (s) {
      Limb l => l,
      To t => solveLimb(hip, t.target, Bone.thigh, Bone.shin, t.bend ?? -1),
    };
    final an = arms(arm);
    final ln = legs(leg);
    return Pose._(
      hip: hip,
      torso: torso,
      neck: neck,
      shrug: shrug,
      armNear: an,
      armFar: armFar == null ? an : arms(armFar),
      legNear: ln,
      legFar: legFar == null ? ln : legs(legFar),
      footNear: foot,
      footFar: footFar ?? foot,
    );
  }

  final Offset hip;
  final double torso;
  final double neck;
  final double shrug;
  final Limb armNear;
  final Limb armFar;
  final Limb legNear;
  final Limb legFar;
  final double footNear;
  final double footFar;

  static Pose lerp(Pose a, Pose b, double t) => Pose._(
    hip: Offset.lerp(a.hip, b.hip, t)!,
    torso: _lerpAngle(a.torso, b.torso, t),
    neck: _lerpAngle(a.neck, b.neck, t),
    shrug: lerpDouble(a.shrug, b.shrug, t)!,
    armNear: Limb.lerp(a.armNear, b.armNear, t),
    armFar: Limb.lerp(a.armFar, b.armFar, t),
    legNear: Limb.lerp(a.legNear, b.legNear, t),
    legFar: Limb.lerp(a.legFar, b.legFar, t),
    footNear: _lerpAngle(a.footNear, b.footNear, t),
    footFar: _lerpAngle(a.footFar, b.footFar, t),
  );

  Skeleton get skeleton {
    final shoulder = hip + heading(torso, Bone.torso + shrug);
    final head = shoulder + heading(torso + neck, Bone.neck + Bone.headRadius);
    final elbowN = shoulder + heading(armNear.upper, Bone.upperArm);
    final elbowF = shoulder + heading(armFar.upper, Bone.upperArm);
    final kneeN = hip + heading(legNear.upper, Bone.thigh);
    final kneeF = hip + heading(legFar.upper, Bone.thigh);
    final ankleN = kneeN + heading(legNear.lower, Bone.shin);
    final ankleF = kneeF + heading(legFar.lower, Bone.shin);
    return Skeleton({
      Joint.hip: hip,
      Joint.shoulder: shoulder,
      Joint.head: head,
      Joint.elbowNear: elbowN,
      Joint.handNear: elbowN + heading(armNear.lower, Bone.forearm),
      Joint.elbowFar: elbowF,
      Joint.handFar: elbowF + heading(armFar.lower, Bone.forearm),
      Joint.kneeNear: kneeN,
      Joint.ankleNear: ankleN,
      Joint.toeNear: ankleN + heading(footNear, Bone.foot),
      Joint.kneeFar: kneeF,
      Joint.ankleFar: ankleF,
      Joint.toeFar: ankleF + heading(footFar, Bone.foot),
    });
  }
}

enum Joint {
  hip,
  shoulder,
  head,
  elbowNear,
  handNear,
  elbowFar,
  handFar,
  kneeNear,
  ankleNear,
  toeNear,
  kneeFar,
  ankleFar,
  toeFar,
}

/// Joint positions of a posed figure.
class Skeleton {
  const Skeleton(this.joints);
  final Map<Joint, Offset> joints;

  Offset operator [](Joint j) => joints[j]!;

  Skeleton shift(Offset by) =>
      Skeleton({for (final e in joints.entries) e.key: e.value + by});

  /// Midpoint of both hands (where a bar is held).
  Offset get hands => (this[Joint.handNear] + this[Joint.handFar]) / 2;
}
