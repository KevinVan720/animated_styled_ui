import 'dart:async';
import 'dart:math' show max;

import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/button.dart';
import 'package:animated_styled_ui/src/keep_toasts_above.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawMotionScope, RawToastClosedReason, RawWidgetsLocalizations;

/// Shows a short message in front of the whole app, for a while.
///
/// ```dart
/// showStyledToast(
///   context: context,
///   message: 'The photo is gone.',
///   actionLabel: 'Undo',
///   onAction: restore,
/// );
/// ```
///
/// You don't have to put anything around your app for that. A finger can push
/// the message away. With a [duration] of null, it stays until then, or until
/// you close it with what this returns.
///
/// Its time only runs while nobody has a mouse or a finger on it. One with an
/// action also waits for a screen reader, and for somebody who is on the way to
/// it with the tab key. The F6 key goes there directly, and back again.
///
/// The [style] goes on top of [StyledThemeData.toast]. Its
/// [Style.selfAlignment] says where the messages are, at the bottom of the
/// screen without it, and its [Style.hidden] how it appears and disappears.
///
/// It stays above the keyboard of a phone, above a `StyledNavigationBar`, and
/// above everything in a `KeepToastsAbove`.
StyledToastController showStyledToast({
  required BuildContext context,
  required String message,
  String? title,
  Widget? leading,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration = const Duration(seconds: 4),
  Style? style,
}) {
  // The overlay of an app is in its navigator. Somebody can only have the
  // context of that.
  final outer = Overlay.maybeOf(context, rootOverlay: true);
  final overlay =
      outer ??
      Navigator.maybeOf(context, rootNavigator: true)?.overlay ??
      Overlay.of(context);
  final toast = StyledToastController._(
    toasts: _Toasts._of[overlay] ??= _Toasts(overlay),
    message: message,
    title: title,
    leading: leading,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
    style: style,
    page: PageStyles.of(
      outer == null && pageOf(context) == context ? overlay.context : context,
      to: overlay.context,
    ),
    firstLook: _lookOf(pageOf(context), style),
  );
  toast._toasts.add(toast);
  return toast;
}

/// Closes a message of [showStyledToast] before its time is up.
class StyledToastController {
  StyledToastController._({
    required this._toasts,
    required this._message,
    required this._title,
    required this._leading,
    required this._actionLabel,
    required this._onAction,
    required this._duration,
    required this._style,
    required this._page,
    required this._firstLook,
  });

  final _Toasts _toasts;
  final String _message;
  final String? _title, _actionLabel;
  final Widget? _leading;
  final VoidCallback? _onAction;
  final Duration? _duration;
  final Style? _style;
  final PageStyles _page;

  /// Where it is and how it moves. That doesn't change later.
  final Style _firstLook;

  final _closed = Completer<RawToastClosedReason>();

  /// Its box, as soon as it has one.
  _ToastState? _box;

  bool get _hasAction => _actionLabel != null && _onAction != null;

  /// Completes when the message closes, with the reason for that.
  Future<RawToastClosedReason> get closed => _closed.future;

  /// Closes the message.
  void close() => _close(RawToastClosedReason.dismissed);

  void _close(RawToastClosedReason reason) {
    if (_closed.isCompleted) return;
    _closed.complete(reason);
    if (_box case final box?) {
      box._leave();
    } else {
      _toasts.remove(this);
    }
  }
}

Style _lookOf(
  BuildContext context,
  Style? own, [
  Set<WidgetState> states = const {},
]) {
  final base = BaseLook.of(context);
  return lookOf(
    context,
    base: base,
    plain: Style(
      minHeight: 48,
      maxWidth: 480,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      selfAlignment: Alignment.bottomCenter,
      color: base.ink,
      shape: base.corners(1.25),
      shadows: BaseLook.shadows,
      textStyle: TextStyle(color: BaseLook.textOn(base.ink, base.surface)),
      motion: base.slowMotion,
      hidden: const Style(opacity: 0, scale: 0.96),
      focused: base.focusRing,
    ),
    part: (theme) => theme.toast,
    own: own,
    states: states,
  );
}

/// The messages of one app, the oldest first. They are in its overlay as long
/// as there are any.
class _Toasts extends ChangeNotifier {
  _Toasts(this.overlay) {
    overlay.insert(_entry);
  }

  static final _of = Expando<_Toasts>('toasts');

  /// How many there are at once. The others wait.
  static const _most = 3;

  final OverlayState overlay;
  late final _entry = OverlayEntry(builder: (context) => _ToastLayer(this));
  final _all = <StyledToastController>[];
  bool _isGone = false;

  /// All messages are where the newest one wants to be.
  AlignmentGeometry alignment = Alignment.bottomCenter;

  /// The messages on the screen. Some of them may be on their way out.
  Iterable<StyledToastController> get shown => _all.take(_most);

