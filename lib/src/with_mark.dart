import 'dart:math' show sqrt1_2;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something with a mark at its corner, such as an icon with a number. The mark
/// takes no space.
class WithMark extends StatelessWidget {
  /// Puts a [mark] at the [corner] of a [child].
  const WithMark({
    super.key,
    required this.corner,
    required this.motion,
    required this.mark,
    required this.child,
  });

  /// Which corner that is.
  final AlignmentGeometry corner;

  /// How the mark goes to another corner.
  final StyleMotion? motion;

  /// What is at the corner, if there is something.
  final Widget? mark;

  /// What it is about.
  final Widget child;

  /// Where a [mark] of this size is on something of the size [on].
  ///
  /// The middle of a dot is on the edge of a round child. A longer mark starts
  /// at the same place, and grows away from the child.
  static Offset placeOf(
    Size mark, {
    required Size on,
    required Alignment corner,
  }) {
    final inset = on.shortestSide / 2 * (1 - sqrt1_2);
    final end = mark.shortestSide / 2;
    return corner.withinRect((Offset.zero & on).deflate(inset)) -
        corner.withinRect(Offset.zero & mark) +
        Offset(corner.x * (mark.width - end), corner.y * (mark.height - end));
  }

  @override
  Widget build(BuildContext context) {
    final corner = this.corner.resolve(Directionality.of(context));
    return Gliding(
      places: [corner.x, corner.y],
      motion: motion,
      builder: (context, corner) =>
          _Corner(corner: corner, children: [child, ?mark]),
    );
  }
}

/// Tells a badge whether it is on an icon. Then it has a line around it, to be
/// told apart from that.
class OnIcon extends InheritedWidget {
  /// Tells everything in the [child].
  const OnIcon({super.key, this.isTrue = true, required super.child});

  /// Whether it is on an icon.
  final bool isTrue;

  /// Whether what is here is on an icon.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnIcon>()?.isTrue ?? false;

  @override
  bool updateShouldNotify(OnIcon oldWidget) => isTrue != oldWidget.isTrue;
}

class _Corner extends MultiChildRenderObjectWidget {
  const _Corner({required this.corner, required super.children});

  /// The two numbers of an [Alignment].
  final Glide corner;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCorner(corner);

  /// The corner is always the same one, but it may have changed without telling
  /// it.
  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      renderObject.markNeedsLayout();
}

class _CornerParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderCorner extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CornerParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CornerParentData> {
  _RenderCorner(this._corner);

  final Glide _corner;

  RenderBox get _child => firstChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _CornerParentData) {
      child.parentData = _CornerParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _corner.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _corner.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _child.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _child.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _child.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _child.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _child.getDryLayout(constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _child.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _child.getDistanceToActualBaseline(baseline);

  @override
  void performLayout() {
    _child.layout(constraints, parentUsesSize: true);
    size = _child.size;
    final mark = childAfter(_child);
    if (mark == null) return;
    mark.layout(const BoxConstraints(), parentUsesSize: true);
    (mark.parentData! as _CornerParentData).offset = _placeOf(mark.size);
  }

  Offset _placeOf(Size mark) {
    final [x, y] = _corner.values;
    return WithMark.placeOf(mark, on: size, corner: Alignment(x, y));
  }

  /// A tap on the mark is one on what it belongs to.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _child.hitTest(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
