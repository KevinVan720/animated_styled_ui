# Pie chart

## `StyledPieChart`

The parts of something, as slices of a circle.

```dart
StyledPieChart(
  semanticLabel: 'What the money is for',
  slices: const [
    StyledPieSlice(label: 'Rent', value: 1200),
    StyledPieSlice(label: 'Food', value: 600),
    StyledPieSlice(label: 'Trips', value: 200),
  ],
  centerText: '2,000 €',
  centerLabelText: 'each month',
  valueFormat: const RawChartValueFormat(suffix: ' €'),
)
```

This is best for a few parts. If there are more than five, or if somebody
has to compare them, a bar chart is easier to read. The names and numbers of
all slices are beside the circle, or below it if there isn't enough space.

The `height` is the one of the circle. While somebody points at a slice, it
is in the state `WidgetState.hovered`, and its name and its numbers stand
out from the others.

**`StyledPieChart(…)`**

- `required List<StyledPieSlice> slices`: The parts. The first one starts at the top.
- `String? centerText`: A large text in the middle, usually the sum of all parts.
- `String? centerLabelText`: What the `centerText` is, below it.
- `double? holeFraction`: How large the hole in the middle is, compared with the whole circle: 0 is none, and 0.8 leaves a thin ring. Without this, there is a hole if there is a text for it.
- `required String semanticLabel`: What a screen reader calls it, such as `'Hours of this week'`. Nobody else sees this, so there should also be a title above the chart.
- `String? semanticSummary`: What a screen reader says about all of it. Without this, it says how many numbers there are, and which are the lowest and the highest one.
- `double? height`: How high it is, with the texts at its sides. The legend is above that. With `double.infinity`, it takes all the space that there is.
- `RawChartValueFormat valueFormat = const RawChartValueFormat()`: How a number is written, for example with a unit.
- `String? emptyText`: What is in the middle if there are no numbers yet.
- `Style? style`: What all of it looks like, on top of `StyledThemeData.chart`.
- `Style? centerStyle`: What the `centerText` looks like, on top of `StyledThemeData.statValue`.
- `Style? labelStyle`: What the texts at its sides look like, on top of `StyledThemeData.chartLabel`.

## `StyledPieSlice`

A part of a `StyledPieChart`.

**`StyledPieSlice(…)`**

- `required String label`: What it is called. If the numbers change, this says which slice is still the same one. Then it also keeps its color.
- `required num value`: How much it is. If this isn't more than zero, there is no slice. If it isn't finite, like `0 / 0`, there is no number for it, either.
- `Style? style`: What it looks like, on top of `StyledThemeData.chartMark`. Its `Style.color` or its `Style.gradient` is enough. Without one, it has the next one of `StyledThemeData.chartColors`. With a `Style.hidden`, it grows when the chart appears.

See also [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
