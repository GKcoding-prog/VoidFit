import 'dart:ui' show Offset, Rect;

import 'figure.dart';
import 'movement.dart';

/// Illustration for a built-in exercise, matched by name (case-insensitive).
/// Returns null for exercises without one, such as custom exercises.
Movement? illustrationFor(String exerciseName) =>
    _cache.putIfAbsent(exerciseName.trim().toLowerCase(), () {
      final build = _library[exerciseName.trim().toLowerCase()];
      return build?.call();
    });

/// Every illustrated exercise name, lower-case.
Iterable<String> get illustratedExercises => _library.keys;

final Map<String, Movement?> _cache = {};

// ── Geometry helpers ─────────────────────────────────────────────────────
// World units: the figure is ~95 tall, y points down, the floor is y = 0 and
// the figure faces right (+x) unless noted.

const _floor = Floor();
const _ankle = Offset(0, -3);
const _standHip = Offset(0, -45);
const _hang = Limb(90, 90);

Offset _shoulder(Offset hip, double torso, [double shrug = 0]) =>
    hip + heading(torso, Bone.torso + shrug);

Offset _head(Offset hip, double torso) =>
    _shoulder(hip, torso) + heading(torso, Bone.neck + Bone.headRadius);

/// A standing pose with straight legs.
Pose _stand({
  LimbSpec arm = _hang,
  LimbSpec? armFar,
  double torso = -90,
  double shrug = 0,
  Offset hip = _standHip,
  LimbSpec? leg,
  LimbSpec? legFar,
  double foot = 0,
}) => Pose(
  hip: hip,
  torso: torso,
  shrug: shrug,
  arm: arm,
  armFar: armFar,
  leg: leg ?? const To(_ankle),
  legFar: legFar,
  foot: foot,
);

/// Hips pushed back with the torso at [torso] degrees, feet planted.
Pose _hinge({
  double torso = -25,
  Offset hip = const Offset(-9, -42),
  LimbSpec arm = _hang,
  LimbSpec? armFar,
  LimbSpec? legFar,
}) => Pose(
  hip: hip,
  torso: torso,
  arm: arm,
  armFar: armFar,
  leg: const To(_ankle),
  legFar: legFar,
);

/// Squat bottom: hips back and down, chest at [torso].
Pose _squatPose({
  double torso = -58,
  Offset hip = const Offset(-17, -22),
  LimbSpec arm = const Limb(0, 0),
  LimbSpec? armFar,
}) => Pose(
  hip: hip,
  torso: torso,
  arm: arm,
  armFar: armFar,
  leg: const To(_ankle),
);

/// A straight body pivoting on [ankle], at [angle] degrees from the ankle.
Pose _plank(
  Offset ankle,
  double angle, {
  LimbSpec? arm,
  Offset? hand,
  int bend = 1,
  double foot = 80,
  LimbSpec? legNear,
}) {
  final hip = ankle + heading(angle, Bone.leg);
  return Pose(
    hip: hip,
    torso: angle,
    arm: arm ?? To(hand!, bend: bend),
    leg: legNear ?? Limb(angle + 180, angle + 180),
    legFar: Limb(angle + 180, angle + 180),
    foot: foot,
  );
}

/// A straight body from the knees (kneeling), knees at [knee].
Pose _kneelLine(
  Offset knee,
  double angle, {
  required LimbSpec arm,
  double shin = 180,
}) {
  final hip = knee + heading(angle, Bone.thigh);
  return Pose(
    hip: hip,
    torso: angle,
    arm: arm,
    leg: Limb(angle + 180, shin),
    foot: shin + 70,
  );
}

/// Supine or prone body lying along the floor, head to the left.
Pose _lying({
  Offset hip = const Offset(0, -4),
  double torso = 180,
  LimbSpec arm = const Limb(0, 0),
  LimbSpec? armFar,
  LimbSpec leg = const Limb(0, 0),
  LimbSpec? legFar,
  double foot = -90,
  double neck = 0,
}) => Pose(
  hip: hip,
  torso: torso,
  neck: neck,
  arm: arm,
  armFar: armFar,
  leg: leg,
  legFar: legFar,
  foot: foot,
  footFar: foot,
);

/// Seated on a seat whose top is at hip height, thighs forward.
Pose _seated({
  Offset hip = const Offset(0, -26),
  double torso = -92,
  LimbSpec arm = _hang,
  LimbSpec? armFar,
  LimbSpec? leg,
}) => Pose(
  hip: hip,
  torso: torso,
  arm: arm,
  armFar: armFar,
  leg: leg ?? To(Offset(hip.dx + 21, -3)),
);

/// Front-on view: arms and legs spread to each side of the body.
Pose _front({
  required LimbSpec arm,
  required LimbSpec armFar,
  double shrug = 0,
  Offset hip = _standHip,
}) => Pose(
  hip: hip,
  torso: -90,
  shrug: shrug,
  arm: arm,
  armFar: armFar,
  leg: const Limb(82, 90),
  legFar: const Limb(98, 90),
  foot: 20,
  footFar: 160,
);

List<Prop> _bench(double left, double width, {double top = -22}) =>
    Block.bench(Offset(left, top), width);

Block _slab(Offset a, Offset b, {double gap = 3.6, double thick = 4}) {
  final along = b - a;
  final n = Offset(-along.dy, along.dx) / along.distance;
  return Block([
    a + n * gap,
    b + n * gap,
    b + n * (gap + thick),
    a + n * (gap + thick),
  ]);
}

Movement _m(
  Pose a,
  Pose b, {
  List<Prop> props = const [_floor],
  Joint? anchor,
}) => Movement(a, b, props: props, anchor: anchor);

// ── Families ─────────────────────────────────────────────────────────────

const _bar = Offset(0, -128);

