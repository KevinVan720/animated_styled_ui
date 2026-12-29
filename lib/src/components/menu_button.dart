import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/components/kbd.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/quiet_tooltips.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/stays_while_closing.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One item of a [StyledMenuButton] or of any other menu.
@immutable
class StyledMenuItem with Diagnosticable {
  /// Creates an item.
  const StyledMenuItem({
    required this.label,
    required this.onPressed,
    this.icon,
    this.shortcut,
    this.trailing,
    this.selected = false,
    this.isDestructiveAction = false,
    this.startsGroup = false,
    this.style,
  });

  /// Its text.
  final String label;

  /// Called after the menu has closed. Without it, the item is disabled.
  final VoidCallback? onPressed;

  /// What is before the text.
  final Widget? icon;

  /// The keys that do the same. This only shows them: the app has to listen to
  /// them, for example with a [CallbackShortcuts].
  final MenuSerializableShortcut? shortcut;

  /// What is after the text.
  final Widget? trailing;

  /// Whether it is chosen, for a menu that sets something. Then it is in the
  /// state [WidgetState.selected].
  final bool selected;

  /// Whether it deletes something, or does something else that nobody can undo.
  /// Then it has the color of an error.
  final bool isDestructiveAction;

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
          'isDestructiveAction',
          value: isDestructiveAction,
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
/// StyledMenuButton.icon(
///   semanticLabel: 'More',
///   items: [
///     StyledMenuItem(label: 'Rename', onPressed: rename),
///     StyledMenuItem(
///       label: 'Delete',
///       onPressed: delete,
///       startsGroup: true,
///       isDestructiveAction: true,
///     ),
///   ],
/// )
/// ```
///
/// Any other widget can also open a menu, such as a picture of somebody:
///
/// ```dart
/// StyledMenuButton.custom(
///   semanticLabel: 'Account',
///   items: items,
///   buttonBuilder: (context, toggle, isOpen) =>
///       GestureDetector(onTap: toggle, child: picture),
/// )
/// ```
///
/// The menu opens beside its button. Or the button itself [morphs] into the
/// menu, as a [StyledMenuButton.floating] does.
class StyledMenuButton extends StatelessWidget {
  /// Creates a button with a menu.
  const StyledMenuButton({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.morphs,
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
    required Widget this.child,
  }) : _kind = ButtonKind.normal,
       icon = null,
       buttonBuilder = null;

  /// Creates a menu with a button that looks like a [StyledButton.secondary].
  const StyledMenuButton.secondary({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.morphs,
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
    required Widget this.child,
  }) : _kind = ButtonKind.secondary,
       icon = null,
       buttonBuilder = null;

  /// Creates a menu with a button that looks like a [StyledButton.plain].
  const StyledMenuButton.plain({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.morphs,
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.focusNode,
    required Widget this.child,
  }) : _kind = ButtonKind.plain,
       icon = null,
       buttonBuilder = null;

  /// Creates a menu with a button that looks like a [StyledIconButton]: three
  /// dots, or another icon. The [semanticLabel] is also its tooltip.
  const StyledMenuButton.icon({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.morphs,
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
    required String this.semanticLabel,
    this.focusNode,
    Widget icon = const StyledGlyph(RawGlyph.more),
  }) : _kind = ButtonKind.icon,
       icon = null,
       child = icon,
       buttonBuilder = null;

