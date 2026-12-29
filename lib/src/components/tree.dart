import 'dart:async' show scheduleMicrotask;
import 'dart:collection' show Queue;
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/arrow.dart';
import 'package:animated_styled_ui/src/components/list_tile.dart'
    show plainTile;
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/reveal.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_ui/src/unfolding.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Items in branches that open and close, such as folders with their files.
///
/// ```dart
/// StyledTree<Folder>(
///   roots: folders,
///   childrenOf: (folder) => folder.folders,
///   labelOf: (folder) => folder.name,
///   iconOf: (folder) => const Icon(folderIcon),
///   selected: chosen,
///   onActivate: (folder) => setState(() => chosen = folder),
/// )
/// ```
///
/// Every item that has some in it is a branch. A tap on it opens or closes it,
/// and also calls [onActivate]. A tap on its arrow only opens or closes it.
///
/// For the tab key, all of it is one thing. The arrow keys go through the items
/// that somebody can see, and open and close them.
///
/// All of it is as high as its items. If they need more space than there is,
/// put it into something that scrolls.
class StyledTree<T extends Object> extends StatefulWidget {
  /// Creates a tree.
  const StyledTree({
    super.key,
    required this.roots,
    required this.childrenOf,
    required this.labelOf,
    this.iconOf,
    this.selected,
    this.onActivate,
    this.expanded,
    this.initiallyExpanded = const {},
    this.onExpansionChanged,
    this.indent = 16,
    this.itemStyle,
    this.semanticLabel,
  });

  /// The items that aren't in a branch.
  final List<T> roots;

  /// What is in an item, or an empty list.
  final List<T> Function(T item) childrenOf;

  /// The name of an item.
  final String Function(T item) labelOf;

  /// What is before the name, such as an [Icon].
  final Widget? Function(T item)? iconOf;

  /// The item that is chosen, such as the project that is open beside the tree.
  ///
  /// If this becomes another one, the branches around that open, and it scrolls
  /// into view.
  final T? selected;

  /// Called for a tap on an item, and for the enter key or the space bar.
  /// Without this, somebody can only open and close the branches.
  final ValueChanged<T>? onActivate;

  /// The branches that are open. Without this, the tree keeps track of that.
  final Set<T>? expanded;

  /// The branches that are open at the start, if there is no [expanded].
  final Set<T> initiallyExpanded;

  /// Called with all branches that are open, after somebody has opened or closed
  /// one.
  final ValueChanged<Set<T>>? onExpansionChanged;

  /// How far what is in a branch is moved in from it.
  final double indent;

  /// What each item looks like, on top of [StyledThemeData.treeItem]. While it
  /// is chosen, it is in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What a screen reader calls the tree.
  final String? semanticLabel;

  @override
  State<StyledTree<T>> createState() => _StyledTreeState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<T>('roots', roots))
      ..add(DiagnosticsProperty<T>('selected', selected, defaultValue: null))
      ..add(IterableProperty<T>('expanded', expanded, defaultValue: null))
      ..add(DoubleProperty('indent', indent, defaultValue: 16.0));
  }
}

/// An item in its place. It is still the same one if it has another number.
class _Line<T extends Object> {
  _Line(
    this.item, {
    required this.around,
    required this.index,
    required this.count,
    required this.isBranch,
  });

  final T item;

  /// The branch that it is in.
  final _Line<T>? around;

  /// Its number in there, from 0, and how many there are.
  final int index, count;

  final bool isBranch;

  /// What is in it, if it is open.
  List<_Line<T>>? inside;

  late final int depth = switch (around) {
    final around? => around.depth + 1,
    null => 0,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _Line<T> && other.item == item && other.around == around;

  @override
  int get hashCode => Object.hash(item, around);
}

/// Tells [RawTree] what is open and chosen, and the [StyledTree] what somebody
/// does there.
class _Controller<T extends Object> extends RawTreeController<_Line<T>> {
  _Controller(this._tree)
    : super(roots: const [], childrenOf: (line) => line.inside ?? const []);

  final _StyledTreeState<T> _tree;

  /// Shows these items, and everything that is inside of them.
  void show(List<_Line<T>> roots) {
    collapseAll();
    this.roots = roots;
    expandAll();
  }

