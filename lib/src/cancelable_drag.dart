import 'package:flutter/gestures.dart';

/// A drag that knows whether the finger has ended it, or the device, for example
/// because another app is there now. Flutter tells the same for both of them.
mixin CancelableDrag on OneSequenceGestureRecognizer {
  /// Whether the device has stopped it.
  bool wasCanceled = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    wasCanceled = false;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerCancelEvent) wasCanceled = true;
    super.handleEvent(event);
  }
}