  /// Creates a menu with a button that looks like a [StyledButton.floating],
  /// for all the new things that somebody can add to a page.
  ///
  /// The button turns into the menu:
  ///
  /// ```dart
  /// StyledMenuButton.floating(
  ///   icon: const Icon(plusIcon),
  ///   semanticLabel: 'Add',
  ///   items: [
  ///     StyledMenuItem(label: 'New note', onPressed: addNote),
  ///     StyledMenuItem(label: 'New photo', onPressed: addPhoto),
  ///   ],
  /// )
  /// ```
  ///
  /// It is for the lower right corner of a page, so the menu grows upwards and
  /// to the left. At another place, it needs another [placement].
  const StyledMenuButton.floating({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(
      side: RawPopoverSide.above,
      align: RawPopoverAlign.end,
    ),
    this.morphs = true,
    this.enabled = true,
    this.style,
    this.menuStyle,
    this.itemStyle,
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

  /// Creates a menu that anything can open.
  const StyledMenuButton.custom({
    super.key,
    required this.items,
    this.placement = const RawPopoverPlacement(),
    this.morphs,
    this.enabled = true,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    required StyledPopupButtonBuilder this.buttonBuilder,
  }) : _kind = ButtonKind.plain,
       style = null,
       focusNode = null,
       icon = null,
       child = null;

  final ButtonKind _kind;

  /// What is in the menu. Without items, the button is disabled.
  final List<StyledMenuItem> items;

  /// Where the menu opens, if there is enough space.
  final RawPopoverPlacement placement;

  /// Whether the button itself turns into the menu, instead of having it beside
  /// it. If you leave it out, [StyledThemeData.popupsMorph] says that.
  ///
  /// The menu then starts with the shape, the color and the size of the button,
  /// and covers it. The [placement] says to which side it grows: one that is
  /// below the button keeps its top edge.
  ///
  /// A button of your own fades into the menu.
  final bool? morphs;

  /// Whether the menu can open.
  final bool enabled;

  /// What the button looks like, on top of [StyledThemeData.button],
  /// [StyledThemeData.secondaryButton], [StyledThemeData.plainButton],
  /// [StyledThemeData.iconButton] or [StyledThemeData.floatingButton]. While the
  /// menu is open beside it, it is in the state [WidgetState.selected].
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

  /// The icon of a [StyledMenuButton.floating].
  final Widget? icon;

  /// What is in the button.
  final Widget? child;

  /// Builds something that opens the menu.
  final StyledPopupButtonBuilder? buttonBuilder;

  @override
  Widget build(BuildContext context) => PopupButton(
    isMenu: true,
    placement: placement,
    morphs: morphs,
    kind: _kind,
    style: style,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    isEnabled: enabled && items.isNotEmpty,
    plainPopup: _plainMenu,
    popupPart: (theme) => theme.menu,
    popupStyle: menuStyle,
    popupBuilder: (context, info) => StaysWhileClosing(
      child: MenuItems(
        items: items,
        itemStyle: itemStyle,
        semanticLabel: semanticLabel,
        close: info.close,
        closeFor: info.closeFor,
      ),
    ),
    buttonBuilder: buttonBuilder,
    icon: icon,
    child: child,
  );
}

/// Builds something that opens and closes a menu or a popover with `toggle`,
/// which is null if there is nothing to open.
typedef StyledPopupButtonBuilder = Widget Function(
  BuildContext context,
  VoidCallback? toggle,
  bool isOpen,
);

/// What is in a menu.
class MenuItems extends StatelessWidget {
  /// Creates the content of a menu.
  const MenuItems({
    super.key,
    required this.items,
    required this.itemStyle,
    required this.semanticLabel,
    required this.close,
    required this.closeFor,
  });

  /// The items.
  final List<StyledMenuItem> items;

  /// What each of them looks like.
  final Style? itemStyle;

  /// What a screen reader calls the menu.
  final String? semanticLabel;

  /// Closes the menu.
  final VoidCallback close;

  /// The same, for a reason.
  final ValueChanged<RawOpenChangeReason> closeFor;

  @override
  Widget build(BuildContext context) {
    // Flutter doesn't allow a menu without items. While it unfolds, there are
    // none to be seen, but then this can't be seen either.
    if (items.isEmpty) return _Nothing(onShown: close);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.menu,
      label: semanticLabel,
      child: MenuRows([
        for (final item in items) ...[
          if (item.startsGroup && item != items.first) const MenuLine(),
          _Item(item, itemStyle, closeFor),
        ],
      ]),
    );
  }
}

/// All rows of a menu below each other. The [Surface] around them has to be
/// [Surface.isAsWideAsRows].
class MenuRows extends StatelessWidget {
  /// Creates some rows.
  const MenuRows(this.children, {super.key});

  /// The items, and the lines between them.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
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

/// The line above an item that starts a new group.
class MenuLine extends StatelessWidget {
  /// Creates a line.
  const MenuLine({super.key});

