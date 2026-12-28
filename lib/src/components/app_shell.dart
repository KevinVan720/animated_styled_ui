import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/components/navigation_bar.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/navigation_looks.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/shell_navigation.dart';
import 'package:animated_styled_ui/src/turning_label.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What somebody can do everywhere in an app, beside its main parts in a
/// [StyledAppShell].
@immutable
class StyledShellAction with Diagnosticable {
  /// Creates something to do.
  const StyledShellAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.style,
  }) : items = null,
       menuStyle = null;

  /// Creates a menu with several things to do. The button turns into it.
  const StyledShellAction.menu({
    required this.icon,
    required this.label,
    required List<StyledMenuItem> this.items,
    this.style,
    this.menuStyle,
  }) : onPressed = null;

  /// Its icon.
  final Widget icon;

  /// Its name. Where there is only space for the [icon], it is in a tooltip.
  final String label;

  /// Called when somebody wants to do it. Without this, it is disabled.
  final VoidCallback? onPressed;

  /// What is in the menu, if it has one.
  final List<StyledMenuItem>? items;

  /// What the button looks like, on top of [StyledThemeData.button].
  final Style? style;

  /// What the menu looks like, on top of [StyledThemeData.menu].
  final Style? menuStyle;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(
        FlagProperty(
          'enabled',
          value: onPressed != null || (items?.isNotEmpty ?? false),
          ifFalse: 'disabled',
        ),
      )
      ..add(IterableProperty('items', items, defaultValue: null));
  }
}

/// The frame of an app, with the ways to its main parts: a bar at the bottom of
/// a phone, a rail along the side of a wider window, and a drawer in a very
/// wide one.
///
/// ```dart
/// StyledAppShell.branches(
///   destinations: const [
///     StyledDestination(icon: Icon(homeIcon), label: 'Home'),
///     StyledDestination(icon: Icon(searchIcon), label: 'Search'),
///   ],
///   selectedIndex: index,
///   onDestinationSelected: (index) => setState(() => this.index = index),
///   branches: [
///     (context) => const HomePage(),
///     (context) => const SearchPage(),
///   ],
/// )
/// ```
///
/// What is open keeps its state while the window gets another size.
///
/// Each destination can say what is new there, with a [StyledDestination.badge].
/// The [action] is a button for what people do most, or a menu with several
/// things to do, see [StyledShellAction.menu].
///
/// They look like a [StyledNavigationBar], a [StyledNavigationRail] and a
/// `StyledNavigationDrawer`, so a theme has their looks.
class StyledAppShell extends StatefulWidget {
  /// Creates a frame around the [body], which belongs to the app or its router.
  const StyledAppShell({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.header,
    this.footer,
    this.action,
    this.showNavigation = true,
    this.extendBody = false,
    this.minWidthForRail = 600,
    this.minWidthForDrawer = 1200,
    required Widget this.body,
  }) : branches = null,
       navigatorKeys = null,
       backBehavior = RawBranchBackBehavior.firstDestination;

  /// Creates a frame in which each part of the app has its own [Navigator].
  ///
  /// So each one keeps its pages, and what somebody has done there. While
  /// another page than the first one is open, there is no bar on a phone.
  /// Choosing the same part again leads back to its first page.
  const StyledAppShell.branches({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.header,
    this.footer,
    this.action,
    this.showNavigation = true,
    this.extendBody = false,
    this.minWidthForRail = 600,
    this.minWidthForDrawer = 1200,
    required List<WidgetBuilder> this.branches,
    this.navigatorKeys,
    this.backBehavior = RawBranchBackBehavior.firstDestination,
  }) : body = null;

  /// The parts of the app.
  final List<StyledDestination> destinations;

  /// Which one is open. The first one is 0.
  final int selectedIndex;

  /// Called when somebody chooses one, also if it is the same one again. Then
  /// you could scroll back to the top, for example.
  final ValueChanged<int> onDestinationSelected;

  /// What is at the top of the drawer, such as the name of the app. There is no
  /// space for it in a bar or a rail.
  final Widget? header;

