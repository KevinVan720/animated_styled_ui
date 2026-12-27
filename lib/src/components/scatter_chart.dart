import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_axes.dart';
import 'package:animated_styled_ui/src/chart_frame.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_points.dart';
import 'package:animated_styled_ui/src/chart_readout.dart';
import 'package:animated_styled_ui/src/chart_table.dart';
import 'package:animated_styled_ui/src/chart_ticks.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Something with two numbers in a [StyledScatterChart].
@immutable
class StyledChartPoint {
  /// Creates a point.
  const StyledChartPoint(this.x, this.y, {this.label});

  /// How far it is from the start, and from the bottom. If one of them isn't
  /// finite, like `0 / 0`, there is no point.
  final num x, y;

  /// What it stands for, such as the name of a task. Somebody sees that when
  /// they point at it, and it is in the table. If the numbers change, it also
  /// says which point is still the same one.
  final String? label;
}

/// Some points of the same kind in a [StyledScatterChart].
@immutable
class StyledScatterSeries {
  /// Creates a series.
  const StyledScatterSeries({
    required this.label,
    required this.points,
    this.style,
  });

  /// What they are called in the legend, in the table, and for a screen
  /// reader.
  final String label;

  /// The points, in any order.
  final List<StyledChartPoint> points;

  /// What they look like, on top of [StyledThemeData.chartMark]. Without a
  /// [Style.color] and a [Style.shape], each series has the next one of
  /// [StyledThemeData.chartColors], and another shape.
  ///
  /// With a [Style.hidden], they grow when the chart appears.
  final Style? style;
}

/// Many things with two numbers each, to see whether these go together.
///
/// ```dart
/// StyledScatterChart(
///   semanticLabel: 'Estimated and real time',
///   xLabelText: 'Estimated',
///   yLabelText: 'Real',
///   series: const [
///     StyledScatterSeries(
///       label: 'Tasks',
///       points: [
///         StyledChartPoint(2, 3.5, label: 'Fix the login'),
///         StyledChartPoint(5, 4, label: 'Write the report'),
///       ],
///     ),
///   ],
///   valueFormat: const RawChartValueFormat(suffix: ' h'),
/// )
/// ```
///
/// The [Style.width] and the [Style.height] of a series, about 10, are those of
/// its points. While somebody points at one of them, it is in the state
/// [WidgetState.hovered].
class StyledScatterChart extends BaseChart {
  /// Creates a scatter chart.
  const StyledScatterChart({
    super.key,
    required this.series,
    this.xLabelText,
    this.yLabelText,
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    super.valueFormat,
    this.xValueFormat,
    super.emptyText,
    super.hasTable,
    super.style,
    this.gridStyle,
    super.labelStyle,
    super.readoutStyle,
  });

  /// The points. With more than one series, there is a legend.
  final List<StyledScatterSeries> series;

  /// What the numbers from the start to the end are. This is at the end of
  /// them.
  final String? xLabelText;

  /// What the numbers from the bottom to the top are. This is above them.
  final String? yLabelText;

  /// How the numbers from the start to the end are written, if not like the
  /// others.
  final RawChartValueFormat? xValueFormat;

  /// The lines behind the points, on top of [StyledThemeData.chartGrid].
  final Style? gridStyle;

