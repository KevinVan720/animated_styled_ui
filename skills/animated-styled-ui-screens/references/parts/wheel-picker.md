# Wheel picker

## `StyledWheelPicker`

Chooses one of some options by turning a wheel. This is good for options
that have an order, such as the days of a week.

```dart
StyledWheelPicker(
  options: const {1: 'Monday', 2: 'Tuesday', 3: 'Wednesday'},
  value: day,
  onChanged: (day) => setState(() => this.day = day),
  semanticLabel: 'Day',
)
```

Somebody can drag it, tap on an option, or type its first letters.

It is as wide as it can be, or 240 where nothing limits it. With
`Style.width`, you can change that.

**`StyledWheelPicker(…)`**

- `required Map<T, String> options`: The options, and what each one is called.
- `required T value`: The option in the middle.
- `required ValueChanged<T>? onChanged`: Called with each option that gets to the middle while somebody turns the wheel. Without it, the wheel is disabled.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can choose an option. Without it, that is always so. The wheel never stops at one that they can't choose.
- `bool isLooping = false`: Whether the first option comes after the last one again, such as for the hours of a day.
- `int visibleCount = 5`: How many options there are to see.
- `Style? style`: What the box around the wheel looks like, on top of `StyledThemeData.wheelPicker`. If the `value` changes, the wheel turns as its `Style.motion` says. It stays with a finger that turns it.
- `Style? itemStyle`: What each option looks like, on top of `StyledThemeData.wheelItem`. The one in the middle is in the state `WidgetState.selected`.
- `Style? indicatorStyle`: What is behind the option in the middle, on top of `StyledThemeData.wheelIndicator`.
- `String? semanticLabel`: What a screen reader calls the wheel.
- `FocusNode? focusNode`: Lets you give the wheel the focus.
- `bool autofocus = false`: Whether the wheel has the focus at the start.
