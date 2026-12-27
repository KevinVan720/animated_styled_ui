import 'dart:math' show max, min;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawScrollingBody;

/// The texts of an alert, above its buttons.
///
/// The buttons get the height that they need, so they are always there, and the
/// texts scroll in the rest. That can be less than a text field needs, such as
/// above the keyboard of a phone that lies on its side. Then the buttons scroll
/// along with the texts.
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
  Widget build(BuildContext context) => Actions(
    actions: {ScrollIntent: _ScrollWithKeys(_texts)},
    child: RawScrollingBody(
      controller: PrimaryScrollController.maybeOf(context),
      minChildHeight: MediaQuery.textScalerOf(context).scale(20) + 52,
      bottom: widget.buttons,
      child: KeyedSubtree(key: _texts, child: widget.texts),
    ),
  );
}

/// What the keys do that scroll, such as the arrow keys: they move the closest
/// thing around the focus that can move. If the focus is on a button, these are
/// often the texts above it.
class _ScrollWithKeys extends ContextAction<ScrollIntent> {
  _ScrollWithKeys(this._texts);

  final GlobalKey _texts;

  @override
  void invoke(ScrollIntent intent, [BuildContext? context]) {
    ScrollableState? around(BuildContext? context) =>
        context == null ? null : Scrollable.maybeOf(context);
    final texts = around(_texts.currentContext), all = around(texts?.context);
    final views = <ScrollableState>[];
    for (
      var view = around(context);
      view != null;
      view = around(view.context)
    ) {
      views.add(view);
      if (view == all) break;
    }
    for (final view in [...views, ?texts]) {
      final ScrollMetrics(:axis, :minScrollExtent, :maxScrollExtent) =
          view.position;
      if (axis == axisDirectionToAxis(intent.direction) &&
          maxScrollExtent > minScrollExtent) {
        return ScrollAction().invoke(intent, view.notificationContext);
      }
    }
  }
}

/// A header, above something that scrolls.
///
/// Both are as wide as the wider one of them. The header gets the height that it
/// needs, but it leaves some of it for the other one.
class Below extends StatelessWidget {
  /// Puts a [child] below a [header].
  const Below({super.key, required this.header, required this.child});

  /// What should always be there.
  final Widget header;

  /// What scrolls by itself if there is too little space.
  final Widget child;

  @override
  Widget build(BuildContext context) => _Below(
    children: [
      _Staying(child: header),
      child,
    ],
  );
}

/// What stays while the other one scrolls.
class _Staying extends StatelessWidget {
  const _Staying({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext around) => SingleChildScrollView(
    primary: false,
    // If the focus is on a button in here, the keys should scroll the other
    // one.
    child: Actions(
      actions: {
        ScrollIntent: CallbackAction<ScrollIntent>(
          onInvoke: (intent) {
            final action = ScrollAction();
            if (action.isEnabled(intent, around)) action.invoke(intent, around);
            return null;
          },
        ),
      },
      child: child,
    ),
  );
}

class _Below extends MultiChildRenderObjectWidget {
  const _Below({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBelow();
}

class _BelowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderBelow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BelowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BelowParentData> {
  /// The part of the height that is at least for what scrolls, if it needs it.
  static const _leastToScroll = 0.4;

  RenderBox get _stays => firstChild!;
  RenderBox get _scrolls => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _BelowParentData) {
      child.parentData = _BelowParentData();
    }
  }

  ({Size stays, Size scrolls}) _sizes(
    BoxConstraints limits,
    ChildLayouter layout,
  ) {
    final all = limits.maxHeight;
    var stays = layout(_stays, limits.copyWith(minHeight: 0));
    final rest = all.isFinite
        ? max(all - stays.height, all * _leastToScroll)
        : all;
    final scrolls = layout(
      _scrolls,
      BoxConstraints(
        minWidth: stays.width,
        maxWidth: limits.maxWidth,
        minHeight: min(max(0, limits.minHeight - stays.height), rest),
        maxHeight: rest,
      ),
    );
    if (stays.height + scrolls.height > all || stays.width < scrolls.width) {
      stays = layout(
        _stays,
        BoxConstraints(
          minWidth: scrolls.width,
          maxWidth: scrolls.width,
          maxHeight: all - scrolls.height,
        ),
      );
    }
    return (stays: stays, scrolls: scrolls);
  }

  Size _whole(BoxConstraints limits, ({Size stays, Size scrolls}) sizes) =>
      limits.constrain(
        Size(sizes.scrolls.width, sizes.stays.height + sizes.scrolls.height),
      );

  double _widest(double Function(RenderBox child) width) =>
      max(width(_stays), width(_scrolls));

  @override
  double computeMinIntrinsicWidth(double height) =>
      _widest((child) => child.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widest((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _stays.getMinIntrinsicHeight(width) +
      _scrolls.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _stays.getMaxIntrinsicHeight(width) +
      _scrolls.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _whole(
    constraints,
    _sizes(constraints, ChildLayoutHelper.dryLayoutChild),
  );

  @override
  void performLayout() {
    final sizes = _sizes(constraints, ChildLayoutHelper.layoutChild);
    (_scrolls.parentData! as _BelowParentData).offset = Offset(
      0,
      sizes.stays.height,
    );
    size = _whole(constraints, sizes);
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
