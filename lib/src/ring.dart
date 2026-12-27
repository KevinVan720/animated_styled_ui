import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The [look] of a line around a circle, or of a part of it, such as the one of
/// a progress ring.
///
/// The line is the border of the box, inside of its shape. If the [look] has a
/// color or a gradient, this is the one of the line, and there is nothing in
/// the middle. So one color is enough here, too.
///
/// It goes clockwise from [begin] to [end]. At 0, it is at the top, and at 1 it
/// is there again. A line that starts before the top has a negative [begin].
Style ringLook(Style look, {double begin = 0, double end = 1}) {
  final shape = look.shape;
  final inShape = shape is OutlinedBorder ? shape.side : BorderSide.none;
  final line = DynamicBorderSide.fromBorderSide(look.side ?? inShape);
  final color = look.color ?? line.color;
  final length = (end - begin).clamp(0.0, 1.0);
  return withoutColors(lookInside(look)).merge(
    Style(
      side: line.copyWith(
        color: BaseLook.blend(
          look.overlayColor ?? const Color(0x00000000),
          color,
        ),
        gradient: look.gradient,
        // Otherwise, there would be a dot.
        style: length == 0 ? BorderStyle.none : null,
        endFraction: length,
        shiftFraction: begin % 1,
      ),
      outline: look.outline,
      textStyle: look.textStyle,
    ),
  );
}

/// The [look] of a ring, with what somebody has left out of its line.
///
/// A [BorderSide] is black if it doesn't get another color, so a style that
/// only makes the line thicker would make it black, too. It keeps its usual
/// [color] then. A black ring needs a black [Style.color].
///
/// The line also keeps its round ends, about which a [BorderSide] says nothing.
Style withUsualLine(Style look, {required Color color}) {
  final side = look.side;
  if (side == null) return look;
  final hasColor = side.color != const BorderSide().color;
  return look.merge(
    Style(
      side: DynamicBorderSide.fromBorderSide(side).copyWith(
        color: hasColor ? null : color,
        strokeCap: side is DynamicBorderSide ? null : StrokeCap.round,
      ),
    ),
  );
}