  @override
  bool hasChildren(_Line<T> node) => node.isBranch;

  @override
  bool isSelected(_Line<T> node) => node == _tree._chosen;

  @override
  void select(_Line<T> node) => _tree._press(node);

  @override
  void expand(_Line<T> node) => _tree._setOpen(node, true);

  @override
  void collapse(_Line<T> node) => _tree._setOpen(node, false);
}

class _StyledTreeState<T extends Object> extends State<StyledTree<T>>
    with SingleTickerProviderStateMixin {
  late final _controller = _Controller<T>(this);

  late Set<T> _own = widget.initiallyExpanded;
  Set<T> get _open => widget.expanded ?? _own;

  /// The one that is chosen, if somebody can see it.
  _Line<T>? _chosen;

  /// The focus of each item. [RawTree] makes that.
  final _nodes = <_Line<T>, FocusNode>{};

  /// What was in each row at last, and what something that has grown out of it
  /// finds it with.
  final _items = <_Line<T>, _Item<T>>{};
  final _openers = <_Line<T>, Opener>{};
  Opener _openerOf(_Line<T> line) => _openers[line] ??= Opener();

  /// The one with the focus at last, and the one that the tab key goes to.
  _Line<T>? _current, _stop;

  late final _reveal = Reveal(vsync: this);

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_findStop);
    _read();
    _openAround(widget.selected);
  }

  @override
  void didUpdateWidget(StyledTree<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selected;
    _read();
    if (selected == null || selected == oldWidget.selected) return;
    _openAround(selected);
    final motion = slideIn(context, _motionIn(context));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.selected != selected) return;
      _reveal.show(
        () => _nodes[_chosen]?.context,
        within: context,
        motion: motion,
      );
    });
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_findStop);
    _reveal.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<_Line<T>> _linesOf(List<T> items, _Line<T>? around) => [
    for (final (index, item) in items.indexed)
      _Line(
        item,
        around: around,
        index: index,
        count: items.length,
        isBranch: widget.childrenOf(item).isNotEmpty,
      ),
  ];

  /// Everything that somebody can see, from top to bottom.
  List<_Line<T>> get _lines => [for (final row in _controller.rows) row.node];

  _Line<T>? get _focused => _nodes.entries
      .where((entry) => entry.value.hasPrimaryFocus)
      .firstOrNull
      ?.key;

  /// Finds out what somebody can see now. If the item with the focus is gone,
  /// another one gets it.
  void _read() {
    void open(_Line<T> line) {
      if (!line.isBranch || !_open.contains(line.item)) return;
      line.inside = _linesOf(widget.childrenOf(line.item), line)..forEach(open);
    }

    _controller.show(_linesOf(widget.roots, null)..forEach(open));
    final lines = _lines, focused = _focused;
    _chosen = lines.where((line) => line.item == widget.selected).firstOrNull;
    _findStop();
    if (focused == null || lines.contains(focused)) return;
    final next = _besides(focused);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _nodes[next]?.requestFocus(),
    );
  }

  /// The tab key leaves the tree, and comes back to the chosen item or the last
  /// one. [RawTree] only knows where the arrow keys and taps have gone.
  void _findStop() {
    final focused = _focused, lines = _lines;
    if (focused != null) _current = focused;
    final stop = focused ?? _chosen ?? _current;
    _stop = lines.contains(stop) ? stop : lines.firstOrNull;
    _nodes.forEach((line, node) => node.skipTraversal = line != _stop);
  }

  /// [RawTree] also takes keys together with Alt, Control or Command, such as
  /// those that go back in a browser. They belong to what is around the tree.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (!isWithCommand) return KeyEventResult.ignored;
    var node = Focus.maybeOf(context, scopeOk: true, createDependency: false);
    for (; node != null; node = node.parent) {
      final result = node.onKeyEvent?.call(node, event);
      if (result
          case KeyEventResult.handled || KeyEventResult.skipRemainingHandlers) {
        return result!;
      }
    }
    return KeyEventResult.skipRemainingHandlers;
  }

  /// Where somebody goes on whose [line] is gone: to the branch around it if
  /// that has closed, or else to what is in its place now.
  _Line<T>? _besides(_Line<T> line) {
    var others = _controller.roots;
    if (line.around case final around?) {
      final now = _lines.where((other) => other == around).firstOrNull;
      if (now == null) return _besides(around);
      others = now.inside ?? const [];
      if (others.isEmpty) return now;
    }
    return others.isEmpty ? null : others[min(line.index, others.length - 1)];
  }

  /// A tree can be without an end, such as one with all days of all years. So
  /// nobody looks for something in there forever.
  static const _most = 10000;

  /// Opens every branch that an [item] is in, unless somebody can see it.
  void _openAround(T? item) {
    if (item == null || _chosen != null || widget.expanded != null) return;
    final lines = Queue.of(_linesOf(widget.roots, null));
    for (var count = 0; lines.isNotEmpty && count < _most; count++) {
      final line = lines.removeFirst();
      if (line.item == item) {
        _own = {
          ..._own,
          for (var up = line.around; up != null; up = up.around) up.item,
        };
        return _read();
      }
      if (line.isBranch) {
        lines.addAll(_linesOf(widget.childrenOf(line.item), line));
      }
    }
  }

  /// What somebody has done, until all of it is known. [RawTree] tells that in
  /// steps: a tap first selects an item, and then it opens or activates it. The
  /// star key opens many branches. But the space bar only selects.
  _Line<T>? _pressed;
  Set<T>? _next;

  void _press(_Line<T> line) {
    _pressed = line;
    scheduleMicrotask(_finish);
  }

  void _setOpen(_Line<T> line, bool isOpen) {
    if (!line.isBranch) return;
    final next = _next ??= {..._open};
    isOpen ? next.add(line.item) : next.remove(line.item);
    scheduleMicrotask(_finish);
  }

  void _finish() {
    final line = _pressed;
    if (!mounted) return;
    if (line != null && _next == null) _controller.toggle(line);
    final next = _next;
    _pressed = _next = null;
    if (next != null) {
      if (widget.expanded == null) {
        setState(() {
          _own = next;
          _read();
        });
      }
      widget.onExpansionChanged?.call(next);
    }
    if (line == null) return;
    if (widget.onActivate case final onActivate?) {
      _openerOf(line).press(() => onActivate(line.item));
    }
  }

  /// What is in a row. [RawTree] builds all of them again for each key. Most of
  /// them are still the same, and then this stays the same as well.
  Widget _rowOf(BuildContext _, RawTreeItem<_Line<T>> item) {
    final line = item.row.node, last = _items[line];
    // It has just said something else about this.
    _nodes[line]?.skipTraversal = line != _stop;
    final now = _Item(tree: this, look: widget, item: item);
    return last != null && last.isLike(now) ? last : _items[line] = now;
  }

  /// How branches open, and items go to other places.
  StyleMotion _motionIn(BuildContext context) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: Style(motion: base.slowMotion),
      part: (theme) => theme.treeItem,
      own: widget.itemStyle,
    ).motion!;
  }

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return PressOnce(
      child: Unfolding(
        motion: _motionIn(context),
        usualWidth: Place.fieldWidth,
        rows: _lines,
        child: RawTree<_Line<T>>(
          controller: _controller,
          semanticLabel: widget.semanticLabel,
          labelOf: (line) => [
            widget.labelOf(line.item),
            // On a computer, Flutter leaves out the hint. VoiceOver on an
            // iPhone doesn't know what is open, and TalkBack doesn't say it.
            if (isComputerApp)
              words.treeLevelHint(line.depth + 1, line.index + 1, line.count),
            if ((isOnIPhone || isOnAndroid) && line.isBranch)
              line.inside == null
                  ? words.collapsedIconTapHint
                  : words.expandedIconTapHint,
          ].join(', '),
          onActivate: _press,
          rowBuilder: _rowOf,
        ),
      ),
    );
  }
}

