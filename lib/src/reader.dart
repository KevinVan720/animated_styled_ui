import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderBox, RenderObjectVisitor;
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

/// Whether this is an app for an Android phone. TalkBack only says whether
/// something is open if it can also open and close it: [SaysIfOpen].
bool get isOnAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Which level a title has if the app doesn't say it. For TalkBack, a title
/// without a level is a text like any other. In a browser, it is the usual one.
const usualHeadingLevel = 2;

/// Takes the cursor of a screen reader to the widget with this [context].
///
/// On a phone, it would be lost if it is on something that is gone. On a
/// computer, it follows the focus.
void bringCursorTo(BuildContext context) {
  if (kIsWeb || isOnComputer) return;
  context.findRenderObject()?.sendSemanticsEvent(const FocusSemanticEvent());
}

/// Lets a screen reader say a [message], on a device where an app can do that.
/// With an [Announcer], it is also said on Android.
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

/// For a component that tells a screen reader something that nobody can see,
/// such as the new place of an item.
///
/// On Android, an app can't just do that. TalkBack only says what changes in a
/// live region, so the message is in one for a moment.
mixin Announcer<T extends StatefulWidget> on State<T> {
  String? _message;
  Timer? _end;

  /// Lets a screen reader say a [message].
  void say(String message) {
    if (MediaQuery.supportsAnnounceOf(context)) {
      announce(context, message);
      return;
    }
    _end?.cancel();
    _end = Timer(const Duration(seconds: 1), () {
      setState(() => _message = null);
    });
    setState(() => _message = message);
  }

  /// Puts the region around the whole [component].
  Widget heard({required Widget component}) =>
      MediaQuery.supportsAnnounceOf(context)
      ? component
      : Semantics(
          container: true,
          explicitChildNodes: true,
          liveRegion: _message != null,
          label: _message,
          // The cursor goes to what is in it, and not to the message.
          accessibilityFocusBlockType: AccessibilityFocusBlockType.blockNode,
          child: component,
        );

  @override
  void dispose() {
    _end?.cancel();
    super.dispose();
  }
}

/// Lets TalkBack say whether something that a button opens is open. This is
/// either in the button, or around it and merged with it.
class SaysIfOpen extends StatelessWidget {
  /// Creates what says that. If nothing can be open, [isOpen] is null.
  const SaysIfOpen(
    this.isOpen, {
    super.key,
    required this.toggle,
    required this.child,
  });

  /// Whether it is open.
  final bool? isOpen;

  /// Opens or closes it.
  final VoidCallback? toggle;

  /// The button, or what is in it.
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    onExpand: isOnAndroid && isOpen == false ? toggle : null,
    onCollapse: isOnAndroid && (isOpen ?? false) ? toggle : null,
    child: child,
  );
}

/// A layout that moves its children, and keeps them in the right order for a
/// screen reader.
///
/// Flutter only sorts them for it when they come in another order, or when one
/// of them is new. So they are the other way round while they move, and get
/// sorted again when all of them are where they belong.
mixin SortedForReader on RenderBox {
  /// Where something has moved since they were sorted.
  Rect? _moved;

  /// Has to be called when the children are at other places. Some of them still
  /// move in the [area], or none of them if it is null.
  ///
  /// In a browser, the order stays as it is if something there has the focus,
  /// until they move the next time.
  void sortAfter(Rect? area) {
    if (area != null) {
      _moved = _moved?.expandToInclude(area) ?? area;
    } else if (!kIsWeb) {
      _moved = null;
    } else if (_moved case final moved?) {
      // During a layout, nobody can ask where something is on the page.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!attached || !_canSort(moved)) return;
        _moved = null;
        markNeedsSemanticsUpdate();
      });
    }
  }

  /// Shows a screen reader the [children]. Others can also look for them, and
  /// even during a layout.
  void visitForReader(
    List<RenderObject> children,
    RenderObjectVisitor visitor,
  ) => (_moved == null ? children : children.reversed).forEach(visitor);

  /// Whether nobody loses anything if the order changes in this [area].
  ///
  /// A browser takes the focus away from something that gets another place in
  /// its page. That would be worse than the wrong order.
  bool _canSort(Rect area) {
    final focus = FocusManager.instance.primaryFocus;
    if (focus is FocusScopeNode? || focus.context == null) return true;
    final Rect(:top, :bottom) = MatrixUtils.transformRect(
      getTransformTo(null),
      area,
    );
    return focus.rect.bottom <= top || focus.rect.top >= bottom;
  }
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
