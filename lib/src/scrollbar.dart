import 'dart:math' show max;

import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/turned.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The look of the track of a vertical scrollbar.
Style plainScrollbar(BaseLook base) => Style(
  width: 12,
  height: double.infinity,
  color: base.tint(0),
  motion: base.motion,
  hovered: Style(color: base.tint(0.06)),
  focused: base.focusLine(),
);

/// The look of what moves in it.
Style plainThumb(BaseLook base) => Style(
  width: 6,
  height: double.infinity,
  margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
  color: base.groove,
  shape: const StadiumBorder(),
  motion: base.motion,
  hovered: const Style(width: 8),
  pressed: Style(width: 8, color: base.tint(0.8)),
);

/// Puts a scrollbar in front of the edge of something that scrolls.
///
/// All of it is as large as the [child], and one stop for the tab key: then the
/// arrow keys scroll it.
class WithScrollbar extends StatefulWidget {
  /// Creates a scrollbar for the [child].
  const WithScrollbar({
    super.key,
    required this.controller,
    required this.axis,
    this.depth = 0,
    this.isAlwaysVisible = false,
    this.isInFront = false,
    this.space = EdgeInsets.zero,
    this.isFocusable = true,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.style,
    this.thumbStyle,
    required this.child,
  });

  /// The controller of the scroll view in the [child].
  final ScrollController controller;

  /// Where that scrolls to.
  final Axis axis;

  /// How many other scroll views are around it in the [child].
  final int depth;

  /// Whether somebody can see the scrollbar while nothing moves.
  final bool isAlwaysVisible;

  /// Whether it is in front of the content then. Otherwise, it has a place of
  /// its own.
  final bool isInFront;

  /// How much space is around it, for example because of round corners.
  final EdgeInsets space;

  /// Whether the keyboard can scroll it. If there are buttons in it, those are
  /// enough, because the one with the focus is always visible.
  final bool isFocusable;

  /// How it gets the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  /// What a screen reader calls it.
  final String? semanticLabel;

  /// The own styles of the scrollbar.
  final Style? style, thumbStyle;

  /// What scrolls.
  final Widget child;

  @override
  State<WithScrollbar> createState() => _WithScrollbarState();
}

class _WithScrollbarState extends State<WithScrollbar> {
  /// What the scrollbar believes to scroll. It would always fill all of the
  /// space that there is, so it is only in front of the real one, which can be
  /// as high as its content.
  final _echo = GlobalKey();

  /// Keeps the real one, because the area around it is built in another way as
  /// soon as it can have the focus.
  final _content = GlobalKey();

  late final _own = FocusNode();
  FocusNode get _node => widget.focusNode ?? _own;

  /// Whether it has the focus, and not something in it.
  bool _hasFocus = false;

  /// Whether there is more than somebody can see.
  bool _canScroll = false;

  /// Whether it starts at the bottom, or at the right.
  bool _isReversed = false;

  /// A finger scrolls everything, so it should not hit the scrollbar instead of
  /// a button below that.
  bool _hasMouse = false;

  bool get _isVertical => widget.axis == Axis.vertical;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(WithScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.focusNode ?? _own;
    if (before == _node) return;
    before.removeListener(_onFocus);
    _node.addListener(_onFocus);
  }

  void _onFocus() {
    if (_node.hasPrimaryFocus == _hasFocus) return;
    setState(() => _hasFocus = _node.hasPrimaryFocus);
  }

  @override
  void dispose() {
    _node.removeListener(_onFocus);
    _own.dispose();
    super.dispose();
  }

  Style _lookOf(
    BaseLook base,
    Set<WidgetState> states, {
    required bool isThumb,
  }) {
    final look = lookOf(
      context,
      base: base,
      plain: isThumb ? plainThumb(base) : plainScrollbar(base),
      part: (theme) => isThumb ? theme.scrollbarThumb : theme.scrollbar,
      own: isThumb ? widget.thumbStyle : widget.style,
      states: states,
    );
    return _isVertical ? look : turned(context, look);
  }

  /// Nobody needs a scrollbar that is thicker than this.
  static const _most = 200.0;

  /// How much space the scrollbar needs, also while somebody moves it.
  double _thicknessOf(BaseLook base) {
    double of(Style look) {
      final margin = marginOf(context, look);
      return _isVertical
          ? (look.width ?? look.minWidth ?? 0) + margin.horizontal
          : (look.height ?? look.minHeight ?? 0) + margin.vertical;
    }

    return [
      for (final isThumb in [false, true])
        for (final states in const [
          <WidgetState>{},
          {WidgetState.hovered},
          {WidgetState.hovered, WidgetState.pressed, WidgetState.dragged},
        ])
          of(_lookOf(base, states, isThumb: isThumb)),
    ].where((it) => it.isFinite).fold(1, max);
  }

  bool _isOurs(ViewportNotificationMixin notification, ScrollMetrics metrics) =>
      notification.depth == widget.depth && metrics.axis == widget.axis;

