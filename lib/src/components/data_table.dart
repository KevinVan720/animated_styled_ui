import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/arrow.dart';
import 'package:animated_styled_ui/src/cell_row.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/checkbox.dart';
import 'package:animated_styled_ui/src/components/table.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/moving_rows.dart';
import 'package:animated_styled_ui/src/outer_button.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/page_buttons.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/sideways.dart';
import 'package:animated_styled_ui/src/table.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A column of a [StyledDataTable] with rows of type [T].
@immutable
class StyledDataColumn<T> {
  /// Creates a column.
  const StyledDataColumn({
    required this.label,
    required this.textOf,
    this.cellBuilder,
    this.sortKey,
    this.width,
    this.flex = 1,
    this.isNumeric = false,
    this.alignment,
  }) : assert(flex > 0, 'A column needs some space.');

  /// Its name, which is in the header. If other columns come or go, the table
  /// also knows it by that.
  final String label;

  /// The text that a row has in this column.
  ///
  /// The one in the first column is also what a screen reader calls the
  /// checkbox of the row.
  final String Function(T row) textOf;

  /// Builds something else than that text, such as a tag.
  final Widget Function(BuildContext context, T row)? cellBuilder;

  /// What the rows are sorted by if somebody taps on the [label], such as a
  /// number or a date. Without this, nobody can sort by this column.
  ///
  /// Rows without a key, for which this is null, are always the last ones.
  final Comparable<Object?>? Function(T row)? sortKey;

  /// How wide it is. If somebody has larger letters on their device, it is wider
  /// by as much. Without this, it gets a share of the space that the others
  /// leave.
  final double? width;

  /// How large that share is.
  final double flex;

  /// Whether it has numbers. Then they are at the end, so that the same digits
  /// are below each other.
  final bool isNumeric;

  /// Where its cells and its name are, if not at the start.
  final AlignmentGeometry? alignment;
}

/// What the rows of a [StyledDataTable] are sorted by.
@immutable
class StyledDataSort {
  /// Sorts by the [StyledDataColumn.sortKey] of a column. The first one is 0.
  const StyledDataSort(this.column, {this.isDescending = false});

  /// Which of the [StyledDataTable.columns] it is now. The first one is 0.
  ///
  /// If not all of them are always there, save the label of the column instead
  /// of this.
  final int column;

  /// Whether the largest one is at the top, or the last one of the alphabet.
  final bool isDescending;

  @override
  bool operator ==(Object other) =>
      other is StyledDataSort &&
      other.column == column &&
      other.isDescending == isDescending;

  @override
  int get hashCode => Object.hash(column, isDescending);

  @override
  String toString() =>
      'StyledDataSort($column${isDescending ? ', isDescending: true' : ''})';
}

/// Many rows with the same columns that somebody can sort, open and select.
///
/// ```dart
/// StyledDataTable<Task>(
///   semanticLabel: 'Tasks',
///   rows: tasks,
///   rowId: (task) => task.id,
///   pageSize: 50,
///   onRowPressed: open,
///   selected: selected,
///   onSelectedChanged: (ids) => setState(() => selected = ids),
///   columns: [
///     StyledDataColumn(
///       label: 'Title',
///       flex: 2,
///       textOf: (task) => task.title,
///       sortKey: (task) => task.title,
///     ),
///     StyledDataColumn(
///       label: 'Hours',
///       isNumeric: true,
///       textOf: (task) => '${task.hours}',
///       sortKey: (task) => task.hours,
///     ),
///   ],
/// )
/// ```
///
/// A tap on the name of a column sorts by it, another one turns that around,
/// and the third one goes back to the order of the [rows]. Then the rows move
/// to their new places. The table remembers that itself, and which page is
/// open. With [sort] and [page], an app can decide how it starts, or change it
/// later.
///
/// With the keyboard, all rows are one stop, and the arrow keys go from one to
/// the next. Enter opens a row, and the space key selects it. With Shift, that
/// selects everything since the last one, too.
///
/// With a [detailBuilder], there can be more in a row than its cells show.
///
/// It is as wide as the space that it gets, and scrolls like a [StyledTable].
/// Every row of a page is built at once. So with more than a hundred of them,
/// give it a [pageSize].
class StyledDataTable<T> extends StatefulWidget {
  /// Creates a table that knows its rows.
  const StyledDataTable({
    super.key,
    required this.rows,
    this.rowId,
    required this.columns,
    this.selected,
    this.onSelectedChanged,
    this.onRowPressed,
    this.detailBuilder,
    this.sort,
    this.onSortChanged,
    this.pageSize,
    this.page = 0,
    this.onPageChanged,
    this.emptyText,
    this.semanticLabel,
    this.style,
    this.headerStyle,
    this.rowStyle,
  }) : assert(pageSize == null || pageSize > 0, 'A page needs some rows.');

