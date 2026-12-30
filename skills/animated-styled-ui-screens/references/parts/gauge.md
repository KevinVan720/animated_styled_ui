# Gauge

## `StyledGauge`

Shows a number on a part of a ring, for example how fast something is.

```dart
StyledGauge(
  value: speed,
  max: 100,
  high: 80,
  labelText: 'Speed',
  valueFormat: const RawChartValueFormat(suffix: ' km/h'),
)
```

Its color says whether that is good, as with a `StyledMeter`: with `low` and
`high`, it is green between them, and yellow outside. If more is always
better, or always worse, say so with the `optimum`. Then it is red at the
other end.

The `Style.color` or the `Style.gradient` is the one of the ring, and the
width of its `Style.side` is how thick it is.

**`StyledGauge(…)`**

- `required double value`: The number, from `min` to `max`. If it is even less or more, the ring is empty or full, and the text still says how much it is. For a number like `0 / 0`, the ring is empty, and the text is a dash.
- `double min = 0`: The number at the start.
- `double max = 1`: The number at the end.
- `double? low`: Everything below this is little.
- `double? high`: Everything above this is much.
- `double? optimum`: The best number. Without one, this is the middle. If it is below `low`, little is good, and if it is above `high`, much is.
- `String? labelText`: What this is about. It is below the `value`.
- `RawChartValueFormat? valueFormat`: Writes the `value`, for example with a unit. Otherwise, it is a percentage.
- `double? size`: How wide and high it is. The line of the ring and the number in the middle have a size that fits.
- `Style? style`: What the ring looks like, on top of `StyledThemeData.gaugeTrack`. Its `Style.textStyle` is the one of the number. The fill moves to a new `value` as its `Style.motion` says.
- `Style? fillStyle`: What the ring looks like up to the `value`, on top of `StyledThemeData.gaugeFill`. With a color, it always has this one. In the red part, it is in the state `WidgetState.error`.
- `Style? labelStyle`: What the `labelText` looks like, on top of `StyledThemeData.fieldLabel`.
- `String? semanticLabel`: What a screen reader calls it, if there is no `labelText`.
- `String? semanticValue`: What a screen reader says in place of the `value`, for example "30 of 40 hours".

See also [`StyledMeter`](meter.md), [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
