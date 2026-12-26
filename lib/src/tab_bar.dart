import 'dart:math' show max;

import 'package:animated_styled_ui/src/keep_toasts_above.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One tab of a [StyledTabBar], or one item of a [StyledNavigationBar].
@immutable
class StyledTab with Diagnosticable {
  /// Creates a tab.
  const StyledTab(this.label, {this.icon, this.child, this.enabled = true});

  /// Its text, which is also what a screen reader says.
  final String label;

  /// A widget beside the [label], or above it in a [StyledNavigationBar].
  final Widget? icon;

  /// What is in the tab instead of the [icon] and the [label].
  final Widget? child;

  /// Whether it can be chosen.
  final bool enabled;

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
///   tabs: const [StyledTab('Posts'), StyledTab('Photos')],
///   index: index,
///   onChanged: (index) => setState(() => this.index = index),
/// )
/// ```
///
/// What is below the bar is up to you. For the main parts of an app, there is
/// the [StyledNavigationBar].
class StyledTabBar extends StatelessWidget {
  /// Creates tabs.
  const StyledTabBar({
    super.key,
    required this.tabs,
    required this.index,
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
  final int index;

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
    return _Tabs(
      tabs: tabs,
      index: index,
      onChanged: onChanged,
      isScrollable: isScrollable,
      direction: direction,
      semanticLabel: semanticLabel,
      base: base,
      bar: lookOf(
        context,
        base: base,
        plain: Style(
          shape: isRow ? Border(bottom: line) : BorderDirectional(start: line),
          motion: base.motion,
        ),
        part: (theme) => theme.tabBar,
        own: style,
      ),
      plainTab: (base) => _plainTab(base).merge(
        Style(childAlignment: isRow ? null : AlignmentDirectional.centerStart),
      ),
      tabPart: (theme) => theme.tab,
      tabStyle: tabStyle,
      plainIndicator: Style(
        width: isRow ? double.infinity : 2.5,
        height: isRow ? 2.5 : double.infinity,
        selfAlignment: isRow
            ? Alignment.bottomCenter
            : AlignmentDirectional.centerStart,
        color: base.accent,
        shape: const StadiumBorder(),
        motion: base.slowMotion,
      ),
      indicatorPart: (theme) => theme.tabIndicator,
      indicatorStyle: indicatorStyle,
    );
  }
}

/// The main parts of an app: a bar at the bottom of the screen, or with
/// [Axis.vertical] a rail along its side.
///
/// ```dart
/// StyledNavigationBar(
///   items: const [
///     StyledTab('Home', icon: Icon(homeIcon)),
///     StyledTab('Search', icon: Icon(searchIcon)),
///   ],
///   index: index,
///   onChanged: (index) => setState(() => this.index = index),
/// )
/// ```
///
/// Its color goes on below the system's own bar, but its items stay above it.
/// With a [Style.margin], all of it floats above that.
class StyledNavigationBar extends StatelessWidget {
  /// Creates a bar or a rail.
  const StyledNavigationBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    this.direction = Axis.horizontal,
    this.style,
    this.itemStyle,
    this.indicatorStyle,
    this.semanticLabel,
  });

  /// The parts of the app.
  final List<StyledTab> items;

  /// Which one is open. The first one is 0.
  final int index;

  /// Called when somebody chooses one, also if it is the same one again. Then
  /// you could scroll back to the top, for example.
  final ValueChanged<int> onChanged;

  /// Whether the items are beside each other, or below each other in a rail.
  final Axis direction;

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
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final isRow = direction == Axis.horizontal;
    final line = BorderSide(color: base.tint(0.12));
    final bar = lookOf(
      context,
      base: base,
      plain: Style(
        width: isRow ? double.infinity : null,
        height: isRow ? null : double.infinity,
        padding: const EdgeInsets.all(6),
        color: base.surface,
        textStyle: TextStyle(color: base.onSurface),
        shape: isRow ? Border(top: line) : BorderDirectional(end: line),
        motion: base.motion,
      ),
      part: (theme) => theme.navigationBar,
      own: style,
    );
    final margin = bar.margin?.resolve(Directionality.of(context));
    return KeepToastsAbove(
      child: _Tabs(
        tabs: items,
        index: index,
        onChanged: onChanged,
        // There can be more items than a low window has space for.
        isScrollable: !isRow,
        direction: direction,
        isBelowIcon: true,
        semanticLabel: semanticLabel,
        base: base,
        bar: bar,
        safeArea: margin == null || margin == EdgeInsets.zero
            ? _SafeArea.inside
            : _SafeArea.outside,
        plainTab: (base) => _plainTab(base).merge(
          Style(
            minHeight: max(52, base.target),
            minWidth: isRow ? null : 72,
            // On a phone, a longer label needs almost all of its item.
            padding: EdgeInsets.symmetric(
              horizontal: isRow ? 2 : 6,
              vertical: 5,
            ),
            shape: base.corners(1.5),
            textStyle: const TextStyle(fontSize: 12),
            selected: Style(textStyle: TextStyle(color: base.accentText)),
          ),
        ),
        tabPart: (theme) => theme.navigationItem,
        tabStyle: itemStyle,
        plainIndicator: Style(
          width: double.infinity,
          height: double.infinity,
          color: base.accent.withValues(alpha: 0.12),
          shape: base.corners(1.5),
          motion: base.slowMotion,
        ),
        indicatorPart: (theme) => theme.navigationIndicator,
        indicatorStyle: indicatorStyle,
      ),
    );
  }
}

