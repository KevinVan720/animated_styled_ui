import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../section.dart';

import 'demo.dart';

const _hours = RawChartValueFormat(suffix: ' h');

final chartDemos = <Demo>[
  Demo(
    'Bar chart',
    'To compare a few numbers with each other.',
    (context) => Kept(
      'This week',
      builder: (week, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          StyledBarChart(
            semanticLabel: 'Hours of ${week.toLowerCase()}',
            labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
            series: [
              StyledChartSeries(
                label: 'Hours',
                values: week == 'This week'
                    ? const [7.5, 8, 6, 8.5, 4, 0, 1]
                    : const [8, 7, 9, 5.5, 6, 2, 0],
              ),
            ],
            valueFormat: _hours,
            height: 160,
          ),
          StyledSegmentedButton(
            options: {
              for (final one in ['Last week', 'This week']) one: Text(one),
            },
            value: week,
            onChanged: onChanged,
            semanticLabel: 'Week',
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Line chart',
    'How numbers change over time.',
    (context) => Kept(
      true,
      builder: (compares, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          StyledLineChart(
            semanticLabel: 'Visitors by month',
            labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
            series: [
              const StyledChartSeries(
                label: 'This year',
                values: [310, 420, 380, 510, 640, 600],
              ),
              if (compares)
                const StyledChartSeries(
                  label: 'Last year',
                  values: [280, 300, 340, 330, 410, 460],
                ),
            ],
          ),
          StyledCheckbox(
            value: compares,
            onChanged: onChanged,
            label: const Text('Compare with last year'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Area chart',
    'How much of something there is, for example of a budget.',
    (context) => const StyledAreaChart(
      semanticLabel: 'Hours of the project',
      labels: ['Week 1', 'Week 2', 'Week 3', 'Week 4', 'Week 5', 'Week 6'],
      series: [
        StyledChartSeries(label: 'Hours', values: [12, 30, 41, 58, 71, 74]),
        StyledChartSeries(label: 'Budget', values: [15, 30, 45, 60, 75, 90]),
      ],
      valueFormat: _hours,
    ),
  ),
  Demo(
    'Scatter chart',
    'Whether two numbers go together.',
    (context) => const StyledScatterChart(
      semanticLabel: 'Estimated and real time of the tasks',
      xLabelText: 'Estimated',
      yLabelText: 'Real',
      series: [
        StyledScatterSeries(
          label: 'Design',
          points: [
            StyledChartPoint(1, 1.5, label: 'New icons'),
            StyledChartPoint(2, 2, label: 'Poster'),
            StyledChartPoint(3, 5, label: 'Start page'),
            StyledChartPoint(5, 5.5, label: 'Dark colors'),
            StyledChartPoint(8, 7, label: 'Settings'),
          ],
        ),
        StyledScatterSeries(
          label: 'Code',
          points: [
            StyledChartPoint(1.5, 3, label: 'Fix the login'),
            StyledChartPoint(3, 3.5, label: 'Search'),
            StyledChartPoint(4, 7, label: 'Printing'),
            StyledChartPoint(6, 6, label: 'Sync'),
            StyledChartPoint(7, 10, label: 'Calendar'),
          ],
        ),
      ],
      valueFormat: _hours,
    ),
  ),
  Demo(
    'Pie chart',
    'The parts of something, if there are only a few of them.',
    (context) => const StyledPieChart(
      semanticLabel: 'What the money is for',
      slices: [
        StyledPieSlice(label: 'Rent', value: 1200),
        StyledPieSlice(label: 'Food', value: 480),
        StyledPieSlice(label: 'Trips', value: 320),
        StyledPieSlice(label: 'Books', value: 100),
      ],
      centerText: '2,100 €',
      centerLabelText: 'each month',
      valueFormat: RawChartValueFormat(suffix: ' €'),
    ),
  ),
  Demo(
    'Heatmap',
    'Where most of many numbers are.',
    (context) => const StyledHeatmap(
      semanticLabel: 'Tasks by day and time',
      rowLabels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
      columnLabels: ['8 AM', '10 AM', '12 PM', '2 PM', '4 PM', '6 PM', '8 PM'],
      values: [
        [2, 6, 3, 5, 7, 1, 0],
        [1, 7, 4, 6, 8, 2, 0],
        [3, 5, 2, 4, 5, 3, 1],
        [2, 9, 4, 7, 6, 1, 0],
        [1, 5, 2, 3, 1, 0, null],
      ],
    ),
  ),
  Demo(
    'Sparkline',
    'How a number has changed, in very little space.',
    (context) => Column(
      spacing: 12,
      children: [
        for (final (city, now, week) in const [
          ('Lisbon', '24°', [19, 21, 20, 22, 23, 24]),
          ('Oslo', '8°', [12, 11, 13, 10, 7, 8]),
        ])
          Row(
            spacing: 16,
            children: [
              Expanded(child: Text(city)),
              StyledSparkline(values: week),
              SizedBox(width: 48, child: Text(now, textAlign: TextAlign.end)),
            ],
          ),
      ],
    ),
  ),
  Demo(
    'Stat',
    'An important number, and whether it is good.',
    (context) => Kept(
      true,
      builder: (isMay, onChanged) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Expanded(
              child: StyledStat(
                labelText: isMay ? 'Sales in May' : 'Sales in April',
                valueText: isMay ? '€12,400' : '€11,070',
                changeText: isMay ? '12%' : '3%',
                change: isMay ? 12 : -3,
                isGood: isMay,
                history: [9, 10.5, 9.8, 11.4, 11.07, if (isMay) 12.4],
                onPressed: () => onChanged(!isMay),
              ),
            ),
            const Expanded(
              child: StyledStat(
                labelText: 'Open orders',
                valueText: '17',
                detailText: 'Four of them are for tomorrow.',
              ),
            ),
          ],
        ),
      ),
    ),
  ),
  Demo(
    'Gauge',
    'One number, and whether it is good.',
    (context) => Kept(
      48.0,
      builder: (speed, onChanged) => Items([
        StyledGauge(
          value: speed,
          max: 160,
          low: 100,
          high: 130,
          optimum: 0,
          labelText: 'Speed',
          valueFormat: const RawChartValueFormat(suffix: ' km/h'),
        ),
        StyledButton.secondary(
          onPressed: () => onChanged(speed > 130 ? 48 : speed + 34),
          child: const Text('Faster'),
        ),
      ]),
    ),
  ),
];