  /// The looks of the points without a style. Nobody has to see colors to tell
  /// them apart. If somebody gives them another width, they get higher, too.
  static List<Style> _plainIn(BaseLook base) => [
    const Style(width: PointsPainter.size, shape: CircleBorder()),
    Style(width: 9, shape: base.corners(0.25, 2)),
    const Style(
      width: 12,
      shape: TriangleShapeBorder(
        point1: Alignment.topCenter,
        point2: Alignment.bottomRight,
        point3: Alignment.bottomLeft,
      ),
    ),
    const Style(width: 13, shape: PolygonShapeBorder(sides: 4)),
  ];

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final keys = keysOf([for (final one in series) one.label]);
    // The keyboard goes through them from the start to the end.
    final points = [
      for (final one in series)
        [
          for (final point in one.points)
            if (point.x.isFinite && point.y.isFinite) point,
        ]..sort((a, b) => a.x.compareTo(b.x)),
    ];
    final isEmpty = points.every((all) => all.isEmpty);
    return SeriesColors(
      keys: keys,
      builder: (context, colors) {
        final looks = ChartLooks.of(context, this, gridStyle: gridStyle);
        final plain = _plainIn(looks.base);
        final space = spaceAround(looks.base.page);
        Style lookAt(int index, [Set<WidgetState> states = const {}]) =>
            looks.ofSeries(
              context,
              color: colors[index],
              plain: plain[colors[index] % plain.length].merge(
                Style(side: space, hovered: const Style(scale: 1.4)),
              ),
              kind: MarkKind.point,
              own: series[index].style,
              states: states,
            );
        Style markOf(Style look) =>
            boxOf(look).merge(Style(height: look.height ?? look.width));
        final own = [for (final (i, _) in series.indexed) lookAt(i)];
        final legend = [
          for (final (i, one) in series.indexed)
            (
              key: keys[i],
              label: one.label,
              mark: markOf(own[i]).merge(
                Style(
                  // Here, there is nothing else behind it.
                  side: own[i].side == space
                      ? BorderSide.none
                      : thinBorderOf(own[i]),
                  shadows: const [],
                  motion: looks.base.motion,
                ),
              ),
            ),
        ];
        AxisSpace spaceOf({required bool hasButton}) => AxisSpace(
          looks,
          hasLabels: !isEmpty,
          hasButton: hasButton,
          hasTitles: (xLabelText != null, yLabelText != null),
        );
        return ChartFrame(
          chart: this,
          looks: looks,
          legend: series.length > 1
              ? ChartLegend(looks: looks, entries: legend)
              : null,
          table: _table(words, isEmpty: isEmpty),
          belowButton: spaceOf(hasButton: true).belowButton,
          builder: (context, size, hasButton) {
            final space = spaceOf(hasButton: hasButton);
            final count = space.ticksIn(size.height);
            final x = _Axis.of([
              for (final all in points)
                for (final point in all) point.x.toDouble(),
            ], count);
            final y = _Axis.of([
              for (final all in points)
                for (final point in all) point.y.toDouble(),
            ], count);
            AxisTexts textsOf(_Axis axis, RawChartValueFormat format) => isEmpty
                ? AxisTexts.none
                : AxisTexts.numbers(
                    axis.scale,
                    words,
                    format: format,
                    count: count,
                    placeOf: axis.placeOf,
                  );
            final xTexts = textsOf(x, xValueFormat ?? valueFormat);
            final yTexts = textsOf(y, valueFormat);
            final around = space.around(yTexts.texts.values, width: size.width);
            final names = _Names(this, points, words);

            Widget drawn(RawChartPointRef? picked, {required bool isFocused}) {
              final painter = PointsPainter(
                canMove: canSlide(context),
                series: [
                  for (final (i, all) in points.indexed)
                    SeriesMarks(
                      key: keys[i],
                      look: markOf(own[i]),
                      pickedLook: markOf(lookAt(i, {WidgetState.hovered})),
                      marks: [
                        for (final (j, key) in _keysOf(all).indexed)
                          (
                            key: key,
                            x: x.placeOf(all[j].x),
                            y: y.placeOf(all[j].y),
                            there: 1,
                            picked: picked == RawChartPointRef(i, j) ? 1 : 0,
                          ),
                      ],
                    ),
                ],
              );
              final growing = {
                for (final (i, look) in own.indexed)
                  if (look.hidden != null) keys[i],
              };
              final point = picked == null
                  ? null
                  : points[picked.series][picked.index];
              return ChartAxes(
                looks: looks,
                size: size,
                space: around,
                x: xTexts,
                y: yTexts,
                xTitle: xLabelText,
                yTitle: yLabelText,
                hasLines: (true, true),
                isPicked: picked != null,
                marks: painter,
                marksBefore: growing.isEmpty ? null : painter.without(growing),
                emptyText: isEmpty ? emptyText : null,
                readout: point == null
                    ? null
                    : ReadoutText(
                        mark: series.length > 1
                            ? legend[picked!.series].mark
                            : null,
                        title: point.label ?? series[picked!.series].label,
                        rows: [
                          (
                            mark: null,
                            value: names.xOf(point.x),
                            name: xLabelText,
                          ),
                          (
                            mark: null,
                            value: names.yOf(point.y),
                            name: yLabelText,
                          ),
                        ],
                      ),
                readoutAt: point == null
                    ? null
                    : (x.placeOf(point.x), y.placeOf(point.y)),
                isFocused: isFocused,
              );
            }

            return ExcludeFocus(
              excluding: isEmpty,
              child: RawChart(
                semanticLabel: semanticLabel,
                semanticSummary:
                    summaryOf(this, isEmpty: isEmpty) ??
                    (isEmpty ? null : names.summary),
                series: names.series,
                formatX: names.formatX,
                valueFormat: valueFormat,
                yIncludesZero: false,
                tickCount: count,
                padding: around,
                picking: RawChartPicking.nearest,
                motion: RawMotion.none,
                builder: (context, details) => drawn(
                  details.active,
                  isFocused: details.states.contains(WidgetState.focused),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static List<Object> _keysOf(List<StyledChartPoint> points) =>
      keysOf([for (final point in points) point.label ?? '']);

  /// All numbers, in the order in which they were given.
  TableTexts _table(RawWidgetsLocalizations words, {required bool isEmpty}) {
    String written(RawChartValueFormat format, num number) =>
        switch (known(number)) {
          final number? => format.format(number, words),
          null => '',
        };
    final hasNames = series.any(
      (one) => one.points.any((point) => point.label != null),
    );
    final hasSeries = series.length > 1;
    return (
      names: [hasNames, hasSeries].where((it) => it).length,
      rows: [
        [
          if (hasNames) '',
          if (hasSeries) '',
          xLabelText ?? 'x',
          yLabelText ?? 'y',
        ],
        if (!isEmpty)
          for (final one in series)
            for (final StyledChartPoint(:x, :y, :label) in one.points)
              [
                if (hasNames) label ?? '',
                if (hasSeries) one.label,
                written(xValueFormat ?? valueFormat, x),
                written(valueFormat, y),
              ],
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('series', series.length))
      ..add(StringProperty('xLabelText', xLabelText, defaultValue: null))
      ..add(StringProperty('yLabelText', yLabelText, defaultValue: null));
  }
}

/// Where the numbers of one direction are, from 0 to 1. This is the same as in
/// a [RawChart], so that it finds the point that is the closest one.
class _Axis {
  const _Axis._(this.scale, this._from, this._to);

  factory _Axis.of(List<double> values, int count) {
    final least = values.isEmpty ? 0.0 : values.reduce(min);
    final most = values.isEmpty ? 1.0 : values.reduce(max);
    final scale = RawLinearScale.nice(
      min: least,
      max: most,
      start: 0,
      end: 1,
      tickCount: count,
    );
    // A point at the end of the numbers isn't at the edge of the chart.
    final room = (scale.max - scale.min) * 0.05;
    return _Axis._(
      scale,
      scale.min - max(0, room - (least - scale.min)),
      scale.max + max(0, room - (scale.max - most)),
    );
  }

  final RawLinearScale scale;
  final double _from, _to;

  double placeOf(num value) =>
      _from == _to ? 0.5 : (value - _from) / (_to - _from);
}

/// What the points of a chart are called.
///
/// A [RawChart] doesn't know the name of a point, but it asks for that of each
/// `x`. So every point has a slightly different one.
class _Names {
  _Names(this._chart, List<List<StyledChartPoint>> points, this._words) {
    for (final (index, all) in points.indexed) {
      series.add(
        RawChartSeries(
          label: _chart.series[index].label,
          points: [
            for (final point in all)
              RawChartPoint(_ownPlaceOf(point), point.y.toDouble()),
          ],
        ),
      );
    }
  }

  final StyledScatterChart _chart;
  final RawWidgetsLocalizations _words;
  final _points = <double, StyledChartPoint>{};

  /// The same points for a [RawChart].
  final series = <RawChartSeries>[];

  double _ownPlaceOf(StyledChartPoint point) {
    var x = point.x.toDouble();
    while (_points.containsKey(x)) {
      x += max(x.abs(), 1) * 1e-12;
    }
    _points[x] = point;
    return x;
  }

  String xOf(num x) =>
      (_chart.xValueFormat ?? _chart.valueFormat).format(x.toDouble(), _words);

  String yOf(num y) => _chart.valueFormat.format(y.toDouble(), _words);

  String formatX(double x) => switch (_points[x]) {
    StyledChartPoint(:final x, :final label?) =>
      '$label${_words.listSeparator}${xOf(x)}',
    _ => xOf(x),
  };

  /// How many points there are, and between which numbers.
  String get summary {
    final x = [for (final point in _points.values) point.x];
    final y = [for (final point in _points.values) point.y];
    return [
      _words.chartSeriesCountLabel(series.length),
      _words.chartPointCountLabel(x.length),
      _words.chartRangeLabel(xOf(x.reduce(min)), xOf(x.reduce(max))),
      _words.chartExtremesLabel(yOf(y.reduce(min)), yOf(y.reduce(max))),
    ].join(_words.listSeparator);
  }
}
