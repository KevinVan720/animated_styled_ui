# Dial picker

## `StyledDialPicker`

Chooses a number by turning a knob, as on a thermostat.

```dart
StyledDialPicker(
  value: temperature,
  onChanged: (value) => setState(() => temperature = value),
  min: 10,
  max: 30,
  step: 0.5,
  labelText: 'Living room',
  valueFormat: const RawChartValueFormat(suffix: ' °C'),
)
```

Somebody can press anywhere on it, or drag along the ring, also in a list.
The number stays at its end if a finger goes on through the gap at the
bottom.

The `Style.color` or the `Style.gradient` is the one of the ring, and the
width of its `Style.side` is how thick it is.

**`StyledDialPicker(…)`**

- `required double value`: The number, from `min` to `max`.
- `required ValueChanged<double>? onChanged`: Called with the new number while somebody turns the dial. Without it, the dial is disabled.
- `ValueChanged<double>? onChangeStart`: Called when somebody starts to turn the dial, and when they are done.
- `ValueChanged<double>? onChangeEnd`: Called when somebody starts to turn the dial, and when they are done.
- `double min = 0`: The number at the start.
- `double max = 100`: The number at the end.
- `double step = 1`: How far apart the numbers are that somebody can choose.
- `int majorEvery = 10`: After how many steps there is a longer line. The Page Up and Page Down keys go that far. If there isn't enough space for a line at each step, there are fewer.
- `String? labelText`: What this is about. It is below the `value`.
- `RawChartValueFormat? valueFormat`: Writes the `value`, for example with a unit.
- `double? size`: How wide and high it is. The line of the ring and the number in the middle have a size that fits.
- `Style? style`: What the ring looks like, on top of `StyledThemeData.dialTrack`. Its `Style.textStyle` is the one of the number. If the `value` changes, the thumb moves as its `Style.motion` says. It stays with a finger that drags it.
- `Style? fillStyle`: What the ring looks like up to the `value`, on top of `StyledThemeData.dialFill`.
- `Style? thumbStyle`: What the thumb looks like, on top of `StyledThemeData.dialThumb`.
- `Style? tickStyle`: What each line inside of the ring looks like, on top of `StyledThemeData.dialTick`. The longer ones are in the state `WidgetState.selected`.
- `Style? labelStyle`: What the `labelText` looks like, on top of `StyledThemeData.fieldLabel`.
- `String? semanticLabel`: What a screen reader calls it, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the dial the focus.
- `bool autofocus = false`: Whether the dial has the focus at the start.

See also [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
