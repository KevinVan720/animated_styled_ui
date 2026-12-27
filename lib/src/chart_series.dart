import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_axes.dart';
import 'package:animated_styled_ui/src/chart_frame.dart';
import 'package:animated_styled_ui/src/chart_lines.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/chart_press.dart';
import 'package:animated_styled_ui/src/chart_readout.dart';
import 'package:animated_styled_ui/src/chart_ticks.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One line, one area, or the bars of one color in a chart.
@immutable
class StyledChartSeries {
  /// Creates a series.
  const StyledChartSeries({
    required this.label,
    required this.values,
    this.style,
  });

  /// What it is called in the legend, in the table, and for a screen reader.
  ///
  /// If the numbers change, this says which series is still the same one. Then
  /// it also keeps its color.
  final String label;

  /// Its numbers from the start to the end. Where there is none, this is null.
  /// One like `0 / 0`, which isn't finite, is also missing.
  final List<num?> values;

  /// What it looks like, on top of [StyledThemeData.chartMark]. Its
  /// [Style.color] is enough. Without one, it has the next one of
  /// [StyledThemeData.chartColors].
  ///
  /// With a [Style.hidden], it grows when the chart appears.
  final Style? style;
}

/// The numbers that there are.
extension KnownValues on StyledChartSeries {
  /// The one at this [place], if there is one.
  double? at(int place) => known(values.elementAtOrNull(place));

  /// All of them.
  List<double> get all => [for (final value in values) ?known(value)];
}

/// What a line chart, an area chart and a bar chart have in common.
abstract class SeriesChart extends BaseChart {
  /// Creates a chart of some series.
  const SeriesChart({
    super.key,
    required this.series,
    this.labels = const [],
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    super.valueFormat,
    super.emptyText,
    super.hasTable,
    super.style,
    this.gridStyle,
    super.labelStyle,
    super.readoutStyle,
  });

  /// The numbers. With more than one series, there is a legend.
  final List<StyledChartSeries> series;

  /// The names of the places below the chart, one for each of the numbers in a
  /// series. If there isn't enough space for all of them, some are left out.
  final List<String> labels;

  /// The lines behind the numbers, on top of [StyledThemeData.chartGrid].
  final Style? gridStyle;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IntProperty('series', series.length));
  }
}

/// The look of a line without a style.
const plainLine = Style(side: BorderSide(width: 2));

/// The line of a series with this [look]. A side that is black, as it is
/// without any color, has the color of the series.
DynamicBorderSide lineOf(Style look, {bool hasGradient = false}) {
  final side = DynamicBorderSide.fromBorderSide(look.side!);
  return side.copyWith(
    color: side.color == const BorderSide().color ? look.color : null,
    gradient: hasGradient ? look.gradient : null,
  );
}

/// The line of a series with this [look], and the area below it.
Style areaOf(Style look) {
  final Style(:color, :gradient, :opacity) = look;
  return Style(
    color: gradient == null ? color!.withValues(alpha: color.a * 0.12) : null,
    gradient: gradient,
    side: lineOf(look),
    opacity: opacity,
  );
}

/// The lines of a chart.
LinesPainter linesFor(SeriesPlan plan) {
  final SeriesPlan(:chart, :places, :scale, :zero, :picked) = plan;
  return LinesPainter(
    canMove: plan.canMove,
    places: places,
    lines: [
      for (final (i, key) in plan.keys.indexed)
        SeriesMarks(
          key: key,
          look: plan.marks[i],
          marks: linePoints(
            chart.series[i].values,
            places,
            y: scale.map,
            zero: zero,
          ),
        ),
    ],
    zero: zero,
    picked: picked == null ? null : places.at.values.elementAt(picked),
    dots: plan.dot,
    pickedDots: plan.pickedDot,
  );
}

/// What the marks of a series have to know.
class SeriesPlan {
  /// Creates a plan.
  const SeriesPlan({
    required this.chart,
    required this.canMove,
    required this.keys,
    required this.marks,
    required this.pickedMarks,
    required this.dot,
    required this.pickedDot,
    required this.places,
    required this.scale,
    required this.picked,
  });

  /// The chart.
  final SeriesChart chart;

  /// Whether anything can go to another place.
  final bool canMove;

  /// What belongs to each of the series.
  final List<Object> keys;

  /// What the marks of each series look like, and what the one looks like that
  /// somebody points at.
  final List<Style> marks, pickedMarks;

