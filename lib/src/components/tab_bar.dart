import 'package:animated_styled_ui/src/bars.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// One tab of a [StyledTabBar].
@immutable
class StyledTab with Diagnosticable {
  /// Creates a tab.
  const StyledTab({
    required this.label,
    this.icon,
    this.badge,
    this.child,
    this.semanticLabel,
    this.enabled = true,
  });

  /// Its text, which is also what a screen reader says.
  final String label;

  /// A widget before the [label].
  final Widget? icon;

  /// A widget after the [label], such as a `StyledBadge` with a number.
  final Widget? badge;

  /// What is in the tab instead of the [icon], the [label] and the [badge].
  final Widget? child;

  /// What a screen reader says in place of the [label], for example with the
  /// number of the [badge].
  final String? semanticLabel;

  /// Whether it can be chosen.
  final bool enabled;

  BarItem get _item => (
    label: label,
    semanticLabel: semanticLabel,
    icon: icon,
    selectedIcon: null,
    badge: badge,
    child: child,
    enabled: enabled,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'));
  }
}

/// Tabs for the parts of a page, with a line that moves to the chosen one.
///
/// ```dart
/// StyledTabBar(
///   tabs: const [StyledTab(label: 'Posts'), StyledTab(label: 'Photos')],
///   selectedIndex: index,
///   onChanged: (index) => setState(() => this.index = index),
/// )
/// ```
///
/// What is below the bar is up to you. For the main parts of an app, there is
/// the `StyledNavigationBar`.
class StyledTabBar extends StatelessWidget {
  /// Creates tabs.
  const StyledTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.isScrollable = false,
    this.direction = Axis.horizontal,
    this.style,
    this.tabStyle,
    this.indicatorStyle,
    this.semanticLabel,
  });

  /// The tabs.
  final List<StyledTab> tabs;

  /// Which one is chosen. The first one is 0.
  final int selectedIndex;

  /// Called when somebody chooses one, also if it is the same one again. Then
  /// you could scroll back to the top, for example.
  final ValueChanged<int> onChanged;

  /// Whether the tabs are only as wide as they have to be, and somebody can
  /// scroll if there are too many. Otherwise, they share the space.
  final bool isScrollable;

  /// Whether the tabs are beside or below each other.
  final Axis direction;

  /// What the box around the tabs looks like, on top of
  /// [StyledThemeData.tabBar].
  final Style? style;

  /// What each tab looks like, on top of [StyledThemeData.tab]. The chosen one
  /// is in the state [WidgetState.selected].
  final Style? tabStyle;

  /// What moves to the chosen tab, on top of [StyledThemeData.tabIndicator].
  ///
  /// There is as much space for it as the tab has. Its [Style.selfAlignment]
  /// says where it is in there, and its [Style.motion] how it moves.
  final Style? indicatorStyle;

  /// What a screen reader calls the whole bar.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final isRow = direction == Axis.horizontal;
    final line = BorderSide(color: base.tint(0.15));
    final bar = lookOf(
      context,
      base: base,
      plain: Style(
        shape: isRow ? Border(bottom: line) : BorderDirectional(start: line),
        motion: base.motion,
      ),
      part: (theme) => theme.tabBar,
      own: style,
    );
    return Tabs(
      tabs: [for (final tab in tabs) tab._item],
      index: selectedIndex,
      onChanged: onChanged,
      isScrollable: isScrollable,
      direction: direction,
      semanticLabel: semanticLabel,
      looks: BarLooks(
        base: base,
        bar: bar,
        plainTab: (base) => plainTab(base).merge(
          Style(
            childAlignment: isRow ? null : AlignmentDirectional.centerStart,
          ),
        ),
        tabPart: (theme) => theme.tab,
        tabStyle: tabStyle,
        plainIndicator: Style(
          width: isRow ? double.infinity : 2.5,
          height: isRow ? 2.5 : double.infinity,
          selfAlignment: isRow
              ? Alignment.bottomCenter
              : AlignmentDirectional.centerStart,
          color: base.inside(bar).accentLine,
          shape: const StadiumBorder(),
          motion: base.slowMotion,
        ),
        indicatorPart: (theme) => theme.tabIndicator,
        indicatorStyle: indicatorStyle,
      ),
    );
  }
}
