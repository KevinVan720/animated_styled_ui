import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A bar: its place, and how high it is. Below zero, its [length] is negative.
///
/// It is [picked] while somebody points at its place. If there is another bar
/// on top of it, it isn't the [end], and its corners aren't round.
typedef BarMark = ({Object place, double length, double picked, double end});

/// Bars that are beside each other, or on top of each other.
class BarsPainter extends MarksPainter<BarsPainter> {
  /// Creates the bars of some series.
  const BarsPainter({
    required super.canMove,
    required this.places,
    required this.series,
    required this.zero,
    required this.stacked,
  });

  /// The places from the start to the end.
  final AxisPlaces places;

  /// The series, in their order from the start or from zero. Their looks have a
  /// width.
  final List<SeriesMarks<BarMark>> series;

  /// How high zero is.
  final double zero;

  /// How much they are on top of each other, from 0 to 1.
  final double stacked;

  /// How wide a bar is at most without a style.
  static const width = 24.0;

  /// The space between two bars that belong together.
  static const _gap = 2.0;

  /// How much of its place the bars take.
  static const _share = 0.72;

  @override
  List<Object?> get parts => [places, zero, stacked, ...series];

  @override
  BarsPainter without(Set<Object> keys) => BarsPainter(
    canMove: canMove,
    places: places,
    series: [
      for (final one in series) keys.contains(one.key) ? _flat(one) : one,
    ],
    zero: zero,
    stacked: stacked,
  );

  /// Bars that aren't there yet, or not any more.
  static SeriesMarks<BarMark> _flat(SeriesMarks<BarMark> series) => SeriesMarks(
    key: series.key,
    look: series.look,
    there: 0,
    marks: [for (final bar in series.marks) _flatBar(bar)],
  );

  static BarMark _flatBar(BarMark bar) =>
      (place: bar.place, length: 0, picked: 0, end: bar.end);

  @override
  BarsPainter moveTo(BarsPainter next, double t) {
    final pairs = places.pairsWith(next.places);
    List<BarMark> barsBetween(List<BarMark> before, List<BarMark> after) {
      final from = {for (final bar in before) bar.place: bar};
      final to = {for (final bar in after) bar.place: bar};
      return [
        for (final (:key, from: a, to: b) in pairs)
          if (from[a] ?? to[b] case final one?)
            if ((from[a] ?? _flatBar(one), to[b] ?? _flatBar(one)) case (
              final from,
              final to,
            ))
              (
                place: key,
                length: between(from.length, to.length, t),
                picked: between(from.picked, to.picked, t),
                end: between(from.end, to.end, t),
              ),
      ];
    }

    return BarsPainter(
      canMove: true,
      places: places.moveTo(next.places, t),
      series: [
        for (final (a, b) in pairsOf(series, next.series, (one) => one.key))
          if ((a ?? _flat(b!), b ?? _flat(a!)) case (final a, final b))
            a.moveTo(b, t, barsBetween(a.marks, b.marks)),
      ],
      zero: between(zero, next.zero, t),
      stacked: between(stacked, next.stacked, t),
    );
  }

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :textDirection) = box;
    final room = places.unit * size.width * _share;
    final gap = min(_gap, room / 8);
    final abreast = series.fold(0.0, (sum, one) => sum + one.there);
    final zeroLine = (1 - zero) * size.height;

    double widthOf(Style look, double count) =>
        min(look.width!, max(1, (room - (count - 1) * gap) / max(1, count)));
    final widths = [
      for (final one in series) widthOf(one.look, abreast) * one.there,
    ];
    final all =
        widths.fold(0.0, (sum, width) => sum + width) +
        max(0, abreast - 1) * gap;

    canvas.save();
    if (places.areMoving) {
      // Some come from beside the chart, or go there.
      canvas.clipRect(
        Rect.fromLTRB(0, -size.height, size.width, 2 * size.height),
      );
    }
    final bars = <(Rect, SeriesMarks<BarMark>, BarMark, {bool isUp})>[];
    final heights = <Object, (double up, double down)>{};
    var start = -all / 2;
    for (final (index, one) in series.indexed) {
      final width = widthOf(one.look, 1);
      for (final bar in one.marks) {
        final (up, down) = heights[bar.place] ?? (0.0, 0.0);
        final length = bar.length * size.height;
        final isUp = length >= 0;
        final below = isUp ? up : down;
        heights[bar.place] = isUp ? (up + length, down) : (up, down + length);
        if (length == 0) continue;

        final middle = places.at[bar.place]! * size.width;
        final beside = Rect.fromLTWH(
          middle + start,
          zeroLine - max(length, 0),
          widths[index],
          length.abs(),
        );
        final far = zeroLine - below - length;
        // There is a little space between two bars, but each of them can be
        // seen.
        final space = below == 0 ? 0.0 : min(gap, max(0, length.abs() - 1));
        final onTop = Rect.fromLTRB(
          middle - width / 2,
          isUp ? far : zeroLine - below + space,
          middle + width / 2,
          isUp ? zeroLine - below - space : far,
        );
        var rect = Rect.lerp(beside, onTop, stacked)!;
        if (textDirection == TextDirection.rtl) {
          rect = Rect.fromLTRB(
            size.width - rect.right,
            rect.top,
            size.width - rect.left,
            rect.bottom,
          );
        }
        bars.add((rect, one, bar, isUp: isUp));
      }
      start += widths[index] + gap * one.there;
    }
    for (final part in MarkPart.besideOthers) {
      for (final (rect, one, bar, :isUp) in bars) {
        _paintBar(canvas, rect, one, bar, part, textDirection, isUp: isUp);
      }
    }
    canvas.restore();
  }

  static void _paintBar(
    Canvas canvas,
    Rect rect,
    SeriesMarks<BarMark> series,
    BarMark bar,
    MarkPart part,
    TextDirection? direction, {
    required bool isUp,
  }) {
    const square = RoundedRectangleBorder();
    final look = series.lookOf(bar.picked);
    canvas.save();
    if (!isUp) {
      // Its round corners are at the bottom.
      canvas
        ..translate(0, rect.top + rect.bottom)
        ..scale(1, -1);
    }
    paintMark(
      canvas,
      rect,
      look.merge(
        Style(
          shape: bar.end == 1
              ? look.shape
              : ShapeBorder.lerp(square, look.shape ?? square, bar.end),
          // The light still comes from above.
          shadows: isUp
              ? null
              : [
                  for (final shadow in look.shadows ?? const <BoxShadow>[])
                    shadow.copyWith(
                      offset: Offset(shadow.offset.dx, -shadow.offset.dy),
                    ),
                ],
        ),
      ),
      opacity: series.there,
      hovered: bar.picked,
      direction: direction,
      only: part,
    );
    canvas.restore();
  }
}
