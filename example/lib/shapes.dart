import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// A shape of our own: a round box with petals all around, so it is a flower, or
/// a cookie if it is wide.
///
/// It only has to know its own outline. How it turns into other shapes, and what
/// its border and its shadow look like, is up to the package.
class Petals extends MorphableShapeBorder {
  const Petals({
    super.side,
    this.depth = 3,
    this.length = 14,
    this.count,
    this.shift = 0,
    this.radius = double.infinity,
  });

  /// How far the edge goes in between two petals. With 0, there are none yet, but
  /// it knows where they will grow.
  final double depth;

  /// About how long a petal is, along the edge.
  final double length;

  /// How many petals there are. Without this, it depends on the size of the box.
  final int? count;

  /// How far the petals have wandered along the edge. With 1, each of them is
  /// where the next one was, so it looks like 0 again.
  final double shift;

  /// The radius of the corners of the box. It can't be more than a half circle.
  final double radius;

  @override
  DynamicPath generateOuterDynamicPath(
    Rect rect, {
    TextDirection? textDirection,
  }) {
    final box = (Offset.zero & rect.size).deflate(depth / 2);
    final radius = min(this.radius, box.shortestSide / 2);
    // It starts in the middle, so both sides are alike.
    final line = Path()
      ..moveTo(box.center.dx, box.top)
      ..lineTo(box.right - radius, box.top);
    for (final corner in [
      (box.right, box.top + radius, box.right, box.bottom - radius),
      (box.right - radius, box.bottom, box.left + radius, box.bottom),
      (box.left, box.bottom - radius, box.left, box.top + radius),
      (box.left + radius, box.top, box.center.dx, box.top),
    ]) {
      line
        ..arcToPoint(
          Offset(corner.$1, corner.$2),
          radius: Radius.circular(radius),
        )
        ..lineTo(corner.$3, corner.$4);
    }
    final edge = line.computeMetrics().single;
    // The same number for any depth.
    final around = edge.length + pi * depth;
    final petals = count ?? 2 * max(3, (around / length / 2).round());
    final step = edge.length / petals / 2;
    return DynamicPath(
      size: rect.size,
      nodes: [
        // One in the middle of each petal, and one between it and the next.
        for (var i = 0; i < 2 * petals; i++)
          _node(
            edge,
            (i + 2 * shift) * step % edge.length,
            step,
            isPetal: i.isEven,
          ),
      ],
    );
  }

  DynamicNode _node(
    PathMetric edge,
    double distance,
    double step, {
    required bool isPetal,
  }) {
    final tangent = edge.getTangentForOffset(distance)!;
    final along = tangent.vector;
    final out = Offset(along.dy, -along.dx) * depth / 2;
    final position = tangent.position + (isPetal ? out : -out);
    // The petals are wide, and there is only a little space between them. With
    // no depth, both are the same, so a circle is really round.
    final bend = min(1.0, 2.5 * depth / step);
    final deep = (depth / step - 0.4).clamp(0.0, 1.0);
    final handle =
        along *
        step *
        (isPetal
            ? 1 / 3 + 0.29 * bend + 0.12 * deep
            : 1 / 3 - 0.11 * bend - 0.1 * deep);
    // Deep petals go straight out from their middle.
    final start = isPetal ? Offset.zero : out * 1.1 * deep;
    return DynamicNode(
      position: position,
      prev: position + start - handle,
      next: position + start + handle,
    );
  }

  @override
  Petals copyWith({BorderSide? side}) => Petals(
    side: side ?? this.side,
    depth: depth,
    length: length,
    count: count,
    shift: shift,
    radius: radius,
  );

  /// Then each petal of one of them turns into a petal of the other.
  @override
  bool isSameMorphGeometry(MorphableShapeBorder shape) =>
      shape is Petals && shape.length == length && shape.count == count;

  @override
  Map<String, dynamic> toJson() => {};

  @override
  bool operator ==(Object other) =>
      other is Petals &&
      other.side == side &&
      other.depth == depth &&
      other.length == length &&
      other.count == count &&
      other.shift == shift &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(side, depth, length, count, shift, radius);
}

/// A thick line that goes up and down, for a bar.
class Wave extends MorphableShapeBorder {
  const Wave({
    super.side,
    this.swing = 1,
    this.shift = 0,
    this.length = 26,
    this.line = 4,
  });

  /// How far it goes up and down: 0 is a straight line in the middle of the box,
  /// and 1 is as far as there is space.
  final double swing;

  /// How far the waves have moved to the right, in waves.
  final double shift;

  /// How long one wave is.
  final double length;

  /// How thick the line is.
  final double line;

