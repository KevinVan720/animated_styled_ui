import 'dart:async';

import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows a little more about something while a mouse rests on it, for example
/// about a person whose name is in a text.
///
/// ```dart
/// StyledHoverCard(
///   builder: (context) => const Text('Designer in Toronto'),
///   child: StyledButton.plain(
///     onPressed: openProfile,
///     child: const Text('Mara Chen'),
///   ),
/// )
/// ```
///
/// It also opens if the [child] gets the focus of the keyboard, or if a finger
/// stays on it for a while. The mouse can go on into the card. A tap beside it
/// or the escape key closes it.
///
/// Not everybody finds such a card, so what is in it should also be somewhere
/// else, such as on the page that the [child] opens. And nothing in it gets the
/// focus of the keyboard. For something to type in, a `StyledPopover` is better,
/// which also stays when the mouse goes away.
class StyledHoverCard extends StatefulWidget {
  /// Creates something that has a card.
  const StyledHoverCard({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6, matchAnchorWidth: false),
    this.style,
    this.semanticLabel,
    required this.child,
  });

  /// Builds what is in the card. A button in there can close the card with
  /// `MenuController.maybeOf(context)?.close()`.
  final WidgetBuilder builder;

  /// Where the card opens, if there is enough space.
  final RawPopoverPlacement placement;

  /// What the card looks like, on top of [StyledThemeData.hoverCard]. Its
  /// [Style.hidden] says how it opens.
  final Style? style;

  /// What a screen reader calls the card.
  final String? semanticLabel;

  /// What the card is about.
  final Widget child;

  @override
  State<StyledHoverCard> createState() => _StyledHoverCardState();
}

class _StyledHoverCardState extends State<StyledHoverCard> {
  static const _delay = Duration(milliseconds: 300);

  final _card = MenuController();

  /// How many popups come from the card, such as the menu of a button in it.
  int _popups = 0;

  /// Whether the mouse is on the card, or on what that is about.
  bool _hasMouse = false;

  /// Whether the card would be closed if there weren't such a popup.
  ///
  /// ui_core thinks since then that it is. So it can only close from here.
  bool _isOverdue = false;
  Timer? _timer;

  /// The card stays as long as something has a popup in there. Otherwise, a menu
  /// would be gone as soon as the mouse is on it.
  bool _mayChange(RawOpenChangeRequest request) {
    if (request.open ||
        request.reason != RawOpenChangeReason.hover ||
        _popups == 0) {
      return true;
    }
    _isOverdue = true;
    return false;
  }

  void _closeSoon() {
    _timer?.cancel();
    if (!_isOverdue || _hasMouse || _popups > 0) return;
    _timer = Timer(_delay, _card.close);
  }

  void _onPopups(int count) {
    _popups = count;
    _closeSoon();
  }

  Widget _withMouse(Widget child) {
    void update({required bool isHere}) {
      _hasMouse = isHere;
      _closeSoon();
    }

    return MouseRegion(
      hitTestBehavior: HitTestBehavior.deferToChild,
      onEnter: (_) => update(isHere: true),
      onExit: (_) => update(isHere: false),
      child: child,
    );
  }

  void _onOpenChanged(bool isOpen) {
    _timer?.cancel();
    _isOverdue = false;
    _listenToKeys(isOpen);
  }

  /// A mouse that rests on something doesn't give it the focus. So the escape
  /// key has to work wherever that is.
  void _listenToKeys(bool isOpen) {
    final focus = FocusManager.instance;
    return isOpen
        ? focus.addEarlyKeyEventHandler(_onKey)
        : focus.removeEarlyKeyEventHandler(_onKey);
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    _card.close();
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _listenToKeys(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledHoverCard(:builder, :style, :child) = widget;
    Style look(RawPopoverSide? side) => popupLookOf(
      context,
      side,
      plain: const Style(maxWidth: 280, padding: EdgeInsets.all(16)),
      part: (theme) => theme.hoverCard,
      own: style,
    );
    return AroundPopup(
      child: RawPopover(
        controller: _card,
        trigger: RawPopoverTrigger.hover,
        hoverCloseDelay: _delay,
        focusOnOpen: false,
        placement: widget.placement,
        semanticLabel: widget.semanticLabel,
        motion: rawMotionOf(look(null).motion),
        onOpenChanged: _onOpenChanged,
        onOpenChangeRequested: _mayChange,
        anchorBuilder: (_, anchor) =>
            _withMouse(InPopupArea(outside: context, child: child)),
        overlayBuilder: (context, info) => InPopup(
          close: info.close,
          onInner: _onPopups,
          child: _withMouse(
            Surface(
              look: look(info.side),
              open: info.animation,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    );
  }
}
