# Heatmap

## `StyledHeatmap`

Numbers in rows and columns as colors, to show where most of them are.

```dart
StyledHeatmap(
  semanticLabel: 'Tasks by day and time',
  rowLabels: const ['Mon', 'Tue', 'Wed'],
  columnLabels: const ['9 AM', '12 PM', '3 PM', '6 PM'],
  values: const [
    [4, 6, 3, 0],
    [2, 5, 7, 1],
    [3, null, 4, 2],
  ],
)
```

Its cells are squares, or a little lower than wide if there are only a few
columns. While somebody points at one of them, it is in the state
`WidgetState.hovered`.

**`StyledHeatmap(…)`**

- `required List<List<num?>> values`: The numbers of each row, from the top. Where there is none, this is null, and there is no cell. One like `0 / 0`, which isn't finite, is also missing.
- `List<String> rowLabels = const []`: The names of the rows and of the columns. If there isn't enough space for all of them, some are left out.
- `List<String> columnLabels = const []`: The names of the rows and of the columns. If there isn't enough space for all of them, some are left out.
- `num? min`: The number with the lightest color, and everything below it. Without this, it is the lowest one.
- `num? max`: The number with the strongest color, and everything above it. Without this, it is the highest one.
- `required String semanticLabel`: What a screen reader calls it, such as `'Hours of this week'`. Nobody else sees this, so there should also be a title above the chart.
- `String? semanticSummary`: What a screen reader says about all of it. Without this, it says how many numbers there are, and which are the lowest and the highest one.
- `double? height`: How high it is, with the texts at its sides. The legend is above that. With `double.infinity`, it takes all the space that there is.
- `RawChartValueFormat valueFormat = const RawChartValueFormat()`: How a number is written, for example with a unit.
- `String? emptyText`: What is in the middle if there are no numbers yet.
- `bool hasTable = true`: Whether there is a small button that shows the numbers as a table. Turn it off if they are also somewhere else, because not everybody can read a chart. A pie chart has all of them in its legend.
- `Style? style`: What all of it looks like, on top of `StyledThemeData.chart`.
- `Style? cellStyle`: What the cells look like, on top of `StyledThemeData.heatmapCell`. The color is the one of the highest number, and lower ones are closer to the color of the page. Without one, it is the first one of `StyledThemeData.chartColors`. With a gradient, they go through its colors.
- `Style? labelStyle`: What the texts at its sides look like, on top of `StyledThemeData.chartLabel`.
- `Style? readoutStyle`: The box with the numbers of the place that somebody points at, on top of `StyledThemeData.chartReadout`.

See also [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