  /// What is at the bottom of the drawer, such as an account.
  final Widget? footer;

  /// What somebody can do everywhere, such as write a message. It is a button
  /// at the end of the bar, at the top of the rail, or below the [header] of
  /// the drawer.
  final StyledShellAction? action;

  /// Whether there is a bar on a phone. A page that needs the whole screen can
  /// do without it. A rail and a drawer are always there.
  final bool showNavigation;

  /// Whether what is open goes on behind the bar, because that floats or lets
  /// something through. The [MediaQuery] of a page says how much of it is
  /// covered: a list ends above that, and so does what is in a [SafeArea].
  final bool extendBody;

  /// How wide a window has to be for a rail, and how wide for a drawer. With
  /// [double.infinity], there is none.
  final double minWidthForRail, minWidthForDrawer;

  /// What is open at the moment, usually a `StyledScaffold`. If several parts
  /// of the app have the same kind of page, each of these needs its own key.
  final Widget? body;

  /// The first page of each part of the app.
  final List<WidgetBuilder>? branches;

  /// The keys of their navigators, to open a page there from somewhere else.
  final List<GlobalKey<NavigatorState>>? navigatorKeys;

  /// Where the back button of a phone leads to from the first page of a part.
  final RawBranchBackBehavior backBehavior;

  @override
  State<StyledAppShell> createState() => _StyledAppShellState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty('destinations', destinations))
      ..add(IntProperty('selectedIndex', selectedIndex))
      ..add(
        FlagProperty(
          'showNavigation',
          value: showNavigation,
          ifFalse: 'without a bar',
        ),
      );
  }
}

class _StyledAppShellState extends State<StyledAppShell> {
  /// What there is at the moment, and what there was in the build before.
  NavigationPlace? _place, _lastPlace;

  /// Whether that goes away to make space for something else. A rail and a
  /// drawer can turn into each other, but not into a bar.
  bool _isLeaving = false;

  /// Whether there was something else before.
  bool _hasChanged = false;

  /// How wide the window is, and how much of that what is open had in the last
  /// layout.
  double _width = 0, _openWidth = 0;

  /// How much there is to see of the bar, from 0 to 1.
  Animation<double>? _bar;

  /// What a rail or a drawer finds out about its width.
  final _column = ColumnWidth();

  static bool _isBar(NavigationPlace place) => place == NavigationPlace.bar;

  /// Finds out what a window with this [width] should have.
  void _follow(double width) {
    // Some devices start an app before they know how large it is.
    if (_width == 0) _place = null;
    _width = width;
    final wanted = width >= widget.minWidthForDrawer
        ? NavigationPlace.drawer
        : width >= widget.minWidthForRail
        ? NavigationPlace.rail
        : NavigationPlace.bar;
    final now = _place ?? wanted;
    final isOther = _isBar(now) != _isBar(wanted);
    // A bar that nobody sees doesn't have to go away first.
    final isHidden = _isBar(now) && (_bar?.value ?? 1) < 0.01;
    _isLeaving = isOther && !isHidden && canSlide(context);
    if (_isLeaving) return;
    _hasChanged = _hasChanged || isOther;
    _place = wanted;
  }

  /// Called when there is nothing to see of it any more.
  void _onGone() {
    if (!mounted || !_isLeaving) return;
    setState(() {
      _place = null;
      _hasChanged = true;
    });
  }

