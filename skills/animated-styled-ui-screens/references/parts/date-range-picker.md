# Date range picker

## `StyledDateRangePicker`

A field for a first and a last day.

```dart
StyledDateRangePicker(
  labelText: 'Holiday',
  values: holiday,
  onChanged: (holiday) => setState(() => this.holiday = holiday),
  firstDate: DateTime.now(),
)
```

Somebody can type both days. Or they open a calendar with the button. It has
two months beside each other, if there is enough space for them.

In a form, put it in a `RawFormField`, like a `StyledDatePicker`. If the
last day is before the first one, the field says so by itself.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledDateRangePicker(…)`**

- `required RawDateRange? values`: The first and the last chosen day, or null.
- `required ValueChanged<RawDateRange?>? onChanged`: Called with other days, or with null while something is missing, or while the last day is before the first one. Without it, the field is disabled.
- `DateTime? firstDate`: The first day that somebody can choose. Without it, this is the first day of the year 1900.
- `DateTime? lastDate`: The last day that somebody can choose. Without it, this is the last day of the year 2100.
- `int months = 2`: How many months the calendar has beside each other. If there is too little space for them, it only has one.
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
- `Style? rangeStyle`: What connects the first and the last day looks like, on top of `StyledThemeData.calendarRange`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the field the focus. It goes to the first part that is still empty.
- `bool autofocus = false`: Whether the field has the focus at the start.

See also [`StyledDatePicker`](date-picker.md), [`RawDateRange`](../raw.md#rawdaterange), [`RawFormField`](../raw.md#rawformfield).
