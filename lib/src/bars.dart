import 'dart:math' show max;

import 'package:animated_styled_ui/src/bar_strip.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/page_foot.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/with_mark.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The look of a tab, or of an item of a bar.
Style plainTab(BaseLook base) => Style(
  minHeight: max(44, base.target),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  color: base.tint(0),
  shape: base.corners(0.75),
  textStyle: TextStyle(color: base.tint(0.7), fontWeight: FontWeight.w600),
  textAlign: TextAlign.center,
  motion: base.motion,
  focused: base.focusLine(),
  selected: Style(textStyle: TextStyle(color: base.ink)),
  disabled: BaseLook.disabled,
);

/// Where a bar keeps away from what the system shows at the edges of a screen.
enum BarSafeArea {
  /// Nowhere.
  none,

  /// In the bar, so its color goes on below that.
  inside,

  /// Around the bar.
  outside,
}

/// What is in one tab.
typedef BarItem = ({
  String label,
  String? semanticLabel,
  Widget? icon,
  Widget? selectedIcon,
  Widget? badge,
  Widget? child,
  bool enabled,
});

/// The looks of a bar, of the tabs in it, and of what moves to the chosen one.
class BarLooks {
  /// Creates the looks of a bar.
  const BarLooks({
    required this.base,
    required this.bar,
    this.safeArea = BarSafeArea.none,
    this.isBelowIcon = false,
    this.hasBadgeAtEnd = false,
    required this.plainTab,
    required this.tabPart,
    required this.tabStyle,
    required this.plainIndicator,
    required this.indicatorPart,
    required this.indicatorStyle,
  });

  /// What is around the bar.
  final BaseLook base;

  /// The look of the bar.
  final Style bar;

  /// Where the space for the system's own bars is.
  final BarSafeArea safeArea;

  /// Whether the label of a tab is below its icon, and not beside it.
  final bool isBelowIcon;

  /// Whether the badge of a tab is at the end of it, and not right after the
  /// label. If that is below the icon, the badge is always on the icon.
  final bool hasBadgeAtEnd;

  /// What a tab looks like on what is behind it.
  final Style Function(BaseLook base) plainTab;

  /// What moves to the chosen tab, without any styles.
  final Style plainIndicator;

  /// Where a theme has their styles.
  final PartOfTheme tabPart, indicatorPart;

  /// The styles of this bar.
  final Style? tabStyle, indicatorStyle;

  /// What moves to the chosen tab.
  Style indicatorIn(
    BuildContext context, [
    Set<WidgetState> states = const {},
  ]) => lookOf(
    context,
    base: base,
    plain: plainIndicator,
    part: indicatorPart,
    own: indicatorStyle,
    states: states,
  );

  /// A tab.
  Style tabIn(BuildContext context, Set<WidgetState> states) {
    var around = base.inside(bar);
    if (states.contains(WidgetState.selected)) {
      final indicator = indicatorIn(context);
      // It can be a line beside the text, or a box behind it.
      bool isBox(double? length) => length == null || length > 20;
      if (isBox(indicator.width) && isBox(indicator.height)) {
        around = around.inside(indicator);
      }
    }
    return lookOf(
      context,
      base: around,
      plain: plainTab(around),
      part: tabPart,
      own: tabStyle,
      states: states,
      answersTo: answersToPress,
    );
  }
}

/// Some tabs with something that moves to the chosen one.
class Tabs extends StatefulWidget {
  /// Creates the tabs.
  const Tabs({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    this.isScrollable = false,
    required this.direction,
    this.leading,
    this.trailing,
    required this.semanticLabel,
    required this.looks,
  });

  /// The tabs.
  final List<BarItem> tabs;

  /// Which one is chosen.
  final int index;

  /// Called with the one that somebody chooses.
  final ValueChanged<int> onChanged;

  /// Whether they are only as large as they have to be, and can scroll.
  final bool isScrollable;

  /// Whether they are beside or below each other.
  final Axis direction;

  /// What is before and after all of them.
  final Widget? leading, trailing;

  /// What a screen reader calls all of them.
  final String? semanticLabel;

  /// What all of this looks like.
  final BarLooks looks;

  @override
  State<Tabs> createState() => _TabsState();
}

/// Only tells what somebody chooses. The app decides whether the bar moves.
class _TabController extends RawTabController {
  _TabController({
    required super.length,
    required super.initialIndex,
    required super.vsync,
    required super.motion,
    required this.onChosen,
  });

  final ValueChanged<int> onChosen;

  /// The bar calls this for each tap and for each arrow key, also if that tab
  /// is chosen already.
  @override
  void animateTo(int value) => onChosen(value);

  void moveTo(int value) => super.animateTo(value);
}

class _TabsState extends State<Tabs> with TickerProviderStateMixin {
  _TabController? _controller;

