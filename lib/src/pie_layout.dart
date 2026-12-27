import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/morphing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A pie with the names of its slices.
///
/// These are beside it. If there isn't enough space for that, for example
/// because of large letters, they are below it.
class PieLayout extends MultiChildRenderObjectWidget {
  /// Puts a [legend] beside a [pie].
  PieLayout({
    super.key,
    required this.size,
    required this.legendWidth,
    required Widget pie,
    required Widget legend,
  }) : super(children: [pie, legend]);

  /// How large the pie is. It gets smaller if there is less space. Null is as
  /// large as it looks good, and [double.infinity] as large as possible.
  final Mix<double?> size;

  /// How much space the names need beside it.
  final double legendWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPieLayout(size, legendWidth, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderPieLayout).update(
      size,
      legendWidth,
      Directionality.of(context),
    );
  }
}

class _PieParentData extends ContainerBoxParentData<RenderBox> {}

/// Where everything is, and how high the legend can be at most.
typedef _Places = ({Size all, Rect pie, Rect legend, double most});

class _RenderPieLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PieParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PieParentData> {
  _RenderPieLayout(this._size, this._legendWidth, this._direction);

  Mix<double?> _size;
  double _legendWidth;
  TextDirection _direction;

  void update(Mix<double?> size, double legendWidth, TextDirection direction) {
    if (size == _size &&
        legendWidth == _legendWidth &&
        direction == _direction) {
      return;
    }
    _size = size;
    _legendWidth = legendWidth;
    _direction = direction;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _PieParentData) {
      child.parentData = _PieParentData();
    }
  }

  /// How large a pie usually is, and how small it can be to have its names
  /// beside it.
  static const _usual = 180.0, _least = 104.0;

  /// The space between both of them.
  static const _gap = 20.0;

  RenderBox get _pie => firstChild!;
  RenderBox get _legend => lastChild!;

  /// The places for this [size].
  _Places _placesOf(double? size, BoxConstraints limits, ChildLayouter layout) {
    final BoxConstraints(maxWidth: width, maxHeight: height) = limits;
    final isMirrored = _direction == TextDirection.rtl;
    // How large it should be, and what is enough if its names are beside it.
    final (wanted, least) = switch (size) {
      final size? when size.isFinite => (min(size, height), min(size, height)),
      // It takes everything. Below each other, both could be larger.
      _? when height.isFinite => (height, min(width, height) * 0.6),
      _ => (min(_usual, height), _least),
    };
    // How much of the width there is for a pie beside its names.
    final beside = width - _gap - _legendWidth;
    if (beside >= least) {
      final pie = min(wanted, beside), space = width - _gap - pie;
      final names = layout(
        _legend,
        BoxConstraints(minWidth: space, maxWidth: space, maxHeight: height),
      );
      return (
        all: limits.constrain(Size(width, max(pie, names.height))),
        pie: Offset(isMirrored ? width - pie : 0, 0) & Size.square(pie),
        legend:
            Offset(
              isMirrored ? 0 : pie + _gap,
              max(0, (pie - names.height) / 2),
            ) &
            Size(space, names.height),
        most: height,
      );
    }
    // Something of the pie should always be there.
    final most = height * 0.6;
    final names = layout(
      _legend,
      BoxConstraints(minWidth: width, maxWidth: width, maxHeight: most),
    );
    final gap = names.height == 0 ? 0 : _gap;
    final pie = max(0.0, min(min(wanted, width), height - gap - names.height));
    return (
      all: limits.constrain(Size(width, pie + gap + names.height)),
      pie: Offset((width - pie) / 2, 0) & Size.square(pie),
      legend: Offset(0, pie + gap) & Size(width, names.height),
      most: most,
    );
  }

  /// The places in this frame. If there are several sizes, everything is
  /// between the places for each of them.
  _Places _place(BoxConstraints limits, ChildLayouter layout) {
    final sizes = _size.shares.entries;
    if (sizes.length == 1) return _placesOf(sizes.single.key, limits, layout);
    var (all, pie, legend, most) = (Size.zero, Rect.zero, Rect.zero, 0.0);
    Rect add(Rect rect, Rect other, double share) => Rect.fromLTWH(
      rect.left + other.left * share,
      rect.top + other.top * share,
      rect.width + other.width * share,
      rect.height + other.height * share,
    );
    for (final MapEntry(key: size, value: share) in sizes) {
      final one = _placesOf(size, limits, ChildLayoutHelper.dryLayoutChild);
      all += Offset(one.all.width, one.all.height) * share;
      pie = add(pie, one.pie, share);
      legend = add(legend, one.legend, share);
      most += one.most * share;
    }
    layout(
      _legend,
      BoxConstraints(
        minWidth: legend.width,
        maxWidth: legend.width,
        maxHeight: most,
      ),
    );
    return (all: limits.constrain(all), pie: pie, legend: legend, most: most);
  }

  @override
  double computeMinIntrinsicWidth(double height) => _least;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _usual + _gap + _legendWidth;

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => getDryLayout(
    BoxConstraints(
      maxWidth: width.isFinite ? width : getMaxIntrinsicWidth(double.infinity),
    ),
  ).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).all;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  void performLayout() {
    final places = _place(constraints, ChildLayoutHelper.layoutChild);
    _pie.layout(BoxConstraints.tight(places.pie.size));
    (_pie.parentData! as _PieParentData).offset = places.pie.topLeft;
    (_legend.parentData! as _PieParentData).offset = places.legend.topLeft;
    size = places.all;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
