import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Something in front of the page, with a content that scrolls if there is too
/// little space for it.
///
/// Its padding scrolls along, so nothing is cut off before the edge.
class Surface extends StatelessWidget {
  /// Creates a surface that is just there, or that opens along with [open].
  const Surface({
    super.key,
    required this.look,
    this.open,
    this.isScrollable = true,
    this.fillsHeight = false,
    this.header,
    required this.child,
  });

  /// What it looks like. This has to come from `lookInside`.
  final Style look;

  /// How open it is.
  final Animation<double>? open;

  /// Whether the [child] can scroll. If it does that itself, it only gets the
  /// padding.
  final bool isScrollable;

  /// Whether the [child] gets all of the height that there is.
  final bool fillsHeight;

  /// What stays above everything that scrolls.
  final Widget? header;

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget content = StyledContainer.controlled(
      states: const {},
      style: Style(
        padding: look.padding,
        childAlignment: look.childAlignment,
        motion: look.motion,
      ),
      child: child,
    );
    if (isScrollable) {
      // Without a controller, it takes the one of a sheet around it.
      content = SingleChildScrollView(child: content);
    }
    if (header case final header?) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(heightFactor: 1, child: header),
          Flexible(
            fit: fillsHeight ? FlexFit.tight : FlexFit.loose,
            child: content,
          ),
        ],
      );
    }
    final box = _withoutPadding(
      look,
      hidden: closedLookIn(context, look.hidden),
    );
    return switch (open) {
      final open? => Part.opening(look: box, open: open, child: content),
      null => Part(look: box, child: content),
    };
  }

  static Style _withoutPadding(Style look, {required Style? hidden}) => Style(
    margin: look.margin,
    width: look.width,
    height: look.height,
    minWidth: look.minWidth,
    maxWidth: look.maxWidth,
    minHeight: look.minHeight,
    maxHeight: look.maxHeight,
    color: look.color,
    gradient: look.gradient,
    image: look.image,
    overlayColor: look.overlayColor,
    shape: look.shape,
    side: look.side,
    shadows: look.shadows,
    insetShadows: look.insetShadows,
    outline: look.outline,
    clipBehavior: look.clipBehavior ?? Clip.antiAlias,
    opacity: look.opacity,
    backdropBlur: look.backdropBlur,
    offset: look.offset,
    offsetFraction: look.offsetFraction,
    scale: look.scale,
    turns: look.turns,
    transformAlignment: look.transformAlignment,
    textStyle: look.textStyle,
    textAlign: look.textAlign,
    mouseCursor: look.mouseCursor,
    motion: look.motion,
    painter: look.painter,
    hidden: hidden,
  );
}
