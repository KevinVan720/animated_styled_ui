import 'package:animated_styled_ui/src/bars.dart';
import 'package:animated_styled_ui/src/keep_toasts_above.dart';
import 'package:animated_styled_ui/src/navigation_looks.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// One of the main parts of an app, for a [StyledNavigationBar], a
/// [StyledNavigationRail] or a `StyledAppShell`.
@immutable
class StyledDestination with Diagnosticable {
  /// Creates a part of an app.
  const StyledDestination({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
    this.semanticLabel,
    this.enabled = true,
  });

  /// Its icon.
  final Widget icon;

  /// Another icon while it is open.
  final Widget? selectedIcon;

  /// Its name, which is also what a screen reader says.
  final String label;

  /// What is new there, such as a `StyledBadge` with a number. It is at the
  /// corner of the [icon], and in a drawer, at the end of the row.
  final Widget? badge;

  /// What a screen reader says in place of the [label], for example with the
  /// number of the [badge].
  final String? semanticLabel;

  /// Whether somebody can open it.
  final bool enabled;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'));
  }
}

/// What is in an item for a [StyledDestination].
extension DestinationItem on StyledDestination {
  /// The item of a bar, a rail or a drawer.
  BarItem get item => (
    label: label,
    semanticLabel: semanticLabel,
    icon: icon,
    selectedIcon: selectedIcon,
    badge: badge,
    child: null,
    enabled: enabled,
  );
}

/// The main parts of an app, in a bar at the bottom of the screen.
///
/// ```dart
/// StyledNavigationBar(
///   destinations: const [
///     StyledDestination(icon: Icon(homeIcon), label: 'Home'),
///     StyledDestination(icon: Icon(searchIcon), label: 'Search'),
///   ],
///   selectedIndex: index,
///   onDestinationSelected: (index) => setState(() => this.index = index),
/// )
/// ```
///
/// Its color goes on below the system's own bar, but its items stay above it.
/// With a [Style.margin], all of it floats above that.
///
/// Where there is more space, a [StyledNavigationRail] is better. A
/// `StyledAppShell` has the right one for every window.
class StyledNavigationBar extends StatelessWidget {
  /// Creates a bar.
  const StyledNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.style,
    this.itemStyle,
    this.indicatorStyle,
    this.semanticLabel,
  });

  /// The parts of the app.
  final List<StyledDestination> destinations;

  /// Which one is open. The first one is 0.
  final int selectedIndex;

  /// Called when somebody chooses one, also if it is the same one again. Then
  /// you could scroll back to the top, for example.
  final ValueChanged<int> onDestinationSelected;

  /// What the bar looks like, on top of [StyledThemeData.navigationBar].
  final Style? style;

  /// What each item looks like, on top of [StyledThemeData.navigationItem]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What moves behind the chosen item, on top of
  /// [StyledThemeData.navigationIndicator].
  ///
  /// There is as much space for it as the item has. Its [Style.selfAlignment]
  /// says where it is in there, and its [Style.motion] how it moves.
  final Style? indicatorStyle;

  /// What a screen reader calls the whole bar.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => KeepToastsAbove(
    child: _Navigation(
      place: NavigationPlace.bar,
      destinations: destinations,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      style: style,
      itemStyle: itemStyle,
      indicatorStyle: indicatorStyle,
      semanticLabel: semanticLabel,
    ),
  );
}

/// The main parts of an app, along the side of a wide window.
///
/// ```dart
/// StyledNavigationRail(
///   leading: const Logo(),
///   destinations: const [
///     StyledDestination(icon: Icon(homeIcon), label: 'Home'),
///     StyledDestination(icon: Icon(searchIcon), label: 'Search'),
///   ],
///   selectedIndex: index,
///   onDestinationSelected: (index) => setState(() => this.index = index),
/// )
/// ```
class StyledNavigationRail extends StatelessWidget {
  /// Creates a rail.
  const StyledNavigationRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.leading,
    this.trailing,
    this.style,
    this.itemStyle,
    this.indicatorStyle,
    this.semanticLabel,
  });

  /// The parts of the app.
  final List<StyledDestination> destinations;

  /// Which one is open. The first one is 0.
  final int selectedIndex;

  /// Called when somebody chooses one, also if it is the same one again. Then
  /// you could scroll back to the top, for example.
  final ValueChanged<int> onDestinationSelected;

  /// What is above and below the items, such as a logo or a button.
  final Widget? leading, trailing;

  /// What the rail looks like, on top of [StyledThemeData.navigationRail].
  final Style? style;

  /// What each item looks like, on top of [StyledThemeData.navigationItem]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What moves behind the chosen item, on top of
  /// [StyledThemeData.navigationIndicator].
  final Style? indicatorStyle;

  /// What a screen reader calls the whole rail.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _Navigation(
    place: NavigationPlace.rail,
    destinations: destinations,
    selectedIndex: selectedIndex,
    onDestinationSelected: onDestinationSelected,
    leading: leading,
    trailing: trailing,
    style: style,
    itemStyle: itemStyle,
    indicatorStyle: indicatorStyle,
    semanticLabel: semanticLabel,
  );
}

class _Navigation extends StatelessWidget {
  const _Navigation({
    required this.place,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.leading,
    this.trailing,
    required this.style,
    required this.itemStyle,
    required this.indicatorStyle,
    required this.semanticLabel,
  });

  final NavigationPlace place;
  final List<StyledDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? leading, trailing;
  final Style? style, itemStyle, indicatorStyle;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isRow = place == NavigationPlace.bar;
    return Tabs(
      tabs: [for (final destination in destinations) destination.item],
      index: selectedIndex,
      onChanged: onDestinationSelected,
      // There can be more items than a low window has space for.
      isScrollable: !isRow,
      direction: isRow ? Axis.horizontal : Axis.vertical,
      leading: leading,
      trailing: trailing,
      semanticLabel: semanticLabel,
      looks: navigationLooks(
        context,
        place,
        style: style,
        itemStyle: itemStyle,
        indicatorStyle: indicatorStyle,
      ),
    );
  }
}
