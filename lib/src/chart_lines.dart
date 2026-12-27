import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A point of a line: its place, and how high it is.
///
/// If there is no number, it is not [there]. Then this is where the line would
/// be, and there is a gap.
typedef LinePoint = ({Object place, double y, double there});

/// The points of a line with these [values], one for each of the [places]. The
/// function [y] says how high a value is.
List<LinePoint> linePoints(
  List<num?> values,
  AxisPlaces places, {
  required double Function(double value) y,
  required double zero,
}) {
  final numbers = [
    for (var index = 0; index < places.at.length; index++)
      switch (known(values.elementAtOrNull(index))) {
        final value? => y(value),
        null => null,
      },
  ];
  double inGap(int index) {
    final before = numbers.lastIndexWhere((it) => it != null, index);
    final after = numbers.indexWhere((it) => it != null, index);
    return switch ((before, after)) {
      (-1, -1) => zero,
      (-1, _) => numbers[after]!,
      (_, -1) => numbers[before]!,
      _ => between(
        numbers[before]!,
        numbers[after]!,
        (index - before) / (after - before),
      ),
    };
  }

  return [
    for (final (index, place) in places.at.keys.indexed)
      (
        place: place,
        y: numbers[index] ?? inGap(index),
        there: numbers[index] == null ? 0 : 1,
      ),
  ];
}

/// Lines, and the areas between them and zero.
///
/// The [Style.side] of a series is its line, and its [Style.color] or its
/// [Style.gradient] fills the area.
class LinesPainter extends MarksPainter<LinesPainter> {
  /// Creates some lines.
  const LinesPainter({
    required super.canMove,
    required this.places,
    required this.lines,
    required this.zero,
    this.picked,
    this.pickedShare = 1,
    this.dots = const Style(),
    this.pickedDots,
  });

  /// The places from the start to the end.
  final AxisPlaces places;

  /// The series. The first one is at the back. Each of them has a point at each
  /// place, or none at all.
  final List<SeriesMarks<LinePoint>> lines;

  /// How high zero is.
  final double zero;

  /// The place from the start that somebody points at, and how much. There is a
  /// dot on each line.
  final double? picked;

  /// How much somebody points at it, from 0 to 1.
  final double pickedShare;

  /// The look of those dots, and of a point that has no neighbors. Without a
  /// color, they have the one of their line.
  final Style dots;

  /// The look of the dots where somebody points at, if that is different.
  final Style? pickedDots;

  @override
  List<Object?> get parts => [
    places,
    zero,
    picked,
    if (picked != null) pickedShare,
    dots,
    pickedDots,
    ...lines,
  ];

  @override
  LinesPainter without(Set<Object> keys) => LinesPainter(
    canMove: canMove,
    places: places,
    lines: [
      for (final line in lines)
        if (keys.contains(line.key))
          _hidden(line, [for (final point in line.marks) _flat(point)])
        else
          line,
    ],
    zero: zero,
    dots: dots,
    pickedDots: pickedDots,
  );

  /// A line that isn't there yet, or not any more.
  static SeriesMarks<LinePoint> _hidden(
    SeriesMarks<LinePoint> line, [
    List<LinePoint> points = const [],
  ]) => SeriesMarks(key: line.key, look: line.look, there: 0, marks: points);

  /// A point of a line that isn't there. All of it lies at zero.
  LinePoint _flat(LinePoint point) =>
      (place: point.place, y: zero, there: point.there);

  @override
  LinesPainter moveTo(LinesPainter next, double t) {
    final now = places.moveTo(next.places, t);
    final before = picked == null ? 0.0 : pickedShare;
    final after = next.picked == null ? 0.0 : next.pickedShare;
    return LinesPainter(
      canMove: true,
      places: now,
      lines: _linesBetween(next, t, now.at.keys),
      zero: between(zero, next.zero, t),
      // It only glides along the lines if it is there already.
      picked: before == 0
          ? next.picked
          : after == 0
          ? picked
          : between(picked!, next.picked!, t),
      pickedShare: between(before, after, t),
      dots: Style.lerp(dots, next.dots, t),
      pickedDots: pickedDots == null && next.pickedDots == null
          ? null
          : Style.lerp(pickedDots ?? dots, next.pickedDots ?? next.dots, t),
    );
  }

  /// The lines on the way to the [next] ones, with a point at each of the
  /// places with these [keys].
  List<SeriesMarks<LinePoint>> _linesBetween(
    LinesPainter next,
    double t,
    Iterable<Object> keys,
  ) {
    final pairs = {
      for (final pair in places.pairsWith(next.places)) pair.key: pair,
    };
    final there = places.wayTo(next.places), back = next.places.wayTo(places);

    List<LinePoint> points(List<LinePoint> before, List<LinePoint> after) {
      final from = {for (final point in before) point.place: point};
      final to = {for (final point in after) point.place: point};
      return [
        for (final key in keys)
          if (pairs[key] case (key: _, from: final a, to: final b)?)
            if ((from[a], to[b]) case (final old, final own)
                when old != null || own != null)
              if ((
                    old ??
                        _unseen(own!, before, () => back(next.places.at[b]!)),
                    own ??
                        next._unseen(old!, after, () => there(places.at[a]!)),
                  )
                  case (final old, final own))
                (
                  place: key,
                  y: between(old.y, own.y, t),
                  there: between(old.there, own.there, t),
                ),
      ];
    }

    // Without any points, there is no line either.
    bool isThere(SeriesMarks<LinePoint>? line) =>
        line != null && line.marks.isNotEmpty;
    return [
      for (final (a, b) in pairsOf(lines, next.lines, (line) => line.key))
        (isThere(a) ? a! : _hidden((b ?? a)!)).moveTo(
          isThere(b) ? b! : _hidden((a ?? b)!),
          t,
          points(a?.marks ?? const [], b?.marks ?? const []),
        ),
    ];
  }

