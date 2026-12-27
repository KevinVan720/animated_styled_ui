import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The same [shape] with other corners. What [change] gets are those that it
/// has in this [context].
///
/// This is null for something that has no radius for each corner, such as a
/// circle.
OutlinedBorder? withCorners(
  BuildContext context,
  ShapeBorder? shape,
  BorderRadius Function(BorderRadius corners) change,
) {
  BorderRadius changed(BorderRadiusGeometry corners) =>
      change(corners.resolve(Directionality.of(context)));
  return switch (shape) {
    RoundedRectangleBorder(:final borderRadius) => shape.copyWith(
      borderRadius: changed(borderRadius),
    ),
    RoundedSuperellipseBorder(:final borderRadius) => shape.copyWith(
      borderRadius: changed(borderRadius),
    ),
    ContinuousRectangleBorder(:final borderRadius) => shape.copyWith(
      borderRadius: changed(borderRadius),
    ),
    BeveledRectangleBorder(:final borderRadius) => shape.copyWith(
      borderRadius: changed(borderRadius),
    ),
    RectangleShapeBorder(:final borderRadius) => shape.copyWith(
      borderRadius: changed(borderRadius),
    ),
    RoundedRectangleShapeBorder(:final borderRadius) => shape.copyWith(
      borderRadius: changed(borderRadius),
    ),
    _ => null,
  };
}
