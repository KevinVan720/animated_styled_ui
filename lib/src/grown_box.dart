import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The box of something that grows out of a button.
///
/// Its [child] says how large it is in the end, and is laid out like that from
/// the start.
class GrownBox extends StatelessWidget {
  /// Creates a box with this [look] that is as [open] as this says.
  const GrownBox({
    super.key,
    required this.growth,
    required this.open,
    required this.look,
    this.shadows,
    this.shade,
    this.isAsWideAsRows = false,
    required this.ground,
    required this.child,
  });

  /// What it knows about the button.
  final Growth growth;

  /// How open it is.
  final Animation<double> open;

  /// What it looks like in the end. If there is no button any more, it closes
  /// to the [Style.hidden] of this.
  final Style look;

  /// The shadows that it only has on its way, as a page needs them.
  final List<BoxShadow>? shadows;

  /// What makes everything behind it darker in the meantime. A dialog has a
  /// barrier for that, but a page doesn't.
  final Color? shade;

  /// Whether it is only as wide as the widest row in it.
  final bool isAsWideAsRows;

  /// The color of the box, for all components in it.
  final Color? ground;

  /// What is in the box.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget inside = LazyContainer(
      style: Style(
        width: look.width,
        height: look.height,
        minWidth: look.minWidth,
        maxWidth: look.maxWidth,
        minHeight: look.minHeight,
        maxHeight: look.maxHeight,
        padding: look.padding,
        childAlignment: look.childAlignment,
        motion: look.motion,
      ),
      startsHidden: false,
      child: child,
    );
    if (isAsWideAsRows) inside = IntrinsicWidth(child: inside);
    final slides = canSlide(context);
    return GrowingPopup(
      growth: growth,
      open: open,
      slides: slides,
      margin: (look.margin ?? EdgeInsets.zero).resolve(
        Directionality.of(context),
      ),
      shade: shade,
      child: ListenableBuilder(
        listenable: growth,
        builder: (context, inside) => MovingBox(
          // Its content is larger than the box until that is open.
          style: const Style(clipBehavior: Clip.antiAlias)
              .merge(withoutSpace(look))
              .copyWith(motion: growth.startsAnew ? StyleMotion.none : null),
          startsHidden: false,
          animations: growth.waysTo(
            open,
            slides: slides,
            color: look.color,
            closed: closedLookIn(context, look.hidden),
            shadows: shadows,
          ),
          ground: ground,
          child: inside,
        ),
        child: Grown(growth: growth, child: inside),
      ),
    );
  }
}
