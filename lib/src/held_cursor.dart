import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Keeps the cursor of a mouse while that moves something.
///
/// A fast one can be anywhere in the meantime, also beside what it moves. And
/// nothing else should answer to it.
class HeldCursor {
  final _cover = OverlayPortalController();

  /// Starts with that. The widget that is [around] has to be there already.
  void hold(BuildContext context) {
    if (Overlay.maybeOf(context) != null) _cover.show();
  }

  /// Lets the mouse look like before.
  void letGo() {
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) => letGo());
    } else if (_cover.isShowing) {
      _cover.hide();
    }
  }

  /// Puts the area in which it has this [cursor] in front of everything.
  Widget around({required MouseCursor cursor, required Widget child}) =>
      OverlayPortal(
        controller: _cover,
        overlayChildBuilder: (context) => MouseRegion(cursor: cursor),
        child: child,
      );
}
