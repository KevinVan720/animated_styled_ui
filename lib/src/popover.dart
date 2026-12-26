import 'package:animated_styled_ui/src/button.dart';
import 'package:animated_styled_ui/src/menu_button.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A button that opens a small surface beside it, for anything that is too much
/// for the page.
///
/// ```dart
/// StyledPopover(
///   popoverStyle: const Style(width: 280),
///   builder: (context, close) => Column(
///     mainAxisSize: MainAxisSize.min,
///     children: [
///       filters,
///       StyledButton(onPressed: close, child: const Text('Done')),
///     ],
///   ),
///   child: const Text('Filter'),
/// )
/// ```
///
/// A tap beside it or the escape key also closes it.
class StyledPopover extends StatelessWidget {
  /// Creates a button with a surface.
  const StyledPopover({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required this.child,
  }) : _kind = ButtonKind.normal;

  /// Creates a surface with a button that looks like a
  /// [StyledButton.secondary].
  const StyledPopover.secondary({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required this.child,
  }) : _kind = ButtonKind.secondary;

  /// Creates a surface with a button that looks like a [StyledButton.plain].
  const StyledPopover.plain({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required this.child,
  }) : _kind = ButtonKind.plain;

  final ButtonKind _kind;

  /// Builds what is in the surface. With `close`, you can close it.
  final Widget Function(BuildContext context, VoidCallback close) builder;

  /// Where the surface opens, if there is enough space.
  final RawPopoverPlacement placement;

  /// Whether the surface can open.
  final bool enabled;

  /// What the button looks like, on top of [StyledThemeData.button],
  /// [StyledThemeData.secondaryButton] or [StyledThemeData.plainButton].
  /// While the surface is open, it is in the state [WidgetState.selected].
  final Style? style;

  /// What the surface looks like, on top of [StyledThemeData.popover]. Its
  /// [Style.hidden] says how it opens.
  final Style? popoverStyle;

  /// Whether the content scrolls if there is too little space. If not, it has
  /// to do that itself, for example with a [ListView].
  final bool isScrollable;

  /// What a screen reader calls the button and the surface. A button with only
  /// an icon needs this.
  final String? semanticLabel;

  /// Lets you give the button the focus.
  final FocusNode? focusNode;

  /// What is in the button.
  final Widget child;

  @override
  Widget build(BuildContext context) => PopupButton(
    isMenu: false,
    placement: placement,
    kind: _kind,
    style: style,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    isEnabled: enabled,
    isScrollable: isScrollable,
    plainPopup: const Style(padding: EdgeInsets.all(16)),
    popupPart: (theme) => theme.popover,
    popupStyle: popoverStyle,
    popupBuilder: (context, info) => builder(context, info.close),
    child: child,
  );
}
