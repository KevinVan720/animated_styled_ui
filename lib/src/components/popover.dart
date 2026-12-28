import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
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
///
/// The surface opens beside its button. Or the button itself [morphs] into the
/// surface, as a [StyledPopover.floating] does.
class StyledPopover extends StatelessWidget {
  /// Creates a button with a surface.
  const StyledPopover({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.morphs,
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required Widget this.child,
  }) : _kind = ButtonKind.normal,
       icon = null,
       buttonBuilder = null;

  /// Creates a surface with a button that looks like a
  /// [StyledButton.secondary].
  const StyledPopover.secondary({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.morphs,
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required Widget this.child,
  }) : _kind = ButtonKind.secondary,
       icon = null,
       buttonBuilder = null;

  /// Creates a surface with a button that looks like a [StyledButton.plain].
  const StyledPopover.plain({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.morphs,
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required Widget this.child,
  }) : _kind = ButtonKind.plain,
       icon = null,
       buttonBuilder = null;

  /// Creates a surface with a button that looks like a [StyledIconButton]. The
  /// [semanticLabel] is also its tooltip.
  const StyledPopover.icon({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.morphs,
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    required String this.semanticLabel,
    this.focusNode,
    required Widget icon,
  }) : _kind = ButtonKind.icon,
       icon = null,
       child = icon,
       buttonBuilder = null;

  /// Creates a surface with a button that looks like a [StyledButton.floating],
  /// such as a small form for something new.
  ///
  /// The button turns into the surface. It is for the lower right corner of a
  /// page, so the surface grows upwards and to the left. At another place, it
  /// needs another [placement].
  const StyledPopover.floating({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(
      side: RawPopoverSide.above,
      align: RawPopoverAlign.end,
      gap: 6,
    ),
    this.morphs = true,
    this.enabled = true,
    this.style,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    this.focusNode,
    required Widget this.icon,
    this.child,
  }) : assert(
         child != null || semanticLabel != null,
         'A button with only an icon needs a semanticLabel.',
       ),
       _kind = ButtonKind.floating,
       buttonBuilder = null;

  /// Creates a surface that anything can open.
  const StyledPopover.custom({
    super.key,
    required this.builder,
    this.placement = const RawPopoverPlacement(gap: 6),
    this.morphs,
    this.enabled = true,
    this.popoverStyle,
    this.isScrollable = true,
    this.semanticLabel,
    required StyledPopupButtonBuilder this.buttonBuilder,
  }) : _kind = ButtonKind.plain,
       style = null,
       focusNode = null,
       icon = null,
       child = null;

  final ButtonKind _kind;

  /// Builds what is in the surface. With `close`, you can close it.
  final Widget Function(BuildContext context, VoidCallback close) builder;

  /// Where the surface opens, if there is enough space.
  final RawPopoverPlacement placement;

  /// Whether the button itself turns into the surface, instead of having it
  /// beside it. If you leave it out, [StyledThemeData.popupsMorph] says that.
  ///
  /// The surface then starts with the shape, the color and the size of the
  /// button, and covers it. The [placement] says to which side it grows: one
  /// that is below the button keeps its top edge.
  ///
  /// A button of your own fades into the surface.
  final bool? morphs;

  /// Whether the surface can open.
  final bool enabled;

  /// What the button looks like, on top of [StyledThemeData.button],
  /// [StyledThemeData.secondaryButton], [StyledThemeData.plainButton],
  /// [StyledThemeData.iconButton] or [StyledThemeData.floatingButton]. While the
  /// surface is open beside it, it is in the state [WidgetState.selected].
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

  /// The icon of a [StyledPopover.floating].
  final Widget? icon;

  /// What is in the button.
  final Widget? child;

  /// Builds something that opens the surface.
  final StyledPopupButtonBuilder? buttonBuilder;

  @override
  Widget build(BuildContext context) => PopupButton(
    isMenu: false,
    placement: placement,
    morphs: morphs,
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
    buttonBuilder: buttonBuilder,
    icon: icon,
    child: child,
  );
}
