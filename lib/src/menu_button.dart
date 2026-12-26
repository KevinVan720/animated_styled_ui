import 'package:animated_styled_ui/src/button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One item of a [StyledMenuButton].
@immutable
class StyledMenuItem with Diagnosticable {
  /// Creates an item.
  const StyledMenuItem(
    this.label, {
    required this.onPressed,
    this.leading,
    this.trailing,
    this.selected = false,
    this.isDestructive = false,
    this.startsGroup = false,
    this.style,
  });

  /// Its text.
  final String label;

  /// Called after the menu has closed. Without it, the item is disabled.
  final VoidCallback? onPressed;

  /// What is before and after the text, such as an [Icon] or a shortcut.
  final Widget? leading, trailing;

  /// Whether it is chosen, for a menu that sets something. Then it is in the
  /// state [WidgetState.selected].
  final bool selected;

  /// Whether it deletes something, or does something else that nobody can undo.
  /// Then it has the color of an error.
  final bool isDestructive;

  /// Whether a line separates it from the item above.
  final bool startsGroup;

  /// What only this item looks like, on top of [StyledMenuButton.itemStyle].
  final Style? style;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..add(
        FlagProperty(
          'isDestructive',
          value: isDestructive,
          ifTrue: 'destructive',
        ),
      )
      ..add(
        FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
      );
  }
}

/// A button that opens a menu.
///
/// ```dart
/// StyledMenuButton.plain(
///   semanticLabel: 'More',
///   items: [
///     StyledMenuItem('Rename', onPressed: rename),
///     StyledMenuItem(
///       'Delete',
///       onPressed: delete,
///       startsGroup: true,
///       isDestructive: true,
///     ),
///   ],
///   child: const Icon(moreIcon),
/// )
/// ```
class StyledMenuButton extends StatelessWidget {
  /// Creates a button with a menu.
  const StyledMenuButton({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
    required this.child,
  }) : _kind = ButtonKind.normal;

  /// Creates a menu with a button that looks like a [StyledButton.secondary].
  const StyledMenuButton.secondary({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
    required this.child,
  }) : _kind = ButtonKind.secondary;

  /// Creates a menu with a button that looks like a [StyledButton.plain], such
  /// as three dots.
  const StyledMenuButton.plain({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
    required this.child,
  }) : _kind = ButtonKind.plain;

  final ButtonKind _kind;

  /// What is in the menu. Without items, the button is disabled.
  final List<StyledMenuItem> items;

  /// Where the menu opens, if there is enough space.
  final RawPopoverPlacement placement;

  /// Whether the menu can open.
  final bool enabled;

  /// What the button looks like, on top of [StyledThemeData.button],
  /// [StyledThemeData.secondaryButton] or [StyledThemeData.plainButton].
  /// While the menu is open, it is in the state [WidgetState.selected].
  final Style? style;

  /// What the box around the items looks like, on top of
  /// [StyledThemeData.menu]. Its [Style.hidden] says how it opens. With a
  /// [Style.maxHeight], a long menu scrolls earlier.
  final Style? menuStyle;

  /// What each item looks like, on top of [StyledThemeData.menuItem].
  final Style? itemStyle;

  /// What a screen reader calls the button and the menu. A button with only an
  /// icon needs this.
  final String? semanticLabel;

  /// Lets you give the button the focus.
  final FocusNode? focusNode;

  /// What is in the button.
  final Widget child;

  @override
  Widget build(BuildContext context) => PopupButton(
    isMenu: true,
    placement: placement,
    kind: _kind,
    style: style,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    isEnabled: enabled && items.isNotEmpty,
    plainPopup: const Style(padding: EdgeInsets.all(4)),
    popupPart: (theme) => theme.menu,
    popupStyle: menuStyle,
    popupBuilder: (context, info) => items.isEmpty
        ? _Nothing(onShown: info.close)
        // Flutter doesn't allow a menu without items. While it unfolds, there
        // are none to be seen, but then this can't be seen either.
        : Semantics(
            container: true,
            explicitChildNodes: true,
            role: SemanticsRole.menu,
            label: semanticLabel,
            child: SingleChildScrollView(
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in items) ...[
                      if (item.startsGroup && item != items.first)
                        const _Line(),
                      _Item(item, itemStyle, info),
                    ],
                  ],
                ),
              ),
            ),
          ),
    child: child,
  );
}

