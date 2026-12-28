import 'dart:math' show min;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something in a space, which gets as small as it has to be there.
///
/// This is like a [FittedBox], but it also works if there is no space at all,
/// for example while something opens.
class Scaled extends SingleChildRenderObjectWidget {
  /// Creates a space that scales its [child].
  const Scaled({
    super.key,
    this.alignment = Alignment.center,
    this.canGrow = false,
    required super.child,
  });

  /// Where it is in the space, if that is larger.
  final AlignmentGeometry alignment;

  /// Whether it also gets as large as the space.
  final bool canGrow;

  Alignment _alignmentIn(BuildContext context) =>
      alignment.resolve(Directionality.maybeOf(context));

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderScaled(_alignmentIn(context), canGrow);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderScaled)
        ..alignment = _alignmentIn(context)
        ..canGrow = canGrow;
}

class _RenderScaled extends RenderProxyBox {
  _RenderScaled(this._alignment, this._canGrow);

  Alignment _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  bool _canGrow;
  set canGrow(bool value) {
    if (value == _canGrow) return;
    _canGrow = value;
    markNeedsLayout();
  }

  Offset _place = Offset.zero;
  double _scale = 1;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(const BoxConstraints()));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    const free = BoxConstraints();
    final line = child!.getDryBaseline(free, baseline);
    if (line == null) return null;
    final (place, scale) = _placeIn(
      getDryLayout(constraints),
      child!.getDryLayout(free),
    );
    return place.dy + line * scale;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      switch (child!.getDistanceToActualBaseline(baseline)) {
        final line? => _place.dy + line * _scale,
        null => null,
      };

  @override
  void performLayout() {
    child!.layout(const BoxConstraints(), parentUsesSize: true);
    size = constraints.constrain(child!.size);
    final (place, scale) = _placeIn(size, child!.size);
    _place = place;
    _scale = scale;
  }

  (Offset place, double scale) _placeIn(Size space, Size size) {
    final scale = size.isEmpty
        ? 1.0
        : min(
            _canGrow ? double.infinity : 1.0,
            min(space.width / size.width, space.height / size.height),
          );
    return (_alignment.alongOffset(space - size * scale as Offset), scale);
  }

  Matrix4 get _transform =>
      Matrix4.translationValues(_place.dx, _place.dy, 0)
        ..scaleByDouble(_scale, _scale, 1, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 0) {
      layer = null;
    } else if (_scale == 1) {
      layer = null;
      context.paintChild(child!, offset + _place);
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _transform,
        (context, offset) => context.paintChild(child!, offset),
        oldLayer: layer as TransformLayer?,
      );
    }
  }
}
