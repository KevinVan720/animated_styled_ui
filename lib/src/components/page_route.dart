import 'package:animated_styled_ui/src/fades_in.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/grown_box.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/sheet_way.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawPageRoute;

/// A new page in front of the one that is open.
///
/// ```dart
/// Navigator.push(
///   context,
///   StyledPageRoute(builder: (context) => const SettingsPage()),
/// )
/// ```
///
/// The [Style.hidden] of [StyledThemeData.page] says how it opens and closes.
/// On an iPhone, a finger can also push it away to the side.
class StyledPageRoute<T> extends RawPageRoute<T> {
  /// Creates a page.
  StyledPageRoute({
    required super.builder,
    super.settings,
    super.fullscreenDialog,
    super.maintainState,
    super.allowSnapshotting,
    super.requestFocus,
    this.morphs = false,
  }) : super(transitionsBuilder: const _Transition());

  /// Whether the page grows out of what somebody has just pressed, such as a
  /// card, and goes back into that when it closes. See `showStyledDialog`.
  ///
  /// [StyledThemeData.popupsMorph] has nothing to do with this.
  final bool morphs;

  Growth? _growth;

  @override
  TickerFuture didPush() {
    final navigator = this.navigator!;
    FadesIn.moves(navigator.context);
    _growth = growthIn(navigator.context, navigator: navigator, morphs: morphs);
    return super.didPush();
  }

  @override
  bool didPop(T? result) {
    FadesIn.moves(navigator!.context);
    return super.didPop(result);
  }

  /// How many fingers are on it, and how far one of them had pushed it to the
  /// side when that let go of it.
  int _fingers = 0;
  double? _pushed;

  @override
  void handleUpdateBackGestureProgress({required double progress}) {
    final shown = animation!.value, growth = _growth;
    // When the finger has gone, ui_core moves it on to the side, and the less
    // there is left of it, the faster. But it goes back to its card, and that
    // can still be far away.
    if (growth != null &&
        !growth.isApart &&
        isCurrent &&
        _fingers == 0 &&
        progress < shown) {
      _pushed = 1 - shown;
      navigator!.pop();
      controller!.animateBack(0, duration: reverseTransitionDuration);
    } else {
      super.handleUpdateBackGestureProgress(progress: progress);
    }
  }

  @override
  void dispose() {
    _growth?.dispose();
    super.dispose();
  }

  /// The page comes in front of what the navigator is in, so this is also the
  /// theme that it has.
  Style? get _look => switch (navigator?.context) {
    final context? => pageLookOf(context),
    null => null,
  };

  @override
  Duration get transitionDuration => timeOf(_look?.motion ?? StyleMotion.none);

  @override
  Duration get reverseTransitionDuration => switch (_look) {
    final look? => timeOf(look.hidden?.motion ?? look.motion!),
    null => Duration.zero,
  };
}

/// The same for a `Router`, such as the one of `go_router`.
///
/// ```dart
/// GoRoute(
///   path: '/settings',
///   pageBuilder: (context, state) => StyledPage(
///     key: state.pageKey,
///     child: const SettingsPage(),
///   ),
/// )
/// ```
class StyledPage<T> extends Page<T> {
  /// Creates a page.
  const StyledPage({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    super.canPop,
    super.onPopInvoked,
    this.fullscreenDialog = false,
    this.maintainState = true,
    this.morphs = false,
    required this.child,
  });

  /// Whether it is a dialog that takes the whole screen. On an iPhone, no
  /// finger can push that away.
  final bool fullscreenDialog;

  /// Whether it keeps its state while another page is in front of it.
  final bool maintainState;

  /// The same as [StyledPageRoute.morphs].
  final bool morphs;

  /// What is on the page.
  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => StyledPageRoute<T>(
    settings: this,
    fullscreenDialog: fullscreenDialog,
    maintainState: maintainState,
    morphs: morphs,
    // A router can replace it by another one with the same key.
    builder: (context) =>
        (ModalRoute.of(context)!.settings as StyledPage<T>).child,
  );
}

Growth? _growthOf(PageRoute<Object?> route) => switch (route) {
  StyledPageRoute(:final _growth) => _growth,
  _ => null,
};

class _Transition extends PageTransitionsBuilder {
  const _Transition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Opening(
    // While a finger moves it, ui_core says that it is open. Something that has
    // grown also gets smaller then.
    open: _Resting(
      _growthOf(route) == null ? animation : route.animation!,
      route,
    ),
    route: route,
    child: child,
  );
}

