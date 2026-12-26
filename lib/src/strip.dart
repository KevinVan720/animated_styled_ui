import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays out some segments that are all as large as the largest one, with an
/// indicator behind one of them.
class SegmentStrip extends MultiChildRenderObjectWidget {
  /// Creates a strip.
  SegmentStrip({
    super.key,
    required this.place,
    required this.direction,
    Widget? indicator,
    required List<Widget> segments,
  }) : hasIndicator = indicator != null,
       super(children: [?indicator, ...segments]);

  /// Where the indicator is, from 0 to the number of segments minus 1, and how
  /// much space there is around all of them.
  final Glide place;

  /// Whether the segments are beside or below each other.
  final Axis direction;

  /// Whether the first child is the indicator.
  final bool hasIndicator;

  @override
  RenderSegmentStrip createRenderObject(BuildContext context) =>
      RenderSegmentStrip(
        place: place,
        direction: direction,
        hasIndicator: hasIndicator,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSegmentStrip renderObject,
  ) => renderObject
    ..place = place
    ..direction = direction
    ..hasIndicator = hasIndicator
    ..textDirection = Directionality.of(context);
}

/// Where something in a strip is.
class StripParentData extends ContainerBoxParentData<RenderBox> {}

/// See [SegmentStrip].
class RenderSegmentStrip extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, StripParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, StripParentData> {
  /// Creates a strip.
  RenderSegmentStrip({
    required this._place,
    required this._direction,
    required this._hasIndicator,
    required this._textDirection,
  });

  /// See [SegmentStrip.place].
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

  /// See [SegmentStrip.direction].
  Axis get direction => _direction;
  Axis _direction;
  set direction(Axis value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// See [SegmentStrip.hasIndicator].
  bool get hasIndicator => _hasIndicator;
  bool _hasIndicator;
  set hasIndicator(bool value) {
    if (value == _hasIndicator) return;
    _hasIndicator = value;
    markNeedsLayout();
  }

  /// The first segment is on the left or on the right.
  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! StripParentData) {
      child.parentData = StripParentData();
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

  RenderBox? get _firstSegment =>
      hasIndicator && firstChild != null ? childAfter(firstChild!) : firstChild;

  Iterable<RenderBox> get _segments sync* {
    for (
      RenderBox? child = _firstSegment;
      child != null;
      child = childAfter(child)
    ) {
      yield child;
    }
  }

  double _largest(double Function(RenderBox segment) length) =>
      _segments.fold(0.0, (largest, segment) => max(largest, length(segment)));

  /// How large each segment is, and then the whole strip.
  (Size, Size) _sizesFor(BoxConstraints constraints) {
    final padding = place.padding, count = max(1, _segments.length);
    final inner = constraints.deflate(padding);
    final isRow = direction == Axis.horizontal;
    final across = isRow ? count : 1, down = isRow ? 1 : count;

    final width = max(
      inner.minWidth / across,
      min(
        inner.maxWidth / across,
        _largest((child) => child.getMaxIntrinsicWidth(double.infinity)),
      ),
    );
    final height = max(
      inner.minHeight / down,
      min(
        inner.maxHeight / down,
        _largest((child) => child.getMaxIntrinsicHeight(width)),
      ),
    );
    return (
      Size(width, height),
      constraints.constrain(
        padding.inflateSize(Size(width * across, height * down)),
      ),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      place.padding.horizontal +
      _largest((child) => child.getMinIntrinsicWidth(double.infinity)) *
          (direction == Axis.horizontal ? _segments.length : 1);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _sizesFor(const BoxConstraints()).$2.width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _sizesFor(BoxConstraints(maxWidth: width)).$2.height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizesFor(constraints).$2;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final (segment, _) = _sizesFor(constraints);
    final line = _firstSegment?.getDryBaseline(
      BoxConstraints.tight(segment),
      baseline,
    );
    return line == null ? null : line + place.padding.top;
  }

  @override
  void performLayout() {
    final (segment, whole) = _sizesFor(constraints);
    size = whole;
    final padding = place.padding, isRow = direction == Axis.horizontal;
    Offset at(double index) => Offset(
      isRow
          ? textDirection == TextDirection.ltr
                ? padding.left + index * segment.width
                : size.width - padding.right - (index + 1) * segment.width
          : padding.left,
      padding.top + (isRow ? 0 : index * segment.height),
    );

    for (final (index, child) in _segments.indexed) {
      child.layout(BoxConstraints.tight(segment));
      (child.parentData! as StripParentData).offset = at(index.toDouble());
    }
    if (hasIndicator) {
      firstChild!.layout(BoxConstraints.tight(segment));
      (firstChild!.parentData! as StripParentData).offset = at(
        place.values.first,
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  /// A tap on the space around the segments is for the closest one, so all of
  /// the control can be tapped.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    RenderBox? closest;
    Offset inside = Offset.zero;
    double least = double.infinity;
    for (final child in _segments) {
      final area = (child.parentData! as StripParentData).offset & child.size;
      if (area.isEmpty) continue;
      final point = Offset(
        position.dx.clamp(area.left, area.right - 0.01),
        position.dy.clamp(area.top, area.bottom - 0.01),
      );
      final distance = (point - position).distanceSquared;
      if (distance < least) (closest, inside, least) = (child, point, distance);
    }
    final child = closest;
    if (child == null) return false;
    return result.addWithPaintOffset(
      offset: (child.parentData! as StripParentData).offset,
      position: inside,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }
}
