import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Some things beside each other in as many lines as they need, or each one in
/// its own line.
///
/// What has to go to another line moves there, and the space that all of them
/// take grows along. In a `ComeAndGo`, the space beside something also comes
/// and goes with it.
class Flowing extends StatefulWidget {
  /// Creates lines of [children].
  const Flowing({
    super.key,
    this.direction = Axis.horizontal,
    this.spacing = 0,
    this.lineSpacing = 0,
    this.isCentered = false,
    this.motion,
    required this.children,
  });

  /// Whether they are beside or below each other.
  final Axis direction;

  /// How much space there is between two of them that are in the same line, and
  /// how much there is between two lines.
  final double spacing, lineSpacing;

  /// Whether those that are below each other are in the middle, and not at the
  /// start.
  final bool isCentered;

  /// How they move to another line.
  final StyleMotion? motion;

  /// What is in the lines. With keys, each one also finds its new place if
  /// their order changes.
  final List<Widget> children;

  @override
  State<Flowing> createState() => _FlowingState();
}

class _FlowingState extends State<Flowing> with SingleTickerProviderStateMixin {
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Lines(
    direction: widget.direction,
    spacing: widget.spacing,
    lineSpacing: widget.lineSpacing,
    isCentered: widget.isCentered,
    textDirection: Directionality.of(context),
    motion: slideIn(context, widget.motion),
    rest: _rest,
    children: widget.children,
  );
}

class _Lines extends MultiChildRenderObjectWidget {
  const _Lines({
    required this.direction,
    required this.spacing,
    required this.lineSpacing,
    required this.isCentered,
    required this.textDirection,
    required this.motion,
    required this.rest,
    required super.children,
  });

  final Axis direction;
  final double spacing, lineSpacing;
  final bool isCentered;
  final TextDirection textDirection;
  final StyleMotion motion;

  /// How much is left of the way from where everything was before.
  final Glide rest;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLines(this, rest);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderLines).lines = this;
  }
}

class _LineData extends ContainerBoxParentData<RenderBox> {
  /// Where it belongs, from the start of the lines. Null until it has a place.
  Offset? place;

  /// How far away from there it was before that.
  Offset way = Offset.zero;
}

class _RenderLines extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _LineData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _LineData>,
        SortedForReader {
  _RenderLines(this._lines, this._rest);

  _Lines _lines;
  set lines(_Lines value) {
    final before = _lines;
    _lines = value;
    if (value.direction != before.direction ||
        value.spacing != before.spacing ||
        value.lineSpacing != before.lineSpacing ||
        value.isCentered != before.isCentered ||
        value.textDirection != before.textDirection) {
      markNeedsLayout();
    }
  }

  final Glide _rest;

  /// What was in which line the last time.
  List<(RenderBox, int)>? _before;

  /// The size that everybody has seen last, and how much larger than now it was
  /// before something went to another line.
  Size? _shown;
  Offset _more = Offset.zero;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _LineData) child.parentData = _LineData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _rest.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _rest.removeListener(markNeedsLayout);
    super.detach();
  }

  /// Finds the line of each child and its place there, and how large all of
  /// that is.
  (Size, Map<RenderBox, (Offset, int)>) _flow(
    double maxWidth,
    ChildLayouter layoutChild, {
    double minWidth = 0,
  }) {
    final places = <RenderBox, (Offset, int)>{};
    final space = BoxConstraints(maxWidth: maxWidth);
    final isColumn = _lines.direction == Axis.vertical;
    final widths = <RenderBox, double>{};
    var line = <(RenderBox, Size, double)>[], index = 0;
    var width = 0.0, top = 0.0, end = 0.0, gap = 0.0, height = 0.0;
    void endLine() {
      for (final (child, size, left) in line) {
        final down = isColumn ? 0.0 : (height - size.height) / 2;
        places[child] = (Offset(left, top + down), index);
      }
      top += height;
      index++;
      line = [];
      end = gap = height = 0;
    }

    for (var child = firstChild; child != null; child = childAfter(child)) {
      final size = layoutChild(child, space);
      if (line.isNotEmpty &&
          (isColumn || end + gap + size.width > maxWidth + 1e-6)) {
        endLine();
        top += _lines.lineSpacing;
      }
      line.add((child, size, end + gap));
      widths[child] = size.width;
      // Something that is about to be gone doesn't need the space before it.
      width = max(width, end + min(gap, size.width) + size.width);
      end += gap + size.width;
      gap = min(_lines.spacing, size.width);
      height = max(height, size.height);
    }
    endLine();
    if (isColumn && _lines.isCentered) {
      final all = max(width, minWidth);
      places.updateAll((child, it) {
        final (place, line) = it;
        return (place + Offset((all - widths[child]!) / 2, 0), line);
      });
    }
    return (Size(width, top), places);
  }

  /// How large it is while things are still on their way.
  Size _on(BoxConstraints constraints, Size size) =>
      constraints.constrain(size + _more * max(0, _rest.values.first));

  Size _sizeIn(double maxWidth) =>
      _flow(maxWidth, ChildLayoutHelper.dryLayoutChild).$1;

  @override
  double computeMinIntrinsicWidth(double height) {
    var width = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      width = max(width, child.getMinIntrinsicWidth(double.infinity));
    }
    return width;
  }

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _on(const BoxConstraints(), _sizeIn(double.infinity)).width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _on(const BoxConstraints(), _sizeIn(width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _on(constraints, _sizeIn(constraints.maxWidth));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final (_, places) = _flow(
      constraints.maxWidth,
      ChildLayoutHelper.dryLayoutChild,
    );
    final space = BoxConstraints(maxWidth: constraints.maxWidth);
    for (final MapEntry(key: child, value: (place, _)) in places.entries) {
      if (child.getDryBaseline(space, baseline) case final line?) {
        return place.dy + line;
      }
    }
    return null;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void performLayout() {
    final (goal, places) = _flow(
      constraints.maxWidth,
      ChildLayoutHelper.layoutChild,
      minWidth: constraints.minWidth,
    );
    final now = [
      for (final MapEntry(key: child, value: (_, line)) in places.entries)
        (child, line),
    ];
    if (!listEquals(now, _before)) {
      final left = _rest.values.first;
      for (final MapEntry(key: child, value: (place, _)) in places.entries) {
        final data = child.parentData! as _LineData;
        data.way = switch (data.place) {
          final before? => before + data.way * left - place,
          null => Offset.zero,
        };
      }
      if (_shown case final shown?) {
        _more = shown - goal as Offset;
        _rest
          ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
          ..moveTo(const [0], EdgeInsets.zero, _lines.motion);
      }
      _before = now;
    }
    _shown = size = _on(constraints, goal);
    final left = _rest.values.first;
    for (final MapEntry(key: child, value: (place, _)) in places.entries) {
      final data = child.parentData! as _LineData..place = place;
      final Offset(:dx, :dy) = place + data.way * left;
      data.offset = switch (_lines.textDirection) {
        TextDirection.ltr => Offset(dx, dy),
        TextDirection.rtl => Offset(size.width - child.size.width - dx, dy),
      };
    }
    sortAfter(_rest.isMoving ? Offset.zero & size : null);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitForReader(getChildrenAsList(), visitor);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
