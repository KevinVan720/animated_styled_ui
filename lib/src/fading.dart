import 'package:flutter/rendering.dart';

/// Marks a place in the layers of the app, to find out what fades it.
///
/// This works for everything that there is: a dialog that closes, a page on its
/// way, a row that leaves a list, or whatever an app has around it.
class FadeMark {
  final _handle = LayerHandle<ContainerLayer>();

  /// Marks the place where the [context] is. Whatever paints this needs to be
  /// composited.
  void paint(PaintingContext context) =>
      context.addLayer(_handle.layer ??= ContainerLayer());

  /// How visible this place was in the last frame, from 0 to 1. What is around
  /// the [other] place as well doesn't count. Null if that wasn't there yet.
  double? visibilityBeside(FadeMark other) {
    final common = {...other._around};
    if (!common.any((layer) => layer.attached)) return null;
    var visibility = 1.0;
    for (final layer in _around) {
      if (common.contains(layer)) return visibility;
      if (layer case OpacityLayer(:final alpha?)) visibility *= alpha / 255;
    }
    // Nobody has painted it.
    return 0;
  }

  Iterable<Layer> get _around sync* {
    for (Layer? layer = _handle.layer; layer != null; layer = layer.parent) {
      yield layer;
    }
  }

  /// Gives the layer back.
  void dispose() => _handle.layer = null;
}

/// The part of a [node] that nothing around it cuts off, up to what is also
/// around the [other] one. Null if that is all of it.
Rect? visiblePartOf(RenderObject node, {required RenderObject other}) {
  final common = {
    for (RenderObject? one = other; one != null; one = one.parent) one,
  };
  Rect? part;
  for (
    RenderObject child = node, parent = node.parent!;
    !common.contains(parent);
    (child, parent) = (parent, parent.parent!)
  ) {
    if (parent.describeApproximatePaintClip(child) case final clip?) {
      final way = node.getTransformTo(parent);
      if (way.determinant() == 0) return Rect.zero;
      final inside = MatrixUtils.inverseTransformRect(way, clip);
      part = part?.intersect(inside) ?? inside;
    }
  }
  return part;
}

/// The way from one part of the app to any other one. Null if that is too small
/// to say.
///
/// [RenderObject.getTransformTo] is wrong for a target that isn't around it, as
/// soon as something is scaled or turned.
Matrix4? wayBetween(RenderObject from, RenderObject to) {
  final way = to.getTransformTo(null);
  return way.invert() == 0 ? null : (way..multiply(from.getTransformTo(null)));
}
