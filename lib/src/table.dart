import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/cell_row.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:animated_styled_ui/src/sideways.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What an app says about a column of a table.
typedef ColumnFacts = ({
  String label,
  double? width,
  double flex,
  AlignmentGeometry? alignment,
  bool isNumeric,
  bool canSort,
});

/// What the parts of a table look like.
///
/// This stays the same as long as nothing around the table changes.
class TableLook {
  /// Finds out what a table looks like at this place.
  factory TableLook.of(
    BuildContext context, {
    required Style? style,
    required Style? headerStyle,
    required Style? rowStyle,
  }) {
    final base = BaseLook.of(context);
    final box = lookOf(
      context,
      base: base,
      plain: Style(
        color: base.surface,
        shape: base.cornersAroundRows,
        side: BorderSide(color: base.onSurface.withValues(alpha: 0.14)),
        clipBehavior: Clip.antiAlias,
        textStyle: TextStyle(color: base.onSurface),
        motion: base.motion,
      ),
      kind: (theme) => theme.boxes,
      part: (theme) => theme.table,
      own: style,
    );
    return TableLook._(context, box, base.inside(box), headerStyle, rowStyle);
  }

  TableLook._(
    this._context,
    this.box,
    this.base,
    this._headerStyle,
    this._rowStyle,
  );

  final BuildContext _context;

  /// The box around all of it.
  final Style box;

  /// The colors and sizes in there.
  final BaseLook base;

  final Style? _headerStyle, _rowStyle;

  /// What is behind a row that moves in front of the others. Only a plain color
  /// looks right everywhere.
  Color? get ground => switch (box) {
    Style(:final color?, gradient: null, image: null) when color.a == 1 =>
      color,
    _ => null,
  };

  /// The row with the names of the columns.
  late final header = lookOf(
    _context,
    base: base,
    plain: Style(
      minHeight: max(40, base.target),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: base.tint(0),
      shape: Border(bottom: BorderSide(color: base.tint(0.14))),
      textStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: base.tint(0.7),
      ),
      motion: base.motion,
    ),
    part: (theme) => theme.tableHeader,
    own: _headerStyle,
  );

  /// The name of a column that somebody can tap.
  ///
  /// The rest of the header doesn't answer to that. So this is what gets the
  /// styles for the states.
  Style headerButton(Set<WidgetState> states) {
    Style? answers(Style? style) => style == null
        ? null
        : Style(
            motion: style.motion,
            hovered: style.hovered,
            focused: style.focused,
            pressed: style.pressed,
            selected: style.selected,
          );
    return lookOf(
      _context,
      base: base.inside(header),
      plain: Style(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        color: base.tint(0),
        shape: base.corners(0.75),
        motion: base.motion,
        focused: base.inside(header).focusLine(),
        selected: Style(textStyle: TextStyle(color: base.inside(header).ink)),
      ),
      part: (theme) => answers(theme.tableHeader),
      own: answers(_headerStyle),
      states: states,
      answersTo: answersToPress,
    );
  }

  /// How far the button for a name reaches into the space beside its column.
  late final double bleed = paddingOf(_context, headerButton(const {})).left;

  final _rows = <int, Style>{};

  /// One of the other rows. There is no line below the last one.
  ///
  /// Many rows look the same, so this only finds it out once.
  Style row({required bool isLast, Set<WidgetState> states = const {}}) {
    final number = states.fold(
      isLast ? 1 : 0,
      (sum, state) => sum | 2 << state.index,
    );
    return _rows[number] ??= lookOf(
      _context,
      base: base,
      plain: Style(
        minHeight: max(44, base.target),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: base.tint(0),
        shape: isLast
            ? _lastShape
            : Border(bottom: BorderSide(color: base.tint(0.1))),
        motion: base.motion,
        focused: base.focusLine(),
        selected: Style(color: base.accent.withValues(alpha: 0.12)),
      ),
      part: (theme) => theme.tableRow,
      own: _rowStyle,
      states: states,
      answersTo: answersToPress,
    );
  }

  /// The box cuts off the corners of the last row. So a line around that has to
  /// have the same ones.
  ShapeBorder get _lastShape {
    final corners = switch (box.shape) {
      RoundedRectangleBorder(:final borderRadius)
          when paddingOf(_context, box) == EdgeInsets.zero =>
        borderRadius.resolve(Directionality.of(_context)),
      _ => BorderRadius.zero,
    };
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        bottomLeft: corners.bottomLeft,
        bottomRight: corners.bottomRight,
      ),
    );
  }

  /// How much space the [columns] get. Each of them has enough for the longest
  /// word of its name, and for some letters.
  ColumnSpaces spacesFor(List<ColumnFacts> columns) {
    final scaler = MediaQuery.textScalerOf(_context);
    final letters = lettersOf(_context).merge(box.textStyle);
    double sizeIn(Style look) =>
        scaler.scale(letters.merge(look.textStyle).fontSize ?? 14);
    final size = sizeIn(row(isLast: true));
    // Large letters don't make a wide column even wider. Otherwise, it could
    // fill a phone, and nobody would see that there are other ones.
    final usual = letters.merge(row(isLast: true).textStyle).fontSize ?? 14;
    final smallest = columns.fold(
      double.infinity,
      (least, column) => column.flex < least ? column.flex : least,
    );
    double wordOf(ColumnFacts column) =>
        widestWordOf(_context, column.label, letters.merge(header.textStyle)) +
        (column.canSort ? HeaderLabel.arrowSpace : 0);

    // Otherwise, words that fit into it would break if letters are larger.
    final growth = max(1.0, size / usual);
    return ColumnSpaces([
      for (final column in columns)
        ColumnSpace(
          width: switch (column.width) {
            null => null,
            final width => width * growth,
          },
          flex: column.flex,
          least: column.width != null
              ? 0
              : max(
                  wordOf(column),
                  (column.isNumeric ? 3 : 5) *
                      (size + usual * min(column.flex / smallest - 1, 1)),
                ),
          isNumeric: column.isNumeric,
          // The last digits of numbers are below each other.
          alignment:
              column.alignment ??
              (column.isNumeric
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart),
        ),
    ]);
  }

  /// How much space a row needs for these [columns].
  double leastFor(ColumnSpaces columns) =>
      columns.least +
      max(
        paddingOf(_context, header).horizontal,
        paddingOf(_context, row(isLast: true)).horizontal,
      );
}