/// Whether ui_core slides pages at the moment, because of a finger.
bool _isSliding(PageRoute<Object?> route) =>
    route.navigator?.userGestureInProgress ?? false;

/// Whether that finger moves the page of the [route].
bool _isPulled(PageRoute<Object?> route) =>
    route.isCurrent && _isSliding(route);

/// Stays open while a finger moves the page. When that begins, the route has gone
/// on already, but nobody has built the page again.
@immutable
class _Resting extends Animation<double> with AnimationWithParentMixin<double> {
  const _Resting(this.parent, this.route);

  @override
  final Animation<double> parent;
  final PageRoute<Object?> route;

  @override
  double get value => _isPulled(route) ? 1 : parent.value;

  @override
  bool operator ==(Object other) =>
      other is _Resting && other.parent == parent && other.route == route;

  @override
  int get hashCode => Object.hash(parent, route);
}

/// How open a page is that has grown out of something.
///
/// On an iPhone, a finger can push it away to the side. Then it also gets
/// smaller, and would be back in there at the other side. When the finger lets
/// go of it, it goes there from where it is.
@immutable
class _PageWay extends Animation<double>
    with AnimationWithParentMixin<double>
    implements SlidWay {
  const _PageWay(this.parent, this.route, this.growth);

  @override
  final BothWays parent;
  final StyledPageRoute<Object?> route;
  final Growth growth;

  double get _gone => 1 - route.animation!.value;

  static double _openAt(double pushed) => 1 - pushed * pushed;

  @override
  AnimationStatus get status =>
      _isPulled(route) ? AnimationStatus.reverse : parent.status;

  @override
  double get value => switch (route._pushed) {
    final pushed? => _openAt(pushed) * parent.left,
    null when !_isPulled(route) => parent.value,
    null => growth.isApart ? 1 : _openAt(_gone),
  };

  /// ui_core slides it until it has gone, or until the next frame.
  @override
  double get tooFar => switch (route._pushed) {
    final pushed? => (_isSliding(route) ? _gone : 0) - pushed,
    null => 0,
  };

  @override
  bool operator ==(Object other) =>
      other is _PageWay &&
      other.parent == parent &&
      other.route == route &&
      other.growth == growth;

  @override
  int get hashCode => Object.hash(parent, route, growth);
}

/// A page on its way in or out.
class _Opening extends StatefulWidget {
  const _Opening({
    required this.open,
    required this.route,
    required this.child,
  });

  final Animation<double> open;
  final PageRoute<Object?> route;
  final Widget child;

  @override
  State<_Opening> createState() => _OpeningState();
}

class _OpeningState extends State<_Opening> {
  BothWays? _open;
  late Style _look;

  void _prepare() {
    _look = pageLookOf(context);
    final motion = _look.motion!, back = _look.hidden?.motion ?? motion;
    final old = _open;
    if (old != null &&
        old.parent == widget.open &&
        old.motion == motion &&
        old.closeMotion == back) {
      return;
    }
    old?.dispose();
    _open = BothWays(widget.open, motion: motion, closeMotion: back);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prepare();
  }

  @override
  void didUpdateWidget(_Opening oldWidget) {
    super.didUpdateWidget(oldWidget);
    _prepare();
  }

  @override
  void dispose() {
    _open?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ground = BaseLook.of(context).inside(_look).page;
    final page = OnPage(child: widget.child);
    if (widget.route case final StyledPageRoute<Object?> route) {
      if (route._growth case final growth?) {
        return _buildGrown(route, growth, ground: ground, page: page);
      }
    }
    return Part.opening(look: _look, open: _open!, ground: ground, child: page);
  }

  Widget _buildGrown(
    StyledPageRoute<Object?> route,
    Growth growth, {
    required Color? ground,
    required Widget page,
  }) {
    final way = _PageWay(_open!, route, growth);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => route._fingers++,
      onPointerUp: (_) => route._fingers--,
      onPointerCancel: (_) => route._fingers--,
      child: InPlace(
        way: way,
        growth: growth,
        edge: switch (Directionality.of(context)) {
          TextDirection.ltr => AxisDirection.right,
          TextDirection.rtl => AxisDirection.left,
        },
        child: GrownBox(
          growth: growth,
          open: way,
          look: _look,
          // While it is still small, it shouldn't look like a part of the page
          // below.
          shadows: BaseLook.shadows,
          shade: const Color(0x33000000),
          ground: ground,
          child: page,
        ),
      ),
    );
  }
}
