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
    return _visibilityIn(common);
  }

  /// How visible this place is in a [layer], from 0 to 1. What is around that
  /// doesn't count.
  double visibilityIn(Layer layer) => _visibilityIn({layer});

  double _visibilityIn(Set<Layer> around) {
    var visibility = 1.0;
    for (final layer in _around) {
      if (around.contains(layer)) return visibility;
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

/// Everything around a [node], from the inside to the outside, up to what is also
/// around the [other] one. Null if they are in different windows.
List<(RenderObject child, RenderObject parent)>? _around(
  RenderObject node,
  RenderObject other,
) {
  final common = {
    for (RenderObject? one = other; one != null; one = one.parent) one,
  };
  final around = <(RenderObject, RenderObject)>[];
  for (var child = node; ;) {
    final parent = child.parent;
    if (parent == null) return null;
    if (common.contains(parent)) return around;
    around.add((child, parent));
    child = parent;
  }
}

/// The part of a [node] that nothing around it cuts off, up to what is also
/// around the [other] one. Null if that is all of it.
Rect? visiblePartOf(RenderObject node, {required RenderObject other}) {
  final around = _around(node, other);
  if (around == null) return Rect.zero;
  Rect? part;
  for (final (child, parent) in around) {
    if (parent.describeApproximatePaintClip(child) case final clip?) {
      final way = node.getTransformTo(parent);
      if (way.determinant() == 0) return Rect.zero;
      final inside = MatrixUtils.inverseTransformRect(way, clip);
      part = part?.intersect(inside) ?? inside;
    }
  }
  return part;
}

/// Whether there is anything to see of a [node], as far as nothing hides it that
/// is also around the [other] one.
bool isInSight(RenderBox node, {required RenderObject other}) {
  final around = _around(node, other);
  if (around == null) return false;
  for (final (child, parent) in around) {
    if (!parent.paintsChild(child)) return false;
  }
  final part = visiblePartOf(node, other: other);
  return part == null || part.overlaps(Offset.zero & node.size);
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
