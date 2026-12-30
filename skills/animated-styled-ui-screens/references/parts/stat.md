# Stat

## `StyledStat`

An important number, for example how much a shop has sold today.

```dart
StyledStat(
  labelText: 'Sales',
  valueText: '€1,240',
  changeText: '12%',
  change: 0.12,
  isGood: true,
  detailText: 'more than yesterday',
  history: const [820, 960, 1100, 900, 1107, 1240],
)
```

If there is less space than the number needs, it gets smaller. Several of
them can be beside each other in a `Row` with `Expanded` children. With
`CrossAxisAlignment.baseline`, all numbers are at the same height, even if
one of the labels needs two lines.

**`StyledStat(…)`**

- `required String labelText`: What the number is.
- `required String valueText`: The number, for example with a unit.
- `String? changeText`: How much it has changed, without a sign. The `change` says whether this is more or less.
- `num? change`: If this is more than 0, there is an arrow up beside the `changeText`, and if it is less, there is one down. How much it is doesn't matter.
- `bool? isGood`: Whether the change is good, which gives it the `StyledThemeData.successColor`, or bad, with the `StyledThemeData.errorColor`. With null, it has the color of the other texts.
- `String? detailText`: A text after the change, for example what the number is compared with.
- `Widget? icon`: What is before the `labelText`, such as an `Icon`.
- `List<num?>? history`: The numbers of the last days or weeks, for a small line below everything else. The last one is the one of now.
- `VoidCallback? onPressed`: Called for a tap, and for the enter key or the space bar. Without it, the tile only shows something.
- `Style? style`: What the box looks like, on top of `StyledThemeData.stat`.
- `Style? labelStyle`: What the `labelText`, the `changeText` and the `detailText` look like, on top of `StyledThemeData.statLabel`.
- `Style? valueStyle`: What the `valueText` looks like, on top of `StyledThemeData.statValue`.
- `Style? historyStyle`: What the line of the `history` looks like. See `StyledSparkline.style`.
- `FocusNode? focusNode`: Lets you give the tile the focus, if it has an `onPressed`.
- `bool autofocus = false`: Whether the tile has the focus at the start.

See also [`StyledSparkline`](sparkline.md).