Movement _pullUp({bool band = false, bool lSit = false}) {
  final legs = lSit ? const Limb(-2, -2) : const Limb(100, 112);
  return _m(
    Pose(
      hip: _bar + const Offset(-3, 59),
      torso: -88,
      arm: const To(_bar),
      leg: legs,
    ),
    Pose(
      hip: _bar + const Offset(-14, 36),
      torso: -80,
      arm: const To(_bar),
      leg: legs,
    ),
    props: [
      const Bar(_bar),
      if (band)
        const Cable(_bar, joint: Joint.ankleNear, pulley: false, band: true),
    ],
    anchor: Joint.handNear,
  );
}

Movement _deadHang({double shrugTo = 0}) {
  final a = Pose(
    hip: _bar + const Offset(-3, 59),
    torso: -88,
    arm: const To(_bar),
    leg: const Limb(95, 100),
  );
  if (shrugTo == 0) {
    return Movement.hold(a, props: const [Bar(_bar)], anchor: Joint.handNear);
  }
  return _m(
    a,
    Pose(
      hip: _bar + const Offset(-3, 59),
      torso: -88,
      shrug: shrugTo,
      arm: const To(_bar),
      leg: const Limb(95, 100),
    ),
    props: const [Bar(_bar)],
    anchor: Joint.handNear,
  );
}

Movement _hangingLegRaise() => _m(
  Pose(
    hip: _bar + const Offset(-3, 59),
    torso: -90,
    arm: const To(_bar),
    leg: const Limb(95, 95),
  ),
  Pose(
    hip: _bar + const Offset(-6, 58),
    torso: -96,
    arm: const To(_bar),
    leg: const Limb(-4, -4),
    foot: -80,
  ),
  props: const [Bar(_bar)],
  anchor: Joint.handNear,
);

Movement _pushUp({
  Offset hand = const Offset(0, -2),
  Offset ankle = const Offset(-66, -4),
  double top = -22,
  double bottom = -7,
  List<Prop> extra = const [],
}) => _m(
  _plank(ankle, top, hand: hand),
  _plank(ankle, bottom, hand: hand),
  props: [_floor, ...extra],
  anchor: Joint.ankleNear,
);

Movement _kneePushUp() {
  const knee = Offset(-43, -4);
  const hand = Offset(0, -2);
  return _m(
    _kneelLine(knee, -32, arm: const To(hand), shin: -160),
    _kneelLine(knee, -11, arm: const To(hand), shin: -160),
    anchor: Joint.kneeNear,
  );
}

Movement _pikePushUp({double lift = 0}) {
  final ankle = Offset(-32, -4 - lift);
  const hand = Offset(12, -2);
  return _m(
    Pose(
      hip: Offset(-24, -46 - lift),
      torso: 52,
      neck: 20,
      arm: const To(hand),
      leg: To(ankle, bend: 1),
      foot: 80,
    ),
    Pose(
      hip: Offset(-16, -45 - lift),
      torso: 70,
      neck: 10,
      arm: const To(hand),
      leg: To(ankle, bend: 1),
      foot: 80,
    ),
    props: [
      _floor,
      if (lift > 0) Block.rect(Rect.fromLTWH(-42, -lift + 1, 20, lift - 1)),
    ],
    anchor: Joint.handNear,
  );
}

Movement _handstand({bool press = true}) {
  const hand = Offset(0, -2);
  final a = Pose(
    hip: const Offset(-3, -62),
    torso: 92,
    arm: const To(hand),
    leg: const Limb(-96, -96),
    foot: -150,
  );
  final props = [_floor, const Line(Offset(-13, 0), Offset(-13, -118))];
  if (!press) return Movement.hold(a, props: props);
  return _m(
    a,
    Pose(
      hip: const Offset(-3, -48),
      torso: 92,
      arm: const To(hand, bend: -1),
      leg: const Limb(-96, -96),
      foot: -150,
    ),
    props: props,
    anchor: Joint.handNear,
  );
}

Movement _dip({double lean = 0}) {
  const bar = Offset(0, -58);
  return _m(
    Pose(
      hip: bar + Offset(-2 - lean * 0.3, 1),
      torso: -90 + lean,
      arm: const To(bar),
      leg: const Limb(100, 150),
      foot: 120,
    ),
    Pose(
      hip: bar + Offset(-5 - lean * 0.4, 16),
      torso: -86 + lean,
      arm: const To(bar),
      leg: const Limb(100, 150),
      foot: 120,
    ),
    props: const [_floor, Bar(bar, postTo: 0)],
    anchor: Joint.handNear,
  );
}

Movement _benchDip() {
  const hand = Offset(-9, -25);
  return _m(
    Pose(
      hip: const Offset(0, -26),
      torso: -95,
      arm: const To(hand),
      leg: const To(Offset(38, -3), bend: -1),
      foot: -60,
    ),
    Pose(
      hip: const Offset(0, -10),
      torso: -95,
      arm: const To(hand),
      leg: const To(Offset(38, -3), bend: -1),
      foot: -60,
    ),
    props: [_floor, ..._bench(-28, 22)],
    anchor: Joint.handNear,
  );
}

Movement _invertedRow({bool rings = false, bool curl = false}) {
  const ankle = Offset(-62, -4);
  final bar = rings ? const Offset(2, -40) : const Offset(0, -38);
  return _m(
    _plank(ankle, -6, hand: bar, bend: curl ? 1 : -1, foot: -80),
    _plank(ankle, -22, hand: bar, bend: curl ? 1 : -1, foot: -80),
    props: [
      _floor,
      if (rings) ...[
        Cable(bar + const Offset(0, -55), pulley: false),
        const Held(Load.ring),
      ] else
        Bar(bar, postTo: 0),
    ],
    anchor: Joint.ankleNear,
  );
}

