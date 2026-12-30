# Checkbox

## `StyledCheckbox`

A box that can be checked, with an optional label beside it.

```dart
StyledCheckbox(
  value: isPacked,
  onChanged: (isPacked) => setState(() => this.isPacked = isPacked),
  label: const Text('Toothbrush'),
  labelStyle: const Style(
    selected: Style(
      opacity: 0.5,
      textStyle: TextStyle(decoration: TextDecoration.lineThrough),
    ),
  ),
)
```

**`StyledCheckbox(…)`**

- `required bool? value`: Whether it is checked. If this is null, it has a dash instead of a check mark. That is for a checkbox that stands for several others, when only some of them are checked.
- `required ValueChanged<bool>? onChanged`: Called with the new value. After a dash, that is true. Without it, the checkbox is disabled.
- `Widget? label`: What it is about. A tap on it counts, too.
- `bool isError = false`: Whether it is wrong like that, for example if somebody has to accept something first. In a form field with an error, this is always the case.
- `Style? style`: What the box looks like, on top of `StyledThemeData.checkbox`. While it is checked, it is in the state `WidgetState.selected`, and so are the mark and the label.
- `Style? markStyle`: What the mark in the box looks like, on top of `StyledThemeData.checkboxMark`. With a `Style.shape`, it can be anything else than a check mark.
- `Style? labelStyle`: What the box around the `label` looks like, on top of `StyledThemeData.checkboxLabel`.
- `String? semanticLabel`: What a screen reader says instead of the `label`. Without a label, a checkbox needs one.
- `FocusNode? focusNode`: Lets you give the checkbox the focus.
- `bool autofocus = false`: Whether the checkbox has the focus at the start.
