part of '../stint_styled.dart';

/// The open tasks and the hours of this week, and a bar for each day.
class _WeekSummary extends StatelessWidget {
  const _WeekSummary({
    required this.model,
    required this.isNarrow,
    required this.fillsHeight,
    required this.onTasksPressed,
    required this.onHoursPressed,
  });

  final StintController model;

  /// Whether both numbers don't fit beside each other.
  final bool isNarrow;

  /// Whether the bars take the height that is left.
  final bool fillsHeight;

  final VoidCallback onTasksPressed, onHoursPressed;

  @override
  Widget build(BuildContext context) {
    final words = model.words;
    final monday = mondayOf(studyToday);
    final tiles = [
      StyledStat(
        key: const ValueKey('today-stat-tasks'),
        labelText: words.openTasks,
        valueText: words.number(model.openTasks.length),
        onPressed: onTasksPressed,
      ),
      StyledStat(
        key: const ValueKey('today-stat-hours'),
        labelText: words.hoursThisWeek,
        valueText: words.duration(model.totalMinutes(monday)),
        onPressed: onHoursPressed,
      ),
    ];
    final chart = StyledCard(
      key: const ValueKey('today-chart'),
      child: StyledBarChart(
        semanticLabel: words.hoursThisWeek,
        height: fillsHeight ? double.infinity : 120,
        labels: [
          for (var day = 0; day < 7; day++)
            words.weekdayShort(addDays(monday, day)),
        ],
        series: [
          StyledChartSeries(
            label: words.hoursThisWeek,
            values: [
              for (final minutes in model.dailyMinutes(monday)) minutes / 60,
            ],
          ),
        ],
        valueFormat: words.hoursFormat,
        emptyText: words.noEntries,
      ),
    );
    return _Stack(
      spacing: 12,
      children: [
        if (isNarrow)
          ...tiles
        else
          // Both are as high as the higher one.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
          ),
        if (fillsHeight)
          // As high as the plan beside it, but at least this high.
          Expanded(child: SizedBox(height: 150, child: chart))
        else
          chart,
      ],
    );
  }
}
