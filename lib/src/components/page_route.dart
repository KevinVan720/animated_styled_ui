import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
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
  }) : super(transitionsBuilder: const _Transition());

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
    required this.child,
  });

  /// Whether it is a dialog that takes the whole screen. On an iPhone, no
  /// finger can push that away.
  final bool fullscreenDialog;

  /// Whether it keeps its state while another page is in front of it.
  final bool maintainState;

  /// What is on the page.
  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => StyledPageRoute<T>(
    settings: this,
    fullscreenDialog: fullscreenDialog,
    maintainState: maintainState,
    // A router can replace it by another one with the same key.
    builder: (context) =>
        (ModalRoute.of(context)!.settings as StyledPage<T>).child,
  );
}

class _Transition extends PageTransitionsBuilder {
  const _Transition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Opening(open: _Resting(animation, route), child: child);
}

/// Stays open while a finger moves the page. When that begins, the route has gone
/// on already, but nobody has built the page again.
@immutable
class _Resting extends Animation<double> with AnimationWithParentMixin<double> {
  const _Resting(this.parent, this.route);

  @override
  final Animation<double> parent;
  final PageRoute<Object?> route;

  @override
  double get value =>
      route.navigator?.userGestureInProgress ?? false ? 1 : parent.value;

  @override
  bool operator ==(Object other) =>
      other is _Resting && other.parent == parent && other.route == route;

  @override
  int get hashCode => Object.hash(parent, route);
}

/// A page on its way in or out.
class _Opening extends StatefulWidget {
  const _Opening({required this.open, required this.child});

  final Animation<double> open;
  final Widget child;

  @override
  State<_Opening> createState() => _OpeningState();
}

class _OpeningState extends State<_Opening> {
  CurvedAnimation? _open;
  late Style _look;

  void _prepare() {
    _look = pageLookOf(context);
    final motion = _look.motion!;
    final curve = curveOf(motion);
    final back = curveOf(_look.hidden?.motion ?? motion).flipped;
    final old = _open;
    if (old?.parent == widget.open &&
        old?.curve == curve &&
        old?.reverseCurve == back) {
      return;
    }
    old?.dispose();
    _open = CurvedAnimation(
      parent: widget.open,
      curve: curve,
      reverseCurve: back,
    );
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
  Widget build(BuildContext context) => Part.opening(
    look: _look,
    open: _open!,
    ground: BaseLook.of(context).inside(_look).page,
    child: OnPage(child: widget.child),
  );
}
