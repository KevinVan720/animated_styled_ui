import 'dart:async' show scheduleMicrotask;
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A page with a bar that gets lower while the rest of the page scrolls.
///
/// The first part of the way belongs to the bar, until it has its least height.
/// So what is below a finger always moves along with it. For that, the content
/// needs a scroll view that takes the [PrimaryScrollController], such as a list
/// without a controller of its own.
class ShrinkingBar extends StatefulWidget {
  /// Creates a page with a [bar] above its [body].
  const ShrinkingBar({
    super.key,
    required this.bar,
    required this.motion,
    this.onSmall,
    required this.body,
  });

  /// The bar. Its intrinsic heights say how low and how high it can be.
  final Widget bar;

  /// How the bar goes the rest of the way if a finger leaves it in between.
  final StyleMotion motion;

  /// Called when the bar can't get any lower, so nobody needs this any more.
  final VoidCallback? onSmall;

  /// What is below the bar.
  final Widget body;

  @override
  State<ShrinkingBar> createState() => _ShrinkingBarState();
}

class _ShrinkingBarState extends State<ShrinkingBar> {
  final _page = GlobalKey<NestedScrollViewState>();

  /// Whether a finger has started the last movement. A wheel makes many small
  /// steps, and the bar shouldn't go back between them.
  bool _isByFinger = false;

  /// How far the bar is on its way to its least height.
  ScrollPosition? get _way =>
      _page.currentState?.outerController.positions.firstOrNull;

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.horizontal) return false;
    if (notification case ScrollStartNotification(:final dragDetails)) {
      _isByFinger = dragDetails != null;
    } else if (notification is ScrollEndNotification && _isByFinger) {
      // Now, the scroll view is still busy with its end.
      scheduleMicrotask(_finish);
    }
    return false;
  }

  /// Goes on to the closer end.
  void _finish() {
    if (!mounted || !canSlide(context)) return;
    final way = _way;
    if (way == null || way.isScrollingNotifier.value) return;
    final done = way.extentBefore, rest = way.extentAfter;
    if (done > 0 && rest > 0) _moveTo(done > rest ? way.maxScrollExtent : 0);
  }

  void _moveTo(double place) {
    final motion = slideIn(context, widget.motion);
    if (timeOf(motion) == Duration.zero) return _way!.jumpTo(place);
    _way!
        .animateTo(place, duration: timeOf(motion), curve: curveOf(motion))
        .ignore();
  }

  /// A list with a controller of its own knows nothing about the bar. Then the
  /// bar gets low by itself as soon as something has scrolled below it.
  bool _onContentScroll(ScrollNotification notification) {
    final ScrollNotification(:depth, :metrics) = notification;
    final way = _way;
    if (depth > 0 ||
        metrics.axis == Axis.horizontal ||
        way == null ||
        _page.currentState!.innerController.hasClients ||
        !_isPage(notification, way.viewportDimension)) {
      return false;
    }
    final isAtTop = metrics.extentBefore == 0;
    final place = isAtTop ? 0.0 : way.maxScrollExtent;
    // With less to scroll, it would be at the top again below a low bar.
    final isEnough =
        isAtTop ||
        metrics.maxScrollExtent - metrics.minScrollExtent > way.maxScrollExtent;
    if (isEnough && place != _place) {
      _place = place;
      scheduleMicrotask(() {
        if (mounted && _way != null) _moveTo(place);
      });
    }
    return false;
  }

  /// Whether this comes from the list of a page with this [height], and not
  /// only from a part of the page: a wheel, a text field for several lines, or
  /// something in a popup.
  bool _isPage(ScrollNotification notification, double height) {
    final ScrollNotification(:context, :metrics) = notification;
    if (metrics is FixedExtentMetrics ||
        metrics.viewportDimension < height / 2) {
      return false;
    }
    final page = _page.currentContext?.findRenderObject();
    var around = context?.findRenderObject();
    while (around != null && around != page) {
      around = around.parent;
    }
    return around != null;
  }

  double _place = 0;

  /// Whether there is something to scroll below the bar. Flutter lets a finger
  /// pull every list, also a short one.
  bool _canScroll() {
    final lists = _page.currentState!.innerController.positions;
    return lists.isEmpty ||
        lists.any(
          (list) =>
              !list.hasContentDimensions ||
              list.maxScrollExtent > list.minScrollExtent,
        );
  }

  late final _physics = _WithThePage(canScroll: _canScroll);

  /// Whether the list below the bar isn't at its top. It can have scrolled
  /// before there was such a bar.
  bool _hasScrolled() => _page.currentState!.innerController.positions.any(
    (list) => list.hasContentDimensions && list.extentBefore > 0,
  );

  _ListController? _list;

  @override
  void dispose() {
    _list?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: NestedScrollView(
          key: _page,
          physics: _physics,
          headerSliverBuilder: (context, _) => [
            _Bar(
              hasScrolled: _hasScrolled,
              onSmall: widget.onSmall,
              child: widget.bar,
            ),
          ],
          body: NotificationListener<ScrollNotification>(
            onNotification: _onContentScroll,
            child: Builder(
              builder: (context) => PrimaryScrollController(
                automaticallyInheritForPlatforms: {...TargetPlatform.values},
                controller: _list ??= _ListController(
                  PrimaryScrollController.of(context),
                ),
                child: widget.body,
              ),
            ),
          ),
        ),
      );
}

