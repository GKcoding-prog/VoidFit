import 'dart:ui' show Offset, Rect;

import 'figure.dart';

/// Scenery and equipment drawn around the figure.
sealed class Prop {
  const Prop();
}

/// The floor line at height [y].
class Floor extends Prop {
  const Floor([this.y = 0]);
  final double y;
}

/// A fixed bar seen end-on (pull-up bar, dip bar, low bar), optionally with a
/// post running down to [postTo].
class Bar extends Prop {
  const Bar(this.at, {this.postTo});
  final Offset at;
  final double? postTo;
}

/// A fixed solid shape (bench, box, seat, wall, machine pad), as a polygon.
class Block extends Prop {
  const Block(this.points);
  Block.rect(Rect r)
    : points = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];

  /// A bench top of the given [width] whose top-left corner is [topLeft],
  /// with legs down to [floor].
  static List<Prop> bench(Offset topLeft, double width, {double floor = 0}) => [
    Block.rect(Rect.fromLTWH(topLeft.dx, topLeft.dy, width, 4)),
    Block.rect(
      Rect.fromLTWH(
        topLeft.dx + 3,
        topLeft.dy + 4,
        2.5,
        floor - topLeft.dy - 4,
      ),
    ),
    Block.rect(
      Rect.fromLTWH(
        topLeft.dx + width - 5.5,
        topLeft.dy + 4,
        2.5,
        floor - topLeft.dy - 4,
      ),
    ),
  ];

  final List<Offset> points;
}

/// A straight fixed line, e.g. a wall.
class Line extends Prop {
  const Line(this.a, this.b);
  final Offset a;
  final Offset b;
}

enum Load { barbell, dumbbell, kettlebell, handle, ring, wheel, roller }

/// Equipment that moves with the figure, held at (or fixed to) [joint].
/// [both] centres it between the hands. [offset] nudges it from the joint.
class Held extends Prop {
  const Held(
    this.load, {
    this.joint = Joint.handNear,
    this.offset = Offset.zero,
    this.both = false,
  });
  final Load load;
  final Joint joint;
  final Offset offset;
  final bool both;
}

/// A cable / band / strap from a fixed [anchor] to a moving [joint].
class Cable extends Prop {
  const Cable(
    this.anchor, {
    this.joint = Joint.handNear,
    this.pulley = true,
    this.band = false,
    this.both = false,
  });
  final Offset anchor;
  final Joint joint;
  final bool pulley;
  final bool band;
  final bool both;
}

/// A band or bar spanning two moving joints (e.g. both hands).
class Between extends Prop {
  const Between(this.a, this.b, {this.band = true});
  final Joint a;
  final Joint b;
  final bool band;
}

/// A platform that moves with a joint, drawn as a thick line at [angle].
class Platform extends Prop {
  const Platform(
    this.joint,
    this.angle, {
    this.length = 26,
    this.offset = Offset.zero,
  });
  final Joint joint;
  final double angle;
  final double length;
  final Offset offset;
}

/// How an exercise is shown: two key poses the figure moves between (or one
/// held pose), with props. [anchor] stays fixed between key poses so feet or
/// hands don't slide.
class Movement {
  const Movement(this.start, this.end, {this.props = const [], this.anchor});
  const Movement.hold(Pose pose, {this.props = const [], this.anchor})
    : start = pose,
      end = pose;

  final Pose start;
  final Pose end;
  final List<Prop> props;
  final Joint? anchor;

  bool get isHold => identical(start, end);

  /// The figure at progress [t] (0 = start, 1 = end).
  Skeleton frame(double t) {
    final s = Pose.lerp(start, end, t).skeleton;
    final a = anchor;
    if (a == null || t == 0 || t == 1) {
      return t == 0 ? start.skeleton : (t == 1 ? end.skeleton : s);
    }
    final target = Offset.lerp(start.skeleton[a], end.skeleton[a], t)!;
    return s.shift(target - s[a]);
  }
}