  /// After something had to be sudden, everything else moves again.
  void _buildAgain() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) setState(() {});
  });

  /// How wide what is open is, if the navigation leaves it this much at the
  /// moment, and as much as this [after] it has moved.
  ///
  /// A window can get narrower at once, but a drawer needs some time for that.
  /// Until then, what is open is cut off at the edge of the window. So it never
  /// has less space than before and after that.
  double _widthOf(double free, double after) =>
      _openWidth = max(free, min(_openWidth, after));

  void _onBarMoved() {
    if (_place == NavigationPlace.bar && _bar!.value < 0.01) _onGone();
  }

  void _followBar(Animation<double> bar) {
    if (bar == _bar) return;
    _bar?.removeListener(_onBarMoved);
    _bar = bar..addListener(_onBarMoved);
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final shell = Measurable(
      size: screen,
      child: LayoutBuilder(
        builder: (context, limits) {
          final size = Size(
            limits.hasBoundedWidth ? limits.maxWidth : screen.width,
            limits.hasBoundedHeight ? limits.maxHeight : screen.height,
          );
          _follow(size.width);
          return SizedBox.fromSize(size: size, child: _buildIn(context, size));
        },
      ),
    );
    final base = BaseLook.of(context), behind = Behind.of(context);
    // A bar can float, and what is open can still be fading in. So there has to
    // be a page behind them.
    final look = behind == Behind.nothing
        ? pageLookOf(context)
        : Style(motion: base.slowMotion);
    return Part(
      look: look,
      appears: false,
      ground: base.inside(look).page,
      child: OnPage(isPage: behind != Behind.surface, child: shell),
    );
  }

  Widget _buildIn(BuildContext context, Size size) {
    final StyledAppShell(:destinations, :selectedIndex, :body, :branches) =
        widget;
    assert(
      selectedIndex >= 0 && selectedIndex < destinations.length,
      'There is no destination with the index $selectedIndex. The first one '
      'has the index 0, and the last one ${destinations.length - 1}.',
    );
    final place = _place!;
    // For whoever wants less motion, a rail turns into a drawer at once.
    final isSudden = place != (_lastPlace ?? place) && !canSlide(context);
    _lastPlace = place;
    if (isSudden) _buildAgain();
    final own = isSudden ? const Style(motion: StyleMotion.none) : null;
    final looks = navigationLooks(
      context,
      place,
      style: own,
      itemStyle: own,
      indicatorStyle: own,
    );
    final motion = looks.base.slowMotion;
    final mode = switch (place) {
      NavigationPlace.bar => RawNavigationMode.bar,
      NavigationPlace.rail => RawNavigationMode.rail,
      NavigationPlace.drawer => RawNavigationMode.sidebar,
    };
    // This is only about a bar. Without one, it comes in when it is there.
    final showNavigation =
        _isBar(place) && widget.showNavigation && !_isLeaving;
    final extendBody = widget.extendBody && _isBar(place);
    final navigationMotion = rawMotionOf(slideIn(context, motion));
    final items = [
      for (final destination in destinations)
        RawNavigationDestination(
          label: destination.semanticLabel ?? destination.label,
          icon: destination.icon,
          enabled: destination.enabled,
        ),
    ];
    Widget item(
      BuildContext context,
      RawNavigationDestination _,
      RawDestinationDetails details,
    ) => _InNewPlace(
      child: ShellItem(
        destination: destinations[details.index],
        place: place,
        column: _column,
        looks: looks,
        states: details.states,
      ),
    );
    Widget navigation(BuildContext context, RawNavigationDetails details) {
      if (!_isBar(place)) {
        return ShellSide(
          looks: looks,
          maxWidth: size.width,
          column: _column,
          isDrawer: place == NavigationPlace.drawer,
          startsHidden: _hasChanged,
          isHidden: _isLeaving,
          header: widget.header,
          action: widget.action,
          destinations: destinations,
          selectedIndex: selectedIndex,
          items: details.destinations,
          footer: widget.footer,
        );
      }
      _followBar(details.visibility);
      return ShellBar(
        looks: looks,
        selectedIndex: selectedIndex,
        action: widget.action,
        items: details.destinations,
        group: details.group,
      );
    }

    late final besideRail =
        size.width -
        railWidthOf(
          context,
          looks: looks,
          destinations: destinations,
          selectedIndex: selectedIndex,
        );
    // What goes away leaves more space in the end than now, and so does a
    // drawer that turns into a rail.
    double after(double free) => _isLeaving
        ? size.width
        : place == NavigationPlace.rail && _column.isGiven
        ? besideRail
        : free;
    Widget open(Widget child) => _Open(
      shell: size,
      widthOf: (free) => _widthOf(free, after(free)),
      onAlone: _isLeaving && !_isBar(place) ? _onGone : null,
      child: child,
    );
    if (body != null) {
      return RawAdaptiveShell(
        destinations: items,
        selectedIndex: selectedIndex,
        onDestinationSelected: widget.onDestinationSelected,
        destinationBuilder: item,
        navigationBuilder: navigation,
        mode: mode,
        showNavigation: showNavigation,
        navigationMotion: navigationMotion,
        extendBody: extendBody,
        body: open(_FadesIn(place: selectedIndex, child: body)),
      );
    }
    final fade = motionIn(context, motion);
    return RawAdaptiveShell.branches(
      destinations: items,
      selectedIndex: selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      destinationBuilder: item,
      navigationBuilder: navigation,
      mode: mode,
      showNavigation: showNavigation,
      navigationMotion: navigationMotion,
      extendBody: extendBody,
      navigatorKeys: widget.navigatorKeys,
      backBehavior: widget.backBehavior,
      transitionMotion: RawMotion.timed(
        duration: timeOf(fade),
        curve: Curves.linear,
      ),
      // The one before is behind it. That goes away as well, because a page can
      // be without a color, but later, so that nobody sees through both.
      transitionBuilder: (context, coming, leaving, child) => FadeTransition(
        opacity: coming.drive(CurveTween(curve: curveOf(fade))),
        child: FadeTransition(
          opacity: leaving
              .drive(CurveTween(curve: Curves.easeInCubic))
              .drive(Tween(begin: 1, end: 0)),
          child: open(child),
        ),
      ),
      branches: branches!,
    );
  }
}