/// Is between a list and the controller that moves it along with the bar.
///
/// If a page gets such a bar later, its list has already scrolled somewhere.
/// Flutter first gives that position to the new controller, and only then asks
/// for a new one. But the controller of a [NestedScrollView] fails with any
/// that it hasn't made.
class _ListController extends ScrollController {
  _ListController(this._page);

  final ScrollController _page;

  final _isFromPage = Expando<bool>();

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    final position = _page.createScrollPosition(physics, context, oldPosition);
    _isFromPage[position] = true;
    return position;
  }

  @override
  void attach(ScrollPosition position) {
    super.attach(position);
    if (_isFromPage[position] ?? false) _page.attach(position);
  }

  @override
  void detach(ScrollPosition position) {
    if (_isFromPage[position] ?? false) _page.detach(position);
    super.detach(position);
  }
}

/// The bar only gets lower if there is something to scroll below it.
class _WithThePage extends ScrollPhysics {
  const _WithThePage({required this.canScroll, super.parent});

  final bool Function() canScroll;

  @override
  _WithThePage applyTo(ScrollPhysics? ancestor) =>
      _WithThePage(canScroll: canScroll, parent: buildParent(ancestor));

  static bool _isOnItsWay(ScrollMetrics position) =>
      position.pixels > position.minScrollExtent;

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) => _isOnItsWay(position);

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) =>
      value > position.pixels && !_isOnItsWay(position) && !canScroll()
      ? value - position.pixels
      : super.applyBoundaryConditions(position, value);
}

class _Bar extends SingleChildRenderObjectWidget {
  const _Bar({
    required this.hasScrolled,
    required this.onSmall,
    required super.child,
  });

  final bool Function() hasScrolled;
  final VoidCallback? onSmall;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBar(hasScrolled, onSmall);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderBar).onSmall = onSmall;
}

/// Stays at the top, and takes as much of the scrolling as it can get lower.
class _RenderBar extends RenderSliverSingleBoxAdapter {
  _RenderBar(this._hasScrolled, this._onSmall);

  final bool Function() _hasScrolled;

  VoidCallback? _onSmall;
  set onSmall(VoidCallback? value) {
    // It can be small already.
    if (_onSmall == null && value != null) markNeedsLayout();
    _onSmall = value;
  }

  /// How much lower it can get.
  double _way = 0;

  @override
  void performLayout() {
    final child = this.child!;
    final SliverConstraints(:scrollOffset, crossAxisExtent: width) =
        constraints;
    final least = child.getMinIntrinsicHeight(width);
    final way = max(0.0, child.getMaxIntrinsicHeight(width) - least);
    // If it was as low as it can be, it stays like that, also if its texts get
    // another size. Otherwise, one that has just got a large title opens. But
    // above a list that has scrolled, it is always low.
    final isLow = scrollOffset > _way - precisionErrorTolerance;
    if (way != _way && isLow && (_way > 0 || _hasScrolled())) {
      _way = way;
      geometry = SliverGeometry(scrollOffsetCorrection: way - scrollOffset);
      return;
    }
    _way = way;
    if (way == 0 && _onSmall != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onSmall?.call());
    }
    final height = least + way - min(scrollOffset, way);
    child.layout(BoxConstraints.tightFor(width: width, height: height));
    geometry = SliverGeometry(
      scrollExtent: way,
      paintExtent: min(height, constraints.remainingPaintExtent),
      maxPaintExtent: height,
      hasVisualOverflow: height > constraints.remainingPaintExtent,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.paintChild(child!, offset);

  /// It doesn't scroll along with the content.
  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.addTagForChildren(RenderViewport.excludeFromScrolling);
  }
}
