import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../fonts.dart';
import '../group.dart';

/// Everything that shows numbers.
final charts = Group(
  onPage: {
    'gauge': () => StyledGauge(
      value: 72,
      max: 100,
      high: 60,
      labelText: 'Storage',
      valueFormat: const RawChartValueFormat(suffix: ' GB'),
    ),
    'gauge without a text': () => const StyledGauge(
      value: 0.1,
      low: 0.2,
      high: 0.5,
      optimum: 1,
      size: 96,
      semanticLabel: 'Battery',
    ),
    'bar chart': _changing(
      ({required isOther}) => StyledBarChart(
        semanticLabel: 'Hours of this week',
        labels: _days,
        series: [
          StyledChartSeries(
            label: 'Hours',
            values: isOther
                ? [4, 5, 9, 3, 7, 2, 0]
                : [7.5, 8, 6, 8.5, 4, 0, 1.5],
          ),
        ],
        valueFormat: _hours,
        height: 140,
      ),
    ),
    'bar chart to tap': () => StyledBarChart(
      semanticLabel: 'Hours of this week',
      labels: _days,
      series: const [
        StyledChartSeries(label: 'Hours', values: [7.5, 8, 6, 8.5, 4, 0, 1.5]),
      ],
      onPressed: (_) {},
      height: 140,
    ),
    'bar chart with several series': _changing(
      ({required isOther}) => StyledBarChart(
        semanticLabel: 'Hours of both teams',
        labels: isOther ? _days.sublist(0, 5) : _days,
        series: isOther
            ? [
                for (final StyledChartSeries(:label, :values) in _teams)
                  StyledChartSeries(label: label, values: values.sublist(0, 5)),
              ]
            : _teams,
        height: isOther ? 140 : 170,
      ),
    ),
    'stacked bar chart': _changing(
      ({required isOther}) => StyledBarChart(
        semanticLabel: 'Hours of both teams together',
        labels: _days,
        series: isOther ? _teams.sublist(0, 1) : _teams,
        isStacked: true,
        height: 170,
      ),
    ),
    'line chart': _changing(
      ({required isOther}) => StyledLineChart(
        semanticLabel: 'Visitors',
        labels: const ['January', 'February', 'March', 'April', 'May', 'June'],
        series: [
          StyledChartSeries(
            label: 'This year',
            values: isOther
                ? [90, 120, 260, 210, 180, 160]
                : [310, 420, 380, 510, 640, 600],
          ),
          if (!isOther)
            const StyledChartSeries(
              label: 'Last year',
              values: [280, 300, 340, 330, 410, 460],
            ),
        ],
        height: 170,
      ),
    ),
    'line chart with a gap': () => const StyledLineChart(
      semanticLabel: 'Temperature',
      labels: _days,
      series: [
        StyledChartSeries(label: 'Degrees', values: [3, 5, 4, null, -2, -3, 1]),
      ],
      startsAtZero: false,
      height: 170,
    ),
    'area chart': _changing(
      ({required isOther}) => StyledAreaChart(
        semanticLabel: 'Hours of the project',
        labels: const ['Week 1', 'Week 2', 'Week 3', 'Week 4', 'Week 5'],
        series: [
          StyledChartSeries(
            label: 'Hours',
            values: isOther ? [40, 32, 20, 26, 9] : [12, 30, 41, 58, 61],
          ),
          const StyledChartSeries(
            label: 'Budget',
            values: [16, 32, 48, 64, 80],
          ),
        ],
        valueFormat: _hours,
        height: 170,
      ),
    ),
    'scatter chart': _changing(
      ({required isOther}) => StyledScatterChart(
        semanticLabel: 'Estimated and real time',
        xLabelText: 'Estimated',
        yLabelText: 'Real',
        series: [
          StyledScatterSeries(
            label: 'Design',
            points: [
              const StyledChartPoint(1, 2, label: 'Logo'),
              StyledChartPoint(3, isOther ? 7 : 2.5, label: 'Icons'),
              const StyledChartPoint(9, 8, label: 'Website'),
            ],
          ),
          StyledScatterSeries(
            label: 'Code',
            points: [
              const StyledChartPoint(2, 3, label: 'Login'),
              StyledChartPoint(isOther ? 8 : 5, 4, label: 'Search'),
            ],
          ),
        ],
        valueFormat: _hours,
        height: 200,
      ),
    ),
    'chart without numbers': () => const StyledBarChart(
      semanticLabel: 'Hours of this week',
      labels: _days,
      series: [StyledChartSeries(label: 'Hours', values: [])],
      emptyText: 'No hours yet',
      height: 140,
    ),
    'pie chart': () => const StyledPieChart(
      semanticLabel: 'What the money is for',
      slices: _costs,
      height: 120,
    ),
    'donut chart': _changing(
      ({required isOther}) => StyledPieChart(
        semanticLabel: 'What the money is for',
        slices: isOther ? _costs.sublist(0, 2) : _costs,
        // The font of the tests has a $, but no €.
        centerText: isOther ? r'$1800' : r'$2000',
        centerLabelText: 'each month',
        height: 120,
      ),
    ),
    'heatmap': _changing(
      ({required isOther}) => StyledHeatmap(
        semanticLabel: 'Tasks by day and time',
        rowLabels: _days.sublist(0, isOther ? 4 : 3),
        columnLabels: const ['8 AM', '10 AM', '12 PM', '2 PM', '4 PM', '6 PM'],
        values: isOther
            ? const [
                [9, 0, 7, 2, 0, 5],
                [0, 8, 1, 6, 9, 0],
                [7, 1, 0, 9, 2, 8],
                [6, 2, 9, 1, 8, 3],
              ]
            : const [
                [1, 6, 3, 9, 4, 0],
                [2, 5, 7, 3, 1, 1],
                [3, 8, null, 5, 6, 2],
              ],
      ),
    ),
    'sparkline': _changing(
      ({required isOther}) => StyledSparkline(
        values: isOther ? [9, 7, 8, 4, 2, 3] : [3, 5, 4, 6, 9, 8],
        semanticLabel: 'More visitors',
      ),
    ),
    'filled sparkline': () =>
        const StyledSparkline(values: [3, 5, 4, 6, 9, 8], isFilled: true),
    'stat': _changing(
      ({required isOther}) => StyledStat(
        icon: const Icon(homeIcon),
        labelText: 'Sales',
        valueText: isOther ? '980 €' : '1240 €',
        changeText: isOther ? '4%' : '12%',
        change: isOther ? -4 : 12,
        isGood: !isOther,
        detailText: 'than yesterday',
        history: isOther ? null : const [820, 960, 1100, 900, 1107, 1240],
      ),
    ),
    'stat to tap': () =>
        StyledStat(labelText: 'Open tasks', valueText: '12', onPressed: () {}),
  },
  inFront: {
    'numbers of a bar chart': Opening(
      _tapIn<StyledBarChart>(0.95),
      opener: 'bar chart',
      part: 'chartReadout',
      text: '1.5 h',
    ),
    'numbers of a line chart': Opening(
      _tapIn<StyledLineChart>(0.95),
      opener: 'line chart',
      part: 'chartReadout',
      text: '460',
    ),
    'name of a point': Opening(
      _tapIn<StyledScatterChart>(0.95),
      opener: 'scatter chart',
      part: 'chartReadout',
      text: 'Website',
    ),
    'number of a cell': Opening(
      _tapIn<StyledHeatmap>(0.95),
      opener: 'heatmap',
      part: 'chartReadout',
      text: 'Tue, 6 PM',
    ),
  },
  parts: const {
    'gaugeTrack': ThemePart(
      'gauge',
      kind: PartKind.mark,
      usual: Style(width: 160, height: 160),
      least: Size(60, 60),
    ),
    'gaugeFill': ThemePart('gauge', kind: PartKind.color),
    'chart': ThemePart('bar chart', hasMargin: true),
    'chartGrid': ThemePart(
      'bar chart',
      kind: PartKind.color,
      usual: Style(height: 1),
    ),
    'chartLabel': ThemePart(
      'bar chart',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 12)),
    ),
    // See chart_marks_test.dart, because most marks aren't boxes.
    'chartMark': ThemePart(
      'bar chart with several series',
      kind: PartKind.mark,
    ),
    'chartReadout': ThemePart(
      'numbers of a bar chart',
      usual: Style(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        textStyle: TextStyle(fontSize: 13),
      ),
      texts: ['1.5 h'],
      textsIn: {
        'numbers of a line chart': ['460'],
      },
    ),
    // Its margin is around each cell. See heatmap_test.dart.
    'heatmapCell': ThemePart('heatmap', kind: PartKind.color),
    'stat': ThemePart(
      'stat to tap',
      usual: Style(padding: EdgeInsets.all(16)),
      texts: ['Open tasks', '12'],
      textsIn: {
        'stat': ['Sales', '1240 €', '12%', 'than yesterday'],
      },
      hasMargin: true,
    ),
    'statLabel': ThemePart(
      'stat',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 13)),
    ),
    'statValue': ThemePart(
      'stat',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 26)),
    ),
  },
  moves: {
    for (final name in const [
      'bar chart',
      'bar chart with several series',
      'stacked bar chart',
      'line chart',
      'area chart',
      'scatter chart',
      'donut chart',
      'heatmap',
      'sparkline',
      'stat',
    ])
      name: (_change(true), _change(false)),
  },
  size: const Size(320, 240),
);

