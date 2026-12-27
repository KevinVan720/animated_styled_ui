import 'dart:async' show scheduleMicrotask, unawaited;
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/components/progress_ring.dart';
import 'package:animated_styled_ui/src/fader.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/scaled.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show
        RawHaptics,
        RawMotionPolicy,
        RawWebSemanticsActions,
        RawWidgetsLocalizations;

/// Loads something again when somebody pulls it down at its top.
///
/// ```dart
/// StyledRefreshIndicator(
///   onRefresh: loadMessages,
///   child: ListView(children: messages),
/// )
/// ```
///
/// While a finger pulls, a ring comes down and fills. As soon as it is full,
/// the finger can let go. Then the ring turns until everything is there.
///
/// A screen reader has an action for this. For a computer, where nobody pulls,
/// add a button or a shortcut: with a [GlobalKey], it can call
/// [StyledRefreshIndicatorState.refresh].
class StyledRefreshIndicator extends StatefulWidget {
  /// Creates something that somebody can pull down.
  const StyledRefreshIndicator({
    super.key,
    this.style,
    required this.onRefresh,
    required this.child,
  });

  /// What the box around the ring looks like, on top of
  /// [StyledThemeData.refreshIndicator]. If it is larger, the ring is, too.
  final Style? style;

  /// Loads everything again. The ring is there until this is done. Without it,
  /// nobody can pull.
  final Future<void> Function()? onRefresh;

  /// A list, or anything else that scrolls. Somebody can also pull it if all of
  /// it fits.
  final Widget child;

  @override
  State<StyledRefreshIndicator> createState() => StyledRefreshIndicatorState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      FlagProperty('onRefresh', value: onRefresh != null, ifFalse: 'disabled'),
    );
  }
}

// This isn't RawRefreshIndicator: that is pulled where a list starts, which is
// at the bottom of a chat. And a page with only a few things in it gets as
// small as those there.

