# Field

## `StyledField`

A label above a control, and a help or an error below it.

A `StyledTextField` and a `StyledSelect` already have one. With this, any
other control gets the same, also in a `RawForm` or a `Form`:

```dart
RawFormField<bool>(
  initialValue: false,
  validator: (value) => value! ? null : 'Please accept the terms.',
  builder: (field) => StyledField(
    errorText: field.errorText,
    child: StyledCheckbox(
      value: field.value,
      onChanged: field.didChange,
      label: const Text('I accept the terms'),
    ),
  ),
)
```

With a `focusNode` for the form field and the checkbox, a `RawForm` also
gives the checkbox the focus if it is wrong.

A screen reader says the texts together with the control. If there is an
`errorText`, the control is in the state `WidgetState.error`.

**`StyledField(…)`**

- `String? labelText`: What the control is about.
- `String? helperText`: What helps to fill it in. It is below the control.
- `String? errorText`: What is wrong with it. Then this replaces the `helperText`.
- `bool required = false`: Whether it has to be filled in. Then the label has an asterisk, and a screen reader says it.
- `bool enabled = true`: Whether the control can be used.
- `FocusNode? focusNode`: The focus of the control, which gets it after a tap on the label.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`. It has the same states as the control.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `String? semanticLabel`: What a screen reader calls the control, if there is no `labelText`.
- `required Widget child`: The control.

See also [`StyledTextField`](text-field.md), [`StyledSelect`](select.md), [`StyledCheckbox`](checkbox.md), [`RawForm`](../raw.md#rawform), [`RawFormField`](../raw.md#rawformfield).
