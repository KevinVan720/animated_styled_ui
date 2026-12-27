import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A thin line between two things, such as the groups of a menu.
class Line extends StatelessWidget {
  /// Creates a line as long as the space that there is.
  const Line({
    super.key,
    this.direction = Axis.horizontal,
    this.plain = const Style(),
    this.style,
  });

  /// Where it goes.
  final Axis direction;

  /// What is different about its built-in look here, such as a margin.
  final Style plain;

  /// Its own style, on top of `StyledThemeData.separator`.
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final isVertical = direction == Axis.vertical;
    return LimitedBox(
      maxWidth: Place.fieldWidth,
      // As high as the text or the icons beside it.
      maxHeight: 24,
      child: Part(
        look: lookOf(
          context,
          base: base,
          plain: Style(
            width: isVertical ? 1 : double.infinity,
            height: isVertical ? double.infinity : 1,
            color: base.tint(0.14),
            motion: base.motion,
          ).merge(plain),
          part: (theme) => styleFor(direction, theme.separator),
          own: style,
        ),
      ),
    );
  }

  /// The [style] of a horizontal line for one with this [direction]. What is
  /// above that is at the start of a vertical one.
  static Style? styleFor(Axis direction, Style? style) {
    if (style == null || direction == Axis.horizontal) return style;
    return Style(
      width: style.height,
      height: style.width,
      minWidth: style.minHeight,
      maxWidth: style.maxHeight,
      minHeight: style.minWidth,
      maxHeight: style.maxWidth,
      margin: _turned(style.margin),
      padding: _turned(style.padding),
      color: style.color,
      gradient: style.gradient,
      image: style.image,
      overlayColor: style.overlayColor,
      shape: style.shape,
      side: style.side,
      shadows: style.shadows,
      insetShadows: style.insetShadows,
      outline: style.outline,
      opacity: style.opacity,
      textStyle: style.textStyle,
      motion: style.motion,
      painter: style.painter,
    );
  }

  static EdgeInsetsGeometry? _turned(EdgeInsetsGeometry? space) {
    if (space == null) return null;
    final EdgeInsets(:left, :top, :right, :bottom) = space.resolve(
      TextDirection.ltr,
    );
    return EdgeInsetsDirectional.fromSTEB(top, left, bottom, right);
  }
}