  /// Where a [point] of another chart is among the [points] of a line of this
  /// one, at this [x].
  LinePoint _unseen(
    LinePoint point,
    List<LinePoint> points,
    double Function() x,
  ) {
    // The line isn't there at all.
    if (points.isEmpty) return _flat(point);
    return switch (_around(points, x())) {
      // It is somewhere on the line, or in one of its gaps.
      (final before, final after, final share) => (
        place: point.place,
        y: between(before.y, after.y, share),
        there: min(before.there, after.there),
      ),
      // It is outside of the chart.
      null => (place: point.place, y: point.y, there: 0),
    };
  }

  /// The points before and after this [x], and how far it is from the first to
  /// the second one.
  (LinePoint, LinePoint, double)? _around(List<LinePoint> points, double x) {
    // Some numbers can't be divided exactly.
    const little = 1e-9;
    for (final (index, point) in points.indexed) {
      final end = places.at[point.place]!;
      if (end < x - little) continue;
      if (end <= x + little) return (point, point, 0);
      if (index == 0) return null;
      final before = points[index - 1], start = places.at[before.place]!;
      return (before, point, (x - start) / (end - start));
    }
    return null;
  }

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :textDirection) = box;
    final isMirrored = textDirection == TextDirection.rtl;
    final all = Offset.zero & size;
    Offset at(double x, double y) =>
        Offset((isMirrored ? 1 - x : x) * size.width, (1 - y) * size.height);
    double xOf(LinePoint point) => places.at[point.place]!;
    Paint paint(Style look, double visible) {
      final side = DynamicBorderSide.fromBorderSide(
        look.side ?? BorderSide.none,
      );
      return Paint()
        ..color = side.color.withValues(alpha: side.color.a * visible)
        ..shader = side.gradient?.createShader(
          all,
          textDirection: textDirection,
        );
    }

    final dotSize = Size(dots.width ?? 8, dots.height ?? 8);
    canvas.save();
    if (places.areMoving) {
      // Some points come from beside the chart, or go there. A dot at the edge
      // isn't cut off because of that.
      final beside = dotSize.width / 2 + (borderOf(dots)?.width ?? 0);
      canvas.clipRect(
        Rect.fromLTRB(
          -beside,
          -size.height,
          size.width + beside,
          2 * size.height,
        ),
      );
    }
    for (final line in lines) {
      _forEachRun(line.marks, (run, there) {
        final area = Path()
          ..addPolygon([
            at(xOf(run.first), zero),
            for (final point in run) at(xOf(point), point.y),
            at(xOf(run.last), zero),
          ], true);
        paintMark(
          canvas,
          all,
          Style(color: line.look.color, gradient: line.look.gradient),
          pathOf: (_) => area,
          opacity: line.there * there * (line.look.opacity ?? 1),
          direction: textDirection,
        );
      });
    }
    for (final SeriesMarks(:look, there: visible, marks: points) in lines) {
      final opacity = visible * (look.opacity ?? 1);
      _forEachRun(points, (run, there) {
        canvas.drawPath(
          Path()..addPolygon([
            for (final point in run) at(xOf(point), point.y),
          ], false),
          paint(look, opacity * there)
            ..style = PaintingStyle.stroke
            ..strokeWidth = look.side?.width ?? 0
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      });
      void dot(double x, double y, double there, {Style? picked}) {
        if (there <= 0) return;
        final color = switch (look.side) {
          DynamicBorderSide(:final gradient?) => colorIn(gradient, x),
          final side => side?.color,
        };
        paintMark(
          canvas,
          Rect.fromCenter(
            center: at(x, y),
            width: dotSize.width,
            height: dotSize.height,
          ),
          Style(color: color).merge(picked ?? dots),
          opacity: opacity * there,
          hovered: picked == null ? 0 : 1,
          direction: textDirection,
        );
      }

      for (final (index, point) in points.indexed) {
        final beside = max(_run(points, index - 1), _run(points, index));
        dot(xOf(point), point.y, point.there - beside);
      }
      if (picked case final x?) {
        if (_around(points, x) case (final before, final after, final share)?) {
          dot(
            x,
            between(before.y, after.y, share),
            between(before.there, after.there, share) * pickedShare,
            picked: pickedDots,
          );
        }
      }
    }
    canvas.restore();
  }

  /// How much of the line there is after the point with this [index].
  static double _run(List<LinePoint> points, int index) =>
      index < 0 || index + 1 >= points.length
      ? 0
      : min(points[index].there, points[index + 1].there);

  /// Calls [draw] for each part of a line without a gap.
  static void _forEachRun(
    List<LinePoint> points,
    void Function(List<LinePoint> run, double there) draw,
  ) {
    for (var start = 0, end = 1; end < points.length; start = end++) {
      final there = _run(points, start);
      while (_run(points, end) == there && end + 1 < points.length) {
        end++;
      }
      if (there > 0) draw(points.sublist(start, end + 1), there);
    }
  }
}
