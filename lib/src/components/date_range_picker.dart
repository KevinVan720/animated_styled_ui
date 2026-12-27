import 'package:animated_styled_ui/src/calendar_field.dart';
import 'package:animated_styled_ui/src/date_typing.dart';
import 'package:animated_styled_ui/src/pair_field.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a first and a last day.
///
/// ```dart
/// StyledDateRangePicker(
///   labelText: 'Holiday',
///   values: holiday,
///   onChanged: (holiday) => setState(() => this.holiday = holiday),
///   firstDate: DateTime.now(),
/// )
/// ```
///
/// Somebody can type both days. Or they open a calendar with the button. It has
/// two months beside each other, if there is enough space for them.
///
/// In a form, put it in a [RawFormField], like a `StyledDatePicker`. If the
/// last day is before the first one, the field says so by itself.
///
/// It is as wide as it can be. With `Style.width`, you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledDateRangePicker extends CalendarField {
  /// Creates a field for two days.
  const StyledDateRangePicker({
    super.key,
    required this.values,
    required this.onChanged,
    super.firstDate,
    super.lastDate,
    super.months = 2,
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
    this.rangeStyle,
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  });

  /// The first and the last chosen day, or null.
  final RawDateRange? values;

  /// Called with other days, or with null while something is missing, or while
  /// the last day is before the first one. Without it, the field is disabled.
  final ValueChanged<RawDateRange?>? onChanged;

  /// What connects the first and the last day looks like, on top of
  /// [StyledThemeData.calendarRange].
  final Style? rangeStyle;

  @override
  State<StyledDateRangePicker> createState() => _StyledDateRangePickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<RawDateRange>('values', values));
  }
}

class _StyledDateRangePickerState
    extends PairFieldState<StyledDateRangePicker, RawDateRange, DateTime> {
  @override
  RawDateRange? get value => widget.values;

  @override
  ValueChanged<RawDateRange?>? get onChanged => widget.onChanged;

  @override
  (DateTime?, DateTime?) apart(RawDateRange? value) =>
      (value?.start, value?.end);

  @override
  RawDateRange? together(DateTime first, DateTime second) =>
      second.isBefore(first) ? null : RawDateRange(first, second);

  @override
  String buttonLabel(RawWidgetsLocalizations words) =>
      words.dateRangePickerHelpText;

  @override
  String? problem(RawWidgetsLocalizations words) =>
      first != null && second != null && both == null
      ? words.invalidDateRangeLabel
      : problemWith(first, words) ?? problemWith(second, words);

  @override
  Widget buildParts(BuildContext context, PartBuilders builders) {
    final words = RawWidgetsLocalizations.of(context);
    final endsWithDot = words.dateFieldPattern.endsWith('.');
    return buildPair(
      context,
      first: buildDay(
        builders,
        day: first,
        onChanged: (day) => typePart(() => first = day),
        semanticLabel: words.dateRangeStartLabel,
        autofocus: autofocus,
      ),
      between: ExcludeSemantics(
        child: Padding(
          // In Korean, there already is a dot after the first day.
          padding: EdgeInsetsDirectional.only(start: endsWithDot ? 8 : 0),
          child: builders.literal(context, ' – '),
        ),
      ),
      second: buildDay(
        builders,
        day: second,
        onChanged: (day) => typePart(() => second = day),
        semanticLabel: words.dateRangeEndLabel,
      ),
    );
  }

  @override
  Widget buildPopup(BuildContext context, RawPopoverInfo popup) =>
      buildCalendar(
        context,
        popup,
        isRange: true,
        // Somebody can type the first day, and then choose the last one.
        values: switch ((both, first)) {
          (final days?, _) => days,
          (null, final first?) when second == null => RawDateRange(first),
          _ => value,
        },
        onChanged: (days) => choose(popup, days),
        rangeStyle: widget.rangeStyle,
      );
}
