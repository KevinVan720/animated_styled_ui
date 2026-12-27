import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shares its space between two parts beside each other, or below each other.
///
/// It fills all of the space that there is. Where nothing limits it, it is as
/// large as both need.
class SplitLayout extends MultiChildRenderObjectWidget {
  /// Creates two parts, and a handle in front of the gap between them.
  SplitLayout({
    super.key,
    required this.places,
    required this.axis,
    required this.usualFraction,
    required this.handleExtent,
    required this.onLimits,
    required Widget first,
    required Widget second,
    required Widget handle,
  }) : super(children: [first, second, handle]);

  /// How much of the space the first part has, how wide the gap between both
  /// is, and how wide each of them is at least.
  final Glide places;

  /// Where the second part is.
  final Axis axis;

  /// How much of the space the first part gets while this finds out how much
  /// both need.
  final double usualFraction;

  /// How wide the handle is, with everything that somebody can touch.
  final double handleExtent;

  /// Hears the smallest and the largest fraction whenever they change.
  final ValueChanged<(double least, double most)> onLimits;

  @override
  RenderSplit createRenderObject(BuildContext context) => RenderSplit(
    places: places,
    axis: axis,
    usualFraction: usualFraction,
    handleExtent: handleExtent,
    onLimits: onLimits,
    textDirection: Directionality.of(context),
    pixelRatio: MediaQuery.devicePixelRatioOf(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderSplit renderObject) =>
      renderObject
        ..places = places
        ..axis = axis
        ..usualFraction = usualFraction
        ..handleExtent = handleExtent
        ..onLimits = onLimits
        ..textDirection = Directionality.of(context)
        ..pixelRatio = MediaQuery.devicePixelRatioOf(context)
        ..checkPlaces();
}

class _SplitData extends ContainerBoxParentData<RenderBox> {}

/// See [SplitLayout].
class RenderSplit extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SplitData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SplitData> {
  /// Creates the space for two parts.
  RenderSplit({
    required this._places,
    required this._axis,
    required this._usualFraction,
    required this._handleExtent,
    required this.onLimits,
    required this._textDirection,
    required this._pixelRatio,
  });

  Glide _places;
  set places(Glide value) {
    if (value == _places) return;
    if (attached) _places.removeListener(markNeedsLayout);
    _places = value;
    if (attached) _places.addListener(markNeedsLayout);
    markNeedsLayout();
  }

  Axis _axis;
  set axis(Axis value) {
    if (value == _axis) return;
    _axis = value;
    markNeedsLayout();
  }

  double _usualFraction;
  set usualFraction(double value) {
    if (value == _usualFraction) return;
    _usualFraction = value;
    markNeedsLayout();
  }

  double _handleExtent;
  set handleExtent(double value) {
    if (value == _handleExtent) return;
    _handleExtent = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  double _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsLayout();
  }

  /// See [SplitLayout.onLimits].
  ValueChanged<(double least, double most)> onLimits;

  /// The limits that [onLimits] has heard last.
  (double, double) _told = (0, 1);

  /// How much space both parts have, how much of that the first one has now,
  /// and where the numbers of the last layout come from.
  double _total = 0, _first = 0;
  List<double> _shown = const [];

  /// Notices if the places have changed without telling it.
  void checkPlaces() {
    if (!listEquals(_shown, _places.values)) markNeedsLayout();
  }

  bool get _isRow => _axis == Axis.horizontal;

  bool get _isMirrored => _isRow && _textDirection == TextDirection.rtl;

  /// How far a point of all of this is from the end of the first part.
  double distanceTo(Offset point) {
    final along = _isRow ? point.dx : point.dy;
    return (_isMirrored ? size.width - along : along) - _first;
  }

  /// The fraction that moves the end of the first part by this [distance].
  double fractionAfter(double distance) {
    if (_total <= 0) return _places.goal.first;
    final (least, most) = _limitsIn(_total, _places.goal);
    return clampDouble(_first + distance, least, most) / _total;
  }

  /// How wide the first part can be if both have this [total] width. If there
  /// is not enough space for both, the second one gets less.
  static (double, double) _limitsIn(double total, List<double> places) {
    final [_, _, first, second] = places;
    final least = min(first, total);
    return (least, max(least, total - second));
  }

  /// Texts are only sharp if they start at a whole pixel of the screen.
  double _firstIn(double total) {
    final (least, most) = _limitsIn(total, _places.values);
    final first = clampDouble(total * _places.values.first, least, most);
    return (first * _pixelRatio).roundToDouble() / _pixelRatio;
  }

  double get _gap => _places.values[1];

