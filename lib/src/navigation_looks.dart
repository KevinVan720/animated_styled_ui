import 'dart:math' show max;

import 'package:animated_styled_ui/src/bars.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Where the main parts of an app are.
enum NavigationPlace {
  /// At the bottom of a phone.
  bar,

  /// Along the side of a window, with only a little space.
  rail,

  /// Along the side of a wide window, with space for longer names.
  drawer,
}

/// The looks of the main parts of an app at this [place].
BarLooks navigationLooks(
  BuildContext context,
  NavigationPlace place, {
  Style? style,
  Style? itemStyle,
  Style? indicatorStyle,
}) {
  final base = BaseLook.of(context);
  final isBar = place == NavigationPlace.bar;
  final isDrawer = place == NavigationPlace.drawer;
  final line = BorderSide(color: base.tint(0.12));
  final bar = lookOf(
    context,
    base: base,
    plain: Style(
      width: switch (place) {
        NavigationPlace.bar => double.infinity,
        NavigationPlace.rail => null,
        NavigationPlace.drawer => 256,
      },
      height: isBar ? null : double.infinity,
      padding: EdgeInsets.all(isDrawer ? 8 : 6),
      color: base.surface,
      textStyle: TextStyle(color: base.onSurface),
      shape: isBar ? Border(top: line) : BorderDirectional(end: line),
      motion: base.motion,
    ),
    part: (theme) => switch (place) {
      NavigationPlace.bar => theme.navigationBar,
      NavigationPlace.rail => theme.navigationRail,
      NavigationPlace.drawer => theme.navigationDrawer,
    },
    own: style,
  );
  final margin = bar.margin?.resolve(Directionality.of(context));
  final corners = base.corners(isDrawer ? 1 : 1.5);
  return BarLooks(
    base: base,
    bar: bar,
    safeArea: margin == null || margin == EdgeInsets.zero
        ? BarSafeArea.inside
        : BarSafeArea.outside,
    isBelowIcon: !isDrawer,
    hasBadgeAtEnd: isDrawer,
    plainTab: (base) => plainTab(base).merge(
      Style(
        minHeight: max(isDrawer ? 40 : 52, base.target),
        minWidth: place == NavigationPlace.rail ? 72 : null,
        padding: switch (place) {
          // On a phone, a longer label needs almost all of its item.
          NavigationPlace.bar => const EdgeInsets.symmetric(
            horizontal: 2,
            vertical: 5,
          ),
          NavigationPlace.rail => const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 5,
          ),
          NavigationPlace.drawer => const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
        },
        childAlignment: isDrawer ? AlignmentDirectional.centerStart : null,
        textAlign: isDrawer ? TextAlign.start : null,
        shape: corners,
        textStyle: isDrawer ? null : const TextStyle(fontSize: 12),
        selected: Style(textStyle: TextStyle(color: base.accentText)),
      ),
    ),
    tabPart: (theme) => theme.navigationItem,
    tabStyle: itemStyle,
    plainIndicator: Style(
      width: double.infinity,
      height: double.infinity,
      // Also on a bar that has another color than the page.
      color: base.inside(bar).accentLine.withValues(alpha: 0.12),
      shape: corners,
      motion: base.slowMotion,
    ),
    indicatorPart: (theme) => theme.navigationIndicator,
    indicatorStyle: indicatorStyle,
  );
}
