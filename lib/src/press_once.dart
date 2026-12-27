import 'package:animated_styled_ui/src/typing.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Is around an app, so that a key presses something only once, no matter how
/// long somebody holds it.
///
/// Flutter presses it 30 times per second. That opens and closes a dialog again
/// and again, or runs the first command of a menu as soon as that is open.
class PressOnce extends StatelessWidget {
  /// Is around the pages of an app, or around a component in an app without
  /// this.
  const PressOnce({super.key, required this.child});

  /// Everything in the app.
  final Widget child;

  static final _keys = {
    ...enterKeys,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.gameButtonA,
  };

  /// Whether this [event] would press something again that has the focus.
  static bool isTooMuch(KeyEvent event) {
    if (event is! KeyRepeatEvent ||
        !_keys.contains(event.logicalKey) ||
        isTyping) {
      return false;
    }
    // Where there is nothing to press, the space key can still scroll a page.
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused != null &&
        Actions.maybeFind<ActivateIntent>(focused) != null;
  }

  static KeyEventResult _onKey(FocusNode _, KeyEvent event) =>
      isTooMuch(event) ? KeyEventResult.handled : KeyEventResult.ignored;

  @override
  Widget build(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_IsAround>() != null
      ? child
      : Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onKeyEvent: _onKey,
          child: _IsAround(child: child),
        );
}

/// Once is enough for everything in it.
class _IsAround extends InheritedWidget {
  const _IsAround({required super.child});

  @override
  bool updateShouldNotify(_IsAround oldWidget) => false;
}