/// Is in a button that ui_core can put into another place, such as from the bar
/// into the rail.
///
/// There, Flutter first asks whether it can have the focus, and only then gives
/// it its new place. In the old one, nobody could focus it any more. So a
/// screen reader would hear that it still is like that.
class _InNewPlace extends StatefulWidget {
  const _InNewPlace({required this.child});

  final Widget child;

  @override
  State<_InNewPlace> createState() => _InNewPlaceState();
}

class _InNewPlaceState extends State<_InNewPlace> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final node = Focus.of(context, createDependency: false);
      final skipTraversal = node.skipTraversal;
      // Flutter only asks again if something about it seems to be different.
      node
        ..skipTraversal = !skipTraversal
        ..skipTraversal = skipTraversal;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// What is open, above the bar or beside the rest of the navigation.
class _Open extends StatelessWidget {
  const _Open({
    required this.shell,
    required this.widthOf,
    required this.onAlone,
    required this.child,
  });

  /// How large all of it is.
  final Size shell;

  /// How wide this is, if there is this much space. What doesn't fit is cut off
  /// on the other side of the navigation.
  final double Function(double free) widthOf;

  /// Called when there is nothing beside this any more.
  final VoidCallback? onAlone;

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      if (onAlone case final onAlone? when limits.maxWidth > shell.width - 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onAlone());
      }
      final width = widthOf(limits.maxWidth);
      return ClipRect(
        clipBehavior: width > limits.maxWidth ? Clip.hardEdge : Clip.none,
        child: OverflowBox(
          alignment: AlignmentDirectional.topStart,
          minWidth: width,
          maxWidth: width,
          child: child,
        ),
      );
    },
  );
}

/// Fades in whatever is in another [place] than before.
///
/// What was there before is gone at once. A router can't have it twice, so
/// nobody could see both of them for a while.
class _FadesIn extends StatefulWidget {
  const _FadesIn({required this.place, required this.child});

  final int place;
  final Widget child;

  @override
  State<_FadesIn> createState() => _FadesInState();
}

class _FadesInState extends State<_FadesIn>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController(vsync: this, value: 1);

  @override
  void didUpdateWidget(_FadesIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.place == oldWidget.place) return;
    final motion = motionIn(context, BaseLook.of(context).motion);
    if (motion == StyleMotion.none) return;
    _open
      ..value = 0
      ..animateTo(1, duration: timeOf(motion), curve: curveOf(motion)).ignore();
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _open, child: widget.child);
}
