import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/confirming.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawPopoverPlacement, RawTooltipPlacement;

/// A button with only an icon.
///
/// ```dart
/// StyledIconButton(
///   onPressed: search,
///   semanticLabel: 'Search',
///   icon: const StyledGlyph(RawGlyph.search),
/// )
/// ```
///
/// Nobody has to guess what it does: its [semanticLabel] is also in a tooltip.
///
/// With [selected], it stays on, such as a star for a favorite:
///
/// ```dart
/// StyledIconButton(
///   onPressed: () => setState(() => isFavorite = !isFavorite),
///   selected: isFavorite,
///   semanticLabel: 'Favorite',
///   icon: const Icon(starIcon),
/// )
/// ```
class StyledIconButton extends StatelessWidget {
  /// Creates a button with an [icon].
  const StyledIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.onLongPress,
    this.busy = false,
    this.selected,
    this.showTooltip = true,
    this.tooltipPlacement = RawTooltipPlacement.defaultPlacement,
    this.style,
    this.focusNode,
    this.autofocus = false,
  });

  /// The icon.
  final Widget icon;

  /// What a screen reader says, and what the tooltip shows.
  final String semanticLabel;

  /// Called for a tap, and for the enter key or the space bar. Without it, and
  /// without an [onLongPress], the button is disabled.
  final VoidCallback? onPressed;

  /// Called if somebody holds the button for a while. Then a finger can't open
  /// the tooltip any more.
  final VoidCallback? onLongPress;

  /// Whether it is still doing what somebody has pressed it for. Then a line runs
  /// around in the place of the [icon], and nobody can press it again. See
  /// [StyledButton.busy].
  final bool busy;

  /// Whether it is on. With null, it doesn't stay on.
  final bool? selected;

  /// Whether the [semanticLabel] is in a tooltip.
  final bool showTooltip;

  /// Where the tooltip appears, if there is enough space.
  final RawPopoverPlacement tooltipPlacement;

  /// What it looks like, on top of [StyledThemeData.iconButton]. While it is
  /// on, it is in the state [WidgetState.selected].
  final Style? style;

  /// Lets you give the button the focus.
  final FocusNode? focusNode;

  /// Whether the button has the focus at the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) => ButtonBox(
    kind: ButtonKind.icon,
    style: style,
    onPressed: onPressed,
    onLongPress: onLongPress,
    isBusy: busy,
    selected: selected ?? false,
    isToggle: selected != null,
    around: (button) => OptionalTooltip(
      message: showTooltip ? semanticLabel : null,
      placement: tooltipPlacement,
      child: button,
    ),
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
    child: ChangingChild(given: busy ? const BusySign(canGrow: false) : icon),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('semanticLabel', semanticLabel))
      ..add(FlagProperty('busy', value: busy, ifTrue: 'busy'))
      ..add(DiagnosticsProperty<bool>('selected', selected, defaultValue: null))
      ..add(
        FlagProperty(
          'enabled',
          value: onPressed != null || onLongPress != null,
          ifFalse: 'disabled',
        ),
      );
  }
}
