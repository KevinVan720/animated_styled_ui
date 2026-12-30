# Calendar

## `StyledCalendar`

The days of a month, to choose one of them.

```dart
StyledCalendar(
  value: day,
  onChanged: (day) => setState(() => this.day = day),
)
```

With `StyledCalendar.range`, somebody chooses the first and the last day of
something:

```dart
StyledCalendar.range(
  values: holiday,
  onChanged: (holiday) => setState(() => this.holiday = holiday),
  months: 2,
)
```

The language of the app says on which day a week starts. The arrow keys go
from day to day, and the page keys from month to month.

For a day in a form, a `StyledDatePicker` takes less space.

**`StyledCalendar(…)`**

- `required DateTime? value`: The chosen day, or null.
- `required ValueChanged<DateTime>? onChanged`: Called when somebody chooses a day. Without it, the calendar is disabled.
- `DateTime? firstDate`: The first day that somebody can choose. Without it, this is the first day of the year 1900.
- `DateTime? lastDate`: The last day that somebody can choose. Without it, this is the last day of the year 2100.
- `int months = 1`: How many months there are. They are beside each other if there is enough space.
- `bool Function(DateTime day)? isDateEnabled`: Whether somebody can choose a day between the `firstDate` and the `lastDate`. Without it, that is always so.
- `String? Function(DateTime day)? markOf`: Says what is special about a day, such as "2 appointments", or null for nothing. Then the day has a dot, and a screen reader says it.
- `DateTime? currentDate`: The day that is marked as today. Without it, the device knows that.
- `DateTime? initialMonth`: A day in the month that is there at the start. Without it, this is the month with the chosen day, or with today.
- `ValueChanged<DateTime>? onMonthChanged`: Called with the first day of another month when somebody goes there.
- `Style? style`: What the box around the calendar looks like, on top of `StyledThemeData.calendar`.
- `Style? titleStyle`: What the name of the month looks like, on top of `StyledThemeData.calendarTitle`.
- `Style? weekdayStyle`: What the names of the days of the week look like, on top of `StyledThemeData.calendarWeekday`.
- `Style? dayStyle`: What each day looks like, on top of `StyledThemeData.calendarDay`. The chosen one is in the state `WidgetState.selected`.
- `FocusNode? focusNode`: Lets you give the days the focus.
- `bool autofocus = false`: Whether the days have the focus at the start.

**`StyledCalendar.range(…)`**: Creates a calendar for a first and a last day.

- `required RawDateRange? values`: The first and the last chosen day, or null.
- `Style? rangeStyle`: What connects the first and the last day of a range looks like, on top of `StyledThemeData.calendarRange`.
- `onChanged`, `firstDate`, `lastDate`, `months`, `isDateEnabled`, `markOf`, `currentDate`, `initialMonth`, `onMonthChanged`, `style`, `titleStyle`, `weekdayStyle`, `dayStyle`, `focusNode`, `autofocus`: as in `StyledCalendar`

See also [`StyledDatePicker`](date-picker.md), [`RawDateRange`](../raw.md#rawdaterange).
