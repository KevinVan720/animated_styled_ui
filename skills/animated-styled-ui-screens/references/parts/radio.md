# Radio

## `StyledRadio`

One choice of a `StyledRadioGroup`, or of Flutter's own `RadioGroup`.

**`StyledRadio(…)`**

- `required T value`: What the group gets if somebody chooses it.
- `bool enabled = true`: Whether it can be chosen.
- `Widget? label`: What it is about. A tap on it counts, too.
- `Style? style`: What the circle looks like, on top of `StyledThemeData.radio`. If it is the chosen one, it is in the state `WidgetState.selected`, and so are the mark and the label.
- `Style? markStyle`: What the dot in the circle looks like, on top of `StyledThemeData.radioMark`.
- `Style? labelStyle`: What the box around the `label` looks like, on top of `StyledThemeData.radioLabel`.
- `String? semanticLabel`: What a screen reader says instead of the `label`. Without a label, a radio needs one.
- `FocusNode? focusNode`: Lets you give the radio the focus.
- `bool autofocus = false`: Whether the radio has the focus at the start.

## `StyledRadioGroup`

Several options of which only one can be chosen.

```dart
StyledRadioGroup(
  labelText: 'Size',
  options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'},
  value: size,
  onChanged: (size) => setState(() => this.size = size),
)
```

The arrow keys move from one to the next. In a form, put it in a
`RawFormField`, like a `StyledSelect`.

**`StyledRadioGroup(…)`**

- `required Map<T, String> options`: The options, and what each one is called.
- `required T? value`: The chosen option, or null.
- `required ValueChanged<T>? onChanged`: Called when somebody chooses another one. Without it, all of them are disabled.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can choose an option. Without it, that is always so.
- `Axis direction = Axis.vertical`: Whether the options are below each other, or beside each other in as many lines as they need.
- `String? labelText`: What the options are about. It is above them.
- `String? helperText`: What helps to choose. It is below the options.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether one of them has to be chosen. Then the label has an asterisk, and a screen reader says it.
- `Style? radioStyle`: What each circle looks like, on top of `StyledThemeData.radio`.
- `Style? markStyle`: What the dot in a circle looks like, on top of `StyledThemeData.radioMark`.
- `Style? optionStyle`: What the text of an option looks like, on top of `StyledThemeData.radioLabel`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `String? semanticLabel`: What a screen reader calls the group, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the group the focus. Then the chosen option has it, or the first one.

**`StyledRadioGroup.custom(…)`**: Creates a group with `StyledRadio`s of your own. All of them only have to
be somewhere in the `child`.

```dart
StyledRadioGroup.custom(
  value: color,
  onChanged: (color) => setState(() => this.color = color),
  semanticLabel: 'Color',
  child: Row(
    children: [
      for (final MapEntry(key: name, value: color) in colors.entries)
        StyledRadio(
          value: color,
          semanticLabel: name,
          style: Style(color: color, side: BorderSide.none),
        ),
    ],
  ),
)
```

- `required Widget child`: Where the `StyledRadio`s of a `StyledRadioGroup.custom` are.
- `value`, `onChanged`, `semanticLabel`: as in `StyledRadioGroup`

See also [`StyledSelect`](select.md), [`RawFormField`](../raw.md#rawformfield).
