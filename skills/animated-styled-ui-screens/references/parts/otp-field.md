# Otp field

## `StyledOtpField`

A field for a code from a message or from another app, with a box for each
digit.

```dart
StyledOtpField(
  labelText: 'Code',
  helperText: 'We have sent it to your phone.',
  autofocus: true,
  onCompleted: checkCode,
)
```

All boxes are one field. So a phone can fill in the code from a message, and
somebody can paste it. A whole code takes the place of what is there. The
digits go from left to right in every language.

In a `RawForm` or in Flutter's `Form`, it is a `FormField`, like a
`StyledTextField`.

**`StyledOtpField(…)`**

- `int length = 6`: How many digits the code has.
- `TextEditingController? controller`: Lets you read and change the code. Without one, the field has its own.
- `FocusNode? focusNode`: Lets you give the field the focus.
- `String? labelText`: What the code is for. It is above the boxes.
- `String? helperText`: What helps to fill it in. It is below the boxes.
- `String? errorText`: What is wrong. This also wins against the `validator`.
- `bool required = false`: Whether it has to be filled in. Then the label has an asterisk, and a screen reader says it. The `validator` still has to check it.
- `bool enabled = true`: Whether the field can be used.
- `bool obscureText = false`: Whether there are dots in place of the digits, as for the PIN of a card.
- `bool autofocus = false`: Whether the field has the focus at the start.
- `ValueChanged<String>? onChanged`: Called each time that there is something else in the boxes.
- `ValueChanged<String>? onCompleted`: Called with the code when its last digit is there.
- `FormFieldSetter<String>? onSaved`: Called with the code when the form is saved.
- `FormFieldValidator<String>? validator`: Finds out what is wrong with the code, or returns null.
- `AutovalidateMode? autovalidateMode`: When the `validator` is called. Otherwise, the form decides that.
- `Style? style`: What each box looks like, on top of `StyledThemeData.otpSlot`. While the field has the focus, the box for the next digit is in the state `WidgetState.focused`. Those with a digit are `WidgetState.selected`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`. Without both, it is a "One-time code" in the language of the app.

See also [`StyledTextField`](text-field.md), [`RawForm`](../raw.md#rawform).