Movement _plankHold({bool side = false}) {
  const ankle = Offset(-66, -4);
  final p = _plank(ankle, -12, hand: const Offset(18, -3));
  if (!side) return Movement.hold(p, props: const [_floor]);
  return Movement.hold(
    Pose(
      hip: p.hip,
      torso: p.torso,
      arm: const To(Offset(18, -3)),
      armFar: const Limb(-90, -90),
      leg: p.legNear,
      foot: 0,
    ),
    props: const [_floor],
  );
}

Movement _mountainClimber() {
  const ankle = Offset(-66, -4);
  final a = _plank(ankle, -22, hand: const Offset(0, -2));
  return _m(
    a,
    _plank(ankle, -22, hand: const Offset(0, -2), legNear: const Limb(25, 160)),
    anchor: Joint.handNear,
  );
}

Movement _squatMove({
  List<Prop> extra = const [],
  LimbSpec Function(Offset shoulder)? arms,
  double bottomTorso = -58,
}) {
  final topShoulder = _shoulder(_standHip, -90);
  const bottomHip = Offset(-17, -22);
  final bottomShoulder = _shoulder(bottomHip, bottomTorso);
  return _m(
    _stand(arm: arms?.call(topShoulder) ?? const Limb(0, 0)),
    _squatPose(
      torso: bottomTorso,
      arm: arms?.call(bottomShoulder) ?? const Limb(0, 0),
    ),
    props: [_floor, ...extra],
    anchor: Joint.ankleNear,
  );
}

Movement _lunge({bool dumbbells = false, bool rearOnBench = false}) {
  const front = Offset(18, -3);
  final rear = rearOnBench ? const Offset(-34, -27) : const Offset(-24, -5);
  final arm = dumbbells ? _hang : const Limb(100, 90);
  return _m(
    Pose(
      hip: const Offset(-2, -40),
      torso: -90,
      arm: arm,
      leg: const To(front),
      legFar: To(rear),
      foot: 0,
      footFar: rearOnBench ? -10 : 60,
    ),
    Pose(
      hip: const Offset(-4, -24),
      torso: -88,
      arm: arm,
      leg: const To(front),
      legFar: To(rear),
      foot: 0,
      footFar: rearOnBench ? -10 : 60,
    ),
    props: [
      _floor,
      if (rearOnBench) ..._bench(-46, 18, top: -23),
      if (dumbbells) const Held(Load.dumbbell, offset: Offset(0, 2)),
    ],
    anchor: Joint.ankleNear,
  );
}

Movement _curl(Load? load, {List<Prop> extra = const []}) => _m(
  _stand(arm: const Limb(92, 88)),
  _stand(arm: const Limb(96, -60)),
  props: [
    _floor,
    if (load != null) Held(load, both: load == Load.barbell),
    ...extra,
  ],
);

Movement _pushdown({bool band = false}) => _m(
  _stand(torso: -84, arm: const Limb(96, -5)),
  _stand(torso: -84, arm: const Limb(96, 88)),
  props: [
    _floor,
    Cable(const Offset(16, -112), pulley: !band, band: band),
    const Held(Load.handle),
  ],
);

Movement _raise({
  bool lateral = false,
  bool band = false,
  Load? load = Load.dumbbell,
}) {
  final props = <Prop>[
    _floor,
    if (load != null) Held(load),
    if (load != null && lateral) Held(load, joint: Joint.handFar),
    if (band) const Cable(Offset(2, -3), pulley: false, band: true),
    if (band && lateral)
      const Cable(
        Offset(-2, -3),
        joint: Joint.handFar,
        pulley: false,
        band: true,
      ),
  ];
  if (lateral) {
    return _m(
      _front(arm: const Limb(80, 84), armFar: const Limb(100, 96)),
      _front(arm: const Limb(2, 8), armFar: const Limb(178, 172)),
      props: props,
    );
  }
  return _m(
    _stand(arm: const Limb(88, 88)),
    _stand(arm: const Limb(0, -4)),
    props: props,
  );
}

Movement _benchPress(Load load, {double incline = 0, bool close = false}) {
  final torso = 180.0 + incline;
  final hip = Offset(0, incline == 0 ? -26 : -28);
  final sh = _shoulder(hip, torso);
  final topHand = sh + const Offset(1, -28.5);
  final bottomHand = sh + Offset(close ? 6 : 4, incline == 0 ? -9 : -11);
  final legs = const To(Offset(26, -3));
  return _m(
    Pose(hip: hip, torso: torso, arm: To(topHand), leg: legs, foot: -70),
    Pose(hip: hip, torso: torso, arm: To(bottomHand), leg: legs, foot: -70),
    props: [
      _floor,
      if (incline == 0)
        ..._bench(-40, 46)
      else ...[
        _slab(hip, sh + heading(torso, 6)),
        Block.rect(Rect.fromLTWH(-6, -22, 14, 4)),
        Block.rect(Rect.fromLTWH(-2, -18, 3, 18)),
      ],
      Held(load, both: load == Load.barbell),
    ],
    anchor: Joint.hip,
  );
}

Movement _fly({bool lying = true, bool cable = false}) {
  // Seen from above / the front: arms open wide, then meet in the middle.
  final hip = lying ? const Offset(0, -45) : _standHip;
  final sh = _shoulder(hip, -90);
  final props = <Prop>[
    if (!lying) _floor,
    if (lying) Block.rect(Rect.fromLTWH(-9, -82, 18, 48)),
    if (cable) ...[
      Cable(sh + const Offset(46, -30)),
      Cable(sh + const Offset(-46, -30), joint: Joint.handFar),
      const Held(Load.handle),
      const Held(Load.handle, joint: Joint.handFar),
    ] else ...[
      const Held(Load.dumbbell),
      const Held(Load.dumbbell, joint: Joint.handFar),
    ],
  ];
  final open = cable
      ? (const Limb(-20, -12), const Limb(-160, -168))
      : (const Limb(0, 6), const Limb(180, 174));
  final closed = cable
      ? (To(sh + const Offset(3, 26)), To(sh + const Offset(-3, 26), bend: -1))
      : (To(sh + const Offset(4, 10)), To(sh + const Offset(-4, 10), bend: -1));
  return _m(
    _front(hip: hip, arm: open.$1, armFar: open.$2),
    _front(hip: hip, arm: closed.$1, armFar: closed.$2),
    props: props,
  );
}

