import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph;

/// The arrow of something that opens. While that [isOpen], it points up.
class TurningArrow extends StatelessWidget {
  /// Creates an arrow.
  const TurningArrow({
    super.key,
    required this.isOpen,
    this.closedTurns = 0,
    this.openTurns = 0.5,
    this.isShown = true,
    this.child = const StyledGlyph(RawGlyph.expand),
  });

  /// Whether it has turned.
  final bool isOpen;

  /// How far it is turned before and after that. 1 is all the way around.
  final double closedTurns, openTurns;

  /// Whether there is something to open. Otherwise there is only the space for
  /// the arrow.
  final bool isShown;

  /// The arrow.
  final Widget child;

  @override
  Widget build(BuildContext context) => MovingBox(
    style: Style(
      turns: isOpen ? openTurns : closedTurns,
      opacity: isShown ? 1 : 0,
      motion: motionIn(context, BaseLook.of(context).slowMotion),
    ),
    child: child,
  );
}

/// The same arrow at the end of a field that is a button as a whole. It looks
/// like the one in a field with a button for that, and is at the same place.
class FieldArrow extends InnerButtons {
  /// Creates an arrow. The list of the field can be open.
  FieldArrow({super.key, required bool isOpen})
    : super([
        Builder(
          builder: (context) {
            final look = InnerButton.lookIn(context);
            return SizedBox(
              width: InnerButton.extentIn(context).width,
              child: Center(
                heightFactor: 1,
                child: Part(
                  look: Style(textStyle: look.textStyle, motion: look.motion),
                  child: IconsLikeText(child: TurningArrow(isOpen: isOpen)),
                ),
              ),
            );
          },
        ),
      ]);
}
