import 'dart:math' show max;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/page_dots.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/page_buttons.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Some pages beside each other, such as pictures, which somebody swipes
/// through.
///
/// ```dart
/// StyledCarousel(
///   semanticLabel: 'Pictures',
///   itemCount: pictures.length,
///   itemBuilder: (context, index) => Image(image: pictures[index]),
/// )
/// ```
///
/// Below the pages, there is a dot for each of them. Where there is a mouse,
/// there are also buttons for the page before and after this one.
///
/// Without a height, each page is as wide as there is space, and has a ratio of
/// 16 to 9. For anything else, put the carousel into a [SizedBox] or an
/// [AspectRatio]. The dots are in there, too.
///
/// With a [controller], you can go to a page, and know which one it is. With a
/// [PageStorageKey], it remembers its page, for example in a list that somebody
/// scrolls away and back.
class StyledCarousel extends StatefulWidget {
  /// Creates pages that somebody swipes through.
  const StyledCarousel({
    super.key,
    this.controller,
    this.loop = false,
    this.buttonStyle,
    this.dotStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.itemCount,
    required this.itemBuilder,
  });

  /// Goes to other pages, knows the current one, and tells its listeners about
  /// a new one.
  ///
  /// It can only go to a page that is there already. So if you have just added
  /// one, first wait for the end of the frame:
  ///
  /// ```dart
  /// setState(() => photos.add(photo));
  /// await WidgetsBinding.instance.endOfFrame;
  /// controller.animateToPage(photos.length - 1);
  /// ```
  final RawCarouselController? controller;

  /// Whether the first page comes again after the last one.
  final bool loop;

  /// What the buttons for the page before and after this one look like, on top
  /// of [StyledThemeData.iconButton].
  final Style? buttonStyle;

  /// What each dot looks like, on top of [StyledThemeData.pageDot]. That of the
  /// current page is in the state [WidgetState.selected].
  final Style? dotStyle;

  /// What a screen reader calls all of it.
  final String? semanticLabel;

  /// Lets you give the dots the focus. Then the arrow keys go to other pages.
  final FocusNode? focusNode;

  /// Whether the dots have the focus at the start.
  final bool autofocus;

  /// How many pages there are. If the current one is gone, the last one is
  /// there instead.
  final int itemCount;

