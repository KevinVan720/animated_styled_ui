import 'dart:math' show min;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets a scroll view fade at its left and its right side, but only where there
/// is more to see.
class SoftSides extends SingleChildRenderObjectWidget {
  /// Creates a scroll view with soft sides.
  const SoftSides({super.key, required this.position, required super.child});

  /// How far it is scrolled.
  final ScrollPosition position;

  @override
  SingleChildRenderObjectElement createElement() => _SoftSidesElement(this);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSoftSides(position);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSoftSides).position = position;
}

class _SoftSidesElement extends SingleChildRenderObjectElement
    with NotifiableElementMixin {
  _SoftSidesElement(super.widget);

  /// A position doesn't tell its listeners if there is more or less to see now.
  @override
  bool onNotification(Notification notification) {
    if (notification is ScrollMetricsNotification) {
      (renderObject as _RenderSoftSides).look();
    }
    return false;
  }
}

class _RenderSoftSides extends RenderProxyBox {
  _RenderSoftSides(this._position);

  ScrollPosition _position;
  set position(ScrollPosition value) {
    if (value == _position) return;
    if (attached) _position.removeListener(look);
    _position = value;
    if (attached) _position.addListener(look);
    look();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position.addListener(look);
  }

  @override
  void detach() {
    _position.removeListener(look);
    super.detach();
  }

  /// How long a side is.
  double get _length => min(24, size.width / 4);

  /// How much there is to see on the left and on the right, as a part of the
  /// [_length]. So a side fades as soon as it scrolls, not all at once.
  (double, double) get _more {
    if (!_position.hasContentDimensions || size.width == 0) return (0, 0);
    final ScrollPosition(:extentBefore, :extentAfter, :axisDirection) =
        _position;
    double share(double extent) => min(1, extent / _length);
    return axisDirection == AxisDirection.left
        ? (share(extentAfter), share(extentBefore))
        : (share(extentBefore), share(extentAfter));
  }

  (double, double) _painted = (0, 0);

  /// Paints it again if there is something else to see.
  void look() {
    if (hasSize && _more != _painted) markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final (left, right) = _painted = _more;
    if (left == 0 && right == 0) {
      layer = null;
      return super.paint(context, offset);
    }
    final length = _length / size.width;
    // Only how opaque these are matters.
    Color at(double share) => Color.fromRGBO(0, 0, 0, 1 - share);
    const all = Color(0xFF000000);
    layer = (layer as ShaderMaskLayer? ?? ShaderMaskLayer())
      ..shader = LinearGradient(
        colors: [at(left), all, all, at(right)],
        stops: [0, length, 1 - length, 1],
      ).createShader(Offset.zero & size)
      ..maskRect = offset & size
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(layer!, super.paint, offset);
  }
}
