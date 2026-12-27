import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Whether the app is on a computer. It can be a page in a browser there.
bool get isOnComputer => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => true,
  _ => false,
};

/// Whether this is an app for a computer, and not a page in a browser. There,
/// Flutter leaves out some things for a screen reader: the hints, and that
/// something has changed by itself.
bool get isComputerApp => !kIsWeb && isOnComputer;

/// Whether this is an app for an iPhone or an iPad. VoiceOver only knows what
/// is chosen there, and not what is checked or open.
bool get isOnIPhone => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Takes the cursor of a screen reader to the widget with this [context].
///
/// On a phone, it would be lost if it is on something that is gone. On a
/// computer, it follows the focus.
void bringCursorTo(BuildContext context) {
  if (kIsWeb || isOnComputer) return;
  context.findRenderObject()?.sendSemanticsEvent(const FocusSemanticEvent());
}

/// Lets a screen reader say a [message], on a device where an app can do that.
void announce(BuildContext context, String message) {
  if (!MediaQuery.supportsAnnounceOf(context)) return;
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  ).ignore();
}

/// Takes the cursor of a screen reader back to its [child] after something has
/// closed that the [child] had opened.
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
    if (widget.isOpen || !oldWidget.isOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) bringCursorTo(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Says something at once on a computer. On a phone and in a browser, a live
/// region does that.
void tellOnComputer(BuildContext context, String message) {
  if (!isComputerApp || !MediaQuery.supportsAnnounceOf(context)) return;
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  ).ignore();
}
