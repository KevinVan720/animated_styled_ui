import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A point of a scatter chart: its name, and its place from the start and from
/// the bottom of the box. It is [picked] while somebody points at it.
typedef PointMark = ({
  Object key,
  double x,
  double y,
  double there,
  double picked,
});

/// Points anywhere in a box.
class PointsPainter extends MarksPainter<PointsPainter> {
  /// Creates the points of some series.
  const PointsPainter({required super.canMove, required this.series});

  /// The series. The first one is at the back. Their looks have a width and a
  /// height.
  final List<SeriesMarks<PointMark>> series;

  /// How large a point is without a style.
  static const size = 10.0;

  @override
  List<Object?> get parts => series;

  @override
  PointsPainter without(Set<Object> keys) => PointsPainter(
    canMove: canMove,
    series: [
      for (final one in series) keys.contains(one.key) ? _flat(one) : one,
    ],
  );

  /// Points that aren't there yet, or not any more.
  static SeriesMarks<PointMark> _flat(SeriesMarks<PointMark> series) =>
      SeriesMarks(
        key: series.key,
        look: series.look,
        marks: [for (final point in series.marks) _gone(point)],
      );

  static PointMark _gone(PointMark point) =>
      (key: point.key, x: point.x, y: point.y, there: 0, picked: 0);

  @override
  PointsPainter moveTo(PointsPainter next, double t) => PointsPainter(
    canMove: true,
    series: [
      for (final (a, b) in pairsOf(series, next.series, (one) => one.key))
        if ((a ?? _flat(b!), b ?? _flat(a!)) case (final a, final b))
          a.moveTo(b, t, [
            for (final (from, to) in pairsOf(
              a.marks,
              b.marks,
              (point) => point.key,
            ))
              if ((from ?? _gone(to!), to ?? _gone(from!)) case (
                final from,
                final to,
              ))
                (
                  key: to.key,
                  x: between(from.x, to.x, t),
                  y: between(from.y, to.y, t),
                  there: between(from.there, to.there, t),
                  picked: between(from.picked, to.picked, t),
                ),
          ]),
    ],
  );

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(size: all, :textDirection) = box;
    final isMirrored = textDirection == TextDirection.rtl;
    void draw(SeriesMarks<PointMark> series, PointMark point) {
      final look = series.lookOf(point.picked);
      // A new point gets larger while it appears.
      final scale = (look.scale ?? 1) * (0.5 + point.there / 2);
      paintMark(
        canvas,
        Rect.fromCenter(
          center: Offset(
            (isMirrored ? 1 - point.x : point.x) * all.width,
            (1 - point.y) * all.height,
          ),
          width: look.width! * scale,
          height: look.height! * scale,
        ),
        look,
        opacity: series.there * point.there,
        hovered: point.picked,
        direction: textDirection,
      );
    }

    // The one that somebody points at is in front of all others.
    for (final isPicked in [false, true]) {
      for (final one in series) {
        for (final point in one.marks) {
          if (point.picked > 0 == isPicked) draw(one, point);
        }
      }
    }
  }
}
