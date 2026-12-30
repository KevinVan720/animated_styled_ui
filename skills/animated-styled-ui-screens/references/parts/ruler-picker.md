# Ruler picker

## `StyledRulerPicker`

Chooses a number by sliding a scale below a mark, as on a tape measure. This
is good for a long range with small steps.

```dart
StyledRulerPicker(
  value: weight,
  onChanged: (value) => setState(() => weight = value),
  min: 30,
  max: 150,
  valueFormat: const RawChartValueFormat(suffix: ' kg'),
  semanticLabel: 'Weight',
)
```

It has numbers at its longer lines, but it doesn't write the `value` itself.
So a page usually shows that in a `Text` above it.

After a fling, it slides on for a while, and then stops at a line. A tap on
a line goes there.

It is as wide as it can be, or 240 where nothing limits it.

**`StyledRulerPicker(…)`**

- `required double value`: The number below the mark, from `min` to `max`.
- `required ValueChanged<double>? onChanged`: Called with each number that comes below the mark while somebody moves the ruler. Without it, the ruler is disabled.
- `ValueChanged<double>? onChangeStart`: Called when somebody starts to move the ruler, and when it has come to rest.
- `ValueChanged<double>? onChangeEnd`: Called when somebody starts to move the ruler, and when it has come to rest.
- `double min = 0`: The number at the start.
- `double max = 100`: The number at the end.
- `double step = 1`: How far apart the lines are, as a number.
- `int majorEvery = 10`: After how many steps there is a longer line with a number. The Page Up and Page Down keys go that far.
- `RawChartValueFormat? valueFormat`: Writes the numbers at the longer lines, and what a screen reader says.
- `Style? style`: What the box around the ruler looks like, on top of `StyledThemeData.rulerPicker`. If the `value` changes, the lines move as its `Style.motion` says. They stay with a finger that drags them.
- `Style? tickStyle`: What each line looks like, on top of `StyledThemeData.rulerTick`. The longer ones are in the state `WidgetState.selected`. The space at the sides of a line says how far away the next one is.
- `Style? labelStyle`: What the numbers look like, on top of `StyledThemeData.rulerLabel`.
- `Style? indicatorStyle`: What the mark in the middle looks like, on top of `StyledThemeData.rulerIndicator`.
- `String? semanticLabel`: What a screen reader calls it.
- `FocusNode? focusNode`: Lets you give the ruler the focus.
- `bool autofocus = false`: Whether the ruler has the focus at the start.

See also [`RawChartValueFormat`](../raw.md#rawchartvalueformat).
