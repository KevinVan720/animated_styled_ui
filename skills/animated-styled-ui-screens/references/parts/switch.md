# Switch

## `StyledSwitch`

Something that is on or off, with an optional label beside it.

With a `label`, it is a row for a list of settings: the label is at the
start, and the switch at the end.

```dart
StyledSwitch(
  value: isDark,
  onChanged: (isDark) => setState(() => this.isDark = isDark),
  label: const Text('Dark mode'),
  style: const Style(selected: Style(color: Color(0xFF16A34A))),
)
```

**`StyledSwitch(…)`**

- `required bool value`: Whether it is on.
- `required ValueChanged<bool>? onChanged`: Called with the new value, after a tap or after somebody has moved the thumb to the other side. Without it, the switch is disabled.
- `Widget? label`: What it is about. A tap on it counts, too.
- `Style? style`: What the track looks like, on top of `StyledThemeData.switchTrack`. While the switch is on, it is in the state `WidgetState.selected`, and so are the thumb and the label. The thumb moves inside its `Style.padding`, as its `Style.motion` says.
- `Style? thumbStyle`: What the thumb looks like, on top of `StyledThemeData.switchThumb`.
- `Style? labelStyle`: What the box around the `label` looks like, on top of `StyledThemeData.switchLabel`.
- `String? semanticLabel`: What a screen reader says instead of the `label`. Without a label, a switch needs one.
- `FocusNode? focusNode`: Lets you give the switch the focus.
- `bool autofocus = false`: Whether the switch has the focus at the start.