  /// Everything that is in the table, in the order without any sorting.
  final List<T> rows;

  /// What is still the same for a row after a change, such as its number in a
  /// database. Without this, it is the row itself.
  final Object Function(T row)? rowId;

  /// What each row has, from the start to the end.
  final List<StyledDataColumn<T>> columns;

  /// The [rowId]s of the rows that are selected. With this, every row has a
  /// checkbox, and the header has one for the whole page.
  final Set<Object>? selected;

  /// Called with the new [selected] ones. Without it, nobody can change them.
  final ValueChanged<Set<Object>>? onSelectedChanged;

  /// What a tap on a row does, such as opening it. Without this, it selects
  /// the row, if that is possible.
  final ValueChanged<T>? onRowPressed;

  /// Builds what is inside a row, such as everything that needs no column. Then
  /// the row has an arrow at its start that opens this below the cells. For a
  /// row with nothing inside, this is null.
  ///
  /// ```dart
  /// detailBuilder: (context, task) =>
  ///     task.notes.isEmpty ? null : Text(task.notes),
  /// ```
  ///
  /// The arrow keys to the end and to the start of a line do the same. A tap on
  /// the row does it too, if the row does nothing else. What is open stays open
  /// if somebody sorts the rows or goes to another page.
  final Widget? Function(BuildContext context, T row)? detailBuilder;

  /// What the rows are sorted by at first. Without this, they have the order of
  /// the [rows].
  ///
  /// If this changes later, the table follows. Until then, it stays as somebody
  /// has sorted it, also if that column gets another place.
  final StyledDataSort? sort;

  /// Called when somebody has sorted the rows, for example to save that. With
  /// null, they have the order of the [rows] again.
  final ValueChanged<StyledDataSort?>? onSortChanged;

  /// How many rows there are at once. If there are more, somebody can go from
  /// page to page.
  final int? pageSize;

  /// Which page is open at first. The first one is 0.
  ///
  /// If this changes later, the table follows, as with [sort].
  final int page;

  /// Called when somebody has gone to another page. Whoever sorts the rows is
  /// on the first one again.
  final ValueChanged<int>? onPageChanged;

  /// What it says if there are no rows. Otherwise, that is "No results" in the
  /// language of the app.
  final String? emptyText;

  /// What a screen reader calls the table.
  final String? semanticLabel;

  /// What the box around the table looks like, on top of
  /// [StyledThemeData.table].
  final Style? style;

  /// What the row with the names of the columns looks like, on top of
  /// [StyledThemeData.tableHeader].
  ///
  /// Its styles for [Style.hovered], [Style.pressed] and [Style.focused] are
  /// for a single name, and [Style.selected] is the one that the rows are
  /// sorted by.
  final Style? headerStyle;

  /// What every other row looks like, on top of [StyledThemeData.tableRow].
  final Style? rowStyle;

  @override
  State<StyledDataTable<T>> createState() => _StyledDataTableState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<String>('columns', columns.map((it) => it.label)))
      ..add(IntProperty('rows', rows.length))
      ..add(IterableProperty<Object>('selected', selected, defaultValue: null))
      ..add(DiagnosticsProperty('sort', sort, defaultValue: null))
      ..add(IntProperty('pageSize', pageSize, defaultValue: null))
      ..add(IntProperty('page', page, defaultValue: 0))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

/// Sorts what has no key behind everything else, in both directions.
class _SortKey implements Comparable<Object?> {
  _SortKey(this.key, {required this.isDown});

  final Comparable<Object?>? key;
  final bool isDown;

  @override
  int compareTo(Object? other) => switch ((key, (other! as _SortKey).key)) {
    (null, null) => 0,
    (null, _) => isDown ? -1 : 1,
    (_, null) => isDown ? 1 : -1,
    (final a?, final b?) => a.compareTo(b),
  };
}

