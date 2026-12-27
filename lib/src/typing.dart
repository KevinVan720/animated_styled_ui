import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The enter key of a keyboard, and the one beside its numbers.
final enterKeys = {LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter};

/// Whether somebody holds a key that makes a command of the others.
bool get isWithCommand {
  final keys = HardwareKeyboard.instance;
  return keys.isAltPressed || keys.isControlPressed || keys.isMetaPressed;
}

/// Whether somebody is in a text field now. There, the arrow keys move the
/// cursor, so nothing around it should answer to them.
bool get isTyping =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>() !=
    null;

/// Whether the app is in front. On a computer, a text field also loses the focus
/// when somebody looks at another window, but they haven't left it for good.
bool get isAppInFront => switch (WidgetsBinding.instance.lifecycleState) {
  null || AppLifecycleState.resumed => true,
  _ => false,
};

/// Whether an arrow key is for something in [context] that needs it itself: for
/// a text field, or for something that has opened in front of the page, such as
/// a menu. The keys of that also come through what has opened it.
bool needsKeys(BuildContext context) {
  if (isTyping) return true;
  final around = context.findRenderObject();
  var focused = FocusManager.instance.primaryFocus?.context?.findRenderObject();
  while (focused != null && focused != around) {
    focused = focused.parent;
  }
  return focused == null;
}