  @override
  DynamicPath generateOuterDynamicPath(
    Rect rect, {
    TextDirection? textDirection,
  }) {
    final size = rect.size;
    final thick = min(line, size.shortestSide), half = thick / 2;
    final high = (size.height - thick) / 2 * swing, turn = 2 * pi / length;
    final end = max(half, size.width - half);
    final places = [for (var x = half; x < end - 0.5; x += length / 8) x, end];
    double angle(double x) => (x - half) * turn - shift * 2 * pi;
    // Where the middle of the line is, and where it goes.
    Offset middle(double x) =>
        Offset(x, size.height / 2 - high * sin(angle(x)));
    Offset along(double x) {
      final slope = -high * turn * cos(angle(x));
      return Offset(1, slope) / sqrt(1 + slope * slope);
    }

    final nodes = <DynamicNode>[];
    void add(Offset position, Offset direction, double before, double after) =>
        nodes.add(
          DynamicNode(
            position: position,
            prev: position - direction * before,
            next: position + direction * after,
          ),
        );
    // Along the top, around the end, and back along the bottom.
    for (final sign in [1.0, -1.0]) {
      final way = sign > 0 ? places : places.reversed.toList();
      Offset edge(double x) {
        final direction = along(x) * sign;
        return middle(x) + Offset(direction.dy, -direction.dx) * half;
      }

      for (final (i, x) in way.indexed) {
        final isFirst = i == 0, isLast = i == way.length - 1;
        add(
          edge(x),
          along(x) * sign,
          isFirst ? half * 0.55 : (edge(x) - edge(way[i - 1])).distance / 3,
          isLast ? half * 0.55 : (edge(way[i + 1]) - edge(x)).distance / 3,
        );
      }
      // The tip of the round end.
      final direction = along(way.last) * sign;
      add(
        middle(way.last) + direction * half,
        Offset(-direction.dy, direction.dx),
        half * 0.55,
        half * 0.55,
      );
    }
    return DynamicPath(size: size, nodes: nodes);
  }

  @override
  Wave copyWith({BorderSide? side}) => Wave(
    side: side ?? this.side,
    swing: swing,
    shift: shift,
    length: length,
    line: line,
  );

  @override
  bool isSameMorphGeometry(MorphableShapeBorder shape) =>
      shape is Wave && shape.length == length;

  @override
  Map<String, dynamic> toJson() => {};

  @override
  bool operator ==(Object other) =>
      other is Wave &&
      other.side == side &&
      other.swing == swing &&
      other.shift == shift &&
      other.length == length &&
      other.line == line;

  @override
  int get hashCode => Object.hash(side, swing, shift, length, line);
}

/// A piece of paper that hangs together with another one. If its [depth] grows,
/// that side has teeth, as if somebody has torn it off.
class Torn extends MorphableShapeBorder {
  const Torn({
    super.side,
    this.isStub = false,
    this.depth = 0,
    this.teeth = 9,
    this.radius = 14,
    this.notch = 9,
  });

  /// Whether this is the piece on the right, with the teeth on its left.
  final bool isStub;

  /// How long the teeth are.
  final double depth;

  /// How many of them there are.
  final int teeth;

  /// The radius of the other two corners.
  final double radius;

  /// The radius of the holes at both ends of the teeth.
  final double notch;

  @override
  DynamicPath generateOuterDynamicPath(
    Rect rect, {
    TextDirection? textDirection,
  }) {
    final Size(:width, :height) = rect.size;
    final (low, step) = (height - notch, (height - 2 * notch) / teeth / 2);
    // How long the handles of a quarter of a circle are.
    final (round, hole) = (radius * 0.45, notch * 0.55);
    // The stub is drawn from its right to its left, and the other one from its
    // left to its right.
    Offset at(double x, double y) => Offset(isStub ? width - x : x, y);
    final nodes = [
      DynamicNode(position: at(0, radius), next: at(0, round)),
      DynamicNode(position: at(radius, 0), prev: at(round, 0)),
      DynamicNode(
        position: at(width - notch, 0),
        next: at(width - notch, hole),
      ),
      DynamicNode(position: at(width, notch), prev: at(width - hole, notch)),
      for (var i = 1; i < 2 * teeth; i++)
        DynamicNode(
          position: at(width - (i.isOdd ? depth : 0), notch + i * step),
        ),
      DynamicNode(position: at(width, low), next: at(width - hole, low)),
      DynamicNode(
        position: at(width - notch, height),
        prev: at(width - notch, height - hole),
      ),
      DynamicNode(position: at(radius, height), next: at(round, height)),
      DynamicNode(
        position: at(0, height - radius),
        prev: at(0, height - round),
      ),
    ];
    return DynamicPath(size: rect.size, nodes: nodes);
  }

  @override
  Torn copyWith({BorderSide? side}) => Torn(
    side: side ?? this.side,
    isStub: isStub,
    depth: depth,
    teeth: teeth,
    radius: radius,
    notch: notch,
  );

  @override
  bool isSameMorphGeometry(MorphableShapeBorder shape) =>
      shape is Torn && shape.isStub == isStub && shape.teeth == teeth;

