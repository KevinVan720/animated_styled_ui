import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_series.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Numbers as lines, to show how they change over time.
///
/// ```dart
/// StyledLineChart(
///   semanticLabel: 'Visitors by month',
///   labels: const ['Jan', 'Feb', 'Mar', 'Apr'],
///   series: const [
///     StyledChartSeries(label: 'This year', values: [310, 420, 380, 510]),
///     StyledChartSeries(label: 'Last year', values: [280, 300, 340, 330]),
///   ],
/// )
/// ```
///
/// The [Style.color] or the [Style.gradient] of a series is the one of its
/// line, and the width of its [Style.side], 2, is how thick that is. Where a
/// number is missing, there is a gap.
class StyledLineChart extends SeriesChart {
  /// Creates a line chart.
  const StyledLineChart({
    super.key,
    required super.series,
    super.labels,
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    this.startsAtZero = true,
    super.valueFormat,
    super.emptyText,
    super.hasTable,
    super.style,
    super.gridStyle,
    super.labelStyle,
    super.readoutStyle,
  });

  /// Whether the chart always starts at zero. Without that, small changes of
  /// large numbers are easier to see.
  final bool startsAtZero;

  @override
  Widget build(BuildContext context) => SeriesPlot(
    chart: this,
    startsAtZero: startsAtZero,
    isEmpty: series.every((one) => one.all.isEmpty),
    plain: (_) => plainLine,
    markOf: (look) =>
        Style(side: lineOf(look, hasGradient: true), opacity: look.opacity),
    legendOf: _legendMark,
    readoutOf: _legendMark,
    painter: linesFor,
  );

  static Style _legendMark(ChartLooks looks, Style look) =>
      looks.legendLine(lineOf(look, hasGradient: true), opacity: look.opacity);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      FlagProperty(
        'startsAtZero',
        value: startsAtZero,
        ifFalse: 'starts at the lowest number',
      ),
    );
  }
}