/// The box around a table, without its margin. Whatever doesn't fit into it can
/// be scrolled.
///
/// If it is too low, its rows go up and down below the header. If it is too
/// narrow, all of it goes to the side.
class TableBox extends StatefulWidget {
  /// Creates a box for the [header] and the [rows].
  const TableBox({
    super.key,
    required this.look,
    required this.least,
    this.leads = const [],
    this.controller,
    this.semanticLabel,
    this.isFocusable = true,
    required this.header,
    required this.rows,
  });

  /// What it looks like.
  final TableLook look;

  /// How wide all of it is at least, without what is in front of the columns.
  final double least;

  /// The spaces in front of the columns: how open each of them is, and how wide
  /// something in it is.
  final List<(Animation<double> open, double width)> leads;

  /// Scrolls the rows.
  final ScrollController? controller;

  /// What a screen reader calls it.
  final String? semanticLabel;

  /// Whether the keyboard can scroll the rows. If it can go from one to the
  /// next, it doesn't have to.
  final bool isFocusable;

  /// The names of the columns. They stay at the top.
  final Widget header;

  /// Everything below them.
  final Widget rows;

  @override
  State<TableBox> createState() => _TableBoxState();
}

class _TableBoxState extends State<TableBox> {
  final _sideways = ScrollController(keepScrollOffset: false);
  ScrollController? _own;

