# Password field

## `StyledPasswordField`

A field for a password, with a button that shows it.

```dart
StyledPasswordField(
  labelText: 'Password',
  helperText: 'At least 12 characters.',
  isNew: true,
  validator: (password) =>
      password!.length < 12 ? 'This is too short.' : null,
  onSaved: (password) => this.password = password,
)
```

It is a `StyledTextField`, also in a form, and it has the same style in a
theme.

**`StyledPasswordField(…)`**

- `TextEditingController? controller`: Lets you read and change the password. Without one, the field has its own.
- `FocusNode? focusNode`: Lets you give the field the focus.
- `String? labelText`: What the field is about. It is above the field.
- `String? hintText`: What is in the field while it is empty.
- `String? helperText`: What helps to fill it in, such as what a password needs. It is below the field.
- `String? errorText`: What is wrong. This also wins against the `validator`.
- `bool required = false`: Whether it has to be filled in. Then the label has an asterisk, and a screen reader says it. The `validator` still has to check it.
- `bool isNew = false`: Whether somebody chooses a new password here. Then the device suggests one and saves it. Otherwise, it fills in the one that it knows.
- `Widget? leading`: What is in the box before the password, such as an `Icon`.
- `bool enabled = true`: Whether the field can be used.
- `bool readOnly = false`: Whether the password can be shown and copied, but not changed.
- `bool autofocus = false`: Whether the field has the focus at the start.
- `TextInputAction? textInputAction`: Which key a phone shows in place of the enter key.
- `ValueChanged<String>? onChanged`: Called with the password each time that somebody has changed it.
- `VoidCallback? onEditingComplete`: Called for the enter key, before `onSubmitted`. Without this, the keyboard of a phone closes then, or the next field gets the focus.
- `ValueChanged<String>? onSubmitted`: Called with the password for the enter key.
- `FormFieldSetter<String>? onSaved`: Called with the password when the form is saved.
- `FormFieldValidator<String>? validator`: Finds out what is wrong with the password, or returns null.
- `AutovalidateMode? autovalidateMode`: When the `validator` is called. Otherwise, the form decides that.
- `Style? style`: What the box around the password looks like, on top of `StyledThemeData.textField`.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `Style? buttonStyle`: What the button that shows the password looks like, on top of `StyledThemeData.innerButton`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.

See also [`StyledTextField`](text-field.md).
