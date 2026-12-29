import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/stays_while_closing.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// For something that has menus of ui_core.
///
/// While a menu closes, its items stay as they were. Choosing one often changes
/// it, for example from "Pin" to "Unpin", or even takes it out of the menu.
/// Nobody should see that in a menu that is about to go away. And ui_core 3.13
/// would throw: it has no focus any more for an item that is gone.
mixin KeepsMenus<W extends StatefulWidget> on State<W> {
  late W _kept = widget;

  /// The menus that are there.
  final _menus = <_RowsState>{};

  /// The menus that are closing, and this if somebody has just chosen an item.
  final _closing = <Object>{};

  /// The widget with the items that ui_core should get.
  W get kept => _closing.isEmpty ? _kept = widget : _kept;

  /// What something that an item opens finds it with.
  final _openers = Expando<Opener>();
  Opener _openerOf(StyledMenuItem item) => _openers[item] ??= Opener();

  /// The [menu] is gone, or somebody has opened it again.
  void _release(Object menu) {
    if (_closing.isEmpty) return;
    _closing
      ..remove(menu)
      ..remove(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  /// Takes the focus out of the menus if nothing else on the page has had it.
  ///
  /// Otherwise, it stays there while they close. Then a field that appears,
  /// for example after "Rename", doesn't get it with `autofocus`.
  void _leaveMenus() {
    for (final menu in _menus) {
      final scope = FocusScope.of(menu.context, createDependency: false);
      if (scope.enclosingScope?.focusedChild == scope) scope.unfocus();
    }
  }

  /// What ui_core has to know about some [items]. The lines between them are
  /// entries, too.
  List<RawMenuEntry> entriesOf(List<StyledMenuItem> items) => [
    for (final item in items) ...[
      if (item.startsGroup && item != items.first) const RawMenuEntry.divider(),
      RawMenuEntry(
        label: item.label,
        onPressed: switch (_openerOf(item).around(item.onPressed)) {
          final onPressed? => () {
            _closing.add(this);
            _leaveMenus();
            onPressed();
          },
          null => null,
        },
        checked: item.selected ? true : null,
        shortcut: switch (item.shortcut) {
          final shortcut? => rawShortcutLabel(
            context,
            shortcut,
            appleSymbols: false,
          ),
          null => null,
        },
        data: item,
      ),
    ],
  ];
}

/// Makes the menus that ui_core opens by itself look like the one of a
/// [StyledMenuButton].
class RawMenuLook {
  /// Creates the look of the menus of [keeper].
  const RawMenuLook(
    this.keeper, {
    required this.menuStyle,
    required this.itemStyle,
  });

  /// What has these menus.
  final KeepsMenus keeper;

  /// The own style of the box around the items.
  final Style? menuStyle;

  /// The own style of each item.
  final Style? itemStyle;

  /// Builds an item.
  Widget item(RawMenuEntry entry, Set<WidgetState> states) {
    final item = entry.data! as StyledMenuItem;
    return MenuItemRow(
      item,
      opener: keeper._openerOf(item),
      style: itemStyle,
      states: {...states, if (item.selected) WidgetState.selected},
    );
  }

  /// Builds a line between two items.
  Widget line(BuildContext context) => const MenuLine();

  /// Builds the box around all [rows].
  Widget box(BuildContext context, RawPopoverInfo info, List<Widget> rows) =>
      _box(context, info, info.animation, rows);

  /// The same for a menu that ui_core opens in its own way, so that it still
  /// moves like the others.
  Widget boxWithMotion(
    BuildContext context,
    RawPopoverInfo info,
    List<Widget> rows,
  ) => _InOurWay(
    open: info.animation,
    motion: menuLookOf(context, info.side, menuStyle).motion,
    builder: (context, open) => _box(context, info, open, rows),
  );

  Widget _box(
    BuildContext context,
    RawPopoverInfo info,
    Animation<double> open,
    List<Widget> rows,
  ) => InPopup(
    close: info.close,
    child: Surface(
      look: menuLookOf(context, info.side, menuStyle),
      open: open,
      isScrollable: false,
      isAsWideAsRows: true,
      child: _Rows(keeper, rows),
    ),
  );
}

/// The rows of a menu, which tell the [keeper] when that closes.
class _Rows extends StatefulWidget {
  const _Rows(this.keeper, this.rows);

  final KeepsMenus keeper;
  final List<Widget> rows;

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  @override
  void initState() {
    super.initState();
    widget.keeper._menus.add(this);
  }

  @override
  void dispose() {
    widget.keeper
      .._menus.remove(this)
      .._release(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keeper = widget.keeper;
    isClosing(context) ? keeper._closing.add(this) : keeper._release(this);
    return MenuRows(widget.rows);
  }
}

/// Opens something with another [motion] than ui_core does.
///
/// It closes along with that, because it is gone when ui_core is done.
class _InOurWay extends StatefulWidget {
  const _InOurWay({
    required this.open,
    required this.motion,
    required this.builder,
  });

  /// How open it is for ui_core.
  final Animation<double> open;

  /// How it opens here.
  final StyleMotion? motion;

  final Widget Function(BuildContext context, Animation<double> open) builder;

  @override
  State<_InOurWay> createState() => _InOurWayState();
}

class _InOurWayState extends State<_InOurWay>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController.unbounded(vsync: this);

  /// How open it was in ui_core, and here when it started to close.
  double _last = 0;
  double? _whenClosing;

  @override
  void initState() {
    super.initState();
    widget.open.addListener(_follow);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_whenClosing == null) _start();
  }

  @override
  void didUpdateWidget(_InOurWay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    oldWidget.open.removeListener(_follow);
    widget.open.addListener(_follow);
  }

  @override
  void dispose() {
    widget.open.removeListener(_follow);
    _open.dispose();
    super.dispose();
  }

  void _start() =>
      rawMotionOf(widget.motion)
          .drive(_open, 1, mode: RawMotionScope.of(context))
          .ignore();

  void _follow() {
    final now = widget.open.value;
    if (now < _last) {
      _whenClosing ??= _last == 0 ? 0 : _open.value / _last;
    } else if (now > _last && _whenClosing != null) {
      _whenClosing = null;
      _start();
    }
    if (_whenClosing case final open?) _open.value = open * now;
    _last = now;
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _open);
}
