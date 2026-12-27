import 'dart:math' show max;

import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/turned.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawMotionScope;

/// How everything scrolls in a `StyledApp`.
///
/// On a computer, whatever scrolls has the [StyledThemeData.scrollbarThumb] of
/// the theme. On an Android phone, a list stretches a little when there is no
/// more of it.
///
/// This is how to change something about it:
///
/// ```dart
/// StyledApp(
///   // Then a mouse can also pull a list, like a finger.
///   scrollBehavior: const StyledScrollBehavior().copyWith(
///     dragDevices: PointerDeviceKind.values.toSet(),
///   ),
///   home: const HomePage(),
/// )
/// ```
class StyledScrollBehavior extends ScrollBehavior {
  /// Creates the way in which an app scrolls.
  const StyledScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => switch (getPlatform(context)) {
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => _Scrollbar(
      axis: axisDirectionToAxis(details.direction),
      controller: details.controller,
      child: child,
    ),
    _ => child,
  };

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => switch (getPlatform(context)) {
    TargetPlatform.android ||
    TargetPlatform.fuchsia => StretchingOverscrollIndicator(
      axisDirection: details.direction,
      clipBehavior: details.decorationClipBehavior ?? Clip.hardEdge,
      child: child,
    ),
    _ => child,
  };
}

/// The one of a `StyledScrollArea` can have any style. This one is drawn by
/// Flutter, which knows how to do that for anything that scrolls. So it only
/// has the color, the shape, the line, the width and the margin of the theme.
class _Scrollbar extends RawScrollbar {
  const _Scrollbar({
    required this.axis,
    required super.controller,
    required super.child,
  });

  /// Where the page scrolls to.
  final Axis axis;

  @override
  RawScrollbarState<_Scrollbar> createState() => _ScrollbarState();
}

class _ScrollbarState extends RawScrollbarState<_Scrollbar> {
  /// How far it is from the look [_before] to the next one.
  late final AnimationController _change;
  Style _before = const Style();

  Set<WidgetState> _states = const {};

  @override
  void initState() {
    super.initState();
    _change = AnimationController.unbounded(vsync: this)
      ..addListener(updateScrollbarPainter);
  }

  /// The look that it is on the way to.
  Style get _goal {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainThumb(base),
      part: (theme) => theme.scrollbarThumb,
      own: null,
      states: _states,
    );
  }

  /// The look that it has now.
  Style get _look =>
      _change.isAnimating ? Style.lerp(_before, _goal, _change.value) : _goal;

  void _become({bool? isHovered, bool? isPressed}) {
    final states = {
      if (isHovered ?? _states.contains(WidgetState.hovered))
        WidgetState.hovered,
      if (isPressed ?? _states.contains(WidgetState.pressed)) ...const {
        WidgetState.pressed,
        WidgetState.dragged,
      },
    };
    if (setEquals(states, _states)) return;
    _before = _look;
    _states = states;
    rawMotionOf(_goal.motion)
        .drive(_change..value = 0, 1, mode: RawMotionScope.of(context))
        .ignore();
  }

  @override
  void updateScrollbarPainter() {
    super.updateScrollbarPainter();
    final look = _look, margin = marginOf(context, look);
    final isAtTheLeft =
        widget.axis == Axis.vertical &&
        Directionality.of(context) == TextDirection.rtl;
    scrollbarPainter
      ..color = look.color ?? const Color(0x00000000)
      ..shape = switch (look.shape) {
        final OutlinedBorder shape => shape.copyWith(side: look.side),
        _ => null,
      }
      ..thickness = max(0, known(look.width) ?? 0)
      ..crossAxisMargin = known(isAtTheLeft ? margin.left : margin.right) ?? 0
      ..mainAxisMargin = known(margin.top) ?? 0;
  }

  @override
  void handleHover(PointerHoverEvent event) {
    super.handleHover(event);
    _become(
      isHovered: isPointerOverScrollbar(
        event.position,
        event.kind,
        forHover: true,
      ),
    );
  }

  @override
  void handleHoverExit(PointerExitEvent event) {
    super.handleHoverExit(event);
    _become(isHovered: false);
  }

  @override
  void handleThumbPressStart(Offset localPosition) {
    super.handleThumbPressStart(localPosition);
    _become(isPressed: true);
  }

  @override
  void handleThumbPressEnd(Offset localPosition, Velocity velocity) {
    super.handleThumbPressEnd(localPosition, velocity);
    _become(isPressed: false);
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }
}
