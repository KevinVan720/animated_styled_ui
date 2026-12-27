import 'package:animated_styled_ui/src/calendar_field.dart';
import 'package:animated_styled_ui/src/date_typing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a date.
///
/// ```dart
/// StyledDatePicker(
///   labelText: 'Date of birth',
///   value: birthday,
///   onChanged: (birthday) => setState(() => this.birthday = birthday),
///   lastDate: DateTime.now(),
/// )
/// ```
///
/// Somebody can type the day, the month and the year, in the order that the
/// language of the app has for them. Or they open a calendar with the button.
///
/// In a form, put it in a [RawFormField], like a `StyledSelect`. If it is
/// wrong, a [RawForm] goes to the [focusNode]:
///
/// ```dart
/// RawFormField<DateTime>(
///   focusNode: birthdayFocus,
///   validator: (day) => day == null ? 'Please enter your birthday.' : null,
///   builder: (field) => StyledDatePicker(
///     focusNode: birthdayFocus,
///     value: field.value,
///     onChanged: field.didChange,
///     errorText: field.errorText,
///   ),
/// )
/// ```
///
/// If somebody types a day that they can't choose, the field says so by itself.
/// The app still gets that day, so the validator should look at it, too.
///
/// It is as wide as it can be. With `Style.width`, you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledDatePicker extends CalendarField {
  /// Creates a field for a date.
  const StyledDatePicker({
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
  });

  /// The chosen day, or null.
  final DateTime? value;

  /// Called with another day, or with null while a part of it is missing.
  /// Without it, the field is disabled.
  final ValueChanged<DateTime?>? onChanged;

  @override
  State<StyledDatePicker> createState() => _StyledDatePickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<DateTime>('value', value));
  }
}

class _StyledDatePickerState
    extends CalendarFieldState<StyledDatePicker, DateTime> {
  @override
  DateTime? get value => widget.value;

  @override
  ValueChanged<DateTime?>? get onChanged => widget.onChanged;

  @override
  String buttonLabel(RawWidgetsLocalizations words) => words.datePickerHelpText;

  @override
  String? problem(RawWidgetsLocalizations words) => problemWith(value, words);

  @override
  Widget buildParts(BuildContext context, PartBuilders builders) => buildDay(
    builders,
    day: value,
    onChanged: type,
    semanticLabel: label,
    autofocus: autofocus,
  );

  @override
  Widget buildPopup(BuildContext context, RawPopoverInfo popup) =>
      buildCalendar(
        context,
        popup,
        isRange: false,
        values: switch (value) {
          final day? => RawDateRange(day),
          null => null,
        },
        onChanged: (days) => choose(popup, days.start),
      );
}
