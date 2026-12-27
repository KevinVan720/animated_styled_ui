import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'demo.dart';

/// A day after today, or before it.
DateTime _in(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

final dateDemos = [
  Demo(
    'Calendar',
    'The days of a month, always visible.',
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        Kept<DateTime?>(
          null,
          builder: (day, onChanged) => StyledCalendar(
            value: day,
            onChanged: onChanged,
            firstDate: _in(0),
            // The doctor isn't there on the weekend.
            isDateEnabled: (day) => day.weekday < DateTime.saturday,
            markOf: (day) =>
                day.weekday == DateTime.tuesday ? 'Late opening' : null,
          ),
        ),
        Kept<RawDateRange?>(
          RawDateRange(_in(0), _in(9)),
          builder: (days, onChanged) =>
              StyledCalendar.range(values: days, onChanged: onChanged),
        ),
      ],
    ),
  ),
  Demo(
    'Date picker',
    'For a day that somebody knows, or looks for in a calendar.',
    (context) => Kept<DateTime?>(
      null,
      builder: (birthday, onChanged) => StyledDatePicker(
        labelText: 'Date of birth',
        helperText: 'Nobody else can see it.',
        value: birthday,
        onChanged: onChanged,
        lastDate: _in(0),
      ),
    ),
  ),
  Demo(
    'Date range picker',
    'For a first and a last day.',
    (context) => Kept<RawDateRange?>(
      RawDateRange(_in(3), _in(10)),
      builder: (holiday, onChanged) => StyledDateRangePicker(
        labelText: 'Holiday',
        helperText: holiday == null ? null : '${holiday.dayCount} days',
        values: holiday,
        onChanged: onChanged,
        firstDate: _in(0),
      ),
    ),
  ),
  Demo(
    'Time picker',
    'For a time of the day.',
    (context) => Kept<RawTimeOfDay?>(
      const RawTimeOfDay(hour: 7, minute: 30),
      builder: (alarm, onChanged) => StyledTimePicker(
        labelText: 'Wake me up at',
        value: alarm,
        onChanged: onChanged,
      ),
    ),
  ),
  Demo(
    'Date-time picker',
    'For a day with a time.',
    (context) => Kept<DateTime?>(
      null,
      builder: (appointment, onChanged) => StyledDateTimePicker(
        labelText: 'Appointment',
        value: appointment,
        onChanged: onChanged,
        firstDate: _in(0),
        minuteInterval: 15,
      ),
    ),
  ),
];