  void add(StyledToastController toast) {
    _all.add(toast);
    alignment = toast._firstLook.selfAlignment ?? Alignment.bottomCenter;
    notifyListeners();
    // The app may be gone before it has shown anything.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!overlay.mounted) dispose();
    });
  }

  void remove(StyledToastController toast) {
    if (_isGone || !_all.remove(toast)) return;
    _all.isEmpty ? dispose() : notifyListeners();
  }

  @override
  void dispose() {
    if (_isGone) return;
    _isGone = true;
    _of[overlay] = null;
    for (final toast in _all) {
      if (!toast._closed.isCompleted) {
        toast._closed.complete(RawToastClosedReason.cleared);
      }
    }
    _entry
      ..remove()
      ..dispose();
    super.dispose();
  }
}

class _ToastLayer extends StatefulWidget {
  const _ToastLayer(this.toasts);

  final _Toasts toasts;

  @override
  State<_ToastLayer> createState() => _ToastLayerState();
}

class _ToastLayerState extends State<_ToastLayer> {
  /// Knows whether the focus is somewhere in the messages.
  final _area = FocusNode(debugLabel: 'StyledToasts');

  /// What had the focus before somebody went to the messages.
  FocusNode? _before;

  bool _hasFocus = false, _hasMouse = false;
  int _fingers = 0;

  @override
  void initState() {
    super.initState();
    _before = FocusManager.instance.primaryFocus;
    FocusManager.instance
      ..addListener(_onFocusMoved)
      ..addLateKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance
      ..removeListener(_onFocusMoved)
      ..removeLateKeyEventHandler(_onKey);
    _area.dispose();
    widget.toasts.dispose();
    super.dispose();
  }

  void _onFocusMoved() {
    if (!_area.hasFocus) _before = FocusManager.instance.primaryFocus;
    if (_area.hasFocus != _hasFocus) {
      setState(() => _hasFocus = _area.hasFocus);
    }
  }

  /// The focus of a page usually stays in that page, so there is a key for this
  /// in many apps. If this app does something else with it, this isn't called.
  KeyEventResult _onKey(KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    final open = widget.toasts.shown.where((it) => !it._closed.isCompleted);
    // In a browser, this key would leave the app now. An action comes first.
    if (const SingleActivator(LogicalKeyboardKey.tab).accepts(event, keys)) {
      final next = open.where((toast) => toast._hasAction).firstOrNull;
      if (next == null || _area.hasFocus) return KeyEventResult.ignored;
      next._box?._takeFocus();
      return KeyEventResult.handled;
    }
    if (!const SingleActivator(
      LogicalKeyboardKey.f6,
      includeRepeats: false,
    ).accepts(event, keys)) {
      return KeyEventResult.ignored;
    }
    if (_area.hasFocus) {
      _giveFocusBack();
      return KeyEventResult.handled;
    }
    if (open.isEmpty) return KeyEventResult.ignored;
    open.last._box?._takeFocus();
    return KeyEventResult.handled;
  }

