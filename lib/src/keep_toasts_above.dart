import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Keeps the messages of `showStyledToast` above its [child], which is
/// something at the bottom of a page.
///
/// ```dart
/// KeepToastsAbove(child: BottomAppBar(child: actions))
/// ```
///
/// A `StyledNavigationBar` does that by itself.
class KeepToastsAbove extends SingleChildRenderObjectWidget {
  /// Creates something that no message covers.
  const KeepToastsAbove({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderKeepToastsAbove(_isVisible(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as RenderKeepToastsAbove).isVisible = _isVisible(context);

  /// A page can be behind another one, or hidden in an [IndexedStack].
  static bool _isVisible(BuildContext context) =>
      TickerMode.valuesOf(context).enabled && Visibility.of(context);
}

/// Knows where something is that no message should cover.
class RenderKeepToastsAbove extends RenderProxyBox {
  /// Creates the box around it.
  RenderKeepToastsAbove(this._isVisible);

  static final _all = <RenderKeepToastsAbove>{};

  /// Tells the messages that they may have to move.
  static final Listenable changes = _changes;
  static final _changes = _Changes();

  /// How much is covered at the bottom of the [overlay].
  static double heightIn(OverlayState overlay) {
    final area = overlay.context.findRenderObject();
    if (area is! RenderBox || !area.hasSize) return 0;
    var height = 0.0;
    for (final bar in _all) {
      if (!bar._isVisible || !bar.hasSize || bar.owner != area.owner) continue;
      final rect = MatrixUtils.transformRect(
        bar.getTransformTo(area),
        Offset.zero & bar.size,
      );
      final fromBottom = area.size.height - rect.top;
      // Something at the side or in the middle of the screen isn't in the way.
      if (rect.center.dy > area.size.height / 2 &&
          rect.width > area.size.width / 2) {
        height = max(height, fromBottom);
      }
    }
    return height;
  }

  /// Whether the page that it is on can be seen.
  bool _isVisible;
  set isVisible(bool value) {
    if (value == _isVisible) return;
    _isVisible = value;
    _changes.tellSoon();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _all.add(this);
    _changes.tellSoon();
  }

  @override
  void detach() {
    _all.remove(this);
    _changes.tellSoon();
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    _changes.tellSoon();
  }
}

/// There is only one of these, and it lasts as long as the app.
class _Changes implements Listenable {
  final _listeners = <VoidCallback>{};
  bool _isWaiting = false;

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  /// Everything has its new place after the frame.
  void tellSoon() {
    if (_isWaiting || _listeners.isEmpty) return;
    _isWaiting = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isWaiting = false;
      for (final listener in _listeners.toList()) {
        listener();
      }
    });
  }
}
