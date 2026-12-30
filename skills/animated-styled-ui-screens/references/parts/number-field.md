# Number field

## `StyledNumberField`

A field for a number, with a button for less and one for more.

```dart
StyledNumberField(
  labelText: 'Weight',
  suffixText: 'kg',
  min: 0,
  step: 0.5,
  value: weight,
  onChanged: (weight) => setState(() => this.weight = weight),
)
```

Somebody can type the number, hold a button, or use the arrow keys. Letters
can't be typed. A number that is too large looks wrong, in the state
`WidgetState.error`, until it turns into the `max`.

In a form, put it in a `RawFormField`, like a `StyledSelect`. It is as wide
as it can be. With `Style.width`, you can limit that. In a `Row`, put it in
an `Expanded`.

**`StyledNumberField(…)`**

- `required double? value`: The number, or null if there is none. One like `0 / 0` isn't there, too.
- `required ValueChanged<double?>? onChanged`: Called with the new number after each step, or when somebody has typed one and goes on: with the enter key, or by leaving the field. It is null if they have deleted the number. If you don't take a number, the field shows the `value` again. Without this callback, the field is disabled.
- `double? min`: The smallest and the largest number. Without them, there is no limit.
- `double? max`: The smallest and the largest number. Without them, there is no limit.
- `double step = 1`: How much a button or an arrow key changes the number. The steps start at the `min`, or at 0.
- `int? fractionDigits`: How many decimals a typed number can have. Without this, these are as many as the `step` and the `min` have.
- `FocusNode? focusNode`: Lets you give the field the focus.
- `String? labelText`: What the number is about. It is above the field.
- `String? hintText`: What is in the field while there is no number.
- `String? helperText`: What helps to fill it in, such as the limits. It is below the field.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether there has to be a number. Then the label has an asterisk, and a screen reader says it.
- `String? prefixText`: A short text before and after the number, such as "€" or "kg".
- `String? suffixText`: A short text before and after the number, such as "€" or "kg".
- `bool autofocus = false`: Whether the field has the focus at the start.
- `Style? style`: What the box around the number looks like, on top of `StyledThemeData.textField`. Its `Style.textStyle` is that of the number.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`.
- `Style? addOnStyle`: What the `prefixText` and the `suffixText` look like, on top of `StyledThemeData.fieldAddOn`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`.
- `Style? buttonStyle`: What the two buttons look like, on top of `StyledThemeData.innerButton`. At the `min` or the `max`, one of them is in the state `WidgetState.disabled`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.

See also [`StyledSelect`](select.md), [`RawFormField`](../raw.md#rawformfield).
