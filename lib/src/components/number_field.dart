import 'dart:math' as math;

import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A field for a number, with a button for less and one for more.
///
/// ```dart
/// StyledNumberField(
///   labelText: 'Weight',
///   suffixText: 'kg',
///   min: 0,
///   step: 0.5,
///   value: weight,
///   onChanged: (weight) => setState(() => this.weight = weight),
/// )
/// ```
///
/// Somebody can type the number, hold a button, or use the arrow keys. Letters
/// can't be typed. A number that is too large looks wrong, in the state
/// [WidgetState.error], until it turns into the [max].
///
/// In a form, put it in a [RawFormField], like a `StyledSelect`. It is as wide
/// as it can be. With [Style.width], you can limit that. In a [Row], put it in
/// an [Expanded].
class StyledNumberField extends StatefulWidget {
  /// Creates a field for a number.
  const StyledNumberField({
    super.key,
    required this.value,
    required this.onChanged,
    this.min,
    this.max,
    this.step = 1,
    this.fractionDigits,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.prefixText,
    this.suffixText,
    this.autofocus = false,
    this.style,
    this.hintStyle,
    this.addOnStyle,
    this.labelStyle,
    this.helperStyle,
    this.buttonStyle,
    this.semanticLabel,
  });

  /// The number, or null if there is none. One like `0 / 0` isn't there, too.
  final double? value;

  /// Called with the new number after each step, or when somebody has typed one
  /// and goes on: with the enter key, or by leaving the field. It is null if
  /// they have deleted the number. If you don't take a number, the field shows
  /// the [value] again. Without this callback, the field is disabled.
  final ValueChanged<double?>? onChanged;

  /// The smallest and the largest number. Without them, there is no limit.
  final double? min, max;

  /// How much a button or an arrow key changes the number. The steps start at
  /// the [min], or at 0.
  final double step;

  /// How many decimals a typed number can have. Without this, these are as many
  /// as the [step] and the [min] have.
  final int? fractionDigits;

  /// Lets you give the field the focus.
  final FocusNode? focusNode;

  /// What the number is about. It is above the field.
  final String? labelText;

  /// What is in the field while there is no number.
  final String? hintText;

  /// What helps to fill it in, such as the limits. It is below the field.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether there has to be a number. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool required;

  /// A short text before and after the number, such as "€" or "kg".
  final String? prefixText, suffixText;

  /// Whether the field has the focus at the start.
  final bool autofocus;

  /// What the box around the number looks like, on top of
  /// [StyledThemeData.textField]. Its [Style.textStyle] is that of the number.
  final Style? style;

  /// What the hint looks like, on top of [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the [prefixText] and the [suffixText] look like, on top of
  /// [StyledThemeData.fieldAddOn].
  final Style? addOnStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper].
  final Style? helperStyle;

  /// What the two buttons look like, on top of [StyledThemeData.innerButton].
  /// At the [min] or the [max], one of them is in the state
  /// [WidgetState.disabled].
  final Style? buttonStyle;

  /// What a screen reader calls the field, if there is no [labelText].
  final String? semanticLabel;

  @override
  State<StyledNumberField> createState() => _StyledNumberFieldState();
}

