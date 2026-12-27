import 'package:flutter/widgets.dart';

/// Remembers the latest value while somebody drags something.
mixin Drags<W extends StatefulWidget, V extends Object> on State<W> {
  /// This value, or null if nobody does.
  V? held;

  /// Whether somebody can drag it.
  bool get isEnabled;

  /// What the app does at the end of a drag.
  ValueChanged<V>? get onChangeEnd;

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    final last = held;
    if (last == null || isEnabled) return;
    // It has been disabled in the middle of a drag. ui_core forgets about that,
    // but an app may wait for the end.
    held = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) onChangeEnd?.call(last);
    });
  }
}
