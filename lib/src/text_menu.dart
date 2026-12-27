import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What opens beside a text that somebody selects, with "Copy" and "Paste".
///
/// It looks like any other menu of the app. Only on an iPhone, it is the menu
/// of the system, because everything else has to ask before it can paste.
class TextMenu extends StatefulWidget {
  /// Creates the menu of a field.
  const TextMenu({
    super.key,
    required this.page,
    required this.anchors,
    required this.items,
  });

  /// Where that field is. The menu gets its styles from here.
  final BuildContext page;

  /// Where the text is.
  final TextSelectionToolbarAnchors anchors;

  /// What somebody can do with the text.
  final List<ContextMenuButtonItem> items;

  /// Builds the menu of a field that is at this place in a [page].
  static EditableTextContextMenuBuilder on(BuildContext page) =>
      (context, field) => SystemContextMenu.isSupportedByField(field)
      ? SystemContextMenu.editableText(
          editableTextState: field,
          items: RawTextSelectionMenu.systemItems(context, field),
        )
      : TextMenu(
          page: page,
          anchors: field.contextMenuAnchors,
          items: field.contextMenuButtonItems,
        );

  @override
  State<TextMenu> createState() => _TextMenuState();
}

class _TextMenuState extends State<TextMenu> {
  late final _styles = PageStyles.at(
    widget.page,
    to: Overlay.of(widget.page, rootOverlay: true).context,
  );

  @override
  Widget build(BuildContext context) => LikePage(
    styles: _styles,
    child: RawTextSelectionMenu(
      anchors: widget.anchors,
      buttonItems: widget.items,
      builder: (context, menu) => _Menu(menu),
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu(this.menu);

  final RawTextSelectionMenuDetails menu;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    // Beside each other above a text for a finger, and below each other where a
    // mouse is.
    final isBar = menu.layout == RawTextSelectionMenuLayout.bar;
    final items = [for (final item in menu.items) _Item(item, isInBar: isBar)];
    return Surface(
      look: lookOf(
        context,
        base: base,
        plain: plainSurface(base).merge(
          const Style(
            padding: EdgeInsets.all(4),
            hidden: Style(opacity: 0, scale: 0.96),
          ),
        ),
        kind: (theme) => theme.popups,
        part: (theme) => theme.menu,
      ),
      isScrollable: !isBar,
      child: isBar
          ? RawTextSelectionMenuBar(
              previousBuilder: (context, turn) => InnerButton(
                icon: const StyledGlyph(RawGlyph.chevronStart),
                semanticLabel: words.previousPageTooltip,
                onPressed: turn,
              ),
              nextBuilder: (context, turn) => InnerButton(
                icon: const StyledGlyph(RawGlyph.chevronEnd),
                semanticLabel: words.nextPageTooltip,
                onPressed: turn,
              ),
              children: items,
            )
          : IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: items,
              ),
            ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.item, {required this.isInBar});

  final RawTextSelectionMenuItem item;
  final bool isInBar;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return RawButton(
      onPressed: item.onPressed,
      builder: (context, states, child) => Part(
        look: lookOf(
          context,
          base: base,
          plain: plainItem(base, isInBar: isInBar),
          part: (theme) => theme.menuItem,
          states: states,
          answersTo: answersToAll,
        ),
        states: states,
        child: child,
      ),
      child: isInBar
          ? Hug(child: Text(item.label, maxLines: 1))
          : ItemRow(child: Text(item.label)),
    );
  }
}
