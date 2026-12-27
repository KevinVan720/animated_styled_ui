import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A box inside of a component that moves smoothly to each new [style].
///
/// It is a [StyledContainer.controlled] that also tells its content which color
/// the texts in it are going to have, and what is behind them. See [Ground].
class MovingBox extends StatelessWidget {
  /// Creates a box.
  const MovingBox({
    super.key,
    required this.style,
    this.states = const {},
    this.hidden = false,
    this.startsHidden = true,
    this.animations = const [],
    this.ground,
    this.onEnd,
    this.child,
  });

  /// What it looks like.
  final Style style;

  /// The states that it is in.
  final Set<WidgetState> states;

  /// Whether it goes away, see [StyledContainer.hidden].
  final bool hidden;

  /// Whether it comes from its [Style.hidden].
  final bool startsHidden;

  /// What it does on its way, see [StyledContainer.animations].
  final List<Keyframes> animations;

  /// The color of the box, if it has one of its own.
  final Color? ground;

  /// Called when it has come to rest.
  final VoidCallback? onEnd;

  /// What is in the box.
  final Widget? child;

  @override
  Widget build(BuildContext context) => StyledContainer.controlled(
    states: states,
    style: style,
    hidden: hidden,
    startsHidden: startsHidden,
    animations: animations,
    onEnd: onEnd,
    child: switch (child) {
      // There is no component in a text.
      null || Text() => child,
      final child => Ground.inBox(
        context,
        look: style,
        color: ground,
        child: child,
      ),
    },
  );
}