/// One of the items, without what is in it.
class _Item<T extends Object> extends StatefulWidget {
  const _Item({required this.tree, required this.look, required this.item});

  final _StyledTreeState<T> tree;

  /// Knows the names, the icons and the style.
  final StyledTree<T> look;
  final RawTreeItem<_Line<T>> item;

  _Line<T> get line => item.row.node;
  bool get isOpen => line.inside != null;

  /// Whether an [other] one of the same line looks the same.
  bool isLike(_Item<T> other) =>
      other.look == look &&
      other.line.isBranch == line.isBranch &&
      other.isOpen == isOpen &&
      other.item.selected == item.selected &&
      setEquals(other.item.states, item.states);

  @override
  State<_Item<T>> createState() => _ItemState<T>();
}

class _ItemState<T extends Object> extends State<_Item<T>> {
  final _arrow = GlobalKey();
  late final _arrowTap = TapGestureRecognizer(debugOwner: this)
    ..onTap = () {
      Feedback.forTap(context).ignore();
      widget.item.toggle();
    };

  late final FocusNode _node;

  StyledTree<T> get _tree => widget.look;
  _Line<T> get _line => widget.line;

  @override
  void initState() {
    super.initState();
    final _StyledTreeState<T>(:_nodes, :_stop, :_onKey) = widget.tree;
    _nodes[_line] = _node = Focus.of(context, createDependency: false)
      ..skipTraversal = _line != _stop
      ..onKeyEvent = _onKey;
  }