  /// Builds a page. The first one has the index 0.
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<StyledCarousel> createState() => _StyledCarouselState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('itemCount', itemCount))
      ..add(FlagProperty('loop', value: loop, ifTrue: 'loop'))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledCarouselState extends State<StyledCarousel> {
  RawCarouselController? _ownController;
  RawCarouselController get _controller =>
      widget.controller ??
      (_ownController ??= RawCarouselController(initialPage: _firstPage));

  /// Whether the pages start where they have been. A controller of the app
  /// knows that itself.
  late final bool _remembersPage =
      widget.controller == null && remembersPlace(context);

  /// The page where Flutter's [PageView] starts. The dots have to know it, too.
  int get _firstPage =>
      switch (PageStorage.maybeOf(context)?.readState(context)) {
        final double page when _remembersPage =>
          widget.loop
              ? page.round() % max(1, widget.itemCount)
              : page.round().clamp(0, _last),
        _ => 0,
      };

  final _node = _PagesNode();

  FocusNode? _ownDotsNode;
  FocusNode get _dotsNode => widget.focusNode ?? (_ownDotsNode ??= FocusNode());

  /// Whether the pages move, so that everybody sees where a new one comes from.
  bool _isMoving = false;

  /// How many pages the [RawCarousel] has. If that changes, it can end a move,
  /// and a screen reader doesn't hear of it if the current page is gone. So it
  /// only gets a new number when the pages are at rest, on one that stays.
  late int _count = widget.itemCount;

  /// Whether the pages have just got a new number in a loop. There, they only
  /// go to their new places a frame later. Until then, the current one is at
  /// every place, so that nobody sees another one.
  bool _isNewCount = false;

  int get _last => max(0, widget.itemCount - 1);

  /// Whether nothing moves, and no finger holds the pages between two of them.
  bool get _isAtRest {
    final place = _controller.position.value;
    return !_isMoving && (place - place.round()).abs() < 1e-6;
  }

  @override
  void didUpdateWidget(StyledCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.controller, now = widget.controller;
    if (before != null && now == null) {
      _ownController = RawCarouselController(initialPage: before.page);
    } else if (before == null && now != null) {
      _ownController?.dispose();
      _ownController = null;
    }
    if (_isAtRest && _controller.page <= _last) {
      _updateCount();
    } else {
      _updateCountSoon();
    }
  }

  void _updateCount() {
    if (_count == widget.itemCount) return;
    _count = widget.itemCount;
    _isNewCount = widget.loop;
    WidgetsBinding.instance.addPostFrameCallback((_) => _isNewCount = false);
  }

  void _updateCountSoon() {
    if (_count == widget.itemCount) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !_isAtRest) return;
        if (_controller.page > _last) _controller.jumpToPage(_last);
        setState(_updateCount);
      })
      ..ensureVisualUpdate();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth > 0) return false;
    if (notification is ScrollStartNotification) _isMoving = true;
    if (notification is ScrollEndNotification) {
      _isMoving = false;
      _updateCountSoon();
    }
    return false;
  }

  @override
  void dispose() {
    _ownController?.dispose();
    _ownDotsNode?.dispose();
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledCarousel(:itemCount, :itemBuilder) = widget;
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final carousel = RawCarousel(
      controller: _controller,
      loop: widget.loop,
      semanticLabel: widget.semanticLabel,
      motion: rawMotionOf(motionIn(context, base.slowMotion)),
      // The keyboard uses the dots.
      focusable: false,
      focusNode: _node,
      itemCount: _count,
      itemBuilder: (context, place) {
        final index = _isNewCount ? _controller.page : place;
        return _OneOf(
          _count,
          child: _Page(
            dotsNode: _dotsNode,
            child: index < itemCount
                ? itemBuilder(context, index)
                : const SizedBox.shrink(),
          ),
        );
      },
      slideLabel: (index, _) =>
          index < itemCount ? words.carouselSlideLabel(index, itemCount) : '',
      layoutBuilder: (context, pages, details) => _Column(
        pages: _FadeAfterJump(
          page: details.page,
          isMoving: _isMoving,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: pages,
          ),
        ),
        controls: ComeAndGo(
          children: [
            if (_count > 1)
              _Controls(
                key: const PartKey('controls'),
                details: details,
                buttonStyle: widget.buttonStyle,
                dotStyle: widget.dotStyle,
                focusNode: _dotsNode,
                autofocus: widget.autofocus,
              ),
          ],
        ),
      ),
    );
    return _remembersPage ? carousel : OwnPlaces(child: carousel);
  }
}

/// A page that gives the focus to the dots when it goes away with it. Otherwise,
/// Flutter would give it back to what has had it before. That can be anything
/// in the app, and the next key would press it.
class _Page extends StatefulWidget {
  const _Page({required this.dotsNode, required this.child});

  final FocusNode dotsNode;
  final Widget child;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  final _node = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void deactivate() {
    final _Page(:dotsNode) = widget;
    if (_node.hasFocus && dotsNode.parent != null) dotsNode.requestFocus();
    super.deactivate();
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, includeSemantics: false, child: widget.child);
}

/// One of the pages.
///
/// If there are more of them than before, Flutter only finds out how far
/// somebody can scroll now when it lays them out again. It doesn't do that on
/// its own, and the controller couldn't get to a new page.
class _OneOf extends SingleChildRenderObjectWidget {
  const _OneOf(this.count, {super.child});

  /// How many pages there are.
  final int count;

  @override
  _RenderOneOf createRenderObject(BuildContext context) => _RenderOneOf(count);

  @override
  void updateRenderObject(BuildContext context, _RenderOneOf renderObject) =>
      renderObject.count = count;
}

class _RenderOneOf extends RenderProxyBox {
  _RenderOneOf(this._count);

  int _count;
  set count(int value) {
    if (value == _count) return;
    _count = value;
    RenderObject? around = parent;
    while (around != null && around is! RenderSliverMultiBoxAdaptor) {
      around = around.parent;
    }
    around?.markNeedsLayout();
  }
}

/// Lets a text field or a menu in a page have the arrow keys, which go to other
/// pages otherwise.
///
/// The pages would then take the focus from a button in one of them. It keeps
/// that as long as it is there, and the dots get it after that.
class _PagesNode extends FocusNode {
  _PagesNode() : super(canRequestFocus: false);

  @override
  FocusOnKeyEventCallback? get onKeyEvent {
    final onKey = super.onKeyEvent;
    if (onKey == null) return null;
    return (node, event) =>
        needsKeys(node.context!) ? KeyEventResult.ignored : onKey(node, event);
  }
}