  void _giveFocusBack() {
    if (!_area.hasFocus) return;
    if (_before
        case FocusNode(parent: _?, canRequestFocus: true) && final before) {
      before.requestFocus();
    } else {
      FocusManager.instance.primaryFocus!.unfocus(
        disposition: UnfocusDisposition.previouslyFocusedChild,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.toasts,
      RenderKeepToastsAbove.changes,
    ]),
    builder: (context, _) {
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final bars = RenderKeepToastsAbove.heightIn(widget.toasts.overlay);
      final space = max(keyboard, bars);
      final alignment = widget.toasts.alignment;
      return Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: AnimatedPadding(
          padding: EdgeInsets.only(bottom: space - keyboard),
          duration: canSlide(context)
              ? const Duration(milliseconds: 200)
              : Duration.zero,
          curve: Curves.easeOut,
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: space > 0,
            child: SafeArea(
              minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Align(
                alignment: alignment,
                // Large letters can need more space than there is.
                child: SingleChildScrollView(
                  primary: false,
                  reverse: alignment.resolve(Directionality.of(context)).y > 0,
                  clipBehavior: Clip.none,
                  child: _messages(context),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _messages(BuildContext context) => MouseRegion(
    // Something that appears below a mouse doesn't have to wait for that. And
    // in a browser, a finger looks like a mouse that never goes away.
    onHover: (event) {
      if (_hasMouse || event.kind == PointerDeviceKind.touch) return;
      setState(() => _hasMouse = true);
    },
    onExit: (_) => setState(() => _hasMouse = false),
    child: Listener(
      onPointerDown: (_) => setState(() => _fingers++),
      onPointerUp: (_) => setState(() => _fingers--),
      onPointerCancel: (_) => setState(() => _fingers--),
      child: Focus(
        focusNode: _area,
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: RawWidgetsLocalizations.of(context).toasterRegionLabel,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final toast in widget.toasts.shown)
                _Toast(
                  key: ObjectKey(toast),
                  toast: toast,
                  isHeld: _hasFocus || _hasMouse || _fingers > 0,
                  giveFocusBack: _giveFocusBack,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Toast extends StatefulWidget {
  const _Toast({
    super.key,
    required this.toast,
    required this.isHeld,
    required this.giveFocusBack,
  });

  final StyledToastController toast;

  /// Whether somebody is busy with the messages, so that none may go away.
  final bool isHeld;

  final VoidCallback giveFocusBack;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _open = AnimationController.unbounded(vsync: this);
  final _box = FocusNode(debugLabel: 'StyledToast');
  final _action = FocusNode(debugLabel: 'StyledToast action');
  Timer? _timer;
  bool _wasShown = false;

  StyledToastController get _toast => widget.toast;

  @override
  void initState() {
    super.initState();
    _toast._box = this;
    FocusManager.instance.addListener(_onFocusMoved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startTime();
    if (_wasShown) return;
    _wasShown = true;
    _move(1, _toast._firstLook.motion);
    _tell();
  }

  @override
  void didUpdateWidget(_Toast oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHeld != oldWidget.isHeld) _startTime();
  }

  @override
  void dispose() {
    _toast._box = null;
    FocusManager.instance.removeListener(_onFocusMoved);
    _timer?.cancel();
    _open.dispose();
    _box.dispose();
    _action.dispose();
    super.dispose();
  }

  /// Whoever walks through the page may be on the way to the action.
  void _onFocusMoved() {
    if (_toast._hasAction) _startTime();
  }

  /// Starts the time from the beginning, or stops it.
  void _startTime() {
    _timer?.cancel();
    final duration = _toast._duration;
    if (duration == null ||
        widget.isHeld ||
        _toast._closed.isCompleted ||
        _toast._hasAction && MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    _timer = Timer(duration, () => _toast._close(RawToastClosedReason.timeout));
  }

  TickerFuture _move(double to, StyleMotion? motion) =>
      rawMotionOf(motion).drive(_open, to, mode: RawMotionScope.of(context));

  /// On a computer, Flutter doesn't tell a screen reader about a live region.
  void _tell() {
    if (!isOnComputer || !MediaQuery.supportsAnnounceOf(context)) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      [?_toast._title, _toast._message].join('\n'),
      Directionality.of(context),
    ).ignore();
  }

  void _takeFocus() => (_toast._hasAction ? _action : _box).requestFocus();

  void _leave() {
    _timer?.cancel();
    if (_box.hasFocus) widget.giveFocusBack();
    setState(() {});
    final Style(:motion, :hidden) = _toast._firstLook;
    _move(0, hidden?.motion ?? motion).whenComplete(() {
      _toast._toasts.remove(_toast);
    }).ignore();
  }

  void _onSwiped(DismissDirection _) {
    if (!_toast._closed.isCompleted) {
      _toast._closed.complete(RawToastClosedReason.swiped);
    }
    // It has to be gone in the next frame.
    _toast._toasts.remove(_toast);
  }

  void _onAction() {
    if (_toast._closed.isCompleted) return;
    // First, the focus goes back. The app may move it to another place.
    _toast._close(RawToastClosedReason.action);
    _toast._onAction!();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    _toast.close();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final slides = canSlide(context);
    final isClosed = _toast._closed.isCompleted;
    // The others make space for it, and close the gap when it goes.
    return AnimatedBuilder(
      animation: _open,
      builder: (context, child) => Align(
        heightFactor: slides ? max(0, _open.value) : 1,
        widthFactor: 1,
        child: child,
      ),
      child: IgnorePointer(
        ignoring: isClosed,
        child: ExcludeFocus(
          excluding: isClosed,
          child: Dismissible(
            key: ObjectKey(_toast),
            resizeDuration: slides ? const Duration(milliseconds: 300) : null,
            onDismissed: _onSwiped,
            child: Focus(
              focusNode: _box,
              canRequestFocus: !_toast._hasAction,
              skipTraversal: true,
              includeSemantics: !_toast._hasAction,
              onKeyEvent: _onKey,
              child: Semantics(
                container: true,
                liveRegion: true,
                onDismiss: isClosed ? null : _toast.close,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: LikePage(
                    styles: _toast._page,
                    child: ListenableBuilder(
                      listenable: _box,
                      builder: (context, _) => _content(context),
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

  Widget _content(BuildContext context) {
    final states = {if (_box.hasPrimaryFocus) WidgetState.focused};
    final look = _lookOf(context, _toast._style, states);
    final texts = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_toast._title case final title?)
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(_toast._message),
        ],
      ),
    );
    return Place(
      look: Style(margin: look.margin, motion: look.motion),
      child: Part.opening(
        look: lookInside(look),
        states: states,
        open: _open,
        child: Hug(
          alignment: AlignmentDirectional.centerStart,
          child: IconsLikeText(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                ?_toast._leading,
                Flexible(
                  child: _toast._hasAction
                      ? Beside(
                          texts: texts,
                          button: StyledButton.secondary(
                            onPressed: _onAction,
                            focusNode: _action,
                            style: const Style(
                              minHeight: 32,
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                            ),
                            child: Text(_toast._actionLabel!),
                          ),
                        )
                      : texts,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
