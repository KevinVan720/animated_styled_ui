import 'dart:math';

import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A few toggles beside each other, of which any number can be on.
///
/// ```dart
/// StyledToggleGroup(
///   options: const {
///     TextStyles.bold: Icon(boldIcon, semanticLabel: 'Bold'),
///     TextStyles.italic: Icon(italicIcon, semanticLabel: 'Italic'),
///   },
///   values: textStyles,
///   onChanged: (values) => setState(() => textStyles = values),
///   semanticLabel: 'Text style',
/// )
/// ```
///
/// Each of them looks like a [StyledToggle]. Those that don't fit into the first
/// line are in the next one. The tab key stops at the group, and the arrow keys
/// go from one to the next.
///
/// If always one of them has to be on, use a `StyledSegmentedButton`.
class StyledToggleGroup<T extends Object> extends StatelessWidget {
  /// Creates a group of toggles.
  const StyledToggleGroup({
    super.key,
    required this.options,
    required this.values,
    required this.onChanged,
    this.multiple = true,
    this.isOptionEnabled,
    this.direction = Axis.horizontal,
    this.style,
    this.toggleStyle,
    this.semanticLabel,
  });

  /// The options, and what is in each toggle, such as a [Text] or an [Icon].
  final Map<T, Widget> options;

  /// What is on.
  final Set<T> values;

  /// Called with everything that is on. Without it, all toggles are disabled.
  final ValueChanged<Set<T>>? onChanged;

  /// Whether several of them can be on. Otherwise, turning one on turns the
  /// other one off.
  final bool multiple;

  /// Whether somebody can use an option. Without it, that is always so.
  final bool Function(T option)? isOptionEnabled;

  /// Whether the toggles are beside or below each other.
  final Axis direction;

  /// What the box around the toggles looks like, on top of
  /// [StyledThemeData.toggleGroup].
  final Style? style;

  /// What each toggle looks like, on top of [StyledThemeData.toggle]. Its
  /// [Style.margin] is the space between them.
  final Style? toggleStyle;

  /// What a screen reader calls the whole group.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    assert(
      multiple || values.length <= 1,
      'Only one of them can be on, unless `multiple` is true.',
    );
    final base = BaseLook.of(context);
    final states = {
      if (onChanged == null) WidgetState.disabled,
      if (RawInputDecorator.isErrorOf(context)) WidgetState.error,
    };
    final box = lookOf(
      context,
      base: base,
      plain: Style(
        shape: base.corners(1.125),
        motion: base.motion,
        error: Style(side: BorderSide(color: base.error, width: 1.5)),
      ),
      part: (theme) => theme.toggleGroup,
      own: style,
      states: states,
    );
    final inBox = base.inside(box);
    Style toggle(Set<WidgetState> states) => ButtonBox.lookIn(
      context,
      states,
      base: inBox,
      kind: ButtonKind.toggle,
      plain: Style(
        // Nothing around them can be tapped, so they are as large as a finger
        // needs.
        minWidth: inBox.target,
        minHeight: max(40, inBox.target),
        margin: direction == Axis.horizontal
            ? const EdgeInsets.symmetric(horizontal: 2)
            : const EdgeInsets.symmetric(vertical: 2),
      ),
      style: toggleStyle,
    );
    return Place(
      look: box,
      child: Part(
        look: lookInside(box),
        states: states,
        ground: inBox.page,
        child: RawSegmentedButton<T>(
          options: options.keys.toList(),
          selected: values,
          onSelectionChanged: onChanged,
          multiSelectionEnabled: multiple,
          emptySelectionAllowed: true,
          isEnabled: isOptionEnabled,
          direction: direction,
          semanticLabel: semanticLabel,
          layoutBuilder: (context, toggles) => Flowing(
            direction: direction,
            lineSpacing: direction == Axis.horizontal ? 4 : 0,
            isCentered: true,
            motion: base.slowMotion,
            children: toggles,
          ),
          itemBuilder: (context, option, states) {
            final look = toggle(states);
            return Place(
              look: look,
              child: Semantics(
                selected: isOnIPhone
                    ? states.contains(WidgetState.selected)
                    : null,
                child: Part(
                  look: lookInside(look),
                  states: states,
                  child: Hug(child: IconsLikeText(child: options[option]!)),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