  @override
  void dispose() {
    _sideways.dispose();
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TableLook(box: look, :base) = widget.look;
    final down =
        widget.controller ??
        (_own ??= ScrollController(keepScrollOffset: remembersPlace(context)));
    return Part(
      look: lookInside(look),
      ground: base.page,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        child: WithScrollbar(
          controller: down,
          axis: Axis.vertical,
          depth: 1,
          isFocusable: widget.isFocusable,
          child: WithScrollbar(
            controller: _sideways,
            axis: Axis.horizontal,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                for (final (open, _) in widget.leads) open,
              ]),
              builder: (context, child) => Sideways(
                controller: _sideways,
                least: widget.leads.fold(widget.least, (sum, lead) {
                  final (open, width) = lead;
                  return sum + CellRow.leadSpaceFor(width) * open.value;
                }),
                child: child!,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  widget.header,
                  Flexible(
                    child: SingleChildScrollView(
                      controller: down,
                      child: widget.rows,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The row with the names of the columns.
class HeaderRow extends StatelessWidget {
  /// Creates a header with some [labels].
  const HeaderRow({
    super.key,
    required this.look,
    required this.columns,
    this.leads = const [],
    this.firsts = const [],
    required this.labels,
  });

  /// What it looks like.
  final TableLook look;

  /// How much space the columns get.
  final ColumnSpaces columns;

  /// What is in front of the first name.
  final List<Widget> firsts;

  /// How open the space for each of the [firsts] is.
  final List<Animation<double>> leads;

  /// The name of each column, a [HeaderLabel].
  final List<Widget> labels;

  @override
  Widget build(BuildContext context) => Part(
    look: look.header,
    ground: look.base.inside(look.header).page,
    child: CellRow(
      columns: columns,
      leads: leads,
      bleed: look.bleed,
      hasWholePixels: true,
      children: [...firsts, ...labels],
    ),
  );
}

/// The name of a column.
class HeaderLabel extends StatelessWidget {
  /// Creates the name of a column. With [onSort], somebody can sort by it.
  const HeaderLabel({
    super.key,
    required this.look,
    required this.column,
    required this.label,
    this.sort,
    this.onSort,
  });

  /// What it looks like.
  final TableLook look;

  /// The space of the column.
  final ColumnSpace column;

  /// Its name.
  final String label;

  /// How the rows are sorted by this column, if they are.
  final RawSortDirection? sort;

  /// Sorts by it.
  final VoidCallback? onSort;

  /// How much space the arrow needs.
  static const arrowSpace = 18.0;

  @override
  Widget build(BuildContext context) {
    final name = CellText(column: column, child: Text(label));
    if (onSort == null) {
      return Semantics(
        container: true,
        header: true,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: look.bleed, vertical: 5),
          child: name,
        ),
      );
    }
    final direction = Directionality.of(context);
    final x = column.alignment.resolve(direction).x;
    final isAtEnd = direction == TextDirection.rtl ? x < 0 : x > 0;
    return RawPressableHeading(
      child: RawTapTargetPadding(
        child: RawButton(
          onPressed: onSort,
          selected: sort != null,
          semanticLabel: label,
          semanticValue: switch (sort) {
            final sort? => RawWidgetsLocalizations.of(
              context,
            ).dataTableSortedHint(sort),
            null => null,
          },
          excludeSemantics: true,
          builder: (context, states, _) {
            final arrow = SizedBox(
              width: arrowSpace,
              child: Align(
                alignment: isAtEnd
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                widthFactor: 1,
                // It can be higher than a small name. But then this name wouldn't
                // be on a line with those of the other columns.
                heightFactor: 0,
                child: _SortArrow(
                  sort: sort,
                  isHovered: states.contains(WidgetState.hovered),
                ),
              ),
            );
            return Part(
              look: look.headerButton(states),
              states: states,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isAtEnd) arrow,
                  Flexible(child: name),
                  if (!isAtEnd) arrow,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Points up if the smallest one is at the top. Otherwise, it is upside down.
class _SortArrow extends StatelessWidget {
  const _SortArrow({required this.sort, required this.isHovered});

  final RawSortDirection? sort;
  final bool isHovered;

  @override
  Widget build(BuildContext context) => MovingBox(
    style: Style(
      turns: sort == RawSortDirection.descending ? 0.5 : 0,
      opacity: sort != null
          ? 1
          : isHovered
          ? 0.4
          : 0,
      motion: motionIn(context, BaseLook.of(context).slowMotion),
    ),
    child: const StyledGlyph(RawGlyph.sortAscending, size: 14),
  );
}