  double _totalIn(double extent) => max(0, extent - _gap);

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _SplitData) child.parentData = _SplitData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _places.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _places.removeListener(markNeedsLayout);
    super.detach();
  }

  (RenderBox, RenderBox) get _parts => (firstChild!, childAfter(firstChild!)!);

  /// How long all of this is where nothing limits it: both parts have as much
  /// as they need. This stays the same while somebody drags the handle.
  double _extentFor(double Function(RenderBox child) need) {
    final (first, second) = _parts;
    final [_, gap, leastFirst, leastSecond] = _places.values;
    double of(RenderBox child, double part) =>
        part <= 0 ? 0 : need(child) / part;
    return gap +
        [
          leastFirst + leastSecond,
          of(first, _usualFraction),
          of(second, 1 - _usualFraction),
        ].reduce(max);
  }

  /// The higher one of both, if they share this [extent].
  double _acrossFor(
    double extent,
    double Function(RenderBox child, double extent) need,
  ) {
    final (first, second) = _parts;
    if (extent.isInfinite) {
      return max(need(first, extent), need(second, extent));
    }
    final total = _totalIn(extent), start = _firstIn(total);
    return max(need(first, start), need(second, max(0, total - start)));
  }

  @override
  double computeMinIntrinsicWidth(double height) => _isRow
      ? _extentFor((child) => child.getMinIntrinsicWidth(height))
      : _acrossFor(height, (child, it) => child.getMinIntrinsicWidth(it));

  @override
  double computeMaxIntrinsicWidth(double height) => _isRow
      ? _extentFor((child) => child.getMaxIntrinsicWidth(height))
      : _acrossFor(height, (child, it) => child.getMaxIntrinsicWidth(it));

  @override
  double computeMinIntrinsicHeight(double width) => _isRow
      ? _acrossFor(width, (child, it) => child.getMinIntrinsicHeight(it))
      : _extentFor((child) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) => _isRow
      ? _acrossFor(width, (child, it) => child.getMaxIntrinsicHeight(it))
      : _extentFor((child) => child.getMaxIntrinsicHeight(width));

  BoxConstraints _tight(double extent, {double min = 0, required double max}) =>
      _isRow
      ? BoxConstraints(
          minWidth: extent,
          maxWidth: extent,
          minHeight: min,
          maxHeight: max,
        )
      : BoxConstraints(
          minWidth: min,
          maxWidth: max,
          minHeight: extent,
          maxHeight: extent,
        );

  Size _sizeOf(double along, double across) =>
      _isRow ? Size(along, across) : Size(across, along);

  double _acrossOf(Size size) => _isRow ? size.height : size.width;

  /// How large all of it is.
  Size _sizeIn(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints constraints) sizeOf,
  ) {
    final (along, across) = _isRow
        ? (constraints.maxWidth, constraints.maxHeight)
        : (constraints.maxHeight, constraints.maxWidth);
    final extent = along.isFinite
        ? along
        : _extentFor(
            (child) => _isRow
                ? child.getMaxIntrinsicWidth(across)
                : child.getMaxIntrinsicHeight(across),
          );
    if (across.isFinite) return constraints.constrain(_sizeOf(extent, across));
    final (first, second) = _parts;
    final total = _totalIn(extent), start = _firstIn(total);
    double of(RenderBox child, double extent) =>
        _acrossOf(sizeOf(child, _tight(extent, max: double.infinity)));
    return constraints.constrain(
      _sizeOf(extent, max(of(first, start), of(second, total - start))),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeIn(constraints, (child, inner) => child.getDryLayout(inner));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  void performLayout() {
    size = _sizeIn(constraints, (child, inner) {
      child.layout(inner, parentUsesSize: true);
      return child.size;
    });
    final (first, second) = _parts;
    final across = _acrossOf(size), extent = _isRow ? size.width : size.height;
    _shown = _places.values;
    _total = _totalIn(extent);
    _first = _firstIn(_total);

    void place(RenderBox child, double start, double length) {
      child.layout(_tight(length, min: across, max: across));
      (child.parentData! as _SplitData).offset = _isRow
          ? Offset(_isMirrored ? extent - start - length : start, 0)
          : Offset(0, start);
    }

    place(first, 0, _first);
    place(second, _first + _gap, max(0, _total - _first));
    place(
      childAfter(second)!,
      _first + (_gap - _handleExtent) / 2,
      _handleExtent,
    );
    _tell();
  }

  void _tell() {
    final (least, most) = _limitsIn(_total, _places.goal);
    final limits = _total <= 0 ? (0.0, 1.0) : (least / _total, most / _total);
    if (limits == _told) return;
    _told = limits;
    // Nothing can be built again in the middle of a layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached && limits == _told) onLimits(limits);
    });
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
