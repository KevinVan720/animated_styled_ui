import 'package:flutter/widgets.dart';

/// What is in something that ui_core opens. While that closes, this stays as it
/// is.
///
/// Choosing an item of a menu often changes it, for example from "Pin" to
/// "Unpin". Nobody should see that in a menu that is about to go away.
class StaysWhileClosing extends StatefulWidget {
  /// Creates something that can change until it closes.
  const StaysWhileClosing({super.key, required this.child});

  /// What there is to see.
  final Widget child;

  @override
  State<StaysWhileClosing> createState() => _StaysWhileClosingState();
}

class _StaysWhileClosingState extends State<StaysWhileClosing> {
  late Widget _child = widget.child;

  @override
  Widget build(BuildContext context) {
    if (!isClosing(context)) _child = widget.child;
    return _child;
  }
}

/// Whether what ui_core has opened around this [context] is about to go away.
///
/// ui_core doesn't tell this. But as soon as something closes, nothing in it can
/// have the focus any more.
bool isClosing(BuildContext context) =>
    Focus.maybeOf(context, createDependency: false)?.ancestors
        .takeWhile((node) => node is! FocusScopeNode)
        .any((node) => !node.descendantsAreFocusable) ??
    false;