/// What is left of a menu if its last item goes away while it is open.
class _Nothing extends StatefulWidget {
  const _Nothing({required this.onShown});

  final VoidCallback onShown;

  @override
  State<_Nothing> createState() => _NothingState();
}

class _NothingState extends State<_Nothing> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: SizedBox(
      height: 1,
      child: ColoredBox(color: BaseLook.of(context).tint(0.14)),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.item, this.style, this.info);

  final StyledMenuItem item;
  final Style? style;
  final RawPopoverInfo info;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final own = (style ?? const Style())
        .merge(item.isDestructive ? base.destructiveText : null)
        .merge(item.style);
    return RawButton(
      role: RawButtonRole.menuItem,
      selected: item.selected,
      semanticSelected: item.selected ? true : null,
      onPressed: switch (item.onPressed) {
        final onPressed? => () {
          info.closeFor(RawOpenChangeReason.itemPress);
          onPressed();
        },
        null => null,
      },
      builder: (context, states, _) {
        final look = lookOf(
          context,
          base: base,
          plain: plainItem(base),
          part: (theme) => theme.menuItem,
          own: own,
          states: states,
          answersTo: answersToAll,
        );
        return KeepInView(
          isActive: states.contains(WidgetState.focused),
          child: Semantics(
            // Only Android and browsers know that this is in a menu.
            button: isOnComputer || isOnIPhone ? true : null,
            child: Part(
              look: look,
              states: states,
              child: ItemRow(
                leading: item.leading,
                trailing: item.trailing,
                child: Text(item.label),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A button that opens something beside it.
class PopupButton extends StatelessWidget {
  /// Creates a button with something that opens.
  const PopupButton({
    super.key,
    required this.isMenu,
    required this.placement,
    required this.kind,
    required this.style,
    required this.semanticLabel,
    required this.focusNode,
    required this.isEnabled,
    this.isScrollable = false,
    required this.plainPopup,
    required this.popupPart,
    required this.popupStyle,
    required this.popupBuilder,
    required this.child,
  });

  /// Whether there are only items to choose from. Then the arrow keys go
  /// through them.
  final bool isMenu;

  /// Where the popup opens.
  final RawPopoverPlacement placement;

  /// Whose look the button has, before its [style].
  final ButtonKind kind;

  /// The style of the button.
  final Style? style;

  /// What a screen reader calls both.
  final String? semanticLabel;

  /// How the button gets the focus.
  final FocusNode? focusNode;

  /// Whether there is anything to open.
  final bool isEnabled;

  /// Whether everything in the popup scrolls, along with its padding.
  final bool isScrollable;

  /// What is special about the look of the popup.
  final Style plainPopup;

  /// Where a theme has its style.
  final PartOfTheme popupPart;

  /// Its own style.
  final Style? popupStyle;

  /// What is in it.
  final Widget Function(BuildContext context, RawPopoverInfo info) popupBuilder;

  /// What is in the button.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style popupLook(RawPopoverSide? side) => lookOf(
      context,
      base: base,
      plain: plainSurface(base)
          .merge(plainClosed(side, Directionality.of(context)))
          .merge(plainPopup),
      part: popupPart,
      own: popupStyle,
    );
    // The popup opens beside the button, and not beside its margin.
    return Place(
      look: ButtonBox.lookIn(
        context,
        {if (!isEnabled) WidgetState.disabled},
        kind: kind,
        style: style,
      ),
      child: RawPopover(
        role: isMenu ? null : SemanticsRole.dialog,
        arrowKeyNavigation: isMenu,
        placement: placement,
        semanticLabel: isMenu ? null : semanticLabel,
        // A tap beside it should not do anything else, too.
        consumeOutsideTaps: true,
        motion: rawMotionOf(popupLook(null).motion),
        anchorBuilder: (context, anchor) => ButtonBox(
          kind: kind,
          style: style,
          onPressed: isEnabled ? anchor.toggle : null,
          selected: anchor.isOpen,
          isOpen: anchor.isOpen,
          semanticLabel: semanticLabel,
          focusNode: focusNode,
          isPlaced: true,
          child: child,
        ),
        overlayBuilder: (context, info) => Surface(
          look: popupLook(info.side),
          open: info.animation,
          isScrollable: isScrollable,
          child: Builder(builder: (context) => popupBuilder(context, info)),
        ),
      ),
    );
  }
}
