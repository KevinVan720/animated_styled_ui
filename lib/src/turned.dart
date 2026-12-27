import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The [look] of something upright for the same thing on its side: its width is
/// how high that is. So one style is enough for a scrollbar or a handle that
/// can be both.
Style turned(BuildContext context, Style look) {
  final EdgeInsets(:left, :top, :right, :bottom) = marginOf(context, look);
  return Style(
    width: look.height,
    height: look.width,
    minWidth: look.minHeight,
    maxWidth: look.maxHeight,
    minHeight: look.minWidth,
    maxHeight: look.maxWidth,
    margin: EdgeInsets.fromLTRB(top, left, bottom, right),
    color: look.color,
    gradient: look.gradient,
    image: look.image,
    overlayColor: look.overlayColor,
    shape: look.shape,
    side: look.side,
    shadows: look.shadows,
    insetShadows: look.insetShadows,
    outline: look.outline,
    opacity: look.opacity,
    motion: look.motion,
    painter: look.painter,
  );
}

/// How much space there is around something with this [look].
EdgeInsets marginOf(BuildContext context, Style look) =>
    paddingOf(context, Style(padding: look.margin));
