import 'package:animated_styled_ui/src/day_picker.dart';
import 'package:animated_styled_ui/src/days.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scrolls_if_needed.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawDateRange;

/// The days of a month, to choose one of them.
///
/// ```dart
/// StyledCalendar(
///   value: day,
///   onChanged: (day) => setState(() => this.day = day),
/// )
/// ```
///
/// With [StyledCalendar.range], somebody chooses the first and the last day of
/// something:
///
/// ```dart
/// StyledCalendar.range(
///   values: holiday,
///   onChanged: (holiday) => setState(() => this.holiday = holiday),
///   months: 2,
/// )
/// ```
///
/// The language of the app says on which day a week starts. The arrow keys go
/// from day to day, and the page keys from month to month.
///
/// For a day in a form, a `StyledDatePicker` takes less space.
class StyledCalendar extends StatelessWidget {
  /// Creates a calendar for one day.
  const StyledCalendar({
    super.key,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.months = 1,
    this.isDateEnabled,
    this.markOf,
    this.currentDate,
    this.initialMonth,
    this.onMonthChanged,
    this.style,
    this.titleStyle,
    this.weekdayStyle,
    this.dayStyle,
    this.focusNode,
    this.autofocus = false,
  }) : _isRange = false,
       values = null,
       onRangeChanged = null,
       rangeStyle = null;

  /// Creates a calendar for a first and a last day.
  const StyledCalendar.range({
    super.key,
    required this.values,
    required ValueChanged<RawDateRange>? onChanged,
    this.firstDate,
    this.lastDate,
    this.months = 1,
    this.isDateEnabled,
    this.markOf,
    this.currentDate,
    this.initialMonth,
    this.onMonthChanged,
    this.style,
    this.titleStyle,
    this.weekdayStyle,
    this.dayStyle,
    this.rangeStyle,
    this.focusNode,
    this.autofocus = false,
  }) : _isRange = true,
       value = null,
       onChanged = null,
       onRangeChanged = onChanged;

  final bool _isRange;

  /// The chosen day, or null.
  final DateTime? value;

  /// Called when somebody chooses a day. Without it, the calendar is disabled.
  final ValueChanged<DateTime>? onChanged;

  /// The first and the last chosen day, or null.
  final RawDateRange? values;

  /// The `onChanged` of a [StyledCalendar.range]. It is called when somebody
  /// has chosen both days.
  final ValueChanged<RawDateRange>? onRangeChanged;

  /// The first day that somebody can choose. Without it, this is the first day
  /// of the year 1900.
  final DateTime? firstDate;

  /// The last day that somebody can choose. Without it, this is the last day of
  /// the year 2100.
  final DateTime? lastDate;

  /// How many months there are. They are beside each other if there is enough
  /// space.
  final int months;

  /// Whether somebody can choose a day between the [firstDate] and the
  /// [lastDate]. Without it, that is always so.
  final bool Function(DateTime day)? isDateEnabled;

  /// Says what is special about a day, such as "2 appointments", or null for
  /// nothing. Then the day has a dot, and a screen reader says it.
  final String? Function(DateTime day)? markOf;

  /// The day that is marked as today. Without it, the device knows that.
  final DateTime? currentDate;

  /// A day in the month that is there at the start. Without it, this is the
  /// month with the chosen day, or with today.
  final DateTime? initialMonth;

  /// Called with the first day of another month when somebody goes there.
  final ValueChanged<DateTime>? onMonthChanged;

  /// What the box around the calendar looks like, on top of
  /// [StyledThemeData.calendar].
  final Style? style;

  /// What the name of the month looks like, on top of
  /// [StyledThemeData.calendarTitle].
  final Style? titleStyle;

  /// What the names of the days of the week look like, on top of
  /// [StyledThemeData.calendarWeekday].
  final Style? weekdayStyle;

  /// What each day looks like, on top of [StyledThemeData.calendarDay]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? dayStyle;

  /// What connects the first and the last day of a range looks like, on top of
  /// [StyledThemeData.calendarRange].
  final Style? rangeStyle;

  /// Lets you give the days the focus.
  final FocusNode? focusNode;

  /// Whether the days have the focus at the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final isDisabled = (_isRange ? onRangeChanged : onChanged) == null;
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.all(12),
        color: base.surface,
        shape: base.corners(1.25),
        side: BorderSide(color: base.onSurface.withValues(alpha: 0.14)),
        textStyle: TextStyle(color: base.onSurface),
        motion: base.motion,
        disabled: BaseLook.disabled,
      ),
      kind: (theme) => theme.boxes,
      part: (theme) => theme.calendar,
      own: style,
      states: {if (isDisabled) WidgetState.disabled},
    );
    return Place(
      look: look,
      child: Surface(
        look: lookInside(look),
        isScrollable: false,
        child: ScrollsIfNeeded(
          child: DayPicker(
            isRange: _isRange,
            values: switch (value) {
              final day? => RawDateRange(day),
              null => values,
            },
            onChanged: isDisabled
                ? null
                : _isRange
                ? onRangeChanged
                : (days) => onChanged!(days.start),
            firstDate: firstDate,
            lastDate: lastDate,
            months: months,
            isDateEnabled: isDateEnabled,
            markOf: markOf,
            currentDate: currentDate,
            initialMonth: initialMonth,
            onMonthChanged: onMonthChanged,
            styles: DayStyles(
              title: titleStyle,
              weekday: weekdayStyle,
              day: dayStyle,
              range: rangeStyle,
            ),
            focusNode: focusNode,
            autofocus: autofocus,
          ),
        ),
      ),
    );
  }
}
