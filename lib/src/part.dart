import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// One box of a component, which moves smoothly to each new [look].
class Part extends StatelessWidget {
  /// Creates a box that is just there.
  const Part({
    super.key,
    required this.look,
    this.states = const {},
    this.child,
  }) : open = null;

  /// Creates a box that opens and closes along with something else, from its
  /// [Style.hidden] at 0 to its own style at 1.
  const Part.opening({
    super.key,
    required this.look,
    required Animation<double> this.open,
    this.states = const {},
    this.child,
  });

  /// What it looks like. This has to come from `lookOf`.
  final Style look;

  /// How open it is.
  final Animation<double>? open;

  /// The states of the component.
  final Set<WidgetState> states;

  /// What is in the box.
  final Widget? child;

  @override
  Widget build(BuildContext context) => StyledContainer.controlled(
    style: look,
    states: states,
    startsHidden: open == null,
    animations: [
      if (open case final open?)
        Keyframes([
          closedLookIn(context, look.hidden ?? const Style(opacity: 0))!,
          const Style(),
        ], timeline: StyleTimeline.animation(open)),
    ],
    child: child,
  );
}

/// Puts something in the middle, without taking more space than it needs.
class Hug extends StatelessWidget {
  /// Creates a box that is as large as its [child].
  const Hug({
    super.key,
    this.alignment = Alignment.center,
    required this.child,
  });

  /// Where the [child] is if there is more space.
  final AlignmentGeometry alignment;

  /// What is in the box.
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    widthFactor: 1,
    heightFactor: 1,
    child: child,
  );
}

/// Puts a component where its [look] wants it: with a margin, and somewhere in
/// the space that there is.
///
/// This is around everything that can be tapped, so nobody presses a button by
/// tapping beside it.
class Place extends StatelessWidget {
  /// Creates the space around a component.
  const Place({
    super.key,
    required this.look,
    this.usualWidth,
    this.height,
    required this.child,
  });

  /// How wide a field is where nothing limits it.
  static const fieldWidth = 240.0;

  /// The look of the component. The component itself only gets its
  /// `lookInside`.
  final Style look;

  /// If the component is as wide as it can be, then this is how wide it is
  /// where nothing limits that, such as in a [Row]. Then its [look] limits it
  /// here.
  final double? usualWidth;

  /// How high all of it is, if the component can't move to another height by
  /// itself.
  final double? height;

  /// The component.
  final Widget child;

  @override
  Widget build(BuildContext context) => StyledContainer.controlled(
    states: const {},
    style: Style(
      margin: look.margin,
      selfAlignment: look.selfAlignment,
      width: usualWidth == null ? null : look.width,
      minWidth: usualWidth == null ? null : look.minWidth,
      maxWidth: usualWidth == null ? null : look.maxWidth,
      height: height,
      motion: look.motion,
    ),
    child: switch (usualWidth) {
      final width? => LimitedBox(maxWidth: width, child: child),
      null => child,
    },
  );
}

/// Gives icons a size that goes with the texts around them, also while those
/// are growing.
class IconsLikeText extends StatelessWidget {
  /// Creates the surroundings of some icons.
  const IconsLikeText({super.key, required this.child});

  /// What the icons are in. It has to be in the box that says how large the
  /// texts are.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fontSize = DefaultTextStyle.of(context).style.fontSize ?? 14;
    return IconTheme.merge(
      data: IconThemeData(size: (fontSize * 1.3).roundToDouble()),
      child: child,
    );
  }
}
