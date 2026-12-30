# Bar chart

## `StyledBarChart`

Numbers as bars, to compare them with each other.

```dart
StyledBarChart(
  semanticLabel: 'Hours of this week',
  labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
  series: const [
    StyledChartSeries(label: 'Hours', values: [7.5, 8, 6, 8.5, 4]),
  ],
  valueFormat: const RawChartValueFormat(suffix: ' h'),
)
```

The `Style.color` or the `Style.gradient` of a series is the one of its
bars, and its `Style.shape` is their shape. A bar is as wide as the
`Style.width`, 24, or less if there are many of them. While somebody points
at it, it is in the state `WidgetState.hovered`.

**`StyledBarChart(…)`**

- `required List<StyledChartSeries> series`: The numbers. With more than one series, there is a legend.
- `List<String> labels = const []`: The names of the places below the chart, one for each of the numbers in a series. If there isn't enough space for all of them, some are left out.
- `required String semanticLabel`: What a screen reader calls it, such as `'Hours of this week'`. Nobody else sees this, so there should also be a title above the chart.
- `String? semanticSummary`: What a screen reader says about all of it. Without this, it says how many numbers there are, and which are the lowest and the highest one.
- `double? height`: How high it is, with the texts at its sides. The legend is above that. With `double.infinity`, it takes all the space that there is.
- `bool isStacked = false`: Whether the bars of several series are on top of each other, because they are parts of something. Otherwise, they are beside each other.
- `ValueChanged<int>? onPressed`: Called with the place of a bar if somebody taps on it, or presses the enter key at it. All bars at the same place are one button.
- `RawChartValueFormat valueFormat = const RawChartValueFormat()`: How a number is written, for example with a unit.
- `String? emptyText`: What is in the middle if there are no numbers yet.
- `bool hasTable = true`: Whether there is a small button that shows the numbers as a table. Turn it off if they are also somewhere else, because not everybody can read a chart. A pie chart has all of them in its legend.
- `Style? style`: What all of it looks like, on top of `StyledThemeData.chart`.
- `Style? gridStyle`: The lines behind the numbers, on top of `StyledThemeData.chartGrid`.
- `Style? labelStyle`: What the texts at its sides look like, on top of `StyledThemeData.chartLabel`.
- `Style? readoutStyle`: The box with the numbers of the place that somebody points at, on top of `StyledThemeData.chartReadout`.

See also [`StyledChartSeries`](chart-series.md), [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
