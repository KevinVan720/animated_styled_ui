import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays out some things one after the other, with an indicator behind one of
/// them.
///
/// Those that the indicator can go to have a [ComeAndGo.numberOf]. There can
/// be others between them, such as a title.
class Lane extends MultiChildRenderObjectWidget {
  /// Creates a lane.
  Lane({
    super.key,
    required this.place,
    this.direction = Axis.horizontal,
    required Widget indicator,
    required List<Widget> children,
  }) : numbers = [for (final child in children) ComeAndGo.numberOf(child)],
       super(children: [indicator, ...children]);

  /// The number of the one that has the indicator. Between two numbers, it is
  /// on its way from one to the other.
  final Glide place;

  /// Whether they are beside or below each other. In a row, they are in the
  /// middle of its height. In a column, they are as wide as it can be.
  final Axis direction;

  /// The number of each child, if it has one.
  final List<num?> numbers;

  @override
  RenderLane createRenderObject(BuildContext context) => RenderLane(
    place: place,
    direction: direction,
    numbers: numbers,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderLane renderObject) =>
      renderObject
        ..place = place
        ..direction = direction
        ..numbers = numbers
        ..textDirection = Directionality.of(context);
}

/// Where something in a lane is.
class LaneParentData extends ContainerBoxParentData<RenderBox> {}

/// See [Lane].
class RenderLane extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, LaneParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, LaneParentData> {
  /// Creates a lane.
  RenderLane({
    required this._place,
    required this._direction,
    required this.numbers,
    required this._textDirection,
  });

  /// See [Lane.place].
  Glide get place => _place;
  Glide _place;
  set place(Glide value) {
    // It may have changed without telling it.
    markNeedsLayout();
    if (value == _place) return;
    if (attached) _place.removeListener(markNeedsLayout);
    _place = value;
    if (attached) _place.addListener(markNeedsLayout);
  }

  /// See [Lane.direction].
  Axis get direction => _direction;
  Axis _direction;
  set direction(Axis value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// See [Lane.numbers].
  List<num?> numbers;

  /// The first one is on the left or on the right.
  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! LaneParentData) {
      child.parentData = LaneParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _place.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _place.removeListener(markNeedsLayout);
    super.detach();
  }

  bool get _isRow => direction == Axis.horizontal;

  /// All but the indicator.
  Iterable<RenderBox> get _children sync* {
    for (
      RenderBox? child = childAfter(firstChild!);
      child != null;
      child = childAfter(child)
    ) {
      yield child;
    }
  }

  double _sum(double Function(RenderBox child) length) =>
      _children.fold(0, (sum, child) => sum + length(child));

  double _most(double Function(RenderBox child) length) =>
      _children.fold(0, (most, child) => max(most, length(child)));

  @override
  double computeMinIntrinsicWidth(double height) =>
      (_isRow ? _sum : _most)((child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (_isRow ? _sum : _most)((child) => child.getMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) => _isRow
      ? _most((child) => child.getMinIntrinsicHeight(double.infinity))
      : _sum((child) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) => _isRow
      ? _most((child) => child.getMaxIntrinsicHeight(double.infinity))
      : _sum((child) => child.getMaxIntrinsicHeight(width));

  BoxConstraints _limitsFor(BoxConstraints constraints) {
    if (_isRow) return BoxConstraints(maxHeight: constraints.maxHeight);
    return BoxConstraints.tightFor(
      width: constraints.hasBoundedWidth
          ? constraints.maxWidth
          : max(
              constraints.minWidth,
              _most((child) => child.getMaxIntrinsicWidth(double.infinity)),
            ),
    );
  }

  Size _sizeFor(BoxConstraints constraints, ChildLayouter layout) {
    final limits = _limitsFor(constraints);
    var width = 0.0, height = 0.0;
    for (final child in _children) {
      final size = layout(child, limits);
      width = _isRow ? width + size.width : max(width, size.width);
      height = _isRow ? max(height, size.height) : height + size.height;
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeFor(constraints, ChildLayoutHelper.dryLayoutChild);

  /// The highest baseline of all of them.
  double? _baseline(
    double height,
    Size Function(RenderBox child) sizeOf,
    double? Function(RenderBox child) baselineOf,
  ) {
    double? highest;
    var top = 0.0;
    for (final child in _children) {
      final own = sizeOf(child).height;
      if (baselineOf(child) case final baseline?) {
        final here = baseline + (_isRow ? (height - own) / 2 : top);
        highest = highest == null ? here : min(highest, here);
      }
      top += own;
    }
    return highest;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _baseline(
    size.height,
    (child) => child.size,
    (child) => child.getDistanceToActualBaseline(baseline),
  );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final limits = _limitsFor(constraints);
    return _baseline(
      getDryLayout(constraints).height,
      (child) => child.getDryLayout(limits),
      (child) => child.getDryBaseline(limits, baseline),
    );
  }

  @override
  void performLayout() {
    size = _sizeFor(constraints, ChildLayoutHelper.layoutChild);
    var start = 0.0, largest = Size.zero;
    final places = <(num, double)>[];
    for (final (index, child) in _children.indexed) {
      final own = child.size;
      _put(child, own, start);
      final length = _isRow ? own.width : own.height;
      if (numbers[index] case final number?) {
        places.add((number, start + length / 2));
        largest = Size(
          max(largest.width, own.width),
          max(largest.height, own.height),
        );
      }
      start += length;
    }

    final indicator = firstChild!;
    indicator.layout(BoxConstraints.tight(largest));
    final middle = places.isEmpty ? 0.0 : _between(places, place.values.first);
    final length = _isRow ? largest.width : largest.height;
    _put(indicator, largest, middle - length / 2);
  }

  /// Where the middle of the indicator is if it is at this [number]. It can be
  /// on its way between two of the [places].
  static double _between(List<(num, double)> places, double number) {
    var (before, begin) = places.first;
    for (final (after, end) in places.skip(1)) {
      if (number <= after || after == places.last.$1) {
        return begin + (end - begin) * (number - before) / (after - before);
      }
      (before, begin) = (after, end);
    }
    return begin;
  }

  /// Puts a [child] with this [own] size as far as this from the start.
  void _put(RenderBox child, Size own, double start) {
    (child.parentData! as LaneParentData).offset = _isRow
        ? Offset(
            textDirection == TextDirection.ltr
                ? start
                : size.width - start - own.width,
            (size.height - own.height) / 2,
          )
        : Offset(0, start);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