// This isn't RawDataTable: that puts the header and all rows into one column,
// so nothing can scroll below the header. And a row that was edited loses its
// state there.
class _StyledDataTableState<T> extends State<StyledDataTable<T>>
    with TickerProviderStateMixin {
  final _columns = <RawDataColumn<T>>[];

  /// Sorts the rows, and knows the page.
  late final RawDataTableController<T> _controller;

  /// What everything looks like, until something around the table changes.
  TableLook? _look;

  /// How open the space for the arrows and the one for the checkboxes is.
  late final AnimationController _arrows, _checks;

  late final ScrollController _scroll;

  /// The focus of each row on the page.
  final _nodes = <Object, FocusNode>{};

  /// The row that had the focus last. It gets it again with the tab key.
  final _current = ValueNotifier<Object?>(null);

  /// The row that somebody has selected last.
  Object? _last;

  /// Whether somebody has gone to another page.
  bool _hasTurned = false;

  /// The rows with something inside that is open.
  final _open = <Object>{};

  void _toggleDetail(Object id) =>
      setState(() => _open.remove(id) || _open.add(id));

  Object _idOf(T row) => widget.rowId?.call(row) ?? row as Object;

  /// The rows that somebody sees.
  List<Object> get _pageIds => [
    for (final row in _controller.pageRows) _idOf(row),
  ];

  bool get _canSelect =>
      widget.selected != null && widget.onSelectedChanged != null;

  /// How the rows are sorted now.
  StyledDataSort? get _sort => switch (_controller.sortColumn) {
    null => null,
    final column => StyledDataSort(
      int.parse(column),
      isDescending: _controller.sortDirection == RawSortDirection.descending,
    ),
  };

  /// Sorts them as the app says.
  void _sortAs(StyledDataSort? sort) {
    if (sort == _sort) return;
    final canSort =
        sort != null &&
        sort.column < _columns.length &&
        _columns[sort.column].sortable;
    _controller.sortBy(
      canSort ? '${sort.column}' : null,
      canSort && sort.isDescending
          ? RawSortDirection.descending
          : RawSortDirection.ascending,
    );
  }

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController(keepScrollOffset: remembersPlace(context));
    _updateColumns();
    _controller = RawDataTableController(
      rows: widget.rows,
      columns: _columns,
      rowKey: _idOf,
      pageSize: widget.pageSize,
    );
    _sortAs(widget.sort);
    _controller.goToPage(widget.page);
    _arrows = _space(isOpen: widget.detailBuilder != null);
    _checks = _space(isOpen: widget.selected != null);
  }

  /// Something in front of the columns that can come and go.
  AnimationController _space({required bool isOpen}) =>
      AnimationController(vsync: this, value: isOpen ? 1 : 0)
        ..addStatusListener((status) {
          if (status.isCompleted) setState(() {});
        });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _look = null;
  }

  void _updateColumns() {
    _columns.clear();
    for (final (index, column) in widget.columns.indexed) {
      final sortKey = column.sortKey;
      _columns.add(
        RawDataColumn(
          id: '$index',
          label: column.label,
          sortKey: sortKey == null
              ? null
              : (row) => _SortKey(
                  sortKey(row),
                  isDown:
                      _controller.sortDirection == RawSortDirection.descending,
                ),
        ),
      );
    }
  }

  /// Where the column is now that has been at this [place], when the columns
  /// had these names [before]. If it is gone, this is null.
  int? _placeNow(int place, List<String> before) {
    final name = before[place];
    // Several columns can have the same name.
    var others = before.take(place).where((it) => it == name).length;
    for (final (index, column) in _columns.indexed) {
      if (column.label == name && others-- == 0) return index;
    }
    // In another language, it has another name at the same place.
    return _columns.length == before.length &&
            !before.contains(_columns[place].label)
        ? place
        : null;
  }

  @override
  void didUpdateWidget(StyledDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style != oldWidget.style ||
        widget.headerStyle != oldWidget.headerStyle ||
        widget.rowStyle != oldWidget.rowStyle) {
      _look = null;
    }
    final page = _controller.page;
    _change(() {
      final before = [for (final column in _columns) column.label];
      final sorted = _sort?.column;
      _updateColumns();
      if (sorted != null) {
        final now = _placeNow(sorted, before);
        if (now == null || !_columns[now].sortable) {
          _controller.sortBy(null);
        } else if (now != sorted) {
          // Its rows are still the same, so the page is, too.
          _controller
            ..sortBy('$now', _controller.sortDirection)
            ..goToPage(page);
        }
      }
      final isSorted = widget.sort != oldWidget.sort && widget.sort != _sort;
      if (isSorted) _sortAs(widget.sort);
      _controller.rows = widget.rows;
      if (widget.pageSize != oldWidget.pageSize) {
        _controller.pageSize = widget.pageSize;
      }
      if (isSorted || widget.page != oldWidget.page) {
        _controller.goToPage(widget.page);
      }
    });
    if (widget.page != oldWidget.page && _controller.page != page) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToStart();
      });
    }
    for (final (space, before, now) in [
      (_arrows, oldWidget.detailBuilder, widget.detailBuilder),
      (_checks, oldWidget.selected, widget.selected),
    ]) {
      if ((before == null) == (now == null)) continue;
      final motion = motionIn(context, BaseLook.of(context).slowMotion);
      space.animateTo(
        now == null ? 0 : 1,
        duration: timeOf(motion),
        curve: curveOf(motion),
      );
    }
  }

  /// Does something that can change the rows on the page.
  void _change(VoidCallback change) {
    final before = _pageIds;
    final focused = before.indexWhere((id) => _nodes[id]?.hasFocus ?? false);
    change();
    final now = _pageIds;
    // Nobody can go to a row that is on its way out.
    for (final id in {...before}.difference({...now})) {
      _nodes.remove(id)?.canRequestFocus = false;
    }
    if (focused < 0 || now.isEmpty || now.contains(before[focused])) return;
    // The one in its place gets the focus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nodes[now[min(focused, now.length - 1)]]?.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _arrows.dispose();
    _checks.dispose();
    _scroll.dispose();
    _current.dispose();
    super.dispose();
  }

  /// Selects a row, or not any more. With Shift, everything between that and
  /// the last one becomes the same.
  void _toggle(Object id) {
    final ids = _pageIds;
    final here = ids.indexOf(id), last = ids.indexOf(_last ?? id);
    final isRange = HardwareKeyboard.instance.isShiftPressed && last >= 0;
    _last = id;
    _select(
      isRange ? ids.sublist(min(here, last), max(here, last) + 1) : [id],
      isOn: !widget.selected!.contains(id),
    );
  }

  void _select(List<Object> ids, {required bool isOn}) {
    final selected = {...widget.selected!};
    isOn ? selected.addAll(ids) : selected.removeAll(ids);
    widget.onSelectedChanged!(selected);
  }

  void _sortBy(int column) {
    final page = _controller.page;
    setState(() => _change(() => _controller.sort('$column')));
    widget.onSortChanged?.call(_sort);
    if (_controller.page != page) widget.onPageChanged?.call(_controller.page);
  }

  void _goTo(int page) {
    setState(() {
      _change(() => _controller.goToPage(page));
      _hasTurned = true;
    });
    // The new rows start at the top, also if that is above the window.
    _scrollToStart();
    final motion = slideIn(context, BaseLook.of(context).slowMotion);
    Scrollable.ensureVisible(
      context,
      duration: timeOf(motion),
      curve: curveOf(motion),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
    widget.onPageChanged?.call(_controller.page);
  }

  void _scrollToStart() {
    if (_scroll.offset <= 0) return;
    final motion = slideIn(context, BaseLook.of(context).slowMotion);
    final time = timeOf(motion);
    time == Duration.zero
        ? _scroll.jumpTo(0)
        : _scroll.animateTo(0, duration: time, curve: curveOf(motion));
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final id = _current.value, keyboard = HardwareKeyboard.instance;
    if (event is KeyUpEvent || !(_nodes[id]?.hasPrimaryFocus ?? false)) {
      return KeyEventResult.ignored;
    }
    final hasCommand = keyboard.isControlPressed || keyboard.isMetaPressed;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final opens = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => !isRtl,
      LogicalKeyboardKey.arrowLeft => isRtl,
      _ => null,
    };
    if (opens != null && !hasCommand && _hasDetail(id!)) {
      if (_open.contains(id) == opens) return KeyEventResult.ignored;
      _toggleDetail(id);
      return KeyEventResult.handled;
    }
    if (!_canSelect) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.space && !hasCommand) {
      if (event is KeyDownEvent) _toggle(id!);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyA && hasCommand) {
      if (event is KeyDownEvent) _select(_pageIds, isOn: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  bool _hasDetail(Object id) => _controller.pageRows.any(
    (row) =>
        _idOf(row) == id && widget.detailBuilder?.call(context, row) != null,
  );

  @override
  Widget build(BuildContext context) {
    final StyledDataTable<T>(:columns, :selected, :pageSize) = widget;
    final words = RawWidgetsLocalizations.of(context);
    final look = _look ??= TableLook.of(
      context,
      style: widget.style,
      headerStyle: widget.headerStyle,
      rowStyle: widget.rowStyle,
    );
    final spaces = look.spacesFor([
      for (final column in columns)
        (
          label: column.label,
          width: column.width,
          flex: column.flex,
          alignment: column.alignment,
          isNumeric: column.isNumeric,
          canSort: column.sortKey != null,
        ),
    ]);
    final rows = _controller.pageRows, ids = _pageIds;
    final count = ids.where((id) => selected?.contains(id) ?? false).length;
    final (:arrows, :checks) = _spacesIn(context);
    final arrowWidth = InnerButton.extentIn(context).width;
    final box = TableBox(
      look: look,
      // Then everybody can see that it is empty without any scrolling.
      least: rows.isEmpty ? 0 : look.leastFor(spaces),
      leads: [
        if (rows.isNotEmpty) ...[
          if (arrows != null) (arrows, arrowWidth),
          if (checks != null) (checks, checkboxWidth(context)),
        ],
      ],
      controller: _scroll,
      semanticLabel: widget.semanticLabel,
      isFocusable: !_canSelect && widget.onRowPressed == null,
      header: HeaderRow(
        look: look,
        columns: spaces,
        leads: [?arrows, ?checks],
        firsts: [
          if (arrows != null) SizedBox(width: arrowWidth),
          if (checks != null)
            _checkbox(
              value: count == 0
                  ? false
                  : count == ids.length
                  ? true
                  : null,
              onChanged: _canSelect && ids.isNotEmpty
                  ? (_) => _select(ids, isOn: count < ids.length)
                  : null,
              label: words.selectAllButtonLabel,
            ),
        ],
        labels: [
          for (final (index, column) in columns.indexed)
            HeaderLabel(
              look: look,
              column: spaces.all[index],
              label: column.label,
              sort: _controller.sortOf('$index'),
              onSort: column.sortKey == null ? null : () => _sortBy(index),
            ),
        ],
      ),
      rows: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _onKey,
        child: RawRovingFocusGroup(
          orientation: Axis.vertical,
          loop: false,
          child: MovingRows(
            motion: look.base.slowMotion,
            ground: look.ground,
            children: [
              for (final (index, row) in rows.indexed)
                _rowOf(
                  row,
                  index,
                  look: look,
                  spaces: spaces,
                  isLast: index == rows.length - 1,
                ),
              if (rows.isEmpty)
                Part(
                  key: const PartKey(StyledDataTable),
                  look: look.row(isLast: true),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        widget.emptyText ?? words.noResultsLabel,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Place(
      look: look.box,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(child: box),
          ComeAndGo(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (pageSize != null && _controller.pageCount > 1)
                _Pager(
                  key: const PartKey('pager'),
                  page: _controller.page,
                  pageCount: _controller.pageCount,
                  pageSize: pageSize,
                  count: _controller.filteredRows.length,
                  isLive: _hasTurned,
                  onPage: _goTo,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// How open the space for the arrows and the one for the checkboxes is, if
  /// there are any.
  ({Animation<double>? arrows, Animation<double>? checks}) _spacesIn(
    BuildContext context,
  ) {
    Animation<double>? openOf(AnimationController space, Object? now) =>
        // For somebody who wants less motion, nothing moves to the side.
        !canSlide(context)
        ? now == null
              ? null
              : kAlwaysCompleteAnimation
        : now == null && space.value == 0
        ? null
        : space;
    return (
      arrows: openOf(_arrows, widget.detailBuilder),
      checks: openOf(_checks, widget.selected),
    );
  }

  Widget _checkbox({
    required bool? value,
    required ValueChanged<bool>? onChanged,
    required String label,
  }) => FadeTransition(
    opacity: _checks,
    child: StyledCheckbox(
      value: value,
      onChanged: onChanged,
      semanticLabel: label,
    ),
  );

  Widget _rowOf(
    T row,
    int index, {
    required TableLook look,
    required ColumnSpaces spaces,
    required bool isLast,
  }) {
    final StyledDataTable<T>(:columns, :selected) = widget;
    final id = _idOf(row), isSelected = selected?.contains(id);
    final canPress = widget.onRowPressed != null, canSelect = _canSelect;
    final texts = [for (final column in columns) column.textOf(row)];
    final (:arrows, :checks) = _spacesIn(context);
    final hasOwnCells = columns.any((column) => column.cellBuilder != null);
    final detail = widget.detailBuilder?.call(context, row);
    final isOpen = detail != null && _open.contains(id);
    // Then a tap on the row does what its arrow does.
    final opensDetail = detail != null && !canPress && !canSelect;

    Widget cells(BuildContext context) => CellRow(
      columns: spaces,
      leads: [?arrows, ?checks],
      children: [
        if (arrows != null)
          FadeTransition(
            opacity: arrows,
            child: _DetailArrow(
              isOpen: isOpen,
              label: texts.first,
              isOnlyShown: opensDetail,
              onPressed: detail == null ? null : () => _toggleDetail(id),
            ),
          ),
        if (checks != null)
          // The keyboard uses the row for that. If a tap on the row does the
          // same, everything else does, too.
          ExcludeFocus(
            child: ExcludeSemantics(
              excluding: canSelect && !canPress,
              child: IgnorePointer(
                ignoring: canSelect && !canPress,
                child: _checkbox(
                  value: isSelected ?? false,
                  onChanged: canSelect ? (_) => _toggle(id) : null,
                  label: texts.first,
                ),
              ),
            ),
          ),
        for (final (index, column) in columns.indexed)
          CellText(
            column: spaces.all[index],
            child: switch (column.cellBuilder) {
              final build? => _OwnMoves(child: build(context, row)),
              null => Text(texts[index]),
            },
          ),
      ],
    );
    Style lookIn(Set<WidgetState> states) =>
        look.row(isLast: isLast, states: states);

    /// What somebody can do with the row.
    Widget button(
      FocusNode node,
      Opener opener,
      Widget Function(BuildContext context, Set<WidgetState> states) builder, [
      ValueChanged<Set<WidgetState>>? onStatesChanged,
    ]) => canPress || opensDetail
        ? OuterButton(
            onPressed: canPress
                ? () => widget.onRowPressed!(row)
                : () => _toggleDetail(id),
            selected: isSelected,
            isOpen: opensDetail ? isOpen : null,
            onStatesChanged: onStatesChanged,
            focusNode: node,
            opener: opener,
            builder: builder,
          )
        : canSelect
        ? RawButton(
            role: RawButtonRole.checkbox,
            checked: isSelected,
            selected: isSelected ?? false,
            mergeSemantics: false,
            onPressed: () => _toggle(id),
            onStatesChanged: onStatesChanged,
            focusNode: node,
            builder: (context, states, _) => builder(context, states),
          )
        : Semantics(
            container: true,
            child: Builder(
              builder: (context) => builder(context, {
                if (isSelected ?? false) WidgetState.selected,
              }),
            ),
          );

    return _DataRow(
      key: PartKey(id),
      id: id,
      order: index,
      nodes: _nodes,
      current: _current,
      // Nobody knows whether something that the app builds stays the same.
      from: hasOwnCells || detail != null
          ? Object()
          : (
              row,
              look,
              spaces,
              (arrows, checks),
              texts.join('\n'),
              (isLast, isSelected, canPress, canSelect),
            ),
      builder: (node, opener) => arrows == null
          ? button(
              node,
              opener,
              (context, states) => Part(
                look: lookIn(states),
                states: states,
                opener: opener,
                child: cells(context),
              ),
            )
          : _OpeningRow(
              look: lookIn,
              base: look.base,
              isSelected: isSelected ?? false,
              isOpen: isOpen,
              node: node,
              opener: opener,
              button: button,
              cells: cells,
              detail: detail == null
                  ? null
                  : CellRow(
                      columns: const ColumnSpaces([ColumnSpace()]),
                      leads: [arrows, ?checks],
                      children: [
                        SizedBox(width: InnerButton.extentIn(context).width),
                        if (checks != null)
                          SizedBox(width: checkboxWidth(context)),
                        _OwnMoves(child: detail),
                      ],
                    ),
            ),
    );
  }
}

/// One of the rows, and its focus.
///
/// If something changes in one of them, or if they only go to other places, all
/// others stay as they are. So that is also fast for a hundred rows.
class _DataRow extends StatefulWidget {
  const _DataRow({
    super.key,
    required this.id,
    required this.order,
    required this.nodes,
    required this.current,
    required this.from,
    required this.builder,
  });

  final Object id;
  final int order;

  /// The focus of all rows, and the last one that had it.
  final Map<Object, FocusNode> nodes;
  final ValueNotifier<Object?> current;

  /// Everything that is in the row. It is only built again if this changes.
  final Object from;
  final Widget Function(FocusNode node, Opener opener) builder;

  @override
  State<_DataRow> createState() => _DataRowState();
}

class _DataRowState extends State<_DataRow> {
  final _node = FocusNode();
  final _opener = Opener();
  late Widget _built = widget.builder(_node, _opener);

  @override
  void initState() {
    super.initState();
    _node.addListener(() {
      if (_node.hasPrimaryFocus) widget.current.value = widget.id;
    });
    widget.nodes[widget.id] = _node;
  }

  @override
  void didUpdateWidget(_DataRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.from != oldWidget.from) _built = widget.builder(_node, _opener);
    // It may have been on its way out.
    if (widget.nodes[widget.id] == _node) return;
    widget.nodes[widget.id] = _node..canRequestFocus = true;
  }

  @override
  void dispose() {
    if (widget.nodes[widget.id] == _node) widget.nodes.remove(widget.id);
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.current,
    builder: (context, current, child) => RawRovingFocusItem(
      focusNode: _node,
      order: widget.order,
      selected: current == widget.id,
      child: child!,
    ),
    child: _built,
  );
}

/// The arrow that opens a row, or an empty space in one that has nothing inside.
/// With the keyboard, the row does that.
class _DetailArrow extends StatelessWidget {
  const _DetailArrow({
    required this.isOpen,
    required this.label,
    required this.isOnlyShown,
    required this.onPressed,
  });

  final bool isOpen;
  final String label;

  /// Whether a tap on the row does the same.
  final bool isOnlyShown;

  /// What a tap does. Without that, there is nothing to open.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final look = InnerButton.lookIn(context);
    // All rows are as high, with or without an arrow.
    return SizedBox.square(
      dimension: InnerButton.extentIn(context).width,
      child: LazyContainer(
        style: Style(motion: look.motion, hidden: look.hidden),
        startsHidden: false,
        hidden: onPressed == null,
        child: onPressed == null
            ? null
            : ExcludeSemantics(
                excluding: isOnlyShown,
                child: IgnorePointer(
                  ignoring: isOnlyShown,
                  child: InnerButton(
                    isFocusable: false,
                    isOpen: isOpen,
                    onPressed: onPressed,
                    semanticLabel: [
                      label,
                      // VoiceOver doesn't know there what is open.
                      if (isOnIPhone)
                        isOpen
                            ? words.expandedIconTapHint
                            : words.collapsedIconTapHint,
                    ].join(', '),
                    icon: TurningArrow(
                      isOpen: isOpen,
                      closedTurns: isRtl ? 0.25 : -0.25,
                      openTurns: 0,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// A row that can have something inside, which opens below its cells.
///
/// All of that is one box, so what the row looks like is around both. But only
/// the cells are the button.
class _OpeningRow extends StatefulWidget {
  const _OpeningRow({
    required this.look,
    required this.base,
    required this.isSelected,
    required this.isOpen,
    required this.node,
    required this.opener,
    required this.button,
    required this.cells,
    required this.detail,
  });

  final Style Function(Set<WidgetState> states) look;
  final BaseLook base;
  final bool isSelected, isOpen;

  /// The focus of the row.
  final FocusNode node;

  /// What finds its box.
  final Opener opener;

  /// Builds what somebody can tap on.
  final Widget Function(
    FocusNode node,
    Opener opener,
    Widget Function(BuildContext context, Set<WidgetState> states) builder,
    ValueChanged<Set<WidgetState>> onStatesChanged,
  )
  button;

  final WidgetBuilder cells;

  /// What is inside, if there is anything.
  final Widget? detail;

  @override
  State<_OpeningRow> createState() => _OpeningRowState();
}

class _OpeningRowState extends State<_OpeningRow> {
  /// The states of the button.
  Set<WidgetState> _states = const {};

  /// What is inside once somebody has opened it. If the app takes that away, it
  /// closes first.
  late Widget? _detail = widget.isOpen ? widget.detail : null;

  /// Whether it is open from the start. Otherwise, it opens in front of
  /// somebody, also if the app only has something inside later.
  late bool _startsOpen = widget.isOpen;

  /// Whether there is nothing to see of the detail any more.
  bool _isShut = false;

  /// The focus of everything in the detail.
  final _inside = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void didUpdateWidget(_OpeningRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _startsOpen = false;
    if (widget.isOpen) {
      _isShut = false;
    } else if (_inside.hasFocus) {
      widget.node.requestFocus();
    }
    if (widget.isOpen || _detail != null) {
      _detail = widget.detail ?? (_isShut ? null : _detail);
    }
  }

  @override
  void dispose() {
    _inside.dispose();
    super.dispose();
  }

  void _onEnd() {
    if (widget.isOpen || _isShut) return;
    setState(() {
      _isShut = true;
      _detail = widget.detail;
    });
  }

  @override
  Widget build(BuildContext context) {
    final _OpeningRow(:base, :isOpen) = widget;
    final states = {..._states, if (widget.isSelected) WidgetState.selected};
    final look = widget.look(states);
    final padding = paddingOf(context, look);
    return Part(
      look: lookInside(
        look,
        isWide: true,
        hasHeight: false,
        isAligned: false,
      ).merge(Style(margin: look.margin, padding: EdgeInsets.zero)),
      states: states,
      ground: base.inside(look).page,
      opener: widget.opener,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.button(
            widget.node,
            widget.opener,
            (context, _) => Part(
              look: Style(
                height: look.height,
                minHeight: look.minHeight,
                maxHeight: look.maxHeight,
                padding: look.padding,
                childAlignment: look.childAlignment,
                motion: look.motion,
              ),
              child: widget.cells(context),
            ),
            (states) => setState(() => _states = states),
          ),
          if (_detail case final detail?)
            IgnorePointer(
              ignoring: !isOpen,
              child: ExcludeSemantics(
                excluding: !isOpen,
                child: MovingBox(
                  hidden: !isOpen,
                  startsHidden: !_startsOpen,
                  onEnd: _onEnd,
                  style: Style(
                    clipBehavior: Clip.hardEdge,
                    motion: motionIn(context, base.slowMotion),
                    hidden: const Style(height: 0, opacity: 0),
                  ),
                  child: TickerMode(
                    enabled: !_isShut,
                    child: Focus(
                      focusNode: _inside,
                      includeSemantics: false,
                      descendantsAreFocusable: isOpen,
                      child: StaysInView(
                        child: Padding(
                          padding: padding.copyWith(
                            top: 0,
                            bottom: max(12, padding.bottom),
                          ),
                          child: Semantics(
                            container: true,
                            explicitChildNodes: true,
                            child: detail,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Lets something in a cell, such as a `StyledSegmentedButton`, go from one of
/// its parts to the next with the arrow keys.
///
/// In ui_core 3.13, they only ask what is around all rows, which doesn't know
/// anything about the cell.
class _OwnMoves extends StatelessWidget {
  const _OwnMoves({required this.child});

  static final _actions = {RawRovingFocusIntent: _OwnMove()};

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Actions(actions: _actions, child: child);
}

class _OwnMove extends Action<RawRovingFocusIntent> {
  @override
  bool isEnabled(RawRovingFocusIntent intent) =>
      callingAction?.isEnabled(intent) ?? false;

  @override
  Object? invoke(RawRovingFocusIntent intent) => callingAction?.invoke(intent);
}

/// Says which rows there are, and goes to the page before and after them.
class _Pager extends StatelessWidget {
  const _Pager({
    super.key,
    required this.page,
    required this.pageCount,
    required this.pageSize,
    required this.count,
    required this.isLive,
    required this.onPage,
  });

  final int page, pageCount, pageSize, count;

  /// Whether a screen reader says it when it changes.
  final bool isLive;

  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final first = page * pageSize + 1, last = min(first + pageSize - 1, count);
    final text = [
      if (first < last) words.formatDecimal(first),
      words.positionLabel(last, count),
    ].join('–');
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: PageButtons(
        onPrevious: page == 0 ? null : () => onPage(page - 1),
        onNext: page == pageCount - 1 ? null : () => onPage(page + 1),
        builder: (context, previous, next) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Semantics(
                container: true,
                liveRegion: isLive,
                child: Changing(
                  value: text,
                  order: page,
                  motion: BaseLook.of(context).slowMotion,
                  child: Text(
                    text,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            previous,
            next,
          ],
        ),
      ),
    );
  }
}
