import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Says how large something wants to be that only finds out while it gets its
/// place. Without this, it couldn't be in a table or in an `IntrinsicWidth`.
class Measurable extends SingleChildRenderObjectWidget {
  /// Creates something that usually has this [size].
  const Measurable({
    super.key,
    required this.size,
    this.baseline,
    this.widthIn,
    this.heightIn,
    super.child,
  });

  /// Its height, and how wide it is if there is no limit.
  final Size size;

  /// How far the baseline of its texts is from its top. Without this, it can't
  /// be on one line with other texts.
  final double? baseline;

  /// How wide it is if it can only be as wide as this. Without this, it takes
  /// all of that.
  final double Function(double maxWidth)? widthIn;

  /// How high it is if it has this width, if that isn't always the same.
  final double Function(double width)? heightIn;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasurable(size, baseline, widthIn, heightIn);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasurable)
      ..usualSize = size
      ..baseline = baseline
      ..widthIn = widthIn
      ..heightIn = heightIn;
  }
}

class _RenderMeasurable extends RenderProxyBox {
  _RenderMeasurable(
    this._usualSize,
    this._baseline,
    this._widthIn,
    this._heightIn,
  );

  Size _usualSize;
  set usualSize(Size value) {
    if (value == _usualSize) return;
    _usualSize = value;
    markNeedsLayout();
  }

  double? _baseline;
  set baseline(double? value) {
    if (value == _baseline) return;
    _baseline = value;
    markNeedsLayout();
  }

  double Function(double maxWidth)? _widthIn;
  set widthIn(double Function(double maxWidth)? value) {
    if (value == _widthIn) return;
    _widthIn = value;
    markNeedsLayout();
  }

  double Function(double width)? _heightIn;
  set heightIn(double Function(double width)? value) {
    if (value == _heightIn) return;
    _heightIn = value;
    markNeedsLayout();
  }

  double _heightOf(double width) => width.isFinite
      ? _heightIn?.call(width) ?? _usualSize.height
      : _usualSize.height;

  @override
  double computeMinIntrinsicWidth(double height) => _usualSize.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _usualSize.width;

  @override
  double computeMinIntrinsicHeight(double width) => _heightOf(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightOf(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final BoxConstraints(:hasBoundedWidth, :maxWidth) = constraints;
    final width = hasBoundedWidth
        ? _widthIn?.call(maxWidth) ?? maxWidth
        : _usualSize.width;
    return constraints.constrain(Size(width, _heightOf(width)));
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _baseline;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;
}
