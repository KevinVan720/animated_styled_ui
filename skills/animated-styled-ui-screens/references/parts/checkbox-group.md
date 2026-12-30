# Checkbox group

## `StyledCheckboxGroup`

Several checkboxes that belong together.

```dart
StyledCheckboxGroup(
  labelText: 'Tell me about',
  options: const {'orders': 'Orders', 'news': 'News'},
  values: alerts,
  onChanged: (alerts) => setState(() => this.alerts = alerts),
)
```

In a form, put it in a `RawFormField`, like a `StyledSelect`.

**`StyledCheckboxGroup(…)`**

- `required Map<T, String> options`: The options, and what each one is called.
- `required Set<T> values`: The options that are checked.
- `required ValueChanged<Set<T>>? onChanged`: Called with all checked options when somebody checks or clears one. Without it, all of them are disabled.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can check or clear an option. Without it, that is always so.
- `String? selectAllLabel`: What the checkbox is called that checks or clears all the others. Without this, there is none.
- `Axis direction = Axis.vertical`: Whether the options are below each other, or beside each other in as many lines as they need.
- `String? labelText`: What the options are about. It is above them.
- `String? helperText`: What helps to choose. It is below the options.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether something has to be checked. Then the label has an asterisk, and a screen reader says it.
- `Style? checkboxStyle`: What each box looks like, on top of `StyledThemeData.checkbox`.
- `Style? markStyle`: What the mark in a box looks like, on top of `StyledThemeData.checkboxMark`.
- `Style? optionStyle`: What the text of an option looks like, on top of `StyledThemeData.checkboxLabel`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `String? semanticLabel`: What a screen reader calls the group, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the group the focus. Then its first checkbox has it.

See also [`StyledSelect`](select.md), [`RawFormField`](../raw.md#rawformfield).