  bool _onScroll(ScrollNotification notification) {
    if (!_isOurs(notification, notification.metrics)) return false;
    final ScrollNotification(:metrics) = notification;
    final context = notification.context!;
    switch (notification) {
      case ScrollStartNotification():
        ScrollStartNotification(
          metrics: metrics,
          context: context,
        ).dispatch(_echo.currentContext);
      case ScrollUpdateNotification():
        ScrollUpdateNotification(
          metrics: metrics,
          context: context,
        ).dispatch(_echo.currentContext);
      case ScrollEndNotification():
        ScrollEndNotification(
          metrics: metrics,
          context: context,
        ).dispatch(_echo.currentContext);
    }
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    final ScrollMetricsNotification(:metrics, :context) = notification;
    if (!_isOurs(notification, metrics)) return false;
    ScrollMetricsNotification(
      metrics: metrics,
      context: context,
    ).dispatch(_echo.currentContext);
    final canScroll = metrics.maxScrollExtent > metrics.minScrollExtent,
        isReversed = axisDirectionIsReversed(metrics.axisDirection);
    if (canScroll != _canScroll || isReversed != _isReversed) {
      setState(() {
        _canScroll = canScroll;
        _isReversed = isReversed;
      });
    }
    return false;
  }

  /// What the scrollbar has heard is only for that.
  static bool _stop(Notification notification) => true;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Widget part(RawScrollbarThumbDetails details, {required bool isThumb}) {
      final look = _lookOf(base, details.states, isThumb: isThumb);
      // On its way to a new style, it can be thicker than the space for that.
      return OverflowBox(
        minWidth: _isVertical ? 0 : null,
        maxWidth: _isVertical ? _most : null,
        minHeight: _isVertical ? null : 0,
        maxHeight: _isVertical ? null : _most,
        alignment: _isVertical
            ? AlignmentDirectional.centerEnd
            : Alignment.bottomCenter,
        child: Part(
          look: details.visible ? look : look.merge(const Style(opacity: 0)),
          states: details.states,
        ),
      );
    }

    final thickness = _thicknessOf(base);
    final scrollable = NotificationListener<ScrollMetricsNotification>(
      key: _content,
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: LazyContainer(
            style: Style(
              // If it is always there, it needs a place of its own.
              padding: !widget.isAlwaysVisible || widget.isInFront
                  ? EdgeInsets.zero
                  : _isVertical
                  ? EdgeInsetsDirectional.only(end: thickness)
                  : EdgeInsets.only(bottom: thickness),
              motion: motionIn(context, base.motion),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
    final area = RawScrollArea(
      controller: widget.controller,
      axis: widget.axis,
      thickness: thickness,
      visibility: widget.isAlwaysVisible || _hasMouse
          ? RawScrollbarVisibility.always
          : RawScrollbarVisibility.auto,
      focusable: widget.isFocusable && _canScroll,
      focusNode: _node,
      autofocus: widget.autofocus,
      semanticLabel: widget.semanticLabel,
      trackBuilder: (context, details) => part(details, isThumb: false),
      thumbBuilder: (context, details) => part(details, isThumb: true),
      frameBuilder: (context, states, bar) => Stack(
        fit: StackFit.passthrough,
        children: [
          scrollable,
          Positioned.fill(
            left: widget.space.left,
            top: widget.space.top,
            right: widget.space.right,
            bottom: widget.space.bottom,
            child: NotificationListener<Notification>(
              onNotification: _stop,
              child: IgnorePointer(
                ignoring: !_hasMouse && !widget.isAlwaysVisible,
                // The scrollbar always starts at the top, or at the left.
                child: Transform.flip(
                  flipX: _isReversed && !_isVertical,
                  flipY: _isReversed && _isVertical,
                  child: bar,
                ),
              ),
            ),
          ),
          if (widget.isFocusable)
            Positioned.fill(
              child: IgnorePointer(
                child: _frame(base, _hasFocus ? states : const {}),
              ),
            ),
        ],
      ),
      child: SizedBox(key: _echo),
    );
    return MouseRegion(
      opaque: false,
      onEnter: (_) => setState(() => _hasMouse = true),
      onExit: (_) => setState(() => _hasMouse = false),
      child: _NoBaseline(child: area),
    );
  }

  /// The line around all of it while it has the focus.
  Widget _frame(BaseLook base, Set<WidgetState> states) {
    final look = lookOf(
      context,
      base: base,
      plain: plainScrollbar(base),
      part: (theme) => theme.scrollbar,
      own: widget.style,
      states: states,
    );
    return MovingBox(
      style: Style(
        shape: base.corners(0.5),
        side: states.isEmpty ? null : look.side,
        outline: states.isEmpty ? null : look.outline,
        motion: motionIn(context, base.motion),
      ),
    );
  }
}

/// Something that scrolls can't lie on a line with the texts beside it.
class _NoBaseline extends SingleChildRenderObjectWidget {
  const _NoBaseline({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNoBaseline();
}

class _RenderNoBaseline extends RenderProxyBox {
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;
}
