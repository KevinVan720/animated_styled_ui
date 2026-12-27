import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph, RawWidgetsLocalizations;

/// The buttons for the page before and the one after the current page.
///
/// At the first and at the last page, one of them can't be used. If somebody
/// has gone there with the keyboard, the other one gets the focus.
class PageButtons extends StatefulWidget {
  /// Creates the buttons.
  const PageButtons({
    super.key,
    required this.onPrevious,
    required this.onNext,
    this.style,
    required this.builder,
  });

  /// Goes to the page before or after this one, if there is one.
  final VoidCallback? onPrevious, onNext;

  /// The own style of both buttons.
  final Style? style;

  /// Puts them into their places.
  final Widget Function(BuildContext context, Widget previous, Widget next)
  builder;

  @override
  State<PageButtons> createState() => _PageButtonsState();
}

class _PageButtonsState extends State<PageButtons> {
  final _previous = FocusNode(), _next = FocusNode();

  @override
  void didUpdateWidget(PageButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    final PageButtons(:onPrevious, :onNext) = widget;
    final other = onNext == null && onPrevious != null && _next.hasFocus
        ? _previous
        : onPrevious == null && onNext != null && _previous.hasFocus
        ? _next
        : null;
    if (other == null) return;
    // It may only be possible to use that one after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) other.requestFocus();
    });
  }

  @override
  void dispose() {
    _previous.dispose();
    _next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return widget.builder(
      context,
      StyledIconButton(
        icon: const StyledGlyph(RawGlyph.chevronStart),
        semanticLabel: words.previousPageTooltip,
        style: widget.style,
        focusNode: _previous,
        onPressed: widget.onPrevious,
      ),
      StyledIconButton(
        icon: const StyledGlyph(RawGlyph.chevronEnd),
        semanticLabel: words.nextPageTooltip,
        style: widget.style,
        focusNode: _next,
        onPressed: widget.onNext,
      ),
    );
  }
}
