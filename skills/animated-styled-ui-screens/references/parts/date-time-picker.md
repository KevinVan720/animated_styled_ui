# Date time picker

## `StyledDateTimePicker`

A field for a day with a time.

```dart
StyledDateTimePicker(
  labelText: 'Appointment',
  value: appointment,
  onChanged: (appointment) =>
      setState(() => this.appointment = appointment),
  firstDate: DateTime.now(),
  minuteInterval: 15,
)
```

Somebody can type both at once, such as `6/20/2026 6:30 PM`. Or they open a
calendar and wheels for the time with the button.

In a form, put it in a `RawFormField`, like a `StyledDatePicker`.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledDateTimePicker(…)`**

- `required DateTime? value`: The chosen day and time, or null.
- `required ValueChanged<DateTime?>? onChanged`: Called with another day or time, or with null while a part of it is missing. Without it, the field is disabled.
- `DateTime? firstDate`: The first day that somebody can choose. Without it, this is the first day of the year 1900.
- `DateTime? lastDate`: The last day that somebody can choose. Without it, this is the last day of the year 2100.
- `int months = 1`: How many months the calendar has beside each other. If there is too little space for them, it only has one.
- `bool Function(DateTime day)? isDateEnabled`: Whether somebody can choose a day between the `firstDate` and the `lastDate`. Without it, that is always so.
- `String? Function(DateTime day)? markOf`: Says what is special about a day, such as "2 appointments", or null for nothing. Then the day has a dot, and a screen reader says it.
- `DateTime? currentDate`: The day that is marked as today. Without it, the device knows that.
- `DateTime? initialMonth`: A day in the month that is there if nothing is chosen yet. Without it, this is the month with today.
- `bool? alwaysUse24HourFormat`: Whether the hours go to 23. Without it, this is what `MediaQueryData.alwaysUse24HourFormat` says, and then the language.
- `int minuteInterval = 1`: How many minutes there are between two of them on the wheel. Somebody can still type any minute.
- `RawTimeOfDay? initialTime`: The time on the wheels if nothing is chosen yet. Without it, this is the current time.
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

See also [`StyledDatePicker`](date-picker.md), [`RawFormField`](../raw.md#rawformfield), [`RawTimeOfDay`](../raw.md#rawtimeofday).
