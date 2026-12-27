import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// One of several things in the same place, such as the two icons of a button
/// that shows and hides something. If it is another one, they fade.
class OneOf extends StatelessWidget {
  /// Shows the one with this [index].
  const OneOf(
    this.index, {
    super.key,
    required this.motion,
    required this.children,
  });

  /// Which one can be seen.
  final int index;

  /// How they fade.
  final StyleMotion? motion;

  /// All of them. The largest one says how much space there is.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      for (final (index, child) in children.indexed)
        MovingBox(
          startsHidden: false,
          hidden: index != this.index,
          style: Style(motion: motion, hidden: const Style(opacity: 0)),
          child: child,
        ),
    ],
  );
}
