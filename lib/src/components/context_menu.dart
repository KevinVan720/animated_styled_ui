import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/raw_menu.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A menu for whatever is in it, such as a picture or a row of a list.
///
/// ```dart
/// StyledContextMenu(
///   items: [
///     StyledMenuItem(label: 'Rename', onPressed: rename),
///     StyledMenuItem(label: 'Share', onPressed: share),
///   ],
///   child: photo,
/// )
/// ```
///
/// A right click or a long press opens it at that place. For the keyboard, it
/// is the menu key, or Shift and F10. If nothing in the [child] can have the
/// focus, all of it can, and then the enter key opens the menu, too.
///
/// Nobody can see that there is a menu. So everything in it should also be
/// somewhere else, for example in a [StyledMenuButton].
class StyledContextMenu extends StatefulWidget {
  /// Creates a menu for a [child].
  const StyledContextMenu({
    super.key,
    required this.items,
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.regionLabel,
    this.mergeSemantics = false,
    required this.child,
  });

  /// What is in the menu. Without items, there is none.
  final List<StyledMenuItem> items;

  /// What the box around the [child] looks like. It is in the state
  /// [WidgetState.focused] while it has the focus itself, and in the state
  /// [WidgetState.selected] while the menu is open.
  final Style? style;

  /// What the box around the items looks like, on top of
  /// [StyledThemeData.menu]. Its [Style.hidden] says how it opens.
  final Style? menuStyle;

  /// What each item looks like, on top of [StyledThemeData.menuItem].
  final Style? itemStyle;

  /// What a screen reader calls the menu.
  final String? semanticLabel;

  /// What a screen reader calls the place that the menu is for, such as a row
  /// with several buttons. It stops there first, and can open the menu.
  ///
  /// Without it, that is what the texts in the [child] say. If there are only
  /// buttons in it, TalkBack goes to them right away and doesn't know about the
  /// menu. An iPhone has to stop there, and says the [semanticLabel].
  final String? regionLabel;

  /// Whether the [child] is only one thing for a screen reader, such as a row
  /// that somebody can tap. Then the menu belongs to that. If there are several
  /// buttons in the [child], they would be lost.
  final bool mergeSemantics;

  /// What the menu is for.
  final Widget child;

  @override
  State<StyledContextMenu> createState() => _StyledContextMenuState();
}

class _StyledContextMenuState extends State<StyledContextMenu> with KeepsMenus {
  final _menu = MenuController();
  final _area = _AreaNode();
  late final RawFocusShown _ring;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _ring = RawFocusShown((_) => setState(() {}));
  }

  @override
  void dispose() {
    _ring.dispose();
    _area.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!node.hasPrimaryFocus ||
        event is! KeyDownEvent ||
        !enterKeys.contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    final Size(:width, :height) = context.size!;
    _menu.open(
      position: switch (Directionality.of(context)) {
        TextDirection.ltr => Offset(0, height),
        TextDirection.rtl => Offset(width, height),
      },
    );
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final StyledContextMenu(:semanticLabel, :regionLabel, :mergeSemantics) =
        widget;
    final base = BaseLook.of(context);
    final states = {
      if (_ring.value) WidgetState.focused,
      if (_isOpen) WidgetState.selected,
    };
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        shape: base.corners(),
        motion: base.motion,
        focused: base.focusRing,
      ),
      part: (theme) => null,
      own: widget.style,
      states: states,
    );
    final menu = RawMenuLook(
      this,
      menuStyle: widget.menuStyle,
      itemStyle: widget.itemStyle,
    );
    return Place(
      look: look,
      child: AroundPopup(
        child: RawContextMenu(
          controller: _menu,
          menuChildren: entriesOf(kept.items),
          semanticLabel: semanticLabel,
          // Only TalkBack skips a place without a name, and a browser finds a
          // name in the child.
          regionLabel:
              regionLabel ?? (isOnAndroid || kIsWeb ? null : semanticLabel),
          mergeSemantics: mergeSemantics,
          motion: rawMotionOf(
            menuLookOf(context, null, widget.menuStyle).motion,
          ),
          onOpenChanged: (isOpen) => setState(() => _isOpen = isOpen),
          itemBuilder: (context, entry, level, states) =>
              menu.item(entry, states),
          dividerBuilder: menu.line,
          surfaceBuilder: menu.box,
          child: Focus(
            focusNode: _area,
            canRequestFocus: widget.items.isNotEmpty,
            onFocusChange: (_) => _ring.onFocusChange(_area.hasPrimaryFocus),
            onKeyEvent: _onKey,
            includeSemantics: false,
            child: Semantics(
              // A screen reader on a computer goes where the focus is.
              focusable: _area.hasPrimaryFocus ? true : null,
              focused: _area.hasPrimaryFocus ? true : null,
              child: Part(
                look: lookInside(look),
                states: states,
                ground: base.inside(look).page,
                child: InPopupArea(outside: context, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The focus of the whole area. The tab key only stops there if there is no
/// other place in it.
class _AreaNode extends FocusNode {
  _AreaNode() : super(debugLabel: 'StyledContextMenu');

  @override
  bool get skipTraversal =>
      super.skipTraversal || traversalDescendants.isNotEmpty;
}
