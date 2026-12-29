import 'dart:math' show max;

import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One or more [InnerButton]s at the end of a field. A `FieldBox` puts them a
/// little closer to the edge, so that their icons are where one without a
/// button would be.
class InnerButtons extends StatelessWidget {
  /// Creates some buttons beside each other.
  const InnerButtons(this.children, {super.key});

  /// The buttons.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: children);
}

/// A small button in something else, such as the cross in a search field or in
/// a chip, or the arrow that opens a list.
class InnerButton extends StatelessWidget {
  /// Creates a small button.
  const InnerButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.selected,
    this.isOpen,
    this.focusNode,
    this.autofocus = false,
    this.isFocusable = true,
    this.isThere = true,
    this.canGrow = false,
    this.alignment = Alignment.center,
    this.scale = 1,
    this.style,
  });

  /// How large it is without any style.
  static const size = 26.0;

  /// How large its icon is then, and how much space is around that.
  static const _fontSize = 13.0, _space = 4.0;

  /// How wide one at the end of a field is, and how much of that is beside its
  /// icon, on each side.
  static ({double width, double space}) extentIn(BuildContext context) {
    final icon = IconsLikeText.sizeIn(context, _fontSize);
    final target = RawTapTargets.of(context).sizeOn().width;
    final width = max(max(size, target), icon + 2 * _space);
    return (width: width, space: (width - icon) / 2);
  }

  /// What is in it, such as a `StyledGlyph`.
  final Widget icon;

  /// What a screen reader says.
  final String semanticLabel;

  /// What it does. Without it, it is disabled.
  final VoidCallback? onPressed;

  /// Whether it is on. With null, it doesn't stay on.
  final bool? selected;

  /// Whether what it opens is open. With null, it doesn't open anything.
  final bool? isOpen;

  /// The focus of the button.
  final FocusNode? focusNode;

  /// Whether it has the focus from the start.
  final bool autofocus;

  /// Whether the tab key stops at it. If a key does the same in the field that
  /// it is in, that would only be in the way.
  final bool isFocusable;

  /// Whether somebody needs it now. If not, it fades away, but its place stays
  /// empty, so nothing beside it moves.
  final bool isThere;

  /// Whether its icon is larger if somebody has larger letters on their device.
  /// It should be if it is beside a text.
  final bool canGrow;

  /// Where it is in the space around it that a finger can also touch.
  final AlignmentGeometry alignment;

  /// How large it is without any style, compared with others: 1 is as large as
  /// they are.
  final double scale;

  /// What only this one looks like, on top of [StyledThemeData.innerButton].
  final Style? style;

  /// Everything that such a button looks like.
  static Style lookIn(
    BuildContext context, {
    double scale = 1,
    Style? style,
    Set<WidgetState> states = const {},
  }) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: Style(
        minWidth: size * scale,
        minHeight: size * scale,
        padding: EdgeInsets.all(_space * scale),
        color: base.tint(0),
        shape: base.corners(0.75),
        textStyle: TextStyle(
          color: base.tint(0.72),
          fontSize: _fontSize * scale,
        ),
        motion: base.motion,
        focused: base.focusLine(),
        disabled: BaseLook.disabled,
        hidden: const Style(opacity: 0, scale: 0.6),
      ),
      part: (theme) => theme.innerButton,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = lookIn(
      context,
      scale: scale,
      style: style,
      states: {if (onPressed == null) WidgetState.disabled},
    );
    final button = RawTapTargetPadding(
      alignment: alignment,
      child: CanOpen(
        builder: (context, opener) => RawButton(
          onPressed: opener.around(onPressed),
          selected: selected ?? false,
          semanticSelected: selected,
          semanticLabel: semanticLabel,
          expanded: isOpen,
          focusNode: focusNode,
          autofocus: autofocus,
          builder: (context, states, child) => CursorComesBack(
            isOpen: isOpen ?? false,
            child: ExcludeSemantics(
              child: InnerButtonBox(
                icon: child!,
                states: states,
                canGrow: canGrow,
                scale: scale,
                style: style,
                opener: opener,
              ),
            ),
          ),
          child: icon,
        ),
      ),
    );
    return Place(
      look: look,
      child: MovingBox(
        startsHidden: false,
        hidden: !isThere,
        style: Style(motion: look.motion, hidden: look.hidden),
        // If it has not always been there, the container gives it a size.
        child: Hug(
          child: ExcludeSemantics(
            excluding: !isThere,
            child: isFocusable
                ? button
                : ExcludeFocus(
                    // It takes no focus away from the field either.
                    child: button,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The margin of a small button that knows itself what a finger does.
class InnerButtonPlace extends StatelessWidget {
  /// Creates the space around a button.
  const InnerButtonPlace({super.key, this.style, required this.child});

  /// What only this one looks like, on top of [StyledThemeData.innerButton].
  final Style? style;

  /// The button, with an [InnerButtonBox] in it.
  final Widget child;

  @override
  Widget build(BuildContext context) => Place(
    look: InnerButton.lookIn(context, style: style),
    child: child,
  );
}

/// What an [InnerButton] looks like, for something that already knows itself
/// what a finger does.
class InnerButtonBox extends StatelessWidget {
  /// Creates the box around an [icon].
  const InnerButtonBox({
    super.key,
    required this.icon,
    required this.states,
    this.canGrow = false,
    this.scale = 1,
    this.style,
    this.opener,
  });

  /// What is in it, such as a `StyledGlyph`.
  final Widget icon;

  /// The states of the button.
  final Set<WidgetState> states;

  /// See [InnerButton.canGrow].
  final bool canGrow;

  /// How large it is without any style, compared with others.
  final double scale;

  /// What only this one looks like, on top of [StyledThemeData.innerButton].
  final Style? style;

  /// What finds it, see [Part.opener].
  final Opener? opener;

  @override
  Widget build(BuildContext context) => Part(
    look: lookInside(
      InnerButton.lookIn(context, scale: scale, style: style, states: states),
    ),
    states: states,
    appears: false,
    opener: opener,
    child: Hug(
      child: IconsLikeText(canGrow: canGrow, child: icon),
    ),
  );
}