/// Knows whether a [StyledRefreshIndicator] loads something.
class StyledRefreshIndicatorState extends State<StyledRefreshIndicator>
    with TickerProviderStateMixin, Announcer {
  /// How far a finger has to pull.
  static const _way = 100.0;

  /// Where the ring is on its way from behind the edge, which is 0, to its
  /// place, which is 1. A finger can pull it a little further.
  late final _place = AnimationController.unbounded(vsync: this);
  late final _fader = Fader(vsync: this);

  /// How far a finger has pulled.
  double _pull = 0;

  /// Whether this finger can pull at all.
  bool _canPull = false;

  /// Whether the finger only has to let go now.
  bool _isArmed = false;

  /// Whether everything is loaded, while the ring is still on its way out.
  bool _isDone = false;

  /// Whether something is loaded just now.
  bool get isRefreshing => _isRefreshing;
  bool _isRefreshing = false;

  @override
  void dispose() {
    _fader.dispose();
    _place.dispose();
    super.dispose();
  }

  /// Does the same as a pull. While something is loaded already, this does
  /// nothing.
  Future<void> refresh() async {
    final onRefresh = widget.onRefresh;
    if (onRefresh == null || _isRefreshing) return;
    final words = RawWidgetsLocalizations.of(context);
    setState(() {
      _isRefreshing = true;
      _isArmed = false;
    });
    _goTo(1);
    say(words.refreshingMessage);
    try {
      await onRefresh();
    } finally {
      _isRefreshing = false;
      if (mounted) {
        setState(() => _isDone = true);
        _goTo(0);
        say(words.refreshedMessage);
      }
    }
  }

  void _goTo(double goal) {
    final motion = motionIn(context, _lookIn(const {}).motion!);
    if (motion == StyleMotion.none) {
      _place.value = goal;
    } else if (!canSlide(context)) {
      if (_place.value != goal) {
        _fader.hideFor(() => _place.value = goal, motion);
      }
    } else {
      _place.animateWith(
        SpringSimulation(
          const RawMotionPolicy().springOf(rawMotionOf(motion)),
          _place.value,
          goal,
          0,
          snapToEnd: true,
          tolerance: const Tolerance(distance: 0.005, velocity: 0.05),
        ),
      );
    }
  }

  // The finger.

  bool _onScroll(ScrollNotification scroll) {
    final ScrollNotification(:depth, :metrics) = scroll;
    if (depth > 0 || metrics.axis != Axis.vertical) return false;
    // A list can also start at the bottom, such as the messages of a chat.
    final isDown = metrics.axisDirection == AxisDirection.down;
    final past = isDown
        ? metrics.minScrollExtent - metrics.pixels
        : metrics.pixels - metrics.maxScrollExtent;
    switch (scroll) {
      case ScrollStartNotification(:final dragDetails):
        _canPull =
            dragDetails != null && widget.onRefresh != null && !_isRefreshing;
      case OverscrollNotification(:final overscroll, dragDetails: _?):
        _pullBy(isDown ? -overscroll : overscroll);
      case ScrollUpdateNotification(:final scrollDelta, :final dragDetails?):
        // On an iPhone, the list goes along, but slower than the finger.
        if (past > 0) {
          final way = dragDetails.delta.dy;
          _pullBy(_pull == 0 ? min(way, past) : way);
        } else if (_pull > 0) {
          _pullBy((scrollDelta ?? 0) * (isDown ? -1 : 1));
        }
      case ScrollUpdateNotification() || ScrollEndNotification():
        // The app can also end this, and then the list is still in its layout.
        if (_pull > 0) scheduleMicrotask(_letGo);
    }
    return false;
  }

  void _pullBy(double way) {
    if (!_canPull || _pull == 0 && way <= 0) return;
    // The ring can still be on its way back from the last time.
    if (_pull == 0) _pull = clampDouble(_place.value, 0, 1) * _way;
    _pull = max(0, _pull + way);
    final part = _pull / _way, over = max(0.0, part - 1);
    _fader.show();
    _isDone = false;
    // From its place, it gets harder and harder. Whoever wants less motion
    // doesn't see it go back there.
    _place.value =
        min(1, part) + (canSlide(context) ? over / (1 + 4 * over) : 0);
    final isArmed = part >= 1;
    if (isArmed == _isArmed) return;
    if (isArmed) RawHaptics.of(context).thresholdCrossed?.call();
    setState(() => _isArmed = isArmed);
  }

  void _letGo() {
    if (!mounted || _pull == 0) return;
    _pull = 0;
    _canPull = false;
    if (_isArmed) {
      unawaited(refresh());
    } else {
      _goTo(0);
    }
  }

  /// On an Android phone, a list would also stretch.
  bool _onOverscroll(OverscrollIndicatorNotification overscroll) {
    if (overscroll.depth == 0 && _canPull) overscroll.disallowIndicator();
    return false;
  }

  // The list.

  /// How everything around it scrolls, and the same for somebody who pulls.
  (ScrollBehavior around, ScrollBehavior here)? _behavior;

  /// A new one would interrupt the finger.
  ScrollBehavior _behaviorIn(BuildContext context) {
    final around = ScrollConfiguration.of(context);
    if (_behavior case (final last, final here) when last == around) {
      return here;
    }
    final here = around.copyWith(
      physics: _PullPhysics(
        context.findAncestorStateOfType<ScrollableState>(),
        parent: around.getScrollPhysics(context),
      ),
    );
    _behavior = (around, here);
    return here;
  }

  // The ring.

  Style _lookIn(Set<WidgetState> states) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainSurface(base).merge(
        Style(
          width: 40,
          height: 40,
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(10),
          shape: const CircleShapeBorder(),
          motion: base.slowMotion,
          hidden: const Style(opacity: 0, scale: 0.5),
        ),
      ),
      part: (theme) => theme.refreshIndicator,
      own: widget.style,
      states: states,
      answersTo: answersToPress,
    );
  }

  Widget _buildRing(BuildContext context, Widget? _) {
    final place = max(0.0, _place.value);
    if (place == 0) return const SizedBox.shrink();
    final states = {if (_isArmed) WidgetState.pressed};
    final look = _lookIn(states);
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        child: FractionalTranslation(
          translation: Offset(0, place - 1),
          child: FadeTransition(
            opacity: _fader.opacity,
            // A narrow list doesn't squeeze it.
            child: Scaled(
              child: Place(
                look: look,
                child: Part.opening(
                  look: lookInside(look),
                  open: _place,
                  states: states,
                  ground: BaseLook.of(context).inside(look).page,
                  child: Scaled(
                    canGrow: true,
                    child: StyledProgressRing(
                      value: _isRefreshing
                          ? null
                          : _isDone
                          ? 1
                          : min(1, place),
                      // The ring is already as far as the finger.
                      fillStyle: _isRefreshing || _isDone
                          ? null
                          : const Style(motion: StyleMotion.none),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canRefresh = widget.onRefresh != null;
    final actions = {
      if (canRefresh && !_isRefreshing)
        CustomSemanticsAction(
          label: RawWidgetsLocalizations.of(context).refreshLabel,
        ): () =>
            unawaited(refresh()),
    };
    return heard(
      component: Semantics(
        container: true,
        explicitChildNodes: true,
        customSemanticsActions: actions,
        child: RawWebSemanticsActions(
          actions: actions,
          before: true,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              NotificationListener<OverscrollIndicatorNotification>(
                onNotification: _onOverscroll,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: ScrollConfiguration(
                    behavior: canRefresh
                        ? _behaviorIn(context)
                        : ScrollConfiguration.of(context),
                    child: widget.child,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _place,
                      builder: _buildRing,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lets somebody pull a scroll view if everything in it fits.
///
/// Whatever scrolls inside of that one stays as it is. Otherwise, nobody could
/// pull the page at a text field with several lines, for example.
class _PullPhysics extends ScrollPhysics {
  const _PullPhysics(this.around, {super.parent});

  /// The scroll view that all of this is in, if there is one.
  final ScrollableState? around;

  @override
  _PullPhysics applyTo(ScrollPhysics? ancestor) =>
      _PullPhysics(around, parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      super.shouldAcceptUserOffset(position) ||
      position is ScrollPosition &&
          position.axis == Axis.vertical &&
          position.context.storageContext
                  .findAncestorStateOfType<ScrollableState>() ==
              around;
}
