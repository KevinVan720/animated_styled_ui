import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The texts of an alert, above its buttons.
///
/// The buttons get the height that they need, so they are always there, and the
/// texts scroll in the rest. On a small phone with large letters, there can be
/// too little space even for the buttons. Then these scroll, too.
class Above extends StatefulWidget {
  /// Puts some [texts] above some [buttons].
  const Above({super.key, required this.texts, required this.buttons});

  /// What scrolls if there is too little space.
  final Widget texts;

  /// What should always be there.
  final Widget buttons;

  @override
  State<Above> createState() => _AboveState();
}

class _AboveState extends State<Above> {
  final _texts = GlobalKey();

  @override
  Widget build(BuildContext context) => _Above(
    children: [
      SingleChildScrollView(
        primary: true,
        child: KeyedSubtree(key: _texts, child: widget.texts),
      ),
      SingleChildScrollView(
        primary: false,
        // The focus is on a button, but the keys should scroll the texts.
        child: Actions(
          actions: {
            ScrollIntent: CallbackAction<ScrollIntent>(
              onInvoke: (intent) {
                ScrollAction().invoke(intent, _texts.currentContext);
                return null;
              },
            ),
          },
          child: widget.buttons,
        ),
      ),
    ],
  );
}

class _Above extends MultiChildRenderObjectWidget {
  const _Above({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAbove();
}

class _AboveParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderAbove extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _AboveParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _AboveParentData> {
  /// The part of the height that the texts get at least, if they need it.
  static const _leastForTexts = 0.4;

  RenderBox get _texts => firstChild!;
  RenderBox get _buttons => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _AboveParentData) {
      child.parentData = _AboveParentData();
    }
  }

  (Size, Size) _sizes(BoxConstraints limits, ChildLayouter layout) {
    BoxConstraints upTo(double height) => BoxConstraints(
      minWidth: limits.minWidth,
      maxWidth: limits.maxWidth,
      maxHeight: height,
    );
    final all = limits.maxHeight;
    var buttons = layout(_buttons, upTo(all));
    final texts = layout(
      _texts,
      upTo(
        all.isFinite ? max(all - buttons.height, all * _leastForTexts) : all,
      ),
    );
    if (texts.height + buttons.height > all) {
      buttons = layout(_buttons, upTo(all - texts.height));
    }
    return (texts, buttons);
  }

  Size _whole(BoxConstraints limits, Size texts, Size buttons) =>
      limits.constrain(
        Size(max(texts.width, buttons.width), texts.height + buttons.height),
      );

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _texts.getMinIntrinsicWidth(double.infinity),
    _buttons.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => max(
    _texts.getMaxIntrinsicWidth(double.infinity),
    _buttons.getMaxIntrinsicWidth(double.infinity),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      _texts.getMinIntrinsicHeight(width) +
      _buttons.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _texts.getMaxIntrinsicHeight(width) +
      _buttons.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final (texts, buttons) = _sizes(
      constraints,
      ChildLayoutHelper.dryLayoutChild,
    );
    return _whole(constraints, texts, buttons);
  }

  @override
  void performLayout() {
    final (texts, buttons) = _sizes(constraints, ChildLayoutHelper.layoutChild);
    (_buttons.parentData! as _AboveParentData).offset = Offset(0, texts.height);
    size = _whole(constraints, texts, buttons);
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
