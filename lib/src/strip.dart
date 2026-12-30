import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays out some segments that are all as large as the largest one, with an
/// indicator behind one of them.
///
/// If they are beside each other and there is too little space for that, a
/// segment with a long word gets more of it than the others. If even that isn't
/// enough, they can be below each other instead.
class SegmentStrip extends MultiChildRenderObjectWidget {
  /// Creates a strip.
  SegmentStrip({
    super.key,
    required this.place,
    required this.direction,
    this.canStack = false,
    required Widget indicator,
    required List<Widget> segments,
  }) : super(children: [indicator, ...segments]);

  /// Where the indicator is, from 0 to the number of segments minus 1, and how
  /// much space there is around all of them.
  final Glide place;

  /// Whether the segments are beside or below each other.
  final Axis direction;

  /// Whether they are below each other if their words would break otherwise.
  final bool canStack;

  @override
  RenderSegmentStrip createRenderObject(BuildContext context) =>
      RenderSegmentStrip(
        place: place,
        direction: direction,
        canStack: canStack,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSegmentStrip renderObject,
  ) => renderObject
    ..place = place
    ..direction = direction
    ..canStack = canStack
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
    required this._canStack,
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

  /// See [SegmentStrip.canStack].
  bool get canStack => _canStack;
  bool _canStack;
  set canStack(bool value) {
    if (value == _canStack) return;
    _canStack = value;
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

  RenderBox? get _firstSegment => childAfter(firstChild!);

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

  /// How wide a segment is at least, so that none of its words breaks.
  static double _leastOf(RenderBox segment) =>
      segment.getMinIntrinsicWidth(double.infinity);

  /// Whether they are beside each other if there is this much [space].
  bool _isRowIn(double space) =>
      direction == Axis.horizontal &&
      (!canStack ||
          _segments.fold(0.0, (sum, segment) => sum + _leastOf(segment)) <=
              space + 0.01);

  /// The width of each segment if they have this much space together: the same
  /// one for all of them, as long as no word in them needs more.
  List<double> _sharesOf(double width) {
    final least = [for (final child in _segments) _leastOf(child)];
    final sum = least.fold(0.0, (sum, length) => sum + length);
    // Then all of them have to break their words.
    if (sum >= width && sum > 0) {
      return [for (final length in least) length * width / sum];
    }
    final wide = <int>{};
    var rest = width;
    while (true) {
      final share = rest / (least.length - wide.length);
      final more = [
        for (final (index, length) in least.indexed)
          if (length > share && !wide.contains(index)) index,
      ];
      if (more.isEmpty) {
        return [
          for (final (index, length) in least.indexed)
            wide.contains(index) ? length : share,
        ];
      }
      for (final index in more) {
        wide.add(index);
        rest -= least[index];
      }
    }
  }

  /// Whether the segments are beside each other, how wide each of them is, how
  /// high all of them are, and then the size of the whole strip.
  ({bool isRow, List<double> widths, double height, Size whole}) _sizesFor(
    BoxConstraints constraints,
  ) {
    final padding = place.padding, count = max(1, _segments.length);
    final inner = constraints.deflate(padding);
    final isRow = _isRowIn(inner.maxWidth);
    final across = isRow ? count : 1, down = isRow ? 1 : count;

    final width = max(
      inner.minWidth / across,
      min(
        inner.maxWidth / across,
        _largest((child) => child.getMaxIntrinsicWidth(double.infinity)),
      ),
    );
    final widths = isRow
        ? _sharesOf(width * count)
        : [for (final _ in _segments) width];
    var highest = 0.0;
    for (final (index, child) in _segments.indexed) {
      highest = max(highest, child.getMaxIntrinsicHeight(widths[index]));
    }
    final height = max(
      inner.minHeight / down,
      min(inner.maxHeight / down, highest),
    );
    return (
      isRow: isRow,
      widths: widths,
      height: height,
      whole: constraints.constrain(
        padding.inflateSize(Size(width * across, height * down)),
      ),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      place.padding.horizontal +
      (direction == Axis.horizontal
          ? _segments.fold(0.0, (sum, child) => sum + _leastOf(child))
          : _largest(_leastOf));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _sizesFor(const BoxConstraints()).whole.width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _sizesFor(BoxConstraints(maxWidth: width)).whole.height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizesFor(constraints).whole;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final (isRow: _, :widths, :height, whole: _) = _sizesFor(constraints);
    final line = _firstSegment?.getDryBaseline(
      BoxConstraints.tight(Size(widths.first, height)),
      baseline,
    );
    return line == null ? null : line + place.padding.top;
  }

  @override
  void performLayout() {
    final (:isRow, :widths, :height, :whole) = _sizesFor(constraints);
    size = whole;
    final padding = place.padding;
    void put(RenderBox child, {required Rect at}) {
      child.layout(BoxConstraints.tight(at.size));
      (child.parentData! as StripParentData).offset = Offset(
        isRow && textDirection == TextDirection.rtl
            ? size.width - padding.right - at.right
            : padding.left + at.left,
        padding.top + at.top,
      );
    }

    final places = <Rect>[];
    var start = 0.0;
    for (final (index, child) in _segments.indexed) {
      final here = isRow ? Offset(start, 0) : Offset(0, start);
      places.add(here & Size(widths[index], height));
      start += isRow ? widths[index] : height;
      put(child, at: places.last);
    }
    // It is on its way from one to another, or a little further than that.
    final last = places.length - 1, number = place.values.first;
    if (last < 0) return put(firstChild!, at: Rect.zero);
    final before = number.floor().clamp(0, max<int>(0, last - 1));
    final from = places[before], to = places[min(before + 1, last)];
    put(firstChild!, at: _between(from, to, number - before));
  }

  /// A place between two others, or behind one of them.
  static Rect _between(Rect a, Rect b, double part) {
    double at(double a, double b) => a + (b - a) * part;
    return Rect.fromLTWH(
      at(a.left, b.left),
      at(a.top, b.top),
      max(0, at(a.width, b.width)),
      max(0, at(a.height, b.height)),
    );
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