  /// What a dot on a line looks like, and the one where somebody points at.
  final Style dot, pickedDot;

  /// The places from the start to the end.
  final AxisPlaces places;

  /// How high a number is, from 0 at the bottom to 1 at the top.
  final RawLinearScale scale;

  /// The place that somebody points at.
  final int? picked;

  /// How high zero is.
  double get zero => scale.map(0).clamp(0, 1);
}

/// A chart of some numbers at the same places. Only its marks and their looks
/// are missing.
class SeriesPlot extends StatelessWidget {
  /// Creates a chart.
  const SeriesPlot({
    super.key,
    required this.chart,
    this.hasBands = false,
    this.isStacked = false,
    this.startsAtZero = true,
    required this.isEmpty,
    required this.plain,
    required this.markOf,
    required this.legendOf,
    required this.readoutOf,
    required this.painter,
    this.onPressed,
  });

  /// What there is to show.
  final SeriesChart chart;

  /// Whether each number has its own band, like a bar. Otherwise, the first and
  /// the last one are at the edges, and a line shows the place that somebody
  /// points at.
  final bool hasBands;

  /// Whether the numbers at one place are on top of each other.
  final bool isStacked;

  /// Whether zero is always there.
  final bool startsAtZero;

  /// Whether there is nothing to see.
  final bool isEmpty;

  /// The look of a mark without a style. It gets the color of its series.
  final Style Function(BaseLook base) plain;

  /// What to paint for a series with this look. Its [Style.color] is always
  /// there.
  final Style Function(Style look) markOf;

  /// What stands for it in the legend, and beside its number where somebody
  /// points at the chart.
  final Style Function(ChartLooks looks, Style look) legendOf, readoutOf;

  /// Draws all marks.
  final MarksPainter Function(SeriesPlan plan) painter;

  /// Called for a tap on one of the places.
  final ValueChanged<int>? onPressed;

  /// How many places there are.
  int get _count => [
    chart.labels.length,
    for (final one in chart.series) one.values.length,
  ].fold(0, (most, count) => count > most ? count : most);

