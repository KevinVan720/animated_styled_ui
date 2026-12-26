import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Whether this is an app for a computer. There, Flutter leaves out some things
/// for a screen reader: the hints, and that something has changed by itself.
bool get isOnComputer =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      _ => false,
    };

/// Whether this is an app for an iPhone or an iPad. VoiceOver only knows what
/// is chosen there, and not what is checked or open.
bool get isOnIPhone => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Takes the cursor of a screen reader back to its [child] after something has
/// closed that the [child] had opened.
///
/// Without this, it would be lost on a phone, because it was on something that
/// is gone. On a computer, it follows the focus.
class CursorComesBack extends StatefulWidget {
  /// Creates something that the cursor comes back to. This has to be in the
  /// button.
  const CursorComesBack({super.key, required this.isOpen, required this.child});

  /// Whether that other thing is open.
  final bool isOpen;

  /// What is in the button.
  final Widget child;

  @override
  State<CursorComesBack> createState() => _CursorComesBackState();
}

class _CursorComesBackState extends State<CursorComesBack> {
  @override
  void didUpdateWidget(CursorComesBack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen || !oldWidget.isOpen || kIsWeb || isOnComputer) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
