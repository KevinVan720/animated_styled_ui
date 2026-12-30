# Text field

## `StyledTextField`

A field for text, with a label, a hint, and a help or an error.

```dart
StyledTextField(
  labelText: 'Email',
  hintText: 'you@example.com',
  keyboardType: TextInputType.emailAddress,
  validator: (email) => email!.contains('@') ? null : 'This has no @.',
  onSaved: (email) => this.email = email,
  style: const Style(focused: Style(color: Color(0xFFEEF2FF))),
)
```

For a password, a search or a number, there are a `StyledPasswordField`, a
`StyledSearchField` and a `StyledNumberField`.

In a `RawForm` or in Flutter's `Form`, it is a `FormField` like any other,
so there is no second class for that. The parameters have the names that you
know from Flutter.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledTextField(…)`**

- `TextEditingController? controller`: Lets you read and change the text. Without one, the field has its own.
- `String? initialValue`: The text at the start, if there is no `controller`.
- `FocusNode? focusNode`: Lets you give the field the focus.
- `String? labelText`: What the field is about. It is above the field.
- `String? hintText`: What is in the field while it is empty, such as an example.
- `String? suggestion`: How the text could go on. This is all of it, with what is already there, such as "See you on Monday" while somebody has typed "See you". The rest of it is behind the cursor, and looks like a hint. The tab key takes it, and so does a tap on the small key beside it. If the text is different, or if all of it is longer than the `maxLength`, there is nothing.
- `String? helperText`: What helps to fill it in. It is below the field.
- `String? errorText`: What is wrong. This also wins against the `validator`. In a form, you only need it for what a server finds out.
- `bool required = false`: Whether it has to be filled in. Then the label has an asterisk, and a screen reader says it. The `validator` still has to check it.
- `Widget? leading`: What is in the box before and after the text, such as an `Icon`.
- `Widget? trailing`: What is in the box before and after the text, such as an `Icon`.
- `String? prefixText`: A short text before and after what somebody types, such as "https://" or "kg". It is always there, but it is not part of the text.
- `String? suffixText`: A short text before and after what somebody types, such as "https://" or "kg". It is always there, but it is not part of the text.
- `bool enabled = true`: Whether the field can be used.
- `bool readOnly = false`: Whether the text can be selected, but not changed.
- `bool obscureText = false`: Whether the text is hidden, as for a password.
- `bool autofocus = false`: Whether the field has the focus at the start.
- `int? minLines`: How many lines there are at least and at most. With null for `maxLines`, the field gets higher with the text.
- `int? maxLines = 1`: How many lines there are at least and at most. With null for `maxLines`, the field gets higher with the text.
- `int? maxLength`: How many characters the text can have. The field doesn't show how many are left, so the `helperText` should say this.
- `TextInputType? keyboardType`: Which keyboard a phone shows.
- `TextInputAction? textInputAction`: Which key a phone shows in place of the enter key.
- `TextCapitalization textCapitalization = TextCapitalization.none`: Which letters a phone makes large.
- `bool? autocorrect`: Whether a phone corrects the text, and also makes "nicer" quotes and dashes of those that somebody types. Null is what the device does otherwise.
- `bool enableSuggestions = true`: Whether a phone suggests words.
- `Iterable<String> autofillHints = const []`: What the device can fill in here, see `AutofillHints`.
- `List<TextInputFormatter>? inputFormatters`: What changes the text while somebody types.
- `ValueChanged<String>? onChanged`: Called with the text each time that somebody has changed it.
- `VoidCallback? onEditingComplete`: Called for the enter key, before `onSubmitted`. Without this, the keyboard of a phone closes then, or the next field gets the focus.
- `ValueChanged<String>? onSubmitted`: Called with the text for the enter key.
- `VoidCallback? onTap`: Called for a tap on the field.
- `TapRegionCallback? onTapOutside`: Called for a tap beside the field while it has the focus. Without this, the field loses the focus on a computer, and keeps it on a phone.
- `FormFieldSetter<String>? onSaved`: Called with the text when the form is saved.
- `FormFieldValidator<String>? validator`: Finds out what is wrong with the text, or returns null.
- `AutovalidateMode? autovalidateMode`: When the `validator` is called. Otherwise, the form decides that.
- `Style? style`: What the box around the text looks like, on top of `StyledThemeData.textField`. Its `Style.textStyle` is that of the text.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`.
- `Style? addOnStyle`: What the `prefixText` and the `suffixText` look like, on top of `StyledThemeData.fieldAddOn`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`. It has the same states as the box.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.

See also [`StyledPasswordField`](password-field.md), [`StyledSearchField`](search-field.md), [`StyledNumberField`](number-field.md), [`RawForm`](../raw.md#rawform).