  @override
  void didUpdateWidget(_Item<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    const focused = WidgetState.focused;
    if (!widget.item.states.contains(focused) ||
        oldWidget.item.states.contains(focused)) {
      return;
    }
    // The keyboard has come here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(
          _node.context!,
          alignmentPolicy: policy,
        ).ignore();
      }
    });
  }

  @override
  void dispose() {
    final _StyledTreeState<T>(:_nodes, :_items, :_openers) = widget.tree;
    if (_nodes[_line] == _node) {
      _nodes.remove(_line);
      _items.remove(_line);
      _openers.remove(_line);
    }
    _arrowTap.dispose();
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    // The arrow keys go on where somebody has clicked.
    if (event.kind == PointerDeviceKind.mouse) _node.requestFocus();
    final arrow = _arrow.currentContext?.findRenderObject();
    if (!_line.isBranch || arrow is! RenderBox) return;
    final x = arrow.globalToLocal(event.position).dx;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    // A finger needs more space than the arrow has.
    final way = isRtl ? arrow.size.width - x : x;
    if (way < -12 || way > arrow.size.width + _space / 2) return;
    _arrowTap
      ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
      ..addPointer(event);
  }

  /// How much there is after the arrow, and twice as much after the icon. An
  /// arrow is smaller than its box.
  static const _space = 4.0;

  Style _look(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainTile(base).merge(
        Style(
          minHeight: max(36, base.target),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          shape: base.corners(0.75),
        ),
      ),
      part: (theme) => theme.treeItem,
      own: _tree.itemStyle,
      states: states,
      answersTo: answersToPress,
    );
  }

  Widget _box(BuildContext context, Set<WidgetState> states) {
    final direction = Directionality.of(context);
    final look = lookInside(_look(context, states), isWide: true);
    final padding =
        paddingOf(context, look) +
        EdgeInsetsDirectional.only(start: _tree.indent * _line.depth)
            .resolve(direction);
    return Part(
      look: look.merge(Style(padding: padding)),
      states: states,
      ground: BaseLook.of(context).inside(look).page,
      opener: widget.tree._openerOf(_line),
      child: IconsLikeText(
        child: Row(
          spacing: _space,
          children: [
            KeyedSubtree(
              key: _arrow,
              child: TurningArrow(
                isOpen: widget.isOpen,
                isShown: _line.isBranch,
                closedTurns: direction == TextDirection.rtl ? 0.25 : -0.25,
                openTurns: 0,
              ),
            ),
            if (_tree.iconOf?.call(_line.item) case final icon?)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: _space),
                child: icon,
              ),
            Expanded(child: Text(_tree.labelOf(_line.item))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final RawTreeItem(:selected, :states) = widget.item;
    final canPress = _tree.onActivate != null || _line.isBranch;
    return Place(
      look: _look(context, {if (selected) WidgetState.selected}),
      usualWidth: Place.fieldWidth,
      child: UnfoldingRow(
        id: _line,
        child: Listener(
          onPointerDown: _onDown,
          child: MouseRegion(
            cursor: canPress ? MouseCursor.defer : SystemMouseCursors.basic,
            child: _box(
              context,
              {...states}..removeAll(canPress ? const {} : answersToPress),
            ),
          ),
        ),
      ),
    );
  }
}