class _StyledNumberFieldState extends State<StyledNumberField>
    with FieldInputState {
  @override
  TextEditingController? controllerOf(StyledNumberField field) => null;

  @override
  FocusNode? focusNodeOf(StyledNumberField field) => field.focusNode;

  /// The number that the text stands for.
  late double? _shown = _value;

  double? get _value => known(widget.value);

  /// Takes the number that somebody has typed.
  VoidCallback? _take;

  /// What the field was built with.
  bool _wasTooFar = false;
  double? _lastStep;

  @override
  void initState() {
    super.initState();
    controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(StyledNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_value != _shown) _showSoon();
    if (widget.onChanged == null && focusNode.hasFocus) focusNode.unfocus();
  }

  void _onChanged(double? value) {
    _shown = value;
    widget.onChanged?.call(value);
    // Not every app takes every number. A price can't be deleted, for example.
    setState(() {});
    _showSoon();
  }

  /// Shows the value of the app if the field has another one. While somebody
  /// types, it doesn't do that by itself.
  void _showSoon() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _value == _shown) return;
    _shown = _value;
    if (!focusNode.hasFocus) return;
    // This is no number, so the field goes back to the one that it has.
    controller.text = '-';
    _take?.call();
  });

  double? get _typed =>
      RawWidgetsLocalizations.of(context).parseDecimal(controller.text);

  /// Whether the typed number is outside of the limits, and more digits don't
  /// change that. With a [StyledNumberField.min] of 10, a 1 can still get
  /// larger.
  bool get _isTooFar {
    final StyledNumberField(:min, :max) = widget;
    return switch (_typed) {
      final number? when number > 0 => max != null && number > max,
      final number? when number < 0 => min != null && number < min,
      _ => false,
    };
  }

  /// How much ui_core changes the number.
  ///
  /// It counts the steps in whole numbers, with less decimals the larger the
  /// number is. If that leaves nothing of the [StyledNumberField.step], it
  /// divides by zero. So this is at least one of the last decimal.
  double get _step {
    final StyledNumberField(:min, :max, :step) = widget;
    final typed = _typed?.clamp(
      min ?? double.negativeInfinity,
      max ?? double.infinity,
    );
    final largest = [
      ?_value,
      ?typed,
      ?min,
    ].fold(0.0, (most, number) => math.max(most, number.abs()));
    var digits = 7;
    while (digits > 0 && largest * math.pow(10, digits) > 9e15) {
      digits--;
    }
    return math.max(step, 1 / math.pow(10, digits));
  }

  void _onText() {
    if (!mounted || _isTooFar == _wasTooFar && _step == _lastStep) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _onText());
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final StyledNumberField(:buttonStyle) = widget;
    final isEnabled = widget.onChanged != null;
    // If it gets disabled while somebody types, it has to forget that first.
    // This happens when the focus leaves it.
    final canChange = isEnabled || focusNode.hasFocus;
    _wasTooFar = _isTooFar;
    final step = _lastStep = _step;
    final isWrong =
        _wasTooFar ||
        widget.errorText != null ||
        RawInputDecorator.isErrorOf(context);
    Style lookIn(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: plainField(base, isWrong: isWrong),
      kind: (theme) => theme.fields,
      part: (theme) => theme.textField,
      own: widget.style,
      states: states,
    );
    var states = statesOf(isEnabled: isEnabled, isWrong: isWrong);
    var look = lookIn(states);
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: StyledField(
        labelText: widget.labelText,
        helperText: widget.helperText,
        errorText: widget.errorText,
        required: widget.required,
        enabled: isEnabled,
        focusNode: focusNode,
        labelStyle: widget.labelStyle,
        helperStyle: widget.helperStyle,
        semanticLabel: widget.semanticLabel,
        // On a phone, a tap on something else leaves the focus here. That
        // button should get the number that somebody has just typed.
        child: TextFieldTapRegion(
          onTapOutside: (_) => _take?.call(),
          child: RawNumberField(
            value: _value,
            onChanged: canChange ? _onChanged : null,
            min: widget.min,
            max: widget.max,
            step: step,
            // The keyboard of a phone depends on this. So it stays the same.
            fractionDigits:
                widget.fractionDigits ??
                math.max(
                  _decimalsOf(widget.step),
                  _decimalsOf(widget.min ?? 0),
                ),
            controller: controller,
            focusNode: focusNode,
            autofocus: widget.autofocus,
            fieldBuilder: (context, field) {
              _take = field.onEditingComplete;
              if (isEnabled) {
                // This one knows if the mouse is above a button.
                states = {
                  for (final state in field.states)
                    if (state != WidgetState.error) state,
                  if (isWrong) WidgetState.error,
                };
                look = lookIn(states);
              }
              return FieldInput(
                look: look,
                states: states,
                statesController: statesController,
                controller: controller,
                focusNode: focusNode,
                hintText: widget.hintText,
                prefixText: widget.prefixText,
                suffixText: widget.suffixText,
                hintStyle: widget.hintStyle,
                addOnStyle: widget.addOnStyle,
                enabled: canChange,
                keyboardType: field.keyboardType,
                inputFormatters: [_pastedNumber, ...field.inputFormatters],
                // Without this, the keyboard of a phone closes, and the field
                // takes the number because it loses the focus.
                onEditingComplete: isOnComputer
                    ? field.onEditingComplete
                    : null,
                builder: (input) =>
                    FieldPadding(look: look, states: states, child: input),
              );
            },
            buttonBuilder: (context, button) => RawTapTargetPadding(
              child: InnerButtonBox(
                icon: StyledGlyph(
                  button.isIncrement ? RawGlyph.add : RawGlyph.remove,
                ),
                states: button.states,
                canGrow: true,
                style: buttonStyle,
              ),
            ),
            layoutBuilder: (context, field, less, more) => FieldBox(
              look: look,
              states: states,
              isPadded: false,
              trailing: InnerButtons([
                InnerButtonPlace(style: buttonStyle, child: less),
                InnerButtonPlace(style: buttonStyle, child: more),
              ]),
              child: field,
            ),
          ),
        ),
      ),
    );
  }
}

/// How many decimals a [number] has, without any noise at its end.
int _decimalsOf(double number) =>
    switch (number.toStringAsFixed(10).split('.')) {
      [_, final decimals] => decimals.replaceFirst(RegExp(r'0+$'), '').length,
      _ => 0,
    };

/// Takes the number out of a text that somebody pastes, such as "12 kg".
final _pastedNumber = TextInputFormatter.withFunction((before, now) {
  final replaced = before.selection.isValid
      ? before.selection.end - before.selection.start
      : 0;
  final isPasted = now.text.length - before.text.length + replaced > 1;
  if (!isPasted) return now;
  final number = _noNumber.formatEditUpdate(before, now);
  return number.text.contains(_digit) ? number : now;
});

final _digit = RegExp(r'\p{Nd}', unicode: true);

/// Everything except for digits, signs, and what is between digits.
final _noNumber = FilteringTextInputFormatter.deny(
  RegExp('[^\\p{Nd}.,\u066B\u066C\u2019\'\\s\u2212-]', unicode: true),
);
