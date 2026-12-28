import 'dart:math' show asin, max, min, pi, sin;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// How much of a circle a slice is, from 0 to 1. It is [picked] while somebody
/// points at it.
typedef SliceMark = ({double share, double picked});

/// The slices of a pie, or of a ring.
class SlicesPainter extends MarksPainter<SlicesPainter> {
  /// Creates the slices.
  const SlicesPainter({
    required super.canMove,
    required this.slices,
    required this.rest,
    required this.hole,
  });

  /// The slices, clockwise from the top. Each one is a series with one mark.
  final List<SeriesMarks<SliceMark>> slices;

  /// The color of the rest of the circle, which is there if all slices together
  /// are nothing.
  final Color rest;

  /// How large the hole in the middle is, compared with the whole circle.
  final double hole;

  /// How much larger a slice is while somebody points at it.
  static const lift = 4.0;

  /// The space between two slices.
  static const _gap = 2.0;

  @override
  List<Object?> get parts => [rest, hole, ...slices];

  @override
  SlicesPainter without(Set<Object> keys) => SlicesPainter(
    canMove: canMove,
    slices: [
      for (final slice in slices)
        keys.contains(slice.key) ? _flat(slice) : slice,
    ],
    rest: rest,
    hole: hole,
  );

  /// A slice that isn't there yet, or not any more.
  static SeriesMarks<SliceMark> _flat(SeriesMarks<SliceMark> slice) =>
      SeriesMarks(
        key: slice.key,
        look: slice.look,
        marks: const [(share: 0, picked: 0)],
      );

  @override
  SlicesPainter moveTo(SlicesPainter next, double t) => SlicesPainter(
    canMove: true,
    slices: [
      for (final (a, b) in pairsOf(slices, next.slices, (one) => one.key))
        if ((a ?? _flat(b!), b ?? _flat(a!)) case (final a, final b))
          a.moveTo(b, t, [
            (
              share: between(a.marks.single.share, b.marks.single.share, t),
              picked: between(a.marks.single.picked, b.marks.single.picked, t),
            ),
          ]),
    ],
    rest: Color.lerp(rest, next.rest, t)!,
    hole: between(hole, next.hole, t),
  );

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :textDirection) = box;
    final all = Offset.zero & size;
    final radius = max(0.0, size.shortestSide / 2 - lift);
    void draw(
      MarkPart part,
      double start,
      double end,
      double outer,
      Style look, {
      double picked = 0,
    }) {
      // From right to left, they go around the other way.
      final (from, to) = textDirection == TextDirection.rtl
          ? (1 - end, 1 - start)
          : (start, end);
      paintMark(
        canvas,
        Rect.fromCircle(center: all.center, radius: outer),
        look,
        pathOf: (larger) =>
            _pathOf(all.center, from, to, radius * hole, outer, larger),
        hovered: picked,
        direction: textDirection,
        only: part,
      );
    }

    for (final part in MarkPart.besideOthers) {
      var start = 0.0;
      for (final slice in slices) {
        final (:share, :picked) = slice.marks.single;
        final end = min(1.0, start + share);
        if (end > start) {
          final look = slice.lookOf(picked);
          draw(part, start, end, radius + lift * picked, look, picked: picked);
        }
        start = end;
      }
      if (start < 0.999) draw(part, start, 1, radius, Style(color: rest));
    }
  }

  /// A slice between two parts of a circle, with half of the space to the next
  /// ones at both of its sides. Those sides are parallel to each other. Its
  /// shadow can be [larger] at all sides.
  static Path _pathOf(
    Offset center,
    double start,
    double end,
    double inner,
    double outer,
    double larger,
  ) {
    final half = pi * (end - start), middle = 2 * pi * start - pi / 2 + half;
    // A thin slice has less space around it, or there would be nothing left. If
    // one is nearly everything, there are no others that need some.
    final gap =
        min(_gap / 2, outer * half / 3) * min(1.0, 20 * (1 - end + start));
    final whole = Rect.fromCircle(
      center: center,
      radius: max(0, outer + larger),
    );
    final hole = Rect.fromCircle(
      center: center,
      radius: max(0, inner - larger),
    );
    // Half of the angle between both sides at the edge of one of the circles.
    double halfAt(Rect circle) {
      final away = gap - larger, radius = circle.width / 2;
      return half -
          (radius <= away.abs() ? away.sign * pi / 2 : asin(away / radius));
    }

    final outside = halfAt(whole);
    if (end - start >= 1 || outside >= pi) {
      return Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(whole)
        ..addOval(hole);
    }
    // It has become too small.
    if (outside <= 0 || hole.width > whole.width) return Path();
    final path = Path()..arcTo(whole, middle - outside, 2 * outside, true);
    // Both sides meet this far away from the center, if they don't get to the
    // hole before that.
    final smaller = max(0.0, -larger);
    final tip = (gap + smaller) / sin(min(half, pi / 2));
    if (tip < inner + smaller) {
      // Not all of the circle, because that would be the same as nothing.
      final inside = halfAt(hole).clamp(0.0, 0.999 * pi);
      path.arcTo(hole, middle + inside, -2 * inside, false);
    } else {
      // A larger one is round there, so that it is as far away as at the sides.
      final sweep = max(0.0, pi - 2 * half);
      path.arcTo(
        Rect.fromCircle(
          center: center + Offset.fromDirection(middle, tip),
          radius: max(0, larger),
        ),
        middle + pi - sweep / 2,
        sweep,
        false,
      );
    }
    return path..close();
  }
}
