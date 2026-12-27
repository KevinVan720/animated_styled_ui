import 'dart:math' show max;

import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A label above a control, and a help or an error below it.
///
/// A `StyledTextField` and a `StyledSelect` already have one. With this, any
/// other control gets the same, also in a [RawForm] or a [Form]:
///
/// ```dart
/// RawFormField<bool>(
///   initialValue: false,
///   validator: (value) => value! ? null : 'Please accept the terms.',
///   builder: (field) => StyledField(
///     errorText: field.errorText,
///     child: StyledCheckbox(
///       value: field.value,
///       onChanged: field.didChange,
///       label: const Text('I accept the terms'),
///     ),
///   ),
/// )
/// ```
///
/// With a `focusNode` for the form field and the checkbox, a [RawForm] also
/// gives the checkbox the focus if it is wrong.
///
/// A screen reader says the texts together with the control. If there is an
/// [errorText], the control is in the state [WidgetState.error].
class StyledField extends StatefulWidget {
  /// Creates a label and a help around a control.
  const StyledField({
    super.key,
    this.labelText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.enabled = true,
    this.focusNode,
    this.labelStyle,
    this.helperStyle,
    this.semanticLabel,
    required this.child,
  });

  /// What the control is about.
  final String? labelText;

  /// What helps to fill it in. It is below the control.
  final String? helperText;

  /// What is wrong with it. Then this replaces the [helperText].
  final String? errorText;

  /// Whether it has to be filled in. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool required;

  /// Whether the control can be used.
  final bool enabled;

  /// The focus of the control, which gets it after a tap on the label.
  final FocusNode? focusNode;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel]. It has
  /// the same states as the control.
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  final Style? helperStyle;

  /// What a screen reader calls the control, if there is no [labelText].
  final String? semanticLabel;

  /// The control.
  final Widget child;

  @override
  State<StyledField> createState() => _StyledFieldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('labelText', labelText, defaultValue: null))
      ..add(StringProperty('helperText', helperText, defaultValue: null))
      ..add(StringProperty('errorText', errorText, defaultValue: null));
  }
}

class _StyledFieldState extends State<StyledField> {
  /// What is below the control, or was there before it closed.
  (Widget, bool)? _note;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return RawInputDecorator(
      labelText: widget.labelText ?? widget.semanticLabel,
      helperText: widget.helperText,
      errorText: widget.errorText,
      required: widget.required,
      enabled: widget.enabled,
      focusNode: widget.focusNode,
      builder: (context, parts) {
        final states = {
          if (!parts.enabled) WidgetState.disabled,
          if (parts.focused) WidgetState.focused,
          if (parts.isError) WidgetState.error,
        };
        final hasNote = (parts.error ?? parts.helper) != null;
        if (parts.error ?? parts.helper case final note?) {
          _note = (note, parts.hasError);
        }
        final noteStates = {
          if (!parts.enabled) WidgetState.disabled,
          if (_note?.$2 ?? false) WidgetState.error,
        };
        final noteLook = lookOf(
          context,
          base: base,
          plain: plainNote(base).merge(
            const Style(
              clipBehavior: Clip.hardEdge,
              hidden: Style(height: 0, opacity: 0),
            ),
          ),
          part: (theme) => theme.fieldHelper,
          own: widget.helperStyle,
          states: noteStates,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (parts.label case final label? when widget.labelText != null)
              Part(
                look: lookOf(
                  context,
                  base: base,
                  plain: Style(
                    padding: const EdgeInsets.only(bottom: 6),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    motion: base.motion,
                    disabled: BaseLook.disabled,
                  ),
                  part: (theme) => theme.fieldLabel,
                  own: widget.labelStyle,
                  states: states,
                ),
                states: states,
                child: widget.required
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(child: label),
                          const ExcludeSemantics(child: Text(' *')),
                        ],
                      )
                    : label,
              ),
            parts.control,
            LazyContainer(
              states: noteStates,
              startsHidden: false,
              hidden: !hasNote,
              onEnd: hasNote ? null : () => setState(() => _note = null),
              style: noteLook.merge(
                Style(motion: slideIn(context, noteLook.motion)),
              ),
              child: switch (_note) {
                // The box without a note is as wide as it can be. So it has to
                // be like that with one, too, or the control would move.
                final note? => Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: Semantics(
                    // Elsewhere, it is a hint of the control.
                    container: isComputerApp && hasNote,
                    label: isComputerApp
                        ? widget.errorText ?? widget.helperText
                        : null,
                    child: note.$1,
                  ),
                ),
                null => null,
              },
            ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

/// The look of a box that something is filled in.
///
/// Its border shows the focus. If something [isWrong], the border shows that,
/// and there is a ring around it for the focus.
Style plainField(BaseLook base, {required bool isWrong}) => Style(
  minHeight: max(40, base.target),
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  childAlignment: AlignmentDirectional.centerStart,
  color: base.tint(0),
  shape: base.corners(),
  side: BorderSide(color: base.tint(0.5)),
  motion: base.motion,
  hovered: Style(side: BorderSide(color: base.tint(0.75))),
  // As strong as for a text, so that somebody finds it at a glance.
  focused: isWrong
      ? base.focusRing
      : Style(side: BorderSide(color: base.accentText, width: 2)),
  error: Style(side: BorderSide(color: base.error, width: 1.5)),
  disabled: BaseLook.disabled,
);

/// The look of a text below something that helps, or says what is wrong.
Style plainNote(BaseLook base) => Style(
  padding: const EdgeInsets.only(top: 6),
  textStyle: TextStyle(fontSize: 12.5, color: base.tint(0.7)),
  motion: base.slowMotion,
  error: Style(textStyle: TextStyle(color: base.errorText)),
  disabled: BaseLook.disabled,
);

/// The look of a text that shows what belongs into an empty field.
Style plainHint(BaseLook base) => Style(
  textStyle: TextStyle(color: base.tint(0.62)),
  motion: base.motion,
);
