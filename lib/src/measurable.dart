import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Says how large something wants to be that only finds out while it gets its
/// place. Without this, it couldn't be in a table or in an `IntrinsicWidth`.
class Measurable extends SingleChildRenderObjectWidget {
  /// Creates something that is as wide as it can be, and usually has this
  /// [size].
  const Measurable({super.key, required this.size, super.child});

  /// Its height, and how wide it is if there is no limit.
  final Size size;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasurable(size);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasurable).usualSize = size;
  }
}

class _RenderMeasurable extends RenderProxyBox {
  _RenderMeasurable(this._usualSize);

  Size _usualSize;
  set usualSize(Size value) {
    if (value == _usualSize) return;
    _usualSize = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _usualSize.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _usualSize.width;

  @override
  double computeMinIntrinsicHeight(double width) => _usualSize.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _usualSize.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    Size(
      constraints.hasBoundedWidth ? constraints.maxWidth : _usualSize.width,
      _usualSize.height,
    ),
  );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;
}