/// Makes a page appear smoothly that is suddenly there: because somebody wants
/// less motion, because an app has asked for that, or because the last one is
/// gone.
class _FadeAfterJump extends StatefulWidget {
  const _FadeAfterJump({
    required this.page,
    required this.isMoving,
    required this.child,
  });

  final int page;
  final bool isMoving;
  final Widget child;

  @override
  State<_FadeAfterJump> createState() => _FadeAfterJumpState();
}

class _FadeAfterJumpState extends State<_FadeAfterJump>
    with SingleTickerProviderStateMixin {
  late final AnimationController _opacity;

  @override
  void initState() {
    super.initState();
    _opacity = AnimationController(vsync: this, value: 1);
  }

  @override
  void didUpdateWidget(_FadeAfterJump oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page == oldWidget.page || widget.isMoving) return;
    final time = timeOf(motionIn(context, BaseLook.of(context).slowMotion));
    if (time == Duration.zero) return;
    _opacity
      ..value = 0
      ..animateTo(1, duration: time, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}

/// What is below the pages.
class _Controls extends StatefulWidget {
  const _Controls({
    super.key,
    required this.details,
    required this.buttonStyle,
    required this.dotStyle,
    required this.focusNode,
    required this.autofocus,
  });

  final RawCarouselDetails details;
  final Style? buttonStyle, dotStyle;
  final FocusNode focusNode;
  final bool autofocus;

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  static const _dots = PartKey('dots');

  static MouseTracker get _mice => RendererBinding.instance.mouseTracker;

  @override
  void initState() {
    super.initState();
    _mice.addListener(_onMouse);
  }

  void _onMouse() => setState(() {});

  @override
  void dispose() {
    _mice.removeListener(_onMouse);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final RawCarouselDetails(:page, :count, :goToPage) = widget.details;
    // A computer only knows that there is a mouse when that has moved.
    final hasMouse = isOnComputer || _mice.mouseIsConnected;
    return Center(
      heightFactor: 1,
      child: PageButtons(
        style: widget.buttonStyle,
        onPrevious: widget.details.previous,
        onNext: widget.details.next,
        builder: (context, previous, next) => ComeAndGo(
          direction: Axis.horizontal,
          // Only the dots can get smaller.
          builder: (context, children) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final child in children)
                child.key == _dots ? Flexible(key: _dots, child: child) : child,
            ],
          ),
          children: [
            if (hasMouse) Hug(key: const PartKey('previous'), child: previous),
            StyledPageDots(
              key: _dots,
              page: page,
              pageCount: count,
              onPageChanged: goToPage,
              dotStyle: widget.dotStyle,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
            ),
            if (hasMouse) Hug(key: const PartKey('next'), child: next),
          ],
        ),
      ),
    );
  }
}

/// Puts the controls below the pages, which get the rest of the space.
class _Column extends MultiChildRenderObjectWidget {
  _Column({required Widget pages, required Widget controls})
    : super(children: [pages, controls]);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderColumn();
}

class _ColumnData extends ContainerBoxParentData<RenderBox> {}

class _RenderColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ColumnData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ColumnData> {
  /// How wide it is where nothing limits it, and how high the pages are then.
  static const _usualWidth = 320.0, _ratio = 16 / 9;

  RenderBox get _pages => firstChild!;
  RenderBox get _controls => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _ColumnData) child.parentData = _ColumnData();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _usualWidth;

  @override
  double computeMaxIntrinsicWidth(double height) => _usualWidth;

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    final space = width.isFinite ? width : _usualWidth;
    return space / _ratio + _controls.getMaxIntrinsicHeight(space);
  }

  Size _sizeIn(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints constraints) sizeOf,
  ) {
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : constraints.constrainWidth(_usualWidth);
    final below = sizeOf(_controls, BoxConstraints.tightFor(width: width));
    return constraints.constrain(Size(width, width / _ratio + below.height));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeIn(constraints, (child, inner) => child.getDryLayout(inner));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  void performLayout() {
    size = _sizeIn(constraints, (child, inner) {
      child.layout(inner, parentUsesSize: true);
      return child.size;
    });
    final height = max(0.0, size.height - _controls.size.height);
    _pages.layout(BoxConstraints.tight(Size(size.width, height)));
    (_controls.parentData! as _ColumnData).offset = Offset(0, height);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
