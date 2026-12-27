import 'package:animated_styled_ui/src/in_front.dart';
import 'package:animated_styled_ui/src/keeps_page.dart';
import 'package:animated_styled_ui/src/popup_content.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Around something that opens a popup, such as a button with its menu.
///
/// For Flutter, the focus in a popup is still below everything that is around
/// its button. So what these do with the focus and the keys would also happen
/// in there. An arrow key in a menu could open the row behind it, and in a
/// toolbar, which is only one stop for the tab key, nobody could get further
/// than to the first item.
class AroundPopup extends StatelessWidget {
  /// Keeps the focus and the keys of a popup in there.
  const AroundPopup({super.key, required this.child});

  /// The button and its popup.
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: _onKey,
    child: FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(
        requestFocusCallback: FocusTraversalGroup.maybeOf(context)
            ?.requestFocusCallback,
      ),
      child: child,
    ),
  );

  /// What the popup doesn't need goes on to the whole page and to the app,
  /// which for example moves the focus with the tab key.
  ///
  /// Together with another key, such as control, it can be for anything around.
  static KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (PressOnce.isTooMuch(event)) return KeyEventResult.handled;
    final page = node.nearestScope;
    final focused = FocusManager.instance.primaryFocus?.nearestScope;
    final HardwareKeyboard(:isControlPressed, :isAltPressed, :isMetaPressed) =
        HardwareKeyboard.instance;
    if (page == null ||
        focused == page ||
        isControlPressed ||
        isAltPressed ||
        isMetaPressed) {
      return KeyEventResult.ignored;
    }
    return _handOn(page, event);
  }
}

/// Around something that has a popup, such as a page with a context menu.
///
/// Flutter takes the arrow keys there, in case the popup is open. So in a text
/// field, nobody could move the cursor with them.
class InPopupArea extends StatelessWidget {
  /// Lets the arrow keys move the cursor of a text field in there.
  const InPopupArea({super.key, required this.outside, required this.child});

  /// Something around the popup.
  final BuildContext outside;

  /// What has the popup.
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: (_, event) => isTyping && _arrows.contains(event.logicalKey)
        ? _handOn(
            Focus.maybeOf(outside, scopeOk: true, createDependency: false),
            event,
          )
        : KeyEventResult.ignored,
    child: child,
  );

  static final _arrows = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowDown,
  };
}

/// What a popup shows.
///
/// If the button of the popup gets hidden, for example because an item of its
/// menu goes to another part of the app, the popup closes. Usually, nothing
/// moves any more that is hidden, so it is gone at once then. With ui_core 3.13
/// alone it would stay for good, and take every tap in the whole app.
///
/// If something in here has a popup of its own, that closes with a press beside
/// it in here, as it does on a page. For ui_core, both are one.
class InPopup extends StatefulWidget {
  /// Creates the content of a popup. That ends with [close], if it is more than
  /// a tooltip.
  const InPopup({super.key, this.close, this.onInner, required this.child});

  /// Lets everything know that the popup is closed.
  final VoidCallback? close;

  /// Hears how many popups there are that something in this one has opened, for
  /// example the menu of a button. Tooltips don't count.
  final ValueChanged<int>? onInner;

  /// What there is to see.
  final Widget child;

  @override
  State<InPopup> createState() => _InPopupState();
}

class _InPopupState extends State<InPopup> {
  /// The popup that this one comes from, and those that come from this one.
  _InPopupState? _outer;
  final _inner = <_InPopupState>[];

  @override
  void initState() {
    super.initState();
    if (widget.close == null) return;
    _outer = context.findAncestorStateOfType<_InPopupState>()
      ?.._inner.add(this)
      .._tell();
  }

  @override
  void dispose() {
    _outer
      ?.._inner.remove(this)
      .._tell();
    super.dispose();
  }

  void _tell() => widget.onInner?.call(_inner.length);

  void _onPress(PointerDownEvent event) {
    for (final popup in [..._inner]) {
      if (!popup._isOnButton(event.position)) popup.widget.close!();
    }
  }

  /// Whether this place is on what has opened the popup. That closes it itself.
  bool _isOnButton(Offset place) {
    var isThere = false;
    context.visitAncestorElements((around) {
      if (around.widget is! RawMenuAnchor) return true;
      final button = around.findRenderObject()! as RenderBox;
      isThere = button.size.contains(button.globalToLocal(place));
      return false;
    });
    return isThere;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!isHidden(context)) return;
    final canMove = TickerMode.valuesOf(context).enabled;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.close?.call();
      if (canMove) return;
      context.visitAncestorElements((around) {
        switch (around.widget) {
          case OverlayPortal(:final controller):
            controller.hide();
          case RawMenuAnchor():
            // It takes the taps until it notices that.
            around.markNeedsBuild();
            return false;
          case RawTooltip():
            return false;
        }
        return true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = Listener(
      onPointerDown: _onPress,
      child: PopupContent(child: widget.child),
    );
    return widget.close == null ? content : KeepsPage(child: content);
  }
}

/// Gives a key to this [node] and to what is around it, but to nothing before
/// that.
KeyEventResult _handOn(FocusNode? node, KeyEvent event) {
  for (final around in [?node, ...?node?.ancestors]) {
    final result = around.onKeyEvent?.call(around, event);
    if (result != null && result != KeyEventResult.ignored) return result;
  }
  return KeyEventResult.skipRemainingHandlers;
}