Movement _row(Load? load) {
  const hip = Offset(-9, -44);
  const torso = -22.0;
  final sh = _shoulder(hip, torso);
  final pulled = hip + heading(torso, 10) + const Offset(-2, 9);
  return _m(
    _hinge(hip: hip, torso: torso, arm: To(sh + const Offset(0, 28.9))),
    _hinge(hip: hip, torso: torso, arm: To(pulled, bend: -1)),
    props: [
      _floor,
      if (load != null) Held(load, both: load == Load.barbell),
    ],
    anchor: Joint.ankleNear,
  );
}

Movement _oneArmRow() {
  const hip = Offset(-22, -46);
  final sh = _shoulder(hip, 2);
  return _m(
    Pose(
      hip: hip,
      torso: 2,
      arm: To(sh + const Offset(0, 28.9)),
      armFar: To(sh + const Offset(2, 21)),
      leg: const To(Offset(-30, -3)),
      legFar: const Limb(90, 180),
      foot: 0,
    ),
    Pose(
      hip: hip,
      torso: 2,
      arm: To(hip + const Offset(10, 6), bend: -1),
      armFar: To(sh + const Offset(2, 21)),
      leg: const To(Offset(-30, -3)),
      legFar: const Limb(90, 180),
      foot: 0,
    ),
    props: [_floor, ..._bench(-46, 66, top: -22), const Held(Load.dumbbell)],
    anchor: Joint.ankleNear,
  );
}

Movement _seatedRow() {
  const hip = Offset(0, -8);
  final sh = _shoulder(hip, -84);
  return _m(
    Pose(
      hip: hip,
      torso: -78,
      arm: const Limb(0, 0),
      leg: const To(Offset(40, -12)),
      foot: -70,
    ),
    Pose(
      hip: hip,
      torso: -96,
      arm: To(sh + const Offset(8, 22), bend: -1),
      leg: const To(Offset(40, -12)),
      foot: -70,
    ),
    props: [
      _floor,
      const Cable(Offset(72, -14)),
      const Held(Load.handle),
      Block.rect(Rect.fromLTWH(44, -24, 4, 24)),
    ],
    anchor: Joint.hip,
  );
}

Movement _latPulldown() {
  const hip = Offset(0, -27);
  final sh = _shoulder(hip, -100);
  return _m(
    _seated(hip: hip, torso: -100, arm: To(sh + const Offset(4, -28.5))),
    _seated(hip: hip, torso: -104, arm: To(sh + const Offset(8, -6))),
    props: [
      _floor,
      Block.rect(Rect.fromLTWH(-9, -23.5, 20, 4)),
      Block.rect(Rect.fromLTWH(-1, -20, 3, 20)),
      Block.rect(Rect.fromLTWH(14, -40, 10, 4)),
      const Cable(Offset(4, -104), both: true),
      const Held(Load.handle, both: true),
    ],
    anchor: Joint.hip,
  );
}

Movement _seatedPress({bool dumbbell = true}) {
  const hip = Offset(0, -27);
  final sh = _shoulder(hip, -92);
  return _m(
    _seated(hip: hip, arm: To(sh + const Offset(3, -5))),
    _seated(hip: hip, arm: To(sh + const Offset(1, -28.8))),
    props: [
      _floor,
      Block.rect(Rect.fromLTWH(-10, -23.5, 22, 4)),
      Block.rect(Rect.fromLTWH(-1, -20, 3, 20)),
      Block.rect(Rect.fromLTWH(-12, -64, 4, 41)),
      Held(dumbbell ? Load.dumbbell : Load.barbell),
    ],
    anchor: Joint.hip,
  );
}

Movement _overheadPress() {
  final sh = _shoulder(_standHip, -90);
  return _m(
    _stand(arm: To(sh + const Offset(7, -2), bend: -1)),
    _stand(arm: To(sh + const Offset(1, -28.8))),
    props: const [_floor, Held(Load.barbell, both: true)],
  );
}

Movement _hipHinge({
  Load? load,
  bool behindHead = false,
  bool singleLeg = false,
  double depth = -18,
}) {
  LimbSpec armAt(Offset hip, double t) {
    if (!behindHead) return _hang;
    final target = _head(hip, t) + heading(t - 90, 3);
    return To(target, bend: -1);
  }

  final bottomHip = singleLeg ? const Offset(-6, -44) : const Offset(-10, -42);
  return _m(
    _stand(
      arm: armAt(_standHip, -90),
      legFar: singleLeg ? const Limb(96, 96) : null,
    ),
    _hinge(
      hip: bottomHip,
      torso: depth,
      arm: armAt(bottomHip, depth),
      legFar: singleLeg ? Limb(depth + 180, depth + 180) : null,
    ),
    props: [
      _floor,
      if (load != null) Held(load, both: load == Load.barbell),
    ],
    anchor: Joint.ankleNear,
  );
}

Movement _deadlift() => _m(
  Pose(
    hip: const Offset(-15, -30),
    torso: -38,
    arm: const To(Offset(5, -9)),
    leg: const To(_ankle),
  ),
  _stand(arm: const To(Offset(3, -45))),
  props: const [_floor, Held(Load.barbell, both: true)],
  anchor: Joint.ankleNear,
);

