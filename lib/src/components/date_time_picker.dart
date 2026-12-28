import 'package:animated_styled_ui/src/calendar_field.dart';
import 'package:animated_styled_ui/src/date_typing.dart';
import 'package:animated_styled_ui/src/day_picker.dart';
import 'package:animated_styled_ui/src/days.dart';
import 'package:animated_styled_ui/src/pair_field.dart';
import 'package:animated_styled_ui/src/time_wheels.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a day with a time.
///
/// ```dart
/// StyledDateTimePicker(
///   labelText: 'Appointment',
///   value: appointment,
///   onChanged: (appointment) =>
///       setState(() => this.appointment = appointment),
///   firstDate: DateTime.now(),
///   minuteInterval: 15,
/// )
/// ```
///
/// Somebody can type both at once, such as `6/20/2026 6:30 PM`. Or they open a
/// calendar and wheels for the time with the button.
///
/// In a form, put it in a [RawFormField], like a `StyledDatePicker`.
///
/// It is as wide as it can be. With `Style.width`, you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledDateTimePicker extends CalendarField {
  /// Creates a field for a day with a time.
  const StyledDateTimePicker({
    super.key,
    required this.value,
    required this.onChanged,
    super.firstDate,
    super.lastDate,
    super.months,
    super.isDateEnabled,
    super.markOf,
    super.currentDate,
    super.initialMonth,
    this.alwaysUse24HourFormat,
    this.minuteInterval = 1,
    this.initialTime,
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
    super.titleStyle,
    super.weekdayStyle,
    super.dayStyle,
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  }) : assert(
         minuteInterval > 0 && 60 % minuteInterval == 0,
         'An hour has to have a whole number of intervals.',
       );

  /// The chosen day and time, or null.
  final DateTime? value;

  /// Called with another day or time, or with null while a part of it is
  /// missing. Without it, the field is disabled.
  final ValueChanged<DateTime?>? onChanged;

  /// Whether the hours go to 23. Without it, this is what
  /// [MediaQueryData.alwaysUse24HourFormat] says, and then the language.
  final bool? alwaysUse24HourFormat;

  /// How many minutes there are between two of them on the wheel. Somebody can
  /// still type any minute.
  final int minuteInterval;

  /// The time on the wheels if nothing is chosen yet. Without it, this is the
  /// current time.
  final RawTimeOfDay? initialTime;

  @override
  State<StyledDateTimePicker> createState() => _StyledDateTimePickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<DateTime>('value', value));
  }
}

class _StyledDateTimePickerState
    extends PairFieldState<StyledDateTimePicker, DateTime, RawTimeOfDay> {
  /// The space between the calendar and the wheels beside it.
  static const _gap = 24.0;

  @override
  DateTime? get value => widget.value;

  @override
  ValueChanged<DateTime?>? get onChanged => widget.onChanged;

  @override
  (DateTime?, RawTimeOfDay?) apart(DateTime? value) => value == null
      ? (null, null)
      : (
          DateTime(value.year, value.month, value.day),
          RawTimeOfDay.fromDateTime(value),
        );

  @override
  DateTime together(DateTime first, RawTimeOfDay second) => DateTime(
    first.year,
    first.month,
    first.day,
    second.hour,
    second.minute,
    second.second,
  );

  /// The time that the app has got. On one day of the year, the clock skips an
  /// hour. Then somebody can have typed another one, which is still there for
  /// the next day.
  RawTimeOfDay? get _time => switch (both) {
    final both? => RawTimeOfDay.fromDateTime(both),
    null => second,
  };

  /// A time that somebody has just typed, but that the clock skips.
  RawTimeOfDay? _skipped;

  void _onTime(RawTimeOfDay? time) {
    typePart(() => second = time);
    if (_time == time) return;
    // The field of ui_core only shows a time that is new for it. So this first
    // has to be the one that is there already.
    setState(() => _skipped = time);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _skipped = null);
    });
  }

  @override
  String buttonLabel(RawWidgetsLocalizations words) => words.datePickerHelpText;

  @override
  String? problem(RawWidgetsLocalizations words) => problemWith(first, words);

  @override
  Widget buildParts(BuildContext context, PartBuilders builders) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: buildPair(
      context,
      first: buildDay(
        builders,
        day: first,
        onChanged: (day) => typePart(() => first = day),
        autofocus: autofocus,
      ),
      between: const SizedBox(width: 8),
      second: RawTimeField(
        value: _skipped ?? _time,
        onChanged: isEnabled ? _onTime : null,
        segmentBuilder: builders.segment,
        literalBuilder: builders.literal,
        frameBuilder: builders.frame,
        alwaysUse24HourFormat: widget.alwaysUse24HourFormat,
        onEditingComplete: onEditingComplete,
      ),
    ),
  );

  @override
  bool get popupScrolls => false;

  @override
  Widget buildPopup(BuildContext context, RawPopoverInfo popup) {
    // Somebody can type one of them, and then choose the other one.
    final day = first;
    final time = TimeWheels.roundedDown(
      _time ?? widget.initialTime ?? RawTimeOfDay.fromDateTime(DateTime.now()),
      widget.minuteInterval,
    );
    return RawDateTimePicker(
      firstDate: widget.firstDate ?? DayPicker.firstDay,
      lastDate: widget.lastDate ?? DayPicker.lastDay,
      initialValue: day == null ? null : together(day, time),
      initialTime: time,
      selectable: widget.isDateEnabled,
      onCancel: popup.close,
      onCommit: (value) => choose(popup, value),
      builder: (context, draft) {
        final words = RawWidgetsLocalizations.of(context);
        final canTake =
            isEnabled &&
            draft.value != null &&
            problemWith(draft.value, words) == null;
        final day = draft.calendar.selectedDate;
        // On a computer, the wheels are beside the calendar. Then all of it is
        // lower, and fits below the field.
        final hasSpaceBeside =
            Days.widthOf(context, months: widget.months) +
                _gap +
                TimeWheels.widthOf(context) <=
            spaceIn(popup);
        return DoneOrNot(
          onCancel: draft.cancel,
          onDone: canTake ? draft.commit : null,
          child: Flex(
            direction: hasSpaceBeside ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            spacing: hasSpaceBeside ? _gap : 12,
            children: [
              buildCalendar(
                context,
                popup,
                isRange: false,
                values: day == null ? null : RawDateRange(day),
                onChanged: (days) => draft.calendar.select(days.start),
              ),
              TimeWheels(
                value: draft.time!,
                onChanged: draft.onTimeChanged,
                onSubmitted: canTake ? draft.commit! : () {},
                alwaysUse24HourFormat: widget.alwaysUse24HourFormat,
                minuteInterval: widget.minuteInterval,
                visibleCount: hasSpaceBeside ? 5 : 3,
              ),
            ],
          ),
        );
      },
    );
  }
}
