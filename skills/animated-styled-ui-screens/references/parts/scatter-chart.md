# Scatter chart

## `StyledScatterChart`

Many things with two numbers each, to see whether these go together.

```dart
StyledScatterChart(
  semanticLabel: 'Estimated and real time',
  xLabelText: 'Estimated',
  yLabelText: 'Real',
  series: const [
    StyledScatterSeries(
      label: 'Tasks',
      points: [
        StyledChartPoint(2, 3.5, label: 'Fix the login'),
        StyledChartPoint(5, 4, label: 'Write the report'),
      ],
    ),
  ],
  valueFormat: const RawChartValueFormat(suffix: ' h'),
)
```

The `Style.width` and the `Style.height` of a series, about 10, are those of
its points. While somebody points at one of them, it is in the state
`WidgetState.hovered`.

**`StyledScatterChart(…)`**

- `required List<StyledScatterSeries> series`: The points. With more than one series, there is a legend.
- `String? xLabelText`: What the numbers from the start to the end are. This is at the end of them.
- `String? yLabelText`: What the numbers from the bottom to the top are. This is above them.
- `required String semanticLabel`: What a screen reader calls it, such as `'Hours of this week'`. Nobody else sees this, so there should also be a title above the chart.
- `String? semanticSummary`: What a screen reader says about all of it. Without this, it says how many numbers there are, and which are the lowest and the highest one.
- `double? height`: How high it is, with the texts at its sides. The legend is above that. With `double.infinity`, it takes all the space that there is.
- `RawChartValueFormat valueFormat = const RawChartValueFormat()`: How a number is written, for example with a unit.
- `RawChartValueFormat? xValueFormat`: How the numbers from the start to the end are written, if not like the others.
- `String? emptyText`: What is in the middle if there are no numbers yet.
- `bool hasTable = true`: Whether there is a small button that shows the numbers as a table. Turn it off if they are also somewhere else, because not everybody can read a chart. A pie chart has all of them in its legend.
- `Style? style`: What all of it looks like, on top of `StyledThemeData.chart`.
- `Style? gridStyle`: The lines behind the points, on top of `StyledThemeData.chartGrid`.
- `Style? labelStyle`: What the texts at its sides look like, on top of `StyledThemeData.chartLabel`.
- `Style? readoutStyle`: The box with the numbers of the place that somebody points at, on top of `StyledThemeData.chartReadout`.

## `StyledChartPoint`

Something with two numbers in a `StyledScatterChart`.

**`StyledChartPoint(…)`**

- `num x`: How far it is from the start, and from the bottom. If one of them isn't finite, like `0 / 0`, there is no point.
- `num y`: How far it is from the start, and from the bottom. If one of them isn't finite, like `0 / 0`, there is no point.
- `String? label`: What it stands for, such as the name of a task. Somebody sees that when they point at it, and it is in the table. If the numbers change, it also says which point is still the same one.

## `StyledScatterSeries`

Some points of the same kind in a `StyledScatterChart`.

**`StyledScatterSeries(…)`**

- `required String label`: What they are called in the legend, in the table, and for a screen reader.
- `required List<StyledChartPoint> points`: The points, in any order.
- `Style? style`: What they look like, on top of `StyledThemeData.chartMark`. Without a `Style.color` and a `Style.shape`, each series has the next one of `StyledThemeData.chartColors`, and another shape. With a `Style.hidden`, they grow when the chart appears.

See also [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
