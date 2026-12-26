import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Some texts with a button.
///
/// The button is beside them. If it would take too much of their space there,
/// for example because of large letters, it is below them.
class Beside extends MultiChildRenderObjectWidget {
  /// Puts a [button] beside some [texts].
  Beside({super.key, required Widget texts, required Widget button})
    : super(children: [texts, button]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBeside(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderBeside).direction = Directionality.of(context);
  }
}

class _BesideParentData extends ContainerBoxParentData<RenderBox> {}

typedef _Places = ({Size all, Offset texts, Offset button});

class _RenderBeside extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BesideParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BesideParentData> {
  _RenderBeside(this._direction);

  /// How much of the width the button gets while the texts need several lines.
  static const _mostForButton = 0.4;
  static const _gapBeside = 12.0, _gapAbove = 4.0;

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _texts => firstChild!;
  RenderBox get _button => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _BesideParentData) {
      child.parentData = _BesideParentData();
    }
  }

  bool _isBeside(double width, double button) =>
      button <= width * _mostForButton ||
      _texts.getMaxIntrinsicWidth(double.infinity) + _gapBeside + button <=
          width;

  _Places _place(BoxConstraints limits, ChildLayouter layout) {
    final width = limits.maxWidth;
    final button = layout(_button, BoxConstraints(maxWidth: width));
    final isBeside = _isBeside(width, button.width);
    final texts = layout(
      _texts,
      BoxConstraints(
        maxWidth: isBeside ? width - button.width - _gapBeside : width,
      ),
    );
    final all = limits.constrain(
      isBeside
          ? Size(
              texts.width + _gapBeside + button.width,
              max(texts.height, button.height),
            )
          : Size(
              max(texts.width, button.width),
              texts.height + _gapAbove + button.height,
            ),
    );
    final isMirrored = _direction == TextDirection.rtl;
    double middle(Size size) => isBeside ? (all.height - size.height) / 2 : 0;
    return (
      all: all,
      texts: Offset(isMirrored ? all.width - texts.width : 0, middle(texts)),
      button: Offset(
        isMirrored ? 0 : all.width - button.width,
        isBeside ? middle(button) : texts.height + _gapAbove,
      ),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _texts.getMinIntrinsicWidth(double.infinity),
    _button.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _texts.getMaxIntrinsicWidth(double.infinity) +
      _gapBeside +
      _button.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    final button = _button.getMaxIntrinsicWidth(double.infinity);
    final height = _button.getMaxIntrinsicHeight(width);
    return _isBeside(width, button)
        ? max(_texts.getMaxIntrinsicHeight(width - button - _gapBeside), height)
        : _texts.getMaxIntrinsicHeight(width) + _gapAbove + height;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).all;

  @override
  void performLayout() {
    final places = _place(constraints, ChildLayoutHelper.layoutChild);
    (_texts.parentData! as _BesideParentData).offset = places.texts;
    (_button.parentData! as _BesideParentData).offset = places.button;
    size = places.all;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
