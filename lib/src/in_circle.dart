import 'dart:math' show max, sqrt;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Puts some texts below each other in the middle of a circle. If there isn't
/// enough space for them, all of them get smaller.
///
/// They stay in one line, unless they are in [WholeWords].
class InCircle extends MultiChildRenderObjectWidget {
  /// Puts these [children] into a circle.
  const InCircle({super.key, required this.zoom, required super.children});

  /// How much larger somebody wants their letters to be.
  final double zoom;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderInCircle(zoom);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderInCircle).zoom = zoom;
  }
}

class _InCircleParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderInCircle extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _InCircleParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _InCircleParentData> {
  _RenderInCircle(this._zoom);

  double _zoom;
  set zoom(double value) {
    if (value == _zoom) return;
    _zoom = value;
    markNeedsLayout();
  }

  Matrix4 _transform = Matrix4.identity();
  final _layer = LayerHandle<TransformLayer>();

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _InCircleParentData) {
      child.parentData = _InCircleParentData();
    }
  }

  // Only the dial says how large it is.
  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => 0;

  @override
  double computeMaxIntrinsicHeight(double width) => 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  /// Tells the [WholeWords] in there how wide they can be.
  void _limit(RenderObject box, double width) {
    if (box is! _RenderWholeWords) {
      return box.visitChildren((child) => _limit(child, width));
    }
    if (box.most == width) return;
    box
      ..most = width
      ..markNeedsLayout();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final circle = size.shortestSide, children = getChildrenAsList();
    invokeLayoutCallback<BoxConstraints>(
      // So larger letters don't need more lines.
      (_) => _limit(this, circle * 0.75 * _zoom),
    );
    var width = 0.0, height = 0.0;
    for (final child in children) {
      child.layout(const BoxConstraints(), parentUsesSize: true);
      width = max(width, child.size.width);
      height += child.size.height;
    }
    var top = 0.0;
    for (final child in children) {
      (child.parentData! as _InCircleParentData).offset = Offset(
        (width - child.size.width) / 2,
        top,
      );
      top += child.size.height;
    }
    final diagonal = sqrt(width * width + height * height);
    final scale = diagonal > circle ? circle / diagonal : 1.0;
    _transform = Matrix4.translationValues(
      (size.width - width * scale) / 2,
      (size.height - height * scale) / 2,
      0,
    )..multiply(Matrix4.diagonal3Values(scale, scale, 1));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _layer.layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      defaultPaint,
      oldLayer: _layer.layer,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
    super.applyPaintTransform(child, transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            defaultHitTestChildren(result, position: position),
      );

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

/// A text in an [InCircle] that can have several lines. It only breaks between
/// its words.
///
/// The circle doesn't limit the boxes around it. So one of them can still be on
/// its way to another size, and this text already has its lines.
class WholeWords extends SingleChildRenderObjectWidget {
  /// Keeps the words of a text in one piece.
  const WholeWords({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords();
}

class _RenderWholeWords extends RenderProxyBox {
  /// How wide it can be if no word is wider than that.
  double most = double.infinity;

  BoxConstraints get _space => BoxConstraints(
    maxWidth: max(most, child!.getMinIntrinsicWidth(double.infinity)),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_space));

  @override
  void performLayout() {
    child!.layout(_space, parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }
}
