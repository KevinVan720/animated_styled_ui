import 'package:animated_styled_ui/src/date_typing.dart';
import 'package:animated_styled_ui/src/day_picker.dart';
import 'package:animated_styled_ui/src/days.dart';
import 'package:animated_styled_ui/src/picker_field.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What all fields have in common that open a calendar.
abstract class CalendarField extends PickerField {
  /// Creates a field with a calendar.
  const CalendarField({
    super.key,
    this.firstDate,
    this.lastDate,
    this.months = 1,
    this.isDateEnabled,
    this.markOf,
    this.currentDate,
    this.initialMonth,
    super.labelText,
    super.helperText,
    super.errorText,
    super.required,
    super.style,
    super.segmentStyle,
    super.hintStyle,
    super.labelStyle,
    super.helperStyle,
    super.buttonStyle,
    super.popoverStyle,
    this.titleStyle,
    this.weekdayStyle,
    this.dayStyle,
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  });

  /// The first day that somebody can choose. Without it, this is the first day
  /// of the year 1900.
  final DateTime? firstDate;

  /// The last day that somebody can choose. Without it, this is the last day of
  /// the year 2100.
  final DateTime? lastDate;

  /// How many months the calendar has beside each other. If there is too little
  /// space for them, it only has one.
  final int months;

  /// Whether somebody can choose a day between the [firstDate] and the
  /// [lastDate]. Without it, that is always so.
  final bool Function(DateTime day)? isDateEnabled;

  /// Says what is special about a day, such as "2 appointments", or null for
  /// nothing. Then the day has a dot, and a screen reader says it.
  final String? Function(DateTime day)? markOf;

  /// The day that is marked as today. Without it, the device knows that.
  final DateTime? currentDate;

  /// A day in the month that is there if nothing is chosen yet. Without it,
  /// this is the month with today.
  final DateTime? initialMonth;

  /// What the name of the month looks like, on top of
  /// [StyledThemeData.calendarTitle].
  final Style? titleStyle;

  /// What the names of the days of the week look like, on top of
  /// [StyledThemeData.calendarWeekday].
  final Style? weekdayStyle;

  /// What each day looks like, on top of [StyledThemeData.calendarDay]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? dayStyle;
}

/// The state of a [CalendarField] for a [V].
abstract class CalendarFieldState<W extends CalendarField, V extends Object>
    extends PickerFieldState<W, V> {
  @override
  RawGlyph get glyph => RawGlyph.calendar;

  /// Where somebody can type a day.
  Widget buildDay(
    PartBuilders builders, {
    required DateTime? day,
    required ValueChanged<DateTime?> onChanged,
    String? semanticLabel,
    bool autofocus = false,
  }) => TypedDate(
    value: day,
    onChanged: isEnabled ? onChanged : null,
    builders: builders,
    firstYear: (widget.firstDate ?? DayPicker.firstDay).year,
    lastYear: (widget.lastDate ?? DayPicker.lastDay).year,
    semanticLabel: semanticLabel,
    autofocus: autofocus,
    onEditingComplete: onEditingComplete,
  );

  /// What is wrong with a [day] that somebody has typed.
  String? problemWith(DateTime? day, RawWidgetsLocalizations words) {
    if (day == null) return null;
    // A range only has days. So it doesn't matter if the first one is "now".
    final days = RawDateRange(
      widget.firstDate ?? DayPicker.firstDay,
      widget.lastDate ?? DayPicker.lastDay,
    );
    final isAllowed =
        days.contains(day) &&
        (widget.isDateEnabled?.call(RawDateRange(day).start) ?? true);
    return isAllowed ? null : words.dateOutOfRangeLabel;
  }

  /// How much space there is for what is in a [popup].
  double spaceIn(RawPopoverInfo popup) =>
      popup.maxSize.width - popupPadding.horizontal;

  /// Builds a calendar for a [popup].
  Widget buildCalendar(
    BuildContext context,
    RawPopoverInfo popup, {
    required bool isRange,
    required RawDateRange? values,
    required ValueChanged<RawDateRange> onChanged,
    Style? rangeStyle,
  }) {
    final months = widget.months;
    final hasSpace = Days.widthOf(context, months: months) <= spaceIn(popup);
    return DayPicker(
      isRange: isRange,
      values: values,
      onChanged: isEnabled ? onChanged : null,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      months: hasSpace ? months : 1,
      isDateEnabled: widget.isDateEnabled,
      markOf: widget.markOf,
      currentDate: widget.currentDate,
      initialMonth: values == null ? widget.initialMonth : null,
      styles: DayStyles(
        title: widget.titleStyle,
        weekday: widget.weekdayStyle,
        day: widget.dayStyle,
        range: rangeStyle,
      ),
      autofocus: true,
    );
  }
}