  @override
  Map<String, dynamic> toJson() => {};

  @override
  bool operator ==(Object other) =>
      other is Torn &&
      other.side == side &&
      other.isStub == isStub &&
      other.depth == depth &&
      other.teeth == teeth &&
      other.radius == radius &&
      other.notch == notch;

  @override
  int get hashCode => Object.hash(side, isStub, depth, teeth, radius, notch);
}

/// The sun, for a box of about this [size].
StarShapeBorder sun(double size) => StarShapeBorder(
  corners: size < 40 ? 8 : 12,
  insetFraction: size < 40 ? 0.3 : 0.2,
  cornerRadius: size / 20,
  insetRadius: size / 20,
);

final heart = _drawn(const Size(100, 92), const [
  (Offset(50, 20), Offset(45, 3), Offset(55, 3)),
  (Offset(75, 0), Offset(62, 0), Offset(90, 0)),
  (Offset(100, 28), Offset(100, 12), Offset(100, 53)),
  (Offset(50, 92), Offset(56, 88), Offset(44, 88)),
  (Offset(0, 28), Offset(0, 53), Offset(0, 12)),
  (Offset(25, 0), Offset(10, 0), Offset(38, 0)),
]);

final cloud = _drawn(const Size(120, 78), const [
  (Offset(24.6, 78), null, Offset(11.5, 78)),
  (Offset(0, 54.6), Offset(0.7, 67.7), Offset(0.6, 41.6)),
  (Offset(22.1, 28.9), Offset(9, 30.2), Offset(24.8, 13.3)),
  (Offset(53.2, 0.1), Offset(37.6, 1.6), Offset(68.9, 0)),
  (Offset(89.1, 22.8), Offset(83.6, 8), Offset(99.3, 21.6)),
  (Offset(115.2, 34.6), Offset(109.3, 26.1), Offset(120, 43.1)),
  (Offset(116.8, 63.2), Offset(120, 54.1), Offset(112, 72.3)),
  (Offset(92.3, 78), Offset(102.6, 78), null),
]);

final drop = _drawn(const Size(80, 110), const [
  (Offset(40, 0), Offset(35, 14), Offset(45, 14)),
  (Offset(80, 70), Offset(80, 48), Offset(80, 92)),
  (Offset(40, 110), Offset(62, 110), Offset(18, 110)),
  (Offset(0, 70), Offset(0, 92), Offset(0, 48)),
]);

final balloon = _drawn(const Size(100, 104), const [
  (Offset(50, 0), Offset(22, 0), Offset(78, 0)),
  (Offset(100, 46), Offset(100, 20), Offset(100, 68)),
  (Offset(64, 101), Offset(72, 88), Offset(62, 104)),
  (Offset(36, 101), Offset(38, 104), Offset(28, 88)),
  (Offset(0, 46), Offset(0, 68), Offset(0, 20)),
]);

final moon = _drawn(const Size(100, 100), const [
  (Offset(98.5, 62.1), Offset(87.4, 70.7), Offset(92.3, 86.9)),
  (Offset(43, 99.5), Offset(68.4, 103.1), Offset(17.7, 96)),
  (Offset(0, 48.3), Offset(-0.9, 73.8), Offset(0.9, 22.7)),
  (Offset(46.5, 0.1), Offset(21, 1.9), Offset(36.1, 9.6)),
  (Offset(34, 37.6), Offset(31.3, 23.8), Offset(36.6, 51.5)),
  (Offset(59.4, 67.9), Offset(46.2, 62.9), Offset(72.6, 72.9)),
]);

final bolt = _drawn(const Size(70, 100), const [
  (Offset(43.8, 2), null, Offset(46.6, 0)),
  (Offset(47.5, 3.6), Offset(48.3, 0.5), null),
  (Offset(41.8, 34), null, Offset(41.2, 36.9)),
  (Offset(46.6, 39.3), Offset(43.4, 39.3), null),
  (Offset(64.1, 39.3), null, Offset(69.9, 39.3)),
  (Offset(68.2, 47), Offset(70, 42.7), null),
  (Offset(25.9, 97.9), null, Offset(23.2, 100)),
  (Offset(22.4, 96.5), Offset(21.6, 100), null),
  (Offset(29.2, 61.8), null, Offset(29.8, 58.9)),
  (Offset(24.4, 56.5), Offset(27.6, 56.5), null),
  (Offset(5.8, 56.5), null, Offset(0, 56.5)),
  (Offset(1.9, 49), Offset(0, 53.1), null),
]);

/// A line through some points, each with the control points of the curves before
/// and after it. It is stretched to the size of its box.
PathShapeBorder _drawn(Size size, List<(Offset, Offset?, Offset?)> points) =>
    PathShapeBorder(
      path: DynamicPath(
        size: size,
        nodes: [
          for (final (position, prev, next) in points)
            DynamicNode(position: position, prev: prev, next: next),
        ],
      ),
    );
