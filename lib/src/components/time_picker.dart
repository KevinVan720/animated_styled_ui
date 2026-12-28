import 'package:animated_styled_ui/src/date_typing.dart';
import 'package:animated_styled_ui/src/picker_field.dart';
import 'package:animated_styled_ui/src/time_wheels.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a time of the day.
///
/// ```dart
/// StyledTimePicker(
///   labelText: 'Wake me up at',
///   value: alarm,
///   onChanged: (alarm) => setState(() => this.alarm = alarm),
/// )
/// ```
///
/// Somebody can type the hour and the minute. Or they open wheels for them with
/// the button.
///
/// In a form, put it in a [RawFormField], like a `StyledDatePicker`.
///
/// It is as wide as it can be. With `Style.width`, you can limit that. In a
/// [Row], put it in an [Expanded].
class StyledTimePicker extends PickerField {
  /// Creates a field for a time.
  const StyledTimePicker({
    super.key,
    required this.value,
    required this.onChanged,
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
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  }) : assert(
         minuteInterval > 0 && 60 % minuteInterval == 0,
         'An hour has to have a whole number of intervals.',
       );

  /// The chosen time, or null.
  final RawTimeOfDay? value;

  /// Called with another time, or with null while a part of it is missing.
  /// Without it, the field is disabled.
  final ValueChanged<RawTimeOfDay?>? onChanged;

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
  State<StyledTimePicker> createState() => _StyledTimePickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<RawTimeOfDay>('value', value));
  }
}

class _StyledTimePickerState
    extends PickerFieldState<StyledTimePicker, RawTimeOfDay> {
  @override
  RawTimeOfDay? get value => widget.value;

  @override
  ValueChanged<RawTimeOfDay?>? get onChanged => widget.onChanged;

  @override
  RawGlyph get glyph => RawGlyph.clock;

  @override
  String buttonLabel(RawWidgetsLocalizations words) =>
      words.timePickerDialHelpText;

  @override
  Widget buildParts(BuildContext context, PartBuilders builders) =>
      RawTimeField(
        value: value,
        onChanged: isEnabled ? type : null,
        segmentBuilder: builders.segment,
        literalBuilder: builders.literal,
        frameBuilder: builders.frame,
        alwaysUse24HourFormat: widget.alwaysUse24HourFormat,
        semanticLabel: label,
        autofocus: autofocus,
        onEditingComplete: onEditingComplete,
      );

  @override
  bool get popupScrolls => false;

  @override
  Widget buildPopup(BuildContext context, RawPopoverInfo popup) => _Wheels(
    initialTime:
        value ??
        widget.initialTime ??
        RawTimeOfDay.fromDateTime(DateTime.now()),
    alwaysUse24HourFormat: widget.alwaysUse24HourFormat,
    minuteInterval: widget.minuteInterval,
    onCancel: popup.close,
    onDone: isEnabled ? (time) => choose(popup, time) : null,
  );
}

/// The wheels in front of the page. What they show only counts after somebody
/// has said so.
class _Wheels extends StatefulWidget {
  const _Wheels({
    required this.initialTime,
    required this.alwaysUse24HourFormat,
    required this.minuteInterval,
    required this.onCancel,
    required this.onDone,
  });

  final RawTimeOfDay initialTime;
  final bool? alwaysUse24HourFormat;
  final int minuteInterval;
  final VoidCallback onCancel;
  final ValueChanged<RawTimeOfDay>? onDone;

  @override
  State<_Wheels> createState() => _WheelsState();
}

class _WheelsState extends State<_Wheels> {
  late var _time = TimeWheels.roundedDown(
    widget.initialTime,
    widget.minuteInterval,
  );

  void _submit() => widget.onDone?.call(_time);

  @override
  Widget build(BuildContext context) => DoneOrNot(
    onCancel: widget.onCancel,
    onDone: widget.onDone == null ? null : _submit,
    child: TimeWheels(
      value: _time,
      onChanged: (time) => setState(() => _time = time),
      onSubmitted: _submit,
      alwaysUse24HourFormat: widget.alwaysUse24HourFormat,
      minuteInterval: widget.minuteInterval,
    ),
  );
}
