import 'dart:async' show scheduleMicrotask;

import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/stays_while_closing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Is around something in front of a page that closes with a press beside it.
///
/// On Android, a swipe from the side of the screen goes back. That starts with
/// a press, so it already closes this. With ui_core 3.16 alone, the rest of the
/// swipe would then also close the page, or even leave the app.
class KeepsPage extends StatefulWidget {
  /// Keeps the page if a swipe closes the [child].
  const KeepsPage({super.key, this.entry, required this.child});

  /// Also decides whether the page can go, as long as the [child] is there. The
  /// one of the first build stays.
  final PopEntry<Object?>? entry;

  /// What is in front of the page.
  final Widget child;

  @override
  State<KeepsPage> createState() => _KeepsPageState();
}

class _KeepsPageState extends State<KeepsPage> {
  late final _entry = widget.entry;
  ModalRoute<Object?>? _page;

  /// Whether a press that has just started is on the [KeepsPage.child]. That
  /// closes nothing, and whoever holds something there can leave the page.
  var _isInside = false;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = ModalRoute.of(context);
    if (page == _page) return;
    if (_entry case final entry?) {
      _page?.unregisterPopEntry(entry);
      page?.registerPopEntry(entry);
    }
    _page = page;
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    if (_entry case final entry?) _page?.unregisterPopEntry(entry);
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    if (event is! PointerDownEvent) return;
    final isBeside = !_isInside;
    _isInside = false;
    if (_page case final page?
        when isBeside && isOnAndroid && !isClosing(context)) {
      _Swipe(page, event.pointer);
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Flutter calls this before the global route.
    onPointerDown: (_) => _isInside = true,
    child: widget.child,
  );
}

/// A press that can be the start of a swipe back. The page stays until the end
/// of it.
class _Swipe extends PopEntry<Object?> {
  _Swipe(this._page, this._pointer) {
    _page.registerPopEntry(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  final ModalRoute<Object?> _page;
  final int _pointer;

  /// Whether it is a swipe for Android. Then the app doesn't hear any more when
  /// the finger goes up. If nobody goes back, this lasts until the next press.
  var _isTaken = false;
  var _isOver = false;

  void _onPointer(PointerEvent event) {
    switch (event) {
      case PointerCancelEvent(:final pointer) when pointer == _pointer:
        _isTaken = true;
      case PointerUpEvent(:final pointer) when pointer == _pointer:
        _end();
      case PointerDownEvent() when _isTaken:
        _end();
    }
  }

  void _end() {
    if (_isOver) return;
    _isOver = true;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _page.unregisterPopEntry(this);
    // Android hears in the next frame that the page can go again.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  ValueListenable<bool> get canPopNotifier =>
      const AlwaysStoppedAnimation(false);

  // The page is still going through all entries.
  @override
  void onPopInvokedWithResult(bool didPop, Object? result) =>
      scheduleMicrotask(_end);
}
