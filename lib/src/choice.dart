import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/said_as.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Something small that can be chosen, such as a checkbox, and its label.
class ChoiceRow extends StatelessWidget {
  /// Puts a [label] beside a [control].
  const ChoiceRow({
    super.key,
    required this.control,
    required this.label,
    required this.labelLook,
    required this.semanticLabel,
    this.states = const {},
    this.isLabelFirst = false,
  });

  /// What shows whether it is chosen.
  final Widget control;

  /// What it is about. Without one, there is only the [control].
  final Widget? label;

  /// The look of the box around the [label].
  final Style labelLook;

  /// What a screen reader says instead of the [label].
  final String? semanticLabel;

  /// The states of the control.
  final Set<WidgetState> states;

  /// Whether the [label] comes before the [control].
  final bool isLabelFirst;

  @override
  Widget build(BuildContext context) {
    final around = context
        .dependOnInheritedWidgetOfExactType<ChoiceSurroundings>()
        ?.builder;
    final row = SaidAs(semanticLabel, child: _row);
    return around == null
        ? row
        : ChoiceSurroundings(
            builder: null,
            child: around(context, states, row),
          );
  }

  Widget get _row {
    if (label == null) return control;
    final part = Flexible(
      child: Part(
        look: labelLook,
        states: states,
        child: Hug(alignment: AlignmentDirectional.centerStart, child: label!),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: isLabelFirst ? [part, control] : [control, part],
    );
  }
}

/// Makes a checkbox, a radio or a switch larger, such as a whole row.
///
/// A tap on all of that counts, and a screen reader reads its texts as the name
/// of the control.
class ChoiceSurroundings extends InheritedWidget {
  /// Creates the surroundings of the control in the [child].
  const ChoiceSurroundings({
    super.key,
    required this.builder,
    required super.child,
  });

  /// Builds what is around the control while it is in these states. Without it,
  /// there is nothing.
  final Widget Function(
    BuildContext context,
    Set<WidgetState> states,
    Widget control,
  )?
  builder;

  @override
  bool updateShouldNotify(ChoiceSurroundings oldWidget) =>
      builder != oldWidget.builder;
}

/// The look of a label beside a control, which has this [space] in between.
Style plainChoiceLabel(BaseLook base, EdgeInsetsGeometry space) =>
    Style(padding: space, motion: base.motion, disabled: BaseLook.disabled);

/// The look of a small box that can be marked, and [isMarked] or not.
///
/// Somebody can have given the mark in it the color [mark].
Style plainChoice(
  BaseLook base, {
  required bool isMarked,
  required Color? mark,
}) {
  final fill = base.fillBelow(mark, base.accent);
  return Style(
    width: 20,
    height: 20,
    color: base.tint(0),
    side: BorderSide(color: isMarked ? fill : base.tint(0.5), width: 1.5),
    motion: base.motion,
    focused: base.focusRing,
    selected: Style(color: fill),
    error: Style(side: BorderSide(color: base.error, width: 1.5)),
    disabled: BaseLook.disabled,
  );
}

/// The look of the mark in such a [box], which is only there if it is chosen.
Style plainMark(BaseLook base, {required Style box}) => Style(
  color: base.on(box, base.onAccent),
  scale: 0,
  motion: base.motion,
  selected: Style(scale: 1, motion: base.popMotion),
);
