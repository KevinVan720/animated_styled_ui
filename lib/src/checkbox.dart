import 'package:animated_styled_ui/src/choice.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/marks.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A box that can be checked, with an optional label beside it.
///
/// ```dart
/// StyledCheckbox(
///   value: isPacked,
///   onChanged: (isPacked) => setState(() => this.isPacked = isPacked),
///   label: const Text('Toothbrush'),
///   labelStyle: const Style(
///     selected: Style(
///       opacity: 0.5,
///       textStyle: TextStyle(decoration: TextDecoration.lineThrough),
///     ),
///   ),
/// )
/// ```
class StyledCheckbox extends StatelessWidget {
  /// Creates a checkbox.
  const StyledCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.isError = false,
    this.style,
    this.markStyle,
    this.labelStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether it is checked.
  ///
  /// If this is null, it has a dash instead of a check mark. That is for a
  /// checkbox that stands for several others, when only some of them are
  /// checked.
  final bool? value;

  /// Called with the new value. After a dash, that is true. Without it, the
  /// checkbox is disabled.
  final ValueChanged<bool>? onChanged;

  /// What it is about. A tap on it counts, too.
  final Widget? label;

  /// Whether it is wrong like that, for example if somebody has to accept
  /// something first. In a form field with an error, this is always the case.
  final bool isError;

  /// What the box looks like, on top of [StyledThemeData.checkbox]. While it is
  /// checked, it is in the state [WidgetState.selected], and so are the mark
  /// and the label.
  final Style? style;

  /// What the mark in the box looks like, on top of
  /// [StyledThemeData.checkboxMark]. With a [Style.shape], it can be anything
  /// else than a check mark.
  final Style? markStyle;

  /// What the box around the [label] looks like, on top of
  /// [StyledThemeData.checkboxLabel].
  final Style? labelStyle;

  /// What a screen reader says instead of the [label]. Without a label, a
  /// checkbox needs one.
  final String? semanticLabel;

  /// Lets you give the checkbox the focus.
  final FocusNode? focusNode;

  /// Whether the checkbox has the focus at the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style boxLook(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: plainChoice(
        base,
        isMarked: states.contains(WidgetState.selected),
      ).merge(Style(shape: base.corners(0.625, 7))),
      part: (theme) => theme.checkbox,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
    return RawTapTargetPadding(
      alignment: label == null
          ? AlignmentDirectional.center
          : AlignmentDirectional.centerStart,
      child: RawButton(
        role: RawButtonRole.checkbox,
        checked: value ?? false,
        mixed: value == null,
        selected: value != false,
        isError: isError || RawInputDecorator.isErrorOf(context),
        semanticLabel: semanticLabel,
        excludeSemantics: semanticLabel != null,
        focusNode: focusNode,
        autofocus: autofocus,
        onPressed: switch (onChanged) {
          final onChanged? => () => onChanged(!(value ?? false)),
          null => null,
        },
        builder: (context, states, _) => ChoiceRow(
          states: states,
          label: label,
          labelLook: lookOf(
            context,
            base: base,
            plain: plainChoiceLabel(
              base,
              const EdgeInsetsDirectional.only(start: 10),
            ),
            part: (theme) => theme.checkboxLabel,
            own: labelStyle,
            states: states,
          ),
          control: Part(
            look: boxLook(states),
            states: states,
            child: Center(
              child: Part(
                look: lookOf(
                  context,
                  base: base,
                  plain:
                      plainMark(
                        base,
                        box: boxLook({...states, WidgetState.selected}),
                      ).merge(
                        const Style(width: 12, height: 12, shape: CheckShape()),
                      ),
                  part: (theme) => theme.checkboxMark,
                  own: markStyle,
                  always: value == null
                      ? const Style(height: 2.5, shape: StadiumBorder())
                      : null,
                  states: states,
                ),
                states: states,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