  /// The controller can't change how it moves, or how many tabs there are.
  void _prepareController() {
    assert(
      widget.tabs.isEmpty ||
          widget.index >= 0 && widget.index < widget.tabs.length,
      'There is no tab with the index ${widget.index}. The first one has the '
      'index 0, and the last one ${widget.tabs.length - 1}.',
    );
    final motion = rawMotionOf(
      slideIn(context, widget.looks.indicatorIn(context).motion),
    );
    final old = _controller;
    if (old != null &&
        old.motion == motion &&
        old.length == widget.tabs.length) {
      return;
    }
    old?.dispose();
    _controller = _TabController(
      length: widget.tabs.length,
      initialIndex: widget.index,
      vsync: this,
      motion: motion,
      onChosen: (index) => widget.onChanged(index),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prepareController();
  }

  @override
  void didUpdateWidget(Tabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _prepareController();
    _controller!.moveTo(widget.index);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Tabs(:looks, :direction) = widget;
    final tabs = OwnPlaces(
      child: RawTabBar(
        controller: _controller!,
        isScrollable: widget.isScrollable,
        direction: direction,
        semanticLabel: widget.semanticLabel,
        tabs: [
          for (final tab in widget.tabs)
            RawTab(
              label: tab.semanticLabel ?? tab.label,
              enabled: tab.enabled,
              data: tab,
            ),
        ],
        tabBuilder: (context, tab, details) => BarTab(
          looks: looks,
          tab: tab.data! as BarItem,
          states: details.states,
        ),
        indicatorBuilder: (context, details) => Part(
          look: looks.indicatorIn(context, details.states),
          states: details.states,
        ),
      ),
    );
    return BarFrame(
      looks: looks,
      direction: direction,
      leading: widget.leading,
      trailing: widget.trailing,
      child: direction == Axis.horizontal
          ? tabs
          // It is only as wide as it has to be, but the tabs fill all of that.
          : ConstraintsTransformBox(
              constraintsTransform: _withoutMinHeight,
              alignment: looks.bar.childAlignment ?? Alignment.topCenter,
              child: tabs,
            ),
    );
  }

  static BoxConstraints _withoutMinHeight(BoxConstraints limits) =>
      limits.copyWith(minHeight: 0);
}

/// The box around some tabs, with something before and after them.
class BarFrame extends StatelessWidget {
  /// Creates a box.
  const BarFrame({
    super.key,
    required this.looks,
    required this.direction,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.leading,
    this.trailing,
    required this.child,
  });

  /// What it looks like.
  final BarLooks looks;

  /// Whether the tabs are beside or below each other.
  final Axis direction;

  /// Where something is that isn't as wide as a column of tabs.
  final CrossAxisAlignment crossAxisAlignment;

  /// What is before and after the tabs.
  final Widget? leading, trailing;

  /// The tabs.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final BarLooks(:base, :bar, :safeArea) = looks;
    final isRow = direction == Axis.horizontal;
    // The page is above a bar, and on the inner side of a rail.
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    // Both are always there, so nothing jumps if another look has a margin.
    Widget safe(BarSafeArea place, Widget child) {
      if (safeArea == BarSafeArea.none) return child;
      final isHere = place == safeArea;
      return SafeArea(
        top: isHere && !isRow,
        bottom: isHere,
        left: isHere && (isRow || !isMirrored),
        right: isHere && (isRow || isMirrored),
        child: child,
      );
    }

    var content = child;
    if (leading != null || trailing != null) {
      content = Flex(
        direction: direction,
        crossAxisAlignment: crossAxisAlignment,
        children: [
          ?leading,
          Expanded(child: content),
          ?trailing,
        ],
      );
    }
    final frame = safe(
      BarSafeArea.outside,
      Place(
        look: bar,
        child: Part(
          look: lookInside(bar, isAligned: isRow),
          ground: base.inside(bar).page,
          child: safe(BarSafeArea.inside, content),
        ),
      ),
    );
    return safeArea == BarSafeArea.none ? frame : ToTheEdge(child: frame);
  }
}

/// One tab of a bar.
class BarTab extends StatelessWidget {
  /// Creates a tab.
  const BarTab({
    super.key,
    required this.looks,
    required this.tab,
    required this.states,
  });

  /// What it looks like.
  final BarLooks looks;

  /// What is in it.
  final BarItem tab;

  /// The states that it is in.
  final Set<WidgetState> states;

  @override
  Widget build(BuildContext context) {
    if (states.contains(WidgetState.selected)) BarStrip.tell(context, states);
    final isBelowIcon = looks.isBelowIcon;
    final look = looks.tabIn(context, states);
    final icon = switch (tab.selectedIcon) {
      final icon? when states.contains(WidgetState.selected) => icon,
      _ => tab.icon,
    };

    /// What is there without the [badge], or with one on the icon.
    Widget label({Widget? badge}) => Flex(
      direction: isBelowIcon ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      spacing: isBelowIcon ? 2 : 8,
      children: [
        if (icon != null)
          isBelowIcon
              ? WithMark(
                  corner: AlignmentDirectional.topEnd,
                  motion: looks.base.motion,
                  mark: badge,
                  child: icon,
                )
              : icon,
        Flexible(
          child: Text(tab.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    final content =
        tab.child ??
        ComeAndGo(
          direction: Axis.horizontal,
          makesSpace: !isBelowIcon,
          motion: looks.base.motion,
          builder: (context, badge) => switch (badge.firstOrNull) {
            final badge when isBelowIcon => label(
              badge: badge == null ? null : OnIcon(child: badge),
            ),
            null => label(),
            final badge when looks.hasBadgeAtEnd => Row(
              children: [
                Expanded(
                  child: Align(
                    alignment:
                        look.childAlignment ?? AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: label(),
                  ),
                ),
                badge,
              ],
            ),
            final badge => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: label()),
                badge,
              ],
            ),
          },
          children: [
            if (tab.badge case final badge?)
              Padding(
                key: const PartKey('badge'),
                padding: EdgeInsetsDirectional.only(start: isBelowIcon ? 0 : 8),
                child: badge,
              ),
          ],
        );
    return Part(
      look: look,
      states: states,
      child: Hug(
        child: isBelowIcon
            // There is little space for larger letters below an icon.
            ? MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: IconTheme.merge(
                  data: const IconThemeData(size: 24),
                  child: content,
                ),
              )
            : IconsLikeText(child: content),
      ),
    );
  }
}
