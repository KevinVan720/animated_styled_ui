# Chart series

## `StyledChartSeries`

One line, one area, or the bars of one color in a chart.

**`StyledChartSeries(…)`**

- `required String label`: What it is called in the legend, in the table, and for a screen reader. If the numbers change, this says which series is still the same one. Then it also keeps its color.
- `required List<num?> values`: Its numbers from the start to the end. Where there is none, this is null. One like `0 / 0`, which isn't finite, is also missing.
- `Style? style`: What it looks like, on top of `StyledThemeData.chartMark`. Its `Style.color` is enough. Without one, it has the next one of `StyledThemeData.chartColors`. With a `Style.hidden`, it grows when the chart appears.
