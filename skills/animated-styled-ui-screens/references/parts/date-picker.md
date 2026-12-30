# Date picker

## `StyledDatePicker`

A field for a date.

```dart
StyledDatePicker(
  labelText: 'Date of birth',
  value: birthday,
  onChanged: (birthday) => setState(() => this.birthday = birthday),
  lastDate: DateTime.now(),
)
```

Somebody can type the day, the month and the year, in the order that the
language of the app has for them. Or they open a calendar with the button.

In a form, put it in a `RawFormField`, like a `StyledSelect`. If it is
wrong, a `RawForm` goes to the `focusNode`:

```dart
RawFormField<DateTime>(
  focusNode: birthdayFocus,
  validator: (day) => day == null ? 'Please enter your birthday.' : null,
  builder: (field) => StyledDatePicker(
    focusNode: birthdayFocus,
    value: field.value,
    onChanged: field.didChange,
    errorText: field.errorText,
  ),
)
```

If somebody types a day that they can't choose, the field says so by itself.
The app still gets that day, so the validator should look at it, too.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledDatePicker(…)`**

- `required DateTime? value`: The chosen day, or null.
- `required ValueChanged<DateTime?>? onChanged`: Called with another day, or with null while a part of it is missing. Without it, the field is disabled.
- `DateTime? firstDate`: The first day that somebody can choose. Without it, this is the first day of the year 1900.
- `DateTime? lastDate`: The last day that somebody can choose. Without it, this is the last day of the year 2100.
- `int months = 1`: How many months the calendar has beside each other. If there is too little space for them, it only has one.
- `bool Function(DateTime day)? isDateEnabled`: Whether somebody can choose a day between the `firstDate` and the `lastDate`. Without it, that is always so.
- `String? Function(DateTime day)? markOf`: Says what is special about a day, such as "2 appointments", or null for nothing. Then the day has a dot, and a screen reader says it.
- `DateTime? currentDate`: The day that is marked as today. Without it, the device knows that.
- `DateTime? initialMonth`: A day in the month that is there if nothing is chosen yet. Without it, this is the month with today.
- `String? labelText`: What the field is about. It is above the field.
- `String? helperText`: What helps to fill it in. It is below the field.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether it has to be filled in. Then the label has an asterisk, and a screen reader says it.
- `Style? style`: What the box of the field looks like, on top of `StyledThemeData.textField`. While the popover is open, it is in the state `WidgetState.focused`.
- `Style? segmentStyle`: What each part looks like that somebody can type, such as the month, on top of `StyledThemeData.dateSegment`. The one that has the focus is in the state `WidgetState.focused`.
- `Style? hintStyle`: What the texts look like that show what is missing, and those between the parts, on top of `StyledThemeData.fieldHint`.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`.
- `Style? buttonStyle`: What the button at the end of the field looks like, on top of `StyledThemeData.innerButton`.
- `Style? popoverStyle`: What the box looks like that the button opens, on top of `StyledThemeData.popover`. Its `Style.hidden` says how it opens.
- `Style? titleStyle`: What the name of the month looks like, on top of `StyledThemeData.calendarTitle`.
- `Style? weekdayStyle`: What the names of the days of the week look like, on top of `StyledThemeData.calendarWeekday`.
- `Style? dayStyle`: What each day looks like, on top of `StyledThemeData.calendarDay`. The chosen one is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the field the focus. It goes to the first part that is still empty.
- `bool autofocus = false`: Whether the field has the focus at the start.

See also [`StyledSelect`](select.md), [`RawForm`](../raw.md#rawform), [`RawFormField`](../raw.md#rawformfield).
