import 'dart:math' show min;

import 'package:animated_styled_ui/src/chart_bars.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_series.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Numbers as bars, to compare them with each other.
///
/// ```dart
/// StyledBarChart(
///   semanticLabel: 'Hours of this week',
///   labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
///   series: const [
///     StyledChartSeries(label: 'Hours', values: [7.5, 8, 6, 8.5, 4]),
///   ],
///   valueFormat: const RawChartValueFormat(suffix: ' h'),
/// )
/// ```
///
/// The [Style.color] or the [Style.gradient] of a series is the one of its
/// bars, and its [Style.shape] is their shape. A bar is as wide as the
/// [Style.width], 24, or less if there are many of them. While somebody points
/// at it, it is in the state [WidgetState.hovered].
class StyledBarChart extends SeriesChart {
  /// Creates a bar chart.
  const StyledBarChart({
    super.key,
    required super.series,
    super.labels,
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    this.isStacked = false,
    this.onPressed,
    super.valueFormat,
    super.emptyText,
    super.hasTable,
    super.style,
    super.gridStyle,
    super.labelStyle,
    super.readoutStyle,
  });

  /// Whether the bars of several series are on top of each other, because they
  /// are parts of something. Otherwise, they are beside each other.
  final bool isStacked;

  /// Called with the place of a bar if somebody taps on it, or presses the
  /// enter key at it. All bars at the same place are one button.
  final ValueChanged<int>? onPressed;

  @override
  Widget build(BuildContext context) => SeriesPlot(
    chart: this,
    hasBands: true,
    isStacked: isStacked,
    // A bar of nothing can't be seen.
    isEmpty: series.every((one) => one.all.every((value) => value == 0)),
    plain: (base) => Style(
      width: BarsPainter.width,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(min(base.radius / 2, 8)),
        ),
      ),
    ),
    markOf: boxOf,
    legendOf: (looks, look) => looks.legendBox(look),
    readoutOf: (looks, look) => switch (look) {
      // A short line is enough for a color, but not for a border.
      Style(painter: null, :final color!, :final gradient)
          when borderOf(look) == null =>
        looks.legendLine(
          DynamicBorderSide(color: color, gradient: gradient, width: 3),
          opacity: look.opacity,
        ),
      _ => looks.legendBox(look),
    },
    onPressed: onPressed,
    painter: _bars,
  );

  BarsPainter _bars(SeriesPlan plan) {
    final SeriesPlan(:places, :scale, :zero) = plan;
    double valueAt(int one, int place) => series[one].at(place) ?? 0;
    // Only the last one of a stack has round corners, if nothing else is said.
    bool isEnd(int one, int place) =>
        !isStacked ||
        series[one].style?.shape != null ||
        [for (var i = one + 1; i < series.length; i++) valueAt(i, place)]
            .every((other) => other * valueAt(one, place) <= 0);
    return BarsPainter(
      canMove: plan.canMove,
      places: places,
      series: [
        for (final (i, key) in plan.keys.indexed)
          SeriesMarks(
            key: key,
            look: plan.marks[i],
            pickedLook: plan.pickedMarks[i],
            marks: [
              for (final (place, key) in places.at.keys.indexed)
                (
                  place: key,
                  length: scale.map(valueAt(i, place)) - scale.map(0),
                  picked: plan.picked == place ? 1 : 0,
                  end: isEnd(i, place) ? 1 : 0,
                ),
            ],
          ),
      ],
      zero: zero,
      stacked: isStacked ? 1 : 0,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      FlagProperty(
        'isStacked',
        value: isStacked,
        ifTrue: 'on top of each other',
      ),
    );
  }
}