  @override
  Widget build(BuildContext context) => const Line(
    plain: Style(margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.item, this.style, this.closeFor);

  final StyledMenuItem item;
  final Style? style;
  final ValueChanged<RawOpenChangeReason> closeFor;

  @override
  Widget build(BuildContext context) => CanOpen(
    builder: (context, opener) => RawButton(
      role: RawButtonRole.menuItem,
      selected: item.selected,
      semanticSelected: item.selected ? true : null,
      onPressed: switch (opener.around(item.onPressed)) {
        final onPressed? => () {
          closeFor(RawOpenChangeReason.itemPress);
          onPressed();
        },
        null => null,
      },
      builder: (context, states, _) => Semantics(
        // Only Android and browsers know that this is in a menu.
        button: isComputerApp || isOnIPhone ? true : null,
        child: MenuItemRow(item, opener: opener, style: style, states: states),
      ),
    ),
  );
}

/// What somebody sees of an item in a menu.
class MenuItemRow extends StatelessWidget {
  /// Creates the row of an [item].
  const MenuItemRow(
    this.item, {
    super.key,
    required this.opener,
    required this.style,
    required this.states,
  });

  /// What is in the row.
  final StyledMenuItem item;

  /// What something that it opens finds it with.
  final Opener opener;

  /// What all items of the menu look like.
  final Style? style;

  /// The states of this one.
  final Set<WidgetState> states;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style look([Style? red]) => lookOf(
      context,
      base: base,
      plain: plainItem(base),
      part: (theme) => theme.menuItem,
      own: (style ?? const Style()).merge(red).merge(item.style),
      states: states,
      answersTo: answersToAll,
    );
    return KeepInView(
      isActive: states.contains(WidgetState.focused),
      child: Part(
        look: item.isDestructiveAction
            ? look(base.destructiveTextOn(look()))
            : look(),
        states: states,
        opener: opener,
        child: ItemRow(
          leading: item.icon,
          trailing: switch ((item.shortcut, item.trailing)) {
            (final shortcut?, final trailing?) => Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [trailing, StyledKbd.shortcut(shortcut)],
            ),
            (final shortcut?, null) => StyledKbd.shortcut(shortcut),
            (null, final trailing) => trailing,
          },
          child: Text(item.label),
        ),
      ),
    );
  }
}

/// The look of the box around a menu that opens on this [side] of something,
/// with its [own] style on top.
Style menuLookOf(BuildContext context, RawPopoverSide? side, Style? own) =>
    popupLookOf(
      context,
      side,
      plain: _plainMenu,
      part: (theme) => theme.menu,
      own: own,
    );

const _plainMenu = Style(padding: EdgeInsets.all(4));

/// The look of any box that opens on this [side] of something.
Style popupLookOf(
  BuildContext context,
  RawPopoverSide? side, {
  required Style plain,
  required PartOfTheme part,
  required Style? own,
}) {
  final base = BaseLook.of(context);
  return lookOf(
    context,
    base: base,
    plain: plainSurface(base)
        .merge(plainClosed(side, Directionality.of(context)))
        .merge(plain),
    kind: (theme) => theme.popups,
    part: part,
    own: own,
  );
}

/// A button that opens something beside it.
class PopupButton extends StatefulWidget {
  /// Creates a button with something that opens.
  const PopupButton({
    super.key,
    required this.isMenu,
    required this.placement,
    this.positionDelegate,
    required this.morphs,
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
    this.buttonBuilder,
    this.icon,
    required this.child,
  });

  /// Whether there are only items to choose from. Then the arrow keys go
  /// through them.
  final bool isMenu;

  /// Where the popup opens.
  final RawPopoverPlacement placement;

  /// Says where exactly that is, instead of ui_core. Then the popup can be as
  /// high as the screen.
  final RawPopoverPositionDelegate? positionDelegate;

  /// Whether the button turns into the popup, instead of having it beside it.
  /// If this is null, the theme says that.
  final bool? morphs;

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

  /// Builds the button, if it isn't one of our own.
  final StyledPopupButtonBuilder? buttonBuilder;

  /// What is before the [child] of a floating button.
  final Widget? icon;

  /// What is in the button.
  final Widget? child;

