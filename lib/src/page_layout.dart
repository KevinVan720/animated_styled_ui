import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The parts of a page, in the order in which they are painted.
enum PageSlot {
  /// What the page is about. It gets the height that the others leave.
  body,

  /// What is below that.
  foot,

  /// What is above it.
  bar,

  /// What is in front of it, at the end of its last line.
  button,
}

/// Puts the parts of a page into their places.
class PageLayout
    extends SlottedMultiChildRenderObjectWidget<PageSlot, RenderBox> {
  /// Creates a page.
  const PageLayout({
    super.key,
    required this.fillsHeight,
    required this.buttonSpace,
    required this.buttonHeight,
    required this.bar,
    required this.body,
    required this.foot,
    required this.button,
  });

  /// Whether the page is as high as it can be, also if nothing makes it. If it
  /// isn't, a page in a sheet is only as high as what is in it.
  final bool fillsHeight;

  /// The space between the button and the edges of the page, or the foot.
  final EdgeInsets buttonSpace;

  /// Is told how high the button is, after the frame.
  final ValueNotifier<double> buttonHeight;

  /// The parts.
  final Widget? bar, body, foot, button;

  @override
  Iterable<PageSlot> get slots => PageSlot.values;

  @override
  Widget? childForSlot(PageSlot slot) => switch (slot) {
    PageSlot.bar => bar,
    PageSlot.body => body,
    PageSlot.foot => foot,
    PageSlot.button => button,
  };

  @override
  SlottedContainerRenderObjectMixin<PageSlot, RenderBox> createRenderObject(
    BuildContext context,
  ) => _RenderPage(
    fillsHeight: fillsHeight,
    buttonSpace: buttonSpace,
    buttonHeight: buttonHeight,
    direction: Directionality.of(context),
  );

  @override
  void updateRenderObject(
    BuildContext context,
    SlottedContainerRenderObjectMixin<PageSlot, RenderBox> renderObject,
  ) {
    (renderObject as _RenderPage)
      ..fillsHeight = fillsHeight
      ..buttonSpace = buttonSpace
      ..direction = Directionality.of(context);
  }
}

class _RenderPage extends RenderBox
    with SlottedContainerRenderObjectMixin<PageSlot, RenderBox> {
  _RenderPage({
    required this._fillsHeight,
    required this._buttonSpace,
    required this.buttonHeight,
    required this._direction,
  });

  final ValueNotifier<double> buttonHeight;

  bool _fillsHeight;
  set fillsHeight(bool value) {
    if (value == _fillsHeight) return;
    _fillsHeight = value;
    markNeedsLayout();
  }

  EdgeInsets _buttonSpace;
  set buttonSpace(EdgeInsets value) {
    if (value == _buttonSpace) return;
    _buttonSpace = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// The parts that are below each other.
  static const _column = [PageSlot.bar, PageSlot.body, PageSlot.foot];

  double _widest(double Function(RenderBox child) widthOf) => [
    0.0,
    for (final slot in _column)
      if (childForSlot(slot) case final child?) widthOf(child),
  ].reduce(max);

  double _sum(double Function(RenderBox child) heightOf) => [
    for (final slot in _column)
      if (childForSlot(slot) case final child?) heightOf(child),
  ].fold(0, (sum, height) => sum + height);

  @override
  double computeMinIntrinsicWidth(double height) =>
      _widest((child) => child.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widest((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _sum((child) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _sum((child) => child.getMaxIntrinsicHeight(width));

  /// Lays out everything, and says how large all of it is.
  Size _layout(BoxConstraints limits, ChildLayouter layout) {
    final width = limits.hasBoundedWidth
        ? limits.maxWidth
        : limits.constrainWidth(
            _widest((child) => child.getMaxIntrinsicWidth(double.infinity)),
          );
    Size sizeOf(PageSlot slot, BoxConstraints limits) =>
        switch (childForSlot(slot)) {
          final child? => layout(child, limits),
          null => Size.zero,
        };
    final full = BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: limits.maxHeight,
    );
    // With a limit, a [Center] in there would take all of it. So only something
    // that is higher than the page hears about that.
    double heightOf(PageSlot slot) {
      final free = sizeOf(slot, full.copyWith(maxHeight: double.infinity));
      return free.height <= limits.maxHeight
          ? free.height
          : sizeOf(slot, full).height;
    }

    final others = heightOf(PageSlot.foot) + heightOf(PageSlot.bar);
    sizeOf(PageSlot.button, full.loosen());
    final rest = max(0.0, limits.maxHeight - others);
    final body = sizeOf(
      PageSlot.body,
      full.copyWith(
        minHeight: rest.isFinite && (_fillsHeight || limits.hasTightHeight)
            ? rest
            : 0,
        maxHeight: rest,
      ),
    );
    return limits.constrain(Size(width, others + body.height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild);

  static BoxParentData _dataOf(RenderBox child) =>
      child.parentData! as BoxParentData;

  @override
  void performLayout() {
    size = _layout(constraints, ChildLayoutHelper.layoutChild);
    var top = 0.0;
    for (final slot in _column) {
      if (childForSlot(slot) case final child?) {
        // A foot is always at the bottom.
        _dataOf(child).offset = Offset(
          0,
          slot == PageSlot.foot ? size.height - child.size.height : top,
        );
        top += child.size.height;
      }
    }
    final button = childForSlot(PageSlot.button);
    final foot = childForSlot(PageSlot.foot)?.size.height ?? 0;
    if (button != null) {
      _dataOf(button).offset = Offset(
        _direction == TextDirection.rtl
            ? _buttonSpace.left
            : size.width - _buttonSpace.right - button.size.width,
        size.height - foot - _buttonSpace.bottom - button.size.height,
      );
    }
    final height = button?.size.height ?? 0;
    if (height != buttonHeight.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) buttonHeight.value = height;
      });
    }
  }

  /// A whole page isn't on one line with a text. Nor can a list in it say
  /// where its first line will be.
  @override
  double? computeDryBaseline(BoxConstraints _, TextBaseline _) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline _) => null;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final slot in PageSlot.values) {
      if (childForSlot(slot) case final child?) {
        context.paintChild(child, offset + _dataOf(child).offset);
      }
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final slot in PageSlot.values.reversed) {
      final child = childForSlot(slot);
      if (child == null) continue;
      final isHit = result.addWithPaintOffset(
        offset: _dataOf(child).offset,
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      );
      if (isHit) return true;
    }
    return false;
  }
}
