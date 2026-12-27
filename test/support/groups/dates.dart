import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../group.dart';

/// The day that is today in all of them.
final _today = DateTime(2026, 7, 9);

/// Taps on the button with this name.
Doing _press(String name) =>
    (tester) => tester.tap(find.bySemanticsLabel(name));

/// Everything for a date or a time.
final dates = Group(
  size: const Size(330, 350),
  sizeInFront: const Size(400, 660),
  onPage: {
    'calendar': () => Keeper<DateTime?>(
      DateTime(2026, 7, 17),
      builder: (value, onChanged) => StyledCalendar(
        value: value,
        onChanged: onChanged,
        currentDate: _today,
        isDateEnabled: (day) => day.weekday != DateTime.sunday,
        markOf: (day) => day.day % 9 == 0 ? 'Payday' : null,
      ),
    ),
    'calendar for a range': () => Keeper<RawDateRange?>(
      RawDateRange(DateTime(2026, 7, 7), DateTime(2026, 7, 21)),
      builder: (value, onChanged) => StyledCalendar.range(
        values: value,
        onChanged: onChanged,
        currentDate: _today,
      ),
    ),
    'calendar that nobody can use': () => StyledCalendar(
      value: DateTime(2026, 7, 9),
      onChanged: null,
      currentDate: _today,
    ),
    'date picker': () => Keeper<DateTime?>(
      DateTime(2026, 7, 17),
      builder: (value, onChanged) => StyledDatePicker(
        labelText: 'Departure',
        value: value,
        onChanged: onChanged,
        currentDate: _today,
      ),
    ),
    'empty date picker': () => Keeper<DateTime?>(
      null,
      builder: (value, onChanged) => StyledDatePicker(
        labelText: 'Date of birth',
        helperText: 'Only you can see it.',
        required: true,
        value: value,
        onChanged: onChanged,
      ),
    ),
    'date picker with an error': () => Keeper<DateTime?>(
      _today,
      builder: (value, onChanged) => StyledDatePicker(
        semanticLabel: 'Due',
        errorText: 'This is a holiday.',
        value: value,
        onChanged: onChanged,
      ),
    ),
    'date range picker': () => Keeper<RawDateRange?>(
      RawDateRange(DateTime(2026, 7, 7), DateTime(2026, 7, 21)),
      builder: (value, onChanged) => StyledDateRangePicker(
        labelText: 'First and last day of your holiday',
        values: value,
        onChanged: onChanged,
        currentDate: _today,
      ),
    ),
    'time picker': () => Keeper<RawTimeOfDay?>(
      const RawTimeOfDay(hour: 9, minute: 30),
      builder: (value, onChanged) => StyledTimePicker(
        labelText: 'Alarm',
        value: value,
        onChanged: onChanged,
      ),
    ),
    'time picker that nobody can use': () => const StyledTimePicker(
      labelText: 'Alarm',
      value: RawTimeOfDay(hour: 19, minute: 5),
      onChanged: null,
      alwaysUse24HourFormat: true,
    ),
    'date-time picker': () => Keeper<DateTime?>(
      DateTime(2026, 7, 17, 9, 30),
      builder: (value, onChanged) => StyledDateTimePicker(
        labelText: 'Appointment',
        value: value,
        onChanged: onChanged,
        currentDate: _today,
      ),
    ),
  },
  inFront: {
    'calendar of a date picker': Opening(
      _press('Select date'),
      opener: 'date picker',
      part: 'popover',
      text: '15',
    ),
    'calendar of a date range picker': Opening(
      _press('Select range'),
      opener: 'date range picker',
      part: 'popover',
      text: '15',
    ),
    'wheels of a time picker': Opening(
      _press('Select time'),
      opener: 'time picker',
      part: 'popover',
      text: 'OK',
    ),
    'calendar and wheels': Opening(
      _press('Select date'),
      opener: 'date-time picker',
      part: 'popover',
      text: '15',
    ),
  },
  parts: const {
    'calendar': ThemePart(
      'calendar',
      usual: Style(padding: EdgeInsets.all(12)),
      texts: ['July 2026', 'Mo', '15'],
      hasMargin: true,
    ),
    'calendarTitle': ThemePart(
      'calendar',
      usual: Style(textStyle: TextStyle(fontSize: 15)),
      texts: ['July 2026'],
    ),
    'calendarWeekday': ThemePart(
      'calendar',
      usual: Style(
        padding: EdgeInsets.symmetric(vertical: 4),
        textStyle: TextStyle(fontSize: 12),
      ),
      texts: ['Mo'],
    ),
    'calendarDay': ThemePart(
      'calendar',
      kind: PartKind.mark,
      usual: Style(width: 36, height: 36),
      texts: ['15'],
    ),
    'calendarRange': ThemePart(
      'calendar for a range',
      kind: PartKind.indicator,
      texts: ['15'],
    ),
    'dateSegment': ThemePart(
      'date picker',
      usual: Style(padding: EdgeInsets.symmetric(horizontal: 3, vertical: 2)),
      texts: ['2026'],
    ),
  },
  moves: {
    'calendar': (tapOn('15'), tapOn('17')),
    'calendar for a range': (tapOn('15'), tapOn('17')),
    'date picker': (_press('Select date'), tapAt(5, 5)),
    'date range picker': (_press('Select range'), tapAt(5, 5)),
    'time picker': (_press('Select time'), tapAt(5, 5)),
    'date-time picker': (_press('Select date'), tapAt(5, 5)),
  },
);
