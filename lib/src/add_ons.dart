import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Where something is in some [AddOns].
enum AddOnSlot {
  /// Before the text.
  prefix,

  /// The text itself.
  text,

  /// After the text.
  suffix,
}

/// What somebody types, with a short text before and after it on the same line.
///
/// If there is too little space, for example because of large letters, the short
/// texts give way.
class AddOns extends SlottedMultiChildRenderObjectWidget<AddOnSlot, RenderBox> {
  /// Puts a [prefix] and a [suffix] beside a [child].
  const AddOns({
    super.key,
    required this.prefix,
    required this.suffix,
    required this.child,
  });

  /// What is before and after the [child].
  final Widget prefix, suffix;

  /// What somebody types. It gets all of the space that is left.
  final Widget child;

  @override
  Iterable<AddOnSlot> get slots => AddOnSlot.values;

  @override
  Widget childForSlot(AddOnSlot slot) => switch (slot) {
    AddOnSlot.prefix => prefix,
    AddOnSlot.text => child,
    AddOnSlot.suffix => suffix,
  };

  @override
  SlottedContainerRenderObjectMixin<AddOnSlot, RenderBox> createRenderObject(
    BuildContext context,
  ) => _RenderAddOns(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderAddOns).direction = Directionality.of(context);
  }
}

typedef _Places = ({Size all, double line, List<Offset> offsets});

class _RenderAddOns extends RenderBox
    with SlottedContainerRenderObjectMixin<AddOnSlot, RenderBox> {
  _RenderAddOns(this._direction);

  /// How much of the space the short texts get at most.
  static const _most = 0.6;

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// How far the line that all of them stand on is from the top.
  double _line = 0;

  @override
  List<RenderBox> get children => [
    for (final slot in AddOnSlot.values) ?childForSlot(slot),
  ];

  _Places _place(
    BoxConstraints limits,
    ChildLayouter layout,
    ChildBaselineGetter lineOf,
  ) {
    final all = children;
    final [prefix, text, suffix] = all;
    final width = limits.maxWidth;
    final wants = [
      for (final child in [prefix, suffix])
        child.getMaxIntrinsicWidth(double.infinity),
    ];
    final wanted = wants[0] + wants[1];
    final part = wanted > width * _most ? width * _most / wanted : 1.0;
    final forPrefix = BoxConstraints(maxWidth: wants[0] * part);
    final forSuffix = BoxConstraints(maxWidth: wants[1] * part);
    final before = layout(prefix, forPrefix), after = layout(suffix, forSuffix);
    final forText = width.isFinite
        ? BoxConstraints.tightFor(
            width: max(0, width - before.width - after.width),
          )
        : const BoxConstraints();
    final sizes = [before, layout(text, forText), after];
    final lines = [
      for (final (index, limits) in [forPrefix, forText, forSuffix].indexed)
        lineOf(all[index], limits, TextBaseline.alphabetic) ??
            sizes[index].height,
    ];
    var above = 0.0, below = 0.0;
    for (final (index, size) in sizes.indexed) {
      // What is closed takes no space.
      if (size.width == 0 && all[index] != text) continue;
      above = max(above, lines[index]);
      below = max(below, size.height - lines[index]);
    }
    final size = limits.constrain(
      Size(before.width + sizes[1].width + after.width, above + below),
    );
    final offsets = <Offset>[];
    var start = 0.0;
    for (final (index, Size(width: part)) in sizes.indexed) {
      final x = switch (_direction) {
        TextDirection.ltr => start,
        TextDirection.rtl => size.width - start - part,
      };
      offsets.add(Offset(x, above - lines[index]));
      start += part;
    }
    return (all: size, line: above, offsets: offsets);
  }

  _Places _measure(BoxConstraints limits) => _place(
    limits,
    ChildLayoutHelper.dryLayoutChild,
    ChildLayoutHelper.getDryBaseline,
  );

  double _sum(double Function(RenderBox child) of) =>
      children.fold(0, (sum, child) => sum + of(child));

  @override
  double computeMinIntrinsicWidth(double height) =>
      _sum((child) => child.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _sum((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _measure(BoxConstraints(maxWidth: width)).all.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _measure(constraints).all;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _measure(constraints).line;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _line;

  @override
  void performLayout() {
    final places = _place(
      constraints,
      ChildLayoutHelper.layoutChild,
      ChildLayoutHelper.getBaseline,
    );
    for (final (index, child) in children.indexed) {
      (child.parentData! as BoxParentData).offset = places.offsets[index];
    }
    _line = places.line;
    size = places.all;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in children) {
      final place = (child.parentData! as BoxParentData).offset;
      context.paintChild(child, offset + place);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      children.any(
        (child) => result.addWithPaintOffset(
          offset: (child.parentData! as BoxParentData).offset,
          position: position,
          hitTest: (result, position) =>
              child.hitTest(result, position: position),
        ),
      );
}