Movement _swing() => _m(
  _hinge(
    hip: const Offset(-12, -40),
    torso: -18,
    arm: const To(Offset(-6, -38), bend: -1),
  ),
  _stand(arm: const Limb(-4, -4)),
  props: const [
    _floor,
    Held(Load.kettlebell, both: true, offset: Offset(0, -3)),
  ],
  anchor: Joint.ankleNear,
);

Movement _calfRaise({bool single = false, bool machine = false}) {
  Pose p(double foot, double lift) => Pose(
    hip: Offset(0, -45 - lift),
    torso: -90,
    arm: machine ? const Limb(-60, -100) : const Limb(95, 90),
    leg: const Limb(90, 90),
    legFar: single ? const Limb(100, 160) : null,
    foot: foot,
  );
  return _m(
    p(0, 0),
    p(48, 5),
    props: [
      _floor,
      if (machine)
        const Platform(Joint.shoulder, 0, length: 16, offset: Offset(0, -3)),
    ],
    anchor: Joint.toeNear,
  );
}

Movement _gluteBridge({bool single = false, bool bench = false, Load? load}) {
  final sh = bench ? const Offset(-30, -25) : const Offset(-30, -4);
  final ankle = bench ? const Offset(24, -3) : const Offset(38, -3);
  Pose p(double phi) {
    final hip = sh + heading(phi, Bone.torso);
    final torso = phi + 180;
    return Pose(
      hip: hip,
      torso: torso,
      arm: const Limb(5, 5),
      leg: To(ankle),
      legFar: single ? Limb(phi - 15, phi - 15) : null,
      foot: -60,
      footFar: single ? phi - 15 : null,
    );
  }

  return _m(
    p(bench ? 40 : 0),
    p(bench ? 0 : -30),
    props: [
      _floor,
      if (bench) ..._bench(-52, 24, top: -22),
      if (load != null)
        Held(load, joint: Joint.hip, offset: const Offset(0, -8)),
    ],
    anchor: Joint.shoulder,
  );
}

Movement _quadruped({required Pose Function(bool end) pose}) =>
    _m(pose(false), pose(true), anchor: Joint.kneeNear);

Pose _allFours({
  LimbSpec? arm,
  LimbSpec? leg,
  LimbSpec? armFar,
  LimbSpec? legFar,
  double torso = 180,
}) {
  const hip = Offset(0, -24);
  return Pose(
    hip: hip,
    torso: torso,
    arm: arm ?? To(_shoulder(hip, torso) + const Offset(0, 22)),
    armFar: armFar,
    leg: leg ?? const Limb(90, 0),
    legFar: legFar ?? const Limb(90, 0),
    foot: 0,
  );
}

// ── The library ──────────────────────────────────────────────────────────

