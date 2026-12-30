# Select

## `StyledSelect`

A field that opens a list of options.

```dart
StyledSelect(
  labelText: 'Size',
  options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'},
  value: size,
  onChanged: (size) => setState(() => this.size = size),
)
```

In a form, put it in a `RawFormField`, like any other control. If it is
wrong, a `RawForm` goes to the `focusNode`:

```dart
RawFormField<String>(
  focusNode: sizeFocus,
  validator: (size) => size == null ? 'Please choose a size.' : null,
  builder: (field) => StyledSelect(
    focusNode: sizeFocus,
    options: sizes,
    value: field.value,
    onChanged: field.didChange,
    errorText: field.errorText,
  ),
)
```

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledSelect(…)`**

- `required Map<T, String> options`: The options, and what each one is called.
- `required T? value`: The chosen option, or null.
- `required ValueChanged<T>? onChanged`: Called when somebody chooses an option. Without it, the select is disabled.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can choose an option. Without it, that is always so.
- `Widget Function(BuildContext context, T option)? itemBuilder`: Builds what is in the row of an option, if that is more than its text. It is also in the field while this option is chosen.
- `String? labelText`: What the select is about. It is above the field.
- `String? hintText`: What is in the field while nothing is chosen.
- `String? helperText`: What helps to choose. It is below the field.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether something has to be chosen. Then the label has an asterisk, and a screen reader says it.
- `Widget? leading`: What is at the start of the field, such as an `Icon`.
- `Widget? trailing`: What is at the end of the field. Without it, this is an arrow that turns around while the list is open.
- `Style? style`: What the field looks like, on top of `StyledThemeData.select`. While its list is open, it is in the state `WidgetState.focused`.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `Style? menuStyle`: What the box around the options looks like, on top of `StyledThemeData.menu`. Its `Style.hidden` says how it opens. With a `Style.maxHeight`, a long list scrolls earlier.
- `Style? itemStyle`: What each option looks like, on top of `StyledThemeData.menuItem`. The chosen one is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls the select, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the select the focus.

See also [`RawForm`](../raw.md#rawform), [`RawFormField`](../raw.md#rawformfield).
