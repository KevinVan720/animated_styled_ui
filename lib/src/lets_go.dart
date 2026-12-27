import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// The route of a sheet that a finger can push away.
///
/// If the app closes the sheet while a finger holds it, the finger has to let
/// go, and can't do anything to it after that. With the routes of ui_core 3.13
/// alone, the sheet would come back and stay in front of the app for good. If
/// the finger is fast, it would even close the page below.
mixin LetsGo<T> on ModalRoute<T> {
  final _fingers = <int>{};

  /// Notices the fingers on everything that they can push.
  Widget notice(Widget child) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (event) => _fingers.add(event.pointer),
    onPointerUp: (event) => _fingers.remove(event.pointer),
    onPointerCancel: (event) => _fingers.remove(event.pointer),
    child: child,
  );

  @override
  void install() {
    super.install();
    controller!.addStatusListener((status) {
      // Letting go of it would open it again.
      if (status != AnimationStatus.forward || isActive) return;
      controller!.animateBackWith(createSimulation(forward: false)!);
    });
  }

  @override
  void didComplete(T? result) {
    super.didComplete(result);
    _fingers.toList().forEach(GestureBinding.instance.cancelPointer);
  }
}
