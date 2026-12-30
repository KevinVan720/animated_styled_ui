# Meter

## `StyledMeter`

Shows how much of something is in use.

```dart
StyledMeter(
  value: used,
  max: 100,
  high: 85,
  labelText: 'Storage',
  valueFormat: const RawChartValueFormat(suffix: ' of 100 GB'),
)
```

Its color says whether that is good, if it knows `low` or `high`. With both,
it is green between them, and yellow outside.

If more is always better, or always worse, say so with the `optimum`. For
example, with a `low` of 60, a `high` of 85 and an `optimum` of 0, it is
green up to 60, then yellow, and red from 85 on. With only one limit, there
is no red part.

It is as wide as it can be. With `Style.width`, you can limit that.

For something with several parts, there is a `StyledMeter.parts`.

**`StyledMeter(…)`**

- `required double value`: How much it is, from `min` to `max`. If it is even less or more, the bar is empty or full, and the text still says how much it is. For a number like `0 / 0`, the bar is empty, and the text is a dash.
- `double min = 0`: The number at the start.
- `double max = 1`: The number at the end.
- `double? low`: Everything below this is little.
- `double? high`: Everything above this is much.
- `double? optimum`: The best number. Without one, this is the middle. If it is below `low`, little is good, and if it is above `high`, much is.
- `String? labelText`: What this is about. It is above the bar, together with the `value`.
- `RawChartValueFormat? valueFormat`: Writes the `value`, for example with a unit. Otherwise, it is a percentage. With several `parts`, this writes each of their numbers.
- `Style? style`: What the track looks like, on top of `StyledThemeData.meter`. The fill moves to a new `value` as the `Style.motion` of the track says.
- `Style? fillStyle`: What the track looks like up to the `value`, on top of `StyledThemeData.meterFill`. With a color, it always has this one. In the red part, it is in the state `WidgetState.error`. With several `parts`, this is what each of them looks like. But its color is up to the part. It is in the state `WidgetState.hovered` while somebody points at it.
- `Style? labelStyle`: What the two texts look like, on top of `StyledThemeData.fieldLabel`. The names below several `parts` have this on top of `StyledThemeData.chartLabel`.
- `String? semanticLabel`: What a screen reader calls it, if there is no `labelText`.
- `String? semanticValue`: What a screen reader says in place of the `value`, for example "30 of 40 hours".

**`StyledMeter.parts(…)`**: Creates a meter for something with several `parts`. Each one has its own
color.

```dart
StyledMeter.parts(
  const [
    RawMeterPart('Photos', 84),
    RawMeterPart('Videos', 61),
    RawMeterPart('Music', 20),
  ],
  total: 256,
  labelText: 'Storage',
  valueText: '165 of 256 GB',
  freeLabel: 'Free',
  valueFormat: const RawChartValueFormat(suffix: ' GB'),
)
```

The names of the parts are below the bar. If somebody points at a part or
at its name, or goes to it with the arrow keys, all others fade.

If the numbers change, the labels say which part is still the same one.
Then it also keeps its color.

- `List<RawMeterPart> parts`: The parts of a `StyledMeter.parts`, from the start of the bar. Without a `RawMeterPart.color`, a part has the next one of `StyledThemeData.chartColors`.
- `double? total`: How much all of the bar is. Without this, or if it is less than all `parts` together, there is nothing left after them.
- `String? freeLabel`: What the rest of the `total` is called, such as "Free". Then this is another part that somebody can point at.
- `bool legend = true`: Whether the names and numbers of all `parts` are below the bar. Without them, the first line is about the part that somebody points at.
- `ValueChanged<int?>? onActivePartChanged`: Called with the place of the part that somebody points at, or with null if nobody does any more. What is left of the `total` is behind the last one.
- `String? valueText`: The text at the end of the first line, such as "165 of 256 GB". Without this, it is the sum of all `parts`. If an app has its own text for that, this can be empty. Without a `labelText` and a `legend`, there is only the bar then.
- `labelText`, `valueFormat`, `style`, `fillStyle`, `labelStyle`, `semanticLabel`: as in `StyledMeter`

See also [`RawChartValueFormat`](../raw.md#rawchartvalueformat), [`RawMeterPart`](../raw.md#rawmeterpart).