  /// The lowest and the highest number.
  (double, double) get _ends {
    final numbers = <double>[];
    if (isStacked) {
      for (var place = 0; place < _count; place++) {
        var up = 0.0, down = 0.0;
        for (final one in chart.series) {
          final value = one.at(place) ?? 0;
          value > 0 ? up += value : down += value;
        }
        numbers.addAll([up, down]);
      }
    } else {
      for (final one in chart.series) {
        numbers.addAll(one.all);
      }
    }
    if (numbers.isEmpty) return (0, 1);
    return (numbers.reduce(min), numbers.reduce(max));
  }

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final SeriesChart(:series, :labels, :valueFormat, :emptyText) = chart;
    final count = _count;
    final names = [
      for (var i = 0; i < count; i++)
        labels.elementAtOrNull(i) ?? words.formatDecimal(i + 1),
    ];
    String? written(StyledChartSeries series, int place) =>
        switch (series.at(place)) {
          final value? => valueFormat.format(value, words),
          null => null,
        };
    final keys = keysOf([for (final one in series) one.label]);
    final places = hasBands
        ? AxisPlaces.bands(keysOf(names))
        : AxisPlaces.points(keysOf(names));
    final placeOf = [...places.at.values];
    return SeriesColors(
      keys: keys,
      builder: (context, colors) {
        final looks = ChartLooks.of(context, chart, gridStyle: chart.gridStyle);
        Style lookAt(int index, [Set<WidgetState> states = const {}]) =>
            looks.ofSeries(
              context,
              color: colors[index],
              plain: plain(looks.base),
              kind: hasBands ? MarkKind.bar : MarkKind.line,
              own: series[index].style,
              states: states,
            );
        final own = [for (final (i, _) in series.indexed) lookAt(i)];
        final marks = [for (final look in own) markOf(look)];
        final legend = [
          for (final (i, one) in series.indexed)
            (key: keys[i], label: one.label, mark: legendOf(looks, own[i])),
        ];
        final growing = {
          for (final (i, look) in own.indexed)
            if (look.hidden != null) keys[i],
        };
        final (least, most) = _ends;

        Widget build(BuildContext context, Size size, bool hasButton) {
          final space = AxisSpace(
            looks,
            hasLabels: labels.isNotEmpty,
            hasButton: hasButton,
            hasBands: hasBands,
          );
          final ticks = space.ticksIn(size.height);
          final scale = RawLinearScale.nice(
            min: least,
            max: most,
            start: 0,
            end: 1,
            tickCount: ticks,
            includeZero: startsAtZero,
          );
          final y = isEmpty
              ? AxisTexts(
                  AxisPlaces({AxisTexts.zero: scale.map(0)}, unit: 1),
                  const {},
                )
              : AxisTexts.numbers(
                  scale,
                  words,
                  format: valueFormat,
                  count: ticks,
                );
          final around = space.around(y.texts.values, width: size.width);

          Widget drawn(
            BuildContext context, {
            int? active,
            int? pressed,
            required bool isFocused,
          }) {
            final picked = active ?? pressed;
            final states = {
              if (active != null) WidgetState.hovered,
              if (pressed == picked) WidgetState.pressed,
            };
            final now = painter(
              SeriesPlan(
                chart: chart,
                canMove: canSlide(context),
                keys: keys,
                marks: marks,
                pickedMarks: [
                  for (final (i, _) in series.indexed)
                    picked == null ? marks[i] : markOf(lookAt(i, states)),
                ],
                dot: dotLook(context, looks.base),
                pickedDot: dotLook(
                  context,
                  looks.base,
                  states: const {WidgetState.hovered},
                ),
                places: places,
                scale: scale,
                picked: picked,
              ),
            );
            return ChartAxes(
              looks: looks,
              size: size,
              space: around,
              x: AxisTexts(places, {
                if (labels.isNotEmpty)
                  for (final (i, key) in places.at.keys.indexed) key: names[i],
              }),
              y: y,
              hasLines: (false, true),
              hasZeroLine: true,
              picked: hasBands || picked == null ? null : placeOf[picked],
              isPicked: picked != null,
              marks: now,
              marksBefore: growing.isEmpty ? null : now.without(growing),
              emptyText: isEmpty ? emptyText : null,
              readout: active == null
                  ? null
                  : ReadoutText(
                      title: names[active],
                      rows: [
                        for (final (i, one) in series.indexed)
                          if (written(one, active) case final value?)
                            (
                              mark: series.length > 1
                                  ? readoutOf(looks, own[i])
                                  : null,
                              value: value,
                              name: series.length > 1 ? one.label : null,
                            ),
                      ],
                    ),
              readoutAt: active == null ? null : (placeOf[active], 1),
              // It is beside all bars of the same place.
              readoutGap: hasBands
                  ? max(12, (size.width - around.horizontal) / count / 2)
                  : 12,
              isFocused: isFocused,
            );
          }

          return ExcludeFocus(
            // There is nothing to find out.
            excluding: isEmpty,
            child: PressablePlaces(
              count: count,
              space: around,
              canPress: (place) =>
                  series.any((one) => written(one, place) != null),
              onPressed: isEmpty ? null : onPressed,
              builder: (context, pressed, onPicked) => RawChart(
                semanticLabel: chart.semanticLabel,
                semanticSummary: summaryOf(chart, isEmpty: isEmpty),
                series: [
                  for (final one in series)
                    RawChartSeries(
                      label: one.label,
                      points: [
                        for (var i = 0; i < count; i++)
                          RawChartPoint(i.toDouble(), one.at(i)),
                      ],
                    ),
                ],
                xAxis: hasBands ? RawChartXAxis.band : RawChartXAxis.linear,
                formatX: (x) => names.elementAtOrNull(x.round()) ?? '',
                valueFormat: valueFormat,
                padding: around,
                yIncludesZero: startsAtZero,
                tickCount: ticks,
                interaction: onPressed == null
                    ? RawChartInteraction.tapAndDrag
                    : RawChartInteraction.dragOnly,
                onActivePointChanged: (point) => onPicked(point?.index),
                // The marks move by themselves.
                motion: RawMotion.none,
                builder: (context, details) => drawn(
                  context,
                  active: details.active?.index,
                  pressed: pressed,
                  isFocused: details.states.contains(WidgetState.focused),
                ),
              ),
            ),
          );
        }

        return ChartFrame(
          chart: chart,
          looks: looks,
          // If there is only one, everybody knows what it is.
          legend: series.length > 1
              ? ChartLegend(looks: looks, entries: legend)
              : null,
          table: (
            names: 1,
            rows: [
              ['', for (final one in series) one.label],
              if (!isEmpty)
                for (var i = 0; i < count; i++)
                  [names[i], for (final one in series) written(one, i) ?? ''],
            ],
          ),
          builder: build,
        );
      },
    );
  }
}
