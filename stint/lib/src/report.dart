part of '../stint_styled.dart';

/// How a week went: three numbers, and the two charts behind them.
class _Report extends StatelessWidget {
  const _Report({required this.model, required this.isWide});

  final StintController model;
  final bool isWide;

  StintWords get words => model.words;

  @override
  Widget build(BuildContext context) {
    final (:total, :change, :average, :days) = model.weekReview;
    final measured = model.measuredTasks.length;
    return _Stack(
      children: [
        StintColumns(
          minWidth: 200,
          spacing: 12,
          children: [
            StyledStat(
              labelText: words.weekTotal,
              valueText: words.duration(total),
              changeText: change == 0 ? null : words.duration(change.abs()),
              change: change,
              detailText: change == 0 ? null : words.weekBefore,
            ),
            StyledStat(
              labelText: words.averageDay,
              valueText: words.duration(average),
              detailText: words.overDays(days),
            ),
            if (measured > 0)
              StyledStat(
                labelText: words.withinEstimate,
                valueText: words.countOf(model.withinEstimate, measured),
                detailText: words.finishedTasks,
              ),
          ],
        ),
        _Halves(isWide: isWide, first: _hours(), second: _estimates()),
      ],
    );
  }

  /// When in the day the work was done.
  Widget _hours() {
    final grid = model.hoursGrid;
    return _Section(
      title: words.hoursWorked,
      child: StyledHeatmap(
        semanticLabel: words.hoursWorked,
        semanticSummary: model.hoursSpoken,
        values: grid.minutes,
        rowLabels: grid.days,
        columnLabels: grid.hours,
        min: 0,
        max: 60,
        valueFormat: words.minutesFormat,
      ),
    );
  }

  /// How long a task took, and how long somebody thought that it would.
  Widget _estimates() => _Section(
    title: words.estimateAndActual,
    child: _Stack(
      spacing: 12,
      children: [
        _Note(words.estimateAndActualHelp),
        StyledScatterChart(
          semanticLabel: words.estimateAndActual,
          semanticSummary: model.measuredTasks.isEmpty
              ? null
              : model.estimateSpoken,
          height: 240,
          series: [
            for (final project in projects)
              if (model.measuredTasks.where(
                    (task) => task.project == project.id,
                  )
                  case final tasks when tasks.isNotEmpty)
                StyledScatterSeries(
                  label: words.text(project.name),
                  points: [
                    for (final task in tasks)
                      StyledChartPoint(
                        task.estimate,
                        model.data.tracked[task.id]!,
                        label: words.text(task.title),
                      ),
                  ],
                ),
          ],
          valueFormat: RawChartValueFormat.custom(
            (minutes, _, _) => words.duration(minutes.round()),
          ),
          emptyText: words.noMeasuredTasks,
        ),
      ],
    ),
  );
}