final Map<String, Movement Function()> _library = {
  // Pull
  'pull-up': _pullUp,
  'chin-up': _pullUp,
  'wide-grip pull-up': _pullUp,
  'close-grip chin-up': _pullUp,
  'negative pull-up': _pullUp,
  'archer pull-up': _pullUp,
  'band-assisted pull-up': () => _pullUp(band: true),
  'l-sit pull-up': () => _pullUp(lSit: true),
  'scapular pull-up': () => _deadHang(shrugTo: -4),
  'dead hang': _deadHang,
  'hanging leg raise': _hangingLegRaise,
  'inverted row': _invertedRow,
  'ring row': () => _invertedRow(rings: true),
  'bodyweight biceps curl': () => _invertedRow(curl: true),
  'lat pulldown': _latPulldown,
  'barbell row': () => _row(Load.barbell),
  't-bar row': () => _row(Load.barbell),
  'one-arm dumbbell row': _oneArmRow,
  'seated cable row': _seatedRow,
  'straight-arm pulldown': () => _m(
    _stand(torso: -76, hip: const Offset(-3, -45), arm: const Limb(-40, -40)),
    _stand(torso: -76, hip: const Offset(-3, -45), arm: const Limb(82, 82)),
    props: const [_floor, Cable(Offset(44, -116)), Held(Load.handle)],
    anchor: Joint.ankleNear,
  ),
  'deadlift': _deadlift,
  'barbell shrug': () => _m(
    _stand(),
    _stand(shrug: 4),
    props: const [_floor, Held(Load.barbell, both: true)],
  ),

  // Push-ups
  'push-up': _pushUp,
  'diamond push-up': _pushUp,
  'wide push-up': _pushUp,
  'archer push-up': _pushUp,
  'clapping push-up': _pushUp,
  'knee push-up': _kneePushUp,
  'incline push-up': () => _pushUp(
    hand: const Offset(0, -26),
    ankle: const Offset(-58, -4),
    top: -40,
    bottom: -27,
    extra: _bench(-8, 22, top: -24),
  ),
  'decline push-up': () => _pushUp(
    ankle: const Offset(-66, -26),
    top: -5,
    bottom: 9,
    extra: _bench(-76, 18, top: -23),
  ),
  'ring push-up': () => _pushUp(
    hand: const Offset(0, -10),
    top: -28,
    bottom: -13,
    extra: const [Cable(Offset(0, -70), pulley: false), Held(Load.ring)],
  ),
  'pseudo planche push-up': () => _pushUp(
    hand: const Offset(-10, -9),
    top: -26,
    bottom: -14,
    extra: [Block.rect(Rect.fromLTWH(-15, -7, 10, 7))],
  ),
  'pike push-up': _pikePushUp,
  'elevated pike push-up': () => _pikePushUp(lift: 20),
  'wall handstand push-up': _handstand,
  'wall handstand hold': () => _handstand(press: false),
  'bodyweight triceps extension': () => _m(
    _plank(const Offset(-58, -4), -42, hand: const Offset(0, -38)),
    _plank(const Offset(-58, -4), -32, hand: const Offset(0, -38), bend: -1),
    props: const [_floor, Bar(Offset(0, -38), postTo: 0)],
    anchor: Joint.ankleNear,
  ),

  // Dips
  'dip': _dip,
  'chest dip': () => _dip(lean: 24),
  'bench dip': _benchDip,

  // Bench & chest
  'barbell bench press': () => _benchPress(Load.barbell),
  'close-grip bench press': () => _benchPress(Load.barbell, close: true),
  'incline barbell bench press': () => _benchPress(Load.barbell, incline: 36),
  'dumbbell bench press': () => _benchPress(Load.dumbbell),
  'incline dumbbell press': () => _benchPress(Load.dumbbell, incline: 36),
  'dumbbell fly': _fly,
  'cable crossover': () => _fly(lying: false, cable: true),
  'pec deck fly': () => _fly(lying: false),
  'machine chest press': () {
    const hip = Offset(0, -27);
    final sh = _shoulder(hip, -96);
    return _m(
      _seated(hip: hip, torso: -96, arm: To(sh + const Offset(6, 6))),
      _seated(hip: hip, torso: -96, arm: To(sh + const Offset(28.5, 2))),
      props: [
        _floor,
        Block.rect(Rect.fromLTWH(-10, -23.5, 22, 4)),
        Block.rect(Rect.fromLTWH(-1, -20, 3, 20)),
        Block.rect(Rect.fromLTWH(-12, -64, 4, 41)),
        const Held(Load.handle),
      ],
      anchor: Joint.hip,
    );
  },
  'skull crusher': () {
    const hip = Offset(0, -26);
    return _m(
      Pose(
        hip: hip,
        torso: 180,
        arm: const Limb(-98, -98),
        leg: const To(Offset(26, -3)),
        foot: -70,
      ),
      Pose(
        hip: hip,
        torso: 180,
        arm: const Limb(-110, 150),
        leg: const To(Offset(26, -3)),
        foot: -70,
      ),
      props: [_floor, ..._bench(-40, 46), const Held(Load.barbell, both: true)],
    );
  },

  // Shoulders
  'overhead press': _overheadPress,
  'seated dumbbell shoulder press': _seatedPress,
  'arnold press': _seatedPress,
  'dumbbell lateral raise': () => _raise(lateral: true),
  'dumbbell front raise': _raise,
  'band lateral raise': () =>
      _raise(lateral: true, band: true, load: Load.handle),
  'band pull-apart': () {
    final sh = _shoulder(_standHip, -90);
    return _m(
      _front(
        arm: To(sh + const Offset(9, 4)),
        armFar: To(sh + const Offset(-9, 4), bend: -1),
      ),
      _front(arm: const Limb(-2, -2), armFar: const Limb(182, 182)),
      props: const [_floor, Between(Joint.handNear, Joint.handFar)],
    );
  },
  'band face pull': () => _facePull(band: true),
  'cable face pull': _facePull,
  'reverse dumbbell fly': () => _m(
    _front(shrug: -14, arm: const Limb(86, 88), armFar: const Limb(94, 92)),
    _front(shrug: -14, arm: const Limb(4, 8), armFar: const Limb(176, 172)),
    props: const [
      _floor,
      Held(Load.dumbbell),
      Held(Load.dumbbell, joint: Joint.handFar),
    ],
  ),

  // Arms
  'barbell curl': () => _curl(Load.barbell),
  'dumbbell curl': () => _curl(Load.dumbbell),
  'hammer curl': () => _curl(Load.dumbbell),
  'cable curl': () => _curl(Load.handle, extra: const [Cable(Offset(26, -2))]),
  'band biceps curl': () => _curl(
    Load.handle,
    extra: const [Cable(Offset(3, -3), pulley: false, band: true)],
  ),
  'preacher curl': () {
    const hip = Offset(0, -27);
    final sh = _shoulder(hip, -84);
    return _m(
      _seated(hip: hip, torso: -84, arm: Limb(44, 40)),
      _seated(hip: hip, torso: -84, arm: Limb(44, -100)),
      props: [
        _floor,
        Block.rect(Rect.fromLTWH(-10, -23.5, 22, 4)),
        Block.rect(Rect.fromLTWH(-1, -20, 3, 20)),
        _slab(sh + heading(44, 2), sh + heading(44, 16), gap: 3.4),
        const Held(Load.barbell, both: true),
      ],
      anchor: Joint.hip,
    );
  },
  'cable triceps pushdown': _pushdown,
  'band triceps pushdown': () => _pushdown(band: true),
  'overhead dumbbell triceps extension': () => _m(
    _stand(arm: const Limb(-94, -94)),
    _stand(arm: const Limb(-94, 112)),
    props: const [_floor, Held(Load.dumbbell)],
  ),
  'dumbbell wrist curl': () {
    const hip = Offset(0, -26);
    return _m(
      _seated(hip: hip, torso: -70, arm: const To(Offset(27, -28))),
      _seated(hip: hip, torso: -70, arm: const To(Offset(26, -33))),
      props: [
        _floor,
        ..._bench(-12, 22, top: -22.5),
        const Held(Load.dumbbell),
      ],
      anchor: Joint.hip,
    );
  },
  "farmer's carry": () => _m(
    Pose(
      hip: const Offset(0, -44),
      torso: -90,
      arm: _hang,
      leg: const Limb(76, 96),
      legFar: const Limb(104, 110),
      foot: 0,
    ),
    Pose(
      hip: const Offset(0, -44),
      torso: -90,
      arm: _hang,
      leg: const Limb(104, 110),
      legFar: const Limb(76, 96),
      foot: 0,
    ),
    props: const [_floor, Held(Load.dumbbell)],
    anchor: Joint.hip,
  ),

  // Core
  'plank': _plankHold,
  'side plank': () => _plankHold(side: true),
  'mountain climber': _mountainClimber,
  'crunch': () => _m(
    _lying(leg: const To(Offset(22, -3)), arm: const Limb(-12, -12), foot: 0),
    _lying(
      torso: -148,
      leg: const To(Offset(22, -3)),
      arm: const Limb(14, 6),
      foot: 0,
    ),
    anchor: Joint.hip,
  ),
  'bicycle crunch': () => _m(
    _lying(
      torso: -150,
      leg: const Limb(-60, 10),
      legFar: const Limb(-12, -12),
      arm: const Limb(-60, -160),
      foot: 0,
    ),
    _lying(
      torso: -150,
      leg: const Limb(-12, -12),
      legFar: const Limb(-60, 10),
      arm: const Limb(-60, -160),
      foot: 0,
    ),
    anchor: Joint.hip,
  ),
  'lying leg raise': () => _m(
    _lying(leg: const Limb(-4, -4), foot: -4),
    _lying(leg: const Limb(-88, -88), foot: -88),
    anchor: Joint.hip,
  ),
  'hollow body hold': () => Movement.hold(
    _lying(
      hip: const Offset(0, -5),
      torso: -166,
      arm: const Limb(-172, -172),
      leg: const Limb(-12, -12),
      foot: -12,
    ),
    props: const [_floor],
  ),
  'russian twist': () => _m(
    _lying(
      hip: const Offset(0, -5),
      torso: -128,
      arm: const Limb(20, -20),
      leg: const Limb(-40, 10),
      foot: 10,
    ),
    _lying(
      hip: const Offset(0, -5),
      torso: -122,
      arm: const Limb(50, 60),
      leg: const Limb(-40, 10),
      foot: 10,
    ),
    props: const [_floor, Held(Load.dumbbell)],
    anchor: Joint.hip,
  ),
  'dragon flag': () {
    const sh = Offset(-10, -26);
    Pose p(double phi) => Pose(
      hip: sh + heading(phi, Bone.torso),
      torso: phi + 180,
      neck: -phi,
      arm: const To(Offset(-24, -24), bend: -1),
      leg: Limb(phi, phi),
      foot: phi,
    );
    return _m(
      p(-62),
      p(-14),
      props: [_floor, ..._bench(-26, 52)],
      anchor: Joint.shoulder,
    );
  },
  'superman': () => _m(
    _lying(arm: const Limb(180, 180), leg: const Limb(0, 0), foot: 0),
    _lying(
      torso: -168,
      arm: const Limb(-164, -164),
      leg: const Limb(-10, -10),
      foot: -10,
    ),
    anchor: Joint.hip,
  ),
  'reverse snow angel': () => _m(
    _lying(
      torso: -170,
      arm: const Limb(-2, -2),
      leg: const Limb(0, 0),
      foot: 0,
    ),
    _lying(
      torso: -170,
      arm: const Limb(-174, -174),
      leg: const Limb(0, 0),
      foot: 0,
    ),
    anchor: Joint.hip,
  ),
  'bird dog': () => _quadruped(
    pose: (end) => end
        ? _allFours(arm: const Limb(180, 180), legFar: const Limb(0, 0))
        : _allFours(),
  ),
  'donkey kick': () => _quadruped(
    pose: (end) => end ? _allFours(leg: const Limb(-14, -100)) : _allFours(),
  ),
  'l-sit': () => Movement.hold(
    Pose(
      hip: const Offset(-4, -16),
      torso: -86,
      arm: const To(Offset(0, -15)),
      leg: const Limb(-2, -2),
      foot: -70,
    ),
    props: [_floor, Block.rect(Rect.fromLTWH(-5, -12, 10, 12))],
  ),
  'cable crunch': () {
    const knee = Offset(0, -3);
    Pose p(double torso) {
      final hip = knee + heading(-90, Bone.thigh);
      return Pose(
        hip: hip,
        torso: torso,
        arm: To(_head(hip, torso) + heading(torso + 90, 4), bend: -1),
        leg: const Limb(90, 180),
        foot: -110,
      );
    }

    return _m(
      p(-84),
      p(-6),
      props: const [_floor, Cable(Offset(30, -116)), Held(Load.handle)],
      anchor: Joint.kneeNear,
    );
  },
  'ab wheel rollout': () {
    const knee = Offset(0, -3);
    return _m(
      _kneelLine(knee, -66, arm: const To(Offset(14, -6))),
      _kneelLine(knee, -16, arm: const To(Offset(60, -6))),
      props: const [
        _floor,
        Held(Load.wheel, offset: Offset(0, 1)),
      ],
      anchor: Joint.kneeNear,
    );
  },
  'cable woodchopper': () {
    final sh = _shoulder(_standHip, -90);
    return _m(
      _front(
        arm: To(sh + const Offset(20, -20)),
        armFar: To(sh + const Offset(18, -18)),
      ),
      _front(
        arm: To(sh + const Offset(-18, 26)),
        armFar: To(sh + const Offset(-20, 25), bend: -1),
      ),
      props: [
        _floor,
        Cable(sh + const Offset(44, -40), both: true),
        const Held(Load.handle, both: true),
      ],
    );
  },
  'pallof press': () {
    final sh = _shoulder(_standHip, -90);
    return _m(
      _stand(arm: To(sh + const Offset(5, 10), bend: -1)),
      _stand(arm: const Limb(2, 2)),
      props: const [_floor, Held(Load.handle)],
    );
  },

  // Legs
  'bodyweight squat': _squatMove,
  'jump squat': () => _m(
    _squatPose(),
    Pose(
      hip: const Offset(0, -57),
      torso: -90,
      arm: const Limb(110, 100),
      leg: const Limb(92, 96),
      foot: 60,
    ),
  ),
  'pistol squat': () => _m(
    _stand(arm: const Limb(0, 0), legFar: const Limb(70, 76)),
    Pose(
      hip: const Offset(-14, -16),
      torso: -52,
      arm: const Limb(0, 0),
      leg: const To(_ankle),
      legFar: const Limb(-6, -6),
      foot: 0,
      footFar: -60,
    ),
    anchor: Joint.ankleNear,
  ),
  'wall sit': () => Movement.hold(
    Pose(
      hip: const Offset(0, -24),
      torso: -90,
      arm: const Limb(70, 6),
      leg: const To(Offset(21, -3)),
      foot: 0,
    ),
    props: const [_floor, Line(Offset(-6, 0), Offset(-6, -70))],
  ),
  'barbell back squat': () => _squatMove(
    bottomTorso: -54,
    arms: (sh) => To(sh + const Offset(-5, -1), bend: -1),
    extra: const [
      Held(Load.barbell, joint: Joint.shoulder, offset: Offset(-7, -1)),
    ],
  ),
  'front squat': () => _squatMove(
    bottomTorso: -68,
    arms: (sh) => To(sh + const Offset(5, -2), bend: -1),
    extra: const [
      Held(Load.barbell, joint: Joint.shoulder, offset: Offset(6, -3)),
    ],
  ),
  'goblet squat': () => _squatMove(
    bottomTorso: -66,
    arms: (sh) => To(sh + const Offset(8, 6), bend: -1),
    extra: const [Held(Load.kettlebell, offset: Offset(0, -1))],
  ),
  'lunge': _lunge,
  'dumbbell lunge': () => _lunge(dumbbells: true),
  'bulgarian split squat': () => _lunge(rearOnBench: true),
  'step-up': () => _m(
    Pose(
      hip: const Offset(-8, -40),
      torso: -80,
      arm: _hang,
      leg: const To(Offset(12, -24)),
      legFar: const To(Offset(-14, -3)),
      foot: 0,
    ),
    Pose(
      hip: const Offset(10, -64),
      torso: -90,
      arm: _hang,
      leg: const To(Offset(12, -24)),
      legFar: const Limb(96, 120),
      foot: 0,
      footFar: 40,
    ),
    props: [_floor, Block.rect(Rect.fromLTWH(0, -21, 28, 21))],
    anchor: Joint.ankleNear,
  ),
  'calf raise': _calfRaise,
  'single-leg calf raise': () => _calfRaise(single: true),
  'machine calf raise': () => _calfRaise(machine: true),
  'good morning': () => _hipHinge(behindHead: true, depth: -14),
  'single-leg romanian deadlift': () => _hipHinge(singleLeg: true, depth: -12),
  'romanian deadlift': () => _hipHinge(load: Load.barbell, depth: -28),
  'kettlebell swing': _swing,
  'nordic hamstring curl': () {
    const knee = Offset(0, -3);
    return _m(
      _kneelLine(knee, -90, arm: const Limb(80, 40)),
      _kneelLine(knee, -24, arm: const Limb(40, 20)),
      props: const [
        _floor,
        Held(Load.roller, joint: Joint.ankleNear, offset: Offset(0, -5)),
      ],
      anchor: Joint.kneeNear,
    );
  },
  'glute bridge': _gluteBridge,
  'single-leg glute bridge': () => _gluteBridge(single: true),
  'hip thrust': () => _gluteBridge(bench: true),
  'barbell hip thrust': () => _gluteBridge(bench: true, load: Load.barbell),
  'leg press': () {
    const hip = Offset(0, -22);
    return _m(
      Pose(
        hip: hip,
        torso: -148,
        arm: const Limb(60, 30),
        leg: To(hip + heading(-42, 41)),
        foot: -132,
      ),
      Pose(
        hip: hip,
        torso: -148,
        arm: const Limb(60, 30),
        leg: To(hip + heading(-42, 20)),
        foot: -132,
      ),
      props: [
        _floor,
        _slab(hip + heading(-148, 34), hip + heading(32, 8)),
        Block.rect(Rect.fromLTWH(-4, -16, 6, 16)),
        const Platform(Joint.ankleNear, 48, length: 28, offset: Offset(2, -2)),
      ],
      anchor: Joint.hip,
    );
  },
  'leg extension': () => _m(
    _seated(
      hip: const Offset(0, -30),
      torso: -96,
      arm: const Limb(80, 40),
      leg: const Limb(2, 92),
    ),
    _seated(
      hip: const Offset(0, -30),
      torso: -96,
      arm: const Limb(80, 40),
      leg: const Limb(2, 4),
    ),
    props: [
      _floor,
      Block.rect(Rect.fromLTWH(-10, -26.5, 26, 4)),
      Block.rect(Rect.fromLTWH(-12, -66, 4, 40)),
      Block.rect(Rect.fromLTWH(-1, -23, 3, 23)),
      const Held(Load.roller, joint: Joint.ankleNear, offset: Offset(0, 4)),
    ],
    anchor: Joint.hip,
  ),
  'lying leg curl': () => _m(
    _lying(
      hip: const Offset(0, -28),
      torso: 180,
      arm: const Limb(140, 100),
      leg: const Limb(0, 0),
      foot: 70,
    ),
    _lying(
      hip: const Offset(0, -28),
      torso: 180,
      arm: const Limb(140, 100),
      leg: const Limb(0, -96),
      foot: -6,
    ),
    props: [
      _floor,
      ..._bench(-36, 54, top: -24),
      const Held(Load.roller, joint: Joint.ankleNear, offset: Offset(0, -5)),
    ],
    anchor: Joint.hip,
  ),
};

Movement _facePull({bool band = false}) {
  final sh = _shoulder(_standHip, -90);
  return _m(
    _stand(arm: const Limb(-8, -8)),
    _stand(arm: To(sh + const Offset(10, -10), bend: -1)),
    props: [
      _floor,
      Cable(sh + const Offset(56, -8), pulley: !band, band: band),
      const Held(Load.handle),
    ],
  );
}