  @override
  State<PopupButton> createState() => _PopupButtonState();
}

class _PopupButtonState extends State<PopupButton>
    with SingleTickerProviderStateMixin {
  final _opener = Opener();

  /// What the button and the popup know about each other, if one of them turns
  /// into the other.
  Growth? _growth;

  /// Keeps the state of what is in the popup when [_growth] comes or goes.
  final _content = GlobalKey();

  /// Runs for as long as another tap can still belong to the one before.
  AnimationController? _secondTap;

  void _onOpenChanged(bool isOpen) {
    final growth = _growth;
    if (growth == null || !isOpen) return;
    growth.isNew = true;
    (_secondTap ??=
            AnimationController(
              vsync: this,
              duration: kDoubleTapTimeout,
              animationBehavior: AnimationBehavior.preserve,
            )..addStatusListener((status) {
              if (status.isCompleted) _growth?.isNew = false;
            }))
        .forward(from: 0);
  }

  @override
  void dispose() {
    _secondTap?.dispose();
    _growth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PopupButton(
      :isMenu,
      :placement,
      :positionDelegate,
      :kind,
      :style,
      :semanticLabel,
      :focusNode,
      :isEnabled,
      :buttonBuilder,
    ) = widget;
    final BaseLook(:popupsMorph, :slowMotion) = BaseLook.of(context);
    final growth = widget.morphs ?? popupsMorph
        ? _growth ??= Growth(_opener)
        : null;
    growth?.placement = placement;
    Style popupLook(RawPopoverSide? side) => popupLookOf(
      context,
      side,
      plain: growth == null
          ? widget.plainPopup
          : Style(motion: slowMotion).merge(widget.plainPopup),
      part: widget.popupPart,
      own: widget.popupStyle,
    );
    final motion = rawMotionOf(popupLook(null).motion);
    final popover = RawPopover(
      role: isMenu ? null : SemanticsRole.dialog,
      arrowKeyNavigation: isMenu,
      // The popup finds its side on its own. While ui_core looks for one, the
      // popup would be gone for a moment.
      placement: growth == null ? placement : _withoutFlip(placement),
      positionDelegate: growth?.placeOf ?? positionDelegate,
      semanticLabel: isMenu ? null : semanticLabel,
      onOpenChanged: _onOpenChanged,
      // A tap beside it should not do anything else, too.
      consumeOutsideTaps: true,
      motion: motion,
      // With this, the page can be used again as soon as it goes away.
      closeMotion: motion,
      anchorBuilder: (context, anchor) => QuietTooltips(
        isQuiet: anchor.isOpen,
        child: ButtonSpace(
          opener: _opener,
          child: switch (buttonBuilder) {
            // Only the size of it is known.
            final build? => ButtonFrame(
              opener: _opener,
              look: null,
              child: build(
                context,
                isEnabled ? anchor.toggle : null,
                anchor.isOpen,
              ),
            ),
            null => ButtonBox(
              kind: kind,
              style: style,
              onPressed: isEnabled ? anchor.toggle : null,
              selected: anchor.isOpen && growth == null,
              isOpen: anchor.isOpen,
              opener: _opener,
              morphs: growth != null,
              semanticLabel: semanticLabel,
              around: switch (kind) {
                ButtonKind.icon ||
                ButtonKind.floating => (button) => OptionalTooltip(
                  message: widget.child == null || kind == ButtonKind.icon
                      ? semanticLabel
                      : null,
                  child: button,
                ),
                _ => null,
              },
              focusNode: focusNode,
              isPlaced: true,
              child: switch (kind) {
                ButtonKind.floating => IconAndText(
                  icon: widget.icon,
                  child: widget.child,
                ),
                _ => widget.child!,
              },
            ),
          },
        ),
      ),
      overlayBuilder: (context, info) => InPopup(
        close: info.close,
        child: WidthStaysWhileClosing(
          child: Surface(
            look: popupLook(info.side),
            open: info.animation,
            isScrollable: widget.isScrollable,
            isAsWideAsRows: isMenu,
            growth: growth,
            child: OpenedBy(
              _opener,
              key: _content,
              child: Builder(
                builder: (context) => widget.popupBuilder(context, info),
              ),
            ),
          ),
        ),
      ),
    );
    if (buttonBuilder != null) return AroundPopup(child: popover);
    // It opens beside the button, and not beside its margin.
    return Place(
      look: ButtonBox.lookIn(
        context,
        {if (!isEnabled) WidgetState.disabled},
        kind: kind,
        style: style,
      ),
      child: AroundPopup(child: popover),
    );
  }

  static RawPopoverPlacement _withoutFlip(RawPopoverPlacement placement) =>
      RawPopoverPlacement(
        side: placement.side,
        align: placement.align,
        gap: placement.gap,
        margin: placement.margin,
        flip: false,
        preferredExtent: placement.preferredExtent,
        fit: placement.fit,
        matchAnchorWidth: placement.matchAnchorWidth,
        maxWidth: placement.maxWidth,
      );
}