/// Something that gets other numbers in one of [Group.moves].
Widget Function() _changing(Widget Function({required bool isOther}) build) =>
    () => Keeper(false, builder: (isOther, _) => build(isOther: isOther));

Doing _change(bool isOther) =>
    (tester) async =>
        tester.state<KeeperState<bool>>(find.byType(Keeper<bool>)).set(isOther);

/// Taps on a chart, in the middle of its height.
Doing _tapIn<T extends Widget>(double x) => (tester) {
  final finder = find.byType(T), chart = tester.getRect(finder);
  // In a language that is read from the right, it starts there.
  final isTurned =
      Directionality.of(tester.element(finder)) == TextDirection.rtl;
  return tester.tapAt(
    Offset(chart.left + (isTurned ? 1 - x : x) * chart.width, chart.center.dy),
  );
};

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _hours = RawChartValueFormat(suffix: ' h');

const _teams = [
  StyledChartSeries(label: 'Design', values: [5, 6, 3, 8, 4, 1, 0]),
  StyledChartSeries(label: 'Code', values: [8, 7, 9, 4, 6, 0, 2]),
];

const _costs = [
  StyledPieSlice(label: 'Rent', value: 1200),
  StyledPieSlice(label: 'Food', value: 600),
  StyledPieSlice(label: 'Trips', value: 200),
];
