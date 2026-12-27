import 'package:animated_styled_ui/src/chart_series.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Lines with an area between them and zero, to show how much of something
/// there is over time.
///
/// ```dart
/// StyledAreaChart(
///   semanticLabel: 'Hours of the project',
///   labels: const ['Week 1', 'Week 2', 'Week 3', 'Week 4'],
///   series: const [
///     StyledChartSeries(label: 'Hours', values: [12, 30, 41, 58]),
///     StyledChartSeries(label: 'Budget', values: [20, 40, 60, 80]),
///   ],
///   valueFormat: const RawChartValueFormat(suffix: ' h'),
/// )
/// ```
///
/// The [Style.color] of a series is the one of its line. The area is a little
/// of the same color, or the [Style.gradient] of the series. The width of its
/// [Style.side], 2, is how thick the line is.
class StyledAreaChart extends SeriesChart {
  /// Creates an area chart.
  const StyledAreaChart({
    super.key,
    required super.series,
    super.labels,
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    super.valueFormat,
    super.emptyText,
    super.hasTable,
    super.style,
    super.gridStyle,
    super.labelStyle,
    super.readoutStyle,
  });

  @override
  Widget build(BuildContext context) => SeriesPlot(
    chart: this,
    isEmpty: series.every((one) => one.all.isEmpty),
    plain: (_) => plainLine,
    markOf: areaOf,
    // Its side is the line. An area has no border.
    legendOf: (looks, look) => looks.legendBox(
      Style(color: look.color, gradient: look.gradient, opacity: look.opacity),
    ),
    readoutOf: (looks, look) =>
        looks.legendLine(lineOf(look), opacity: look.opacity),
    painter: linesFor,
  );
}