Style _plainTab(BaseLook base) => Style(
  minHeight: max(44, base.target),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  color: base.tint(0),
  shape: base.corners(0.75),
  textStyle: TextStyle(color: base.tint(0.7), fontWeight: FontWeight.w600),
  textAlign: TextAlign.center,
  motion: base.motion,
  focused: base.focusLine,
  selected: Style(textStyle: TextStyle(color: base.ink)),
  disabled: BaseLook.disabled,
);

enum _SafeArea { none, inside, outside }

/// What both kinds of bars have in common.
class _Tabs extends StatefulWidget {
  const _Tabs({
    required this.tabs,
    required this.index,
    required this.onChanged,
    this.isScrollable = false,
    required this.direction,
    this.isBelowIcon = false,
    required this.semanticLabel,
    required this.base,
    required this.bar,
    this.safeArea = _SafeArea.none,
    required this.plainTab,
    required this.tabPart,
    required this.tabStyle,
    required this.plainIndicator,
    required this.indicatorPart,
    required this.indicatorStyle,
  });

  final List<StyledTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final bool isScrollable;
  final Axis direction;

  /// Whether the label of a tab is below its icon, and not beside it.
  final bool isBelowIcon;

  final String? semanticLabel;
  final BaseLook base;

  /// The look of the bar.
  final Style bar;

  /// Where the space for the system's own bars is.
  final _SafeArea safeArea;

  /// What a tab looks like on what is behind it.
  final Style Function(BaseLook base) plainTab;

  final Style plainIndicator;
  final PartOfTheme tabPart, indicatorPart;
  final Style? tabStyle, indicatorStyle;

  @override
  State<_Tabs> createState() => _TabsState();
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

class _TabsState extends State<_Tabs> with TickerProviderStateMixin {
  _TabController? _controller;

  Style _indicator(Set<WidgetState> states) => lookOf(
    context,
    base: widget.base,
    plain: widget.plainIndicator,
    part: widget.indicatorPart,
    own: widget.indicatorStyle,
    states: states,
  );

  /// The controller can't change how it moves, or how many tabs there are.
  void _prepareController() {
    assert(
      widget.tabs.isEmpty ||
          widget.index >= 0 && widget.index < widget.tabs.length,
      'There is no tab with the index ${widget.index}. The first one has the '
      'index 0, and the last one ${widget.tabs.length - 1}.',
    );
    final motion = rawMotionOf(slideIn(context, _indicator(const {}).motion));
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
  void didUpdateWidget(_Tabs oldWidget) {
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
    final isRow = widget.direction == Axis.horizontal;
    Widget bar = RawTabBar(
      controller: _controller!,
      isScrollable: widget.isScrollable,
      direction: widget.direction,
      semanticLabel: widget.semanticLabel,
      tabs: [
        for (final tab in widget.tabs)
          RawTab(label: tab.label, enabled: tab.enabled, data: tab),
      ],
      tabBuilder: (context, tab, details) =>
          _tab(tab.data! as StyledTab, details.states),
      indicatorBuilder: (context, details) =>
          Part(look: _indicator(details.states), states: details.states),
    );
    // The page is above a bar, and on the inner side of a rail.
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    Widget safe(Widget child) => SafeArea(
      top: !isRow,
      left: isRow || !isMirrored,
      right: isRow || isMirrored,
      child: child,
    );
    if (!isRow) {
      // It is only as wide as it has to be, but the tabs fill all of that.
      bar = ConstraintsTransformBox(
        constraintsTransform: _withoutMinHeight,
        alignment: widget.bar.childAlignment ?? Alignment.topCenter,
        child: bar,
      );
    }
    if (widget.safeArea == _SafeArea.inside) bar = safe(bar);
    bar = Place(
      look: widget.bar,
      child: Part(
        look: lookInside(widget.bar, isAligned: isRow),
        child: bar,
      ),
    );
    return widget.safeArea == _SafeArea.outside ? safe(bar) : bar;
  }

  static BoxConstraints _withoutMinHeight(BoxConstraints limits) =>
      limits.copyWith(minHeight: 0);

  Widget _tab(StyledTab tab, Set<WidgetState> states) {
    var base = widget.base.inside(widget.bar);
    if (states.contains(WidgetState.selected)) {
      final indicator = _indicator(const {});
      // It can be a line beside the text, or a box behind it.
      bool isBox(double? length) => length == null || length > 20;
      if (isBox(indicator.width) && isBox(indicator.height)) {
        base = base.inside(indicator);
      }
    }
    final look = lookOf(
      context,
      base: base,
      plain: widget.plainTab(base),
      part: widget.tabPart,
      own: widget.tabStyle,
      states: states,
      answersTo: answersToPress,
    );
    final content =
        tab.child ??
        Flex(
          direction: widget.isBelowIcon ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          spacing: widget.isBelowIcon ? 2 : 8,
          children: [
            ?tab.icon,
            Flexible(
              child: Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
    return Part(
      look: look,
      states: states,
      child: Hug(
        child: widget.isBelowIcon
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
