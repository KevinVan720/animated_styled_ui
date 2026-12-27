import 'package:animated_styled_ui/src/cell_row.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/data_table.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/table.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A column of a [StyledTable].
@immutable
class StyledTableColumn {
  /// Creates a column.
  const StyledTableColumn({
    required this.label,
    this.width,
    this.flex = 1,
    this.isNumeric = false,
    this.alignment,
  }) : assert(flex > 0, 'A column needs some space.');

  /// Its name, which is in the header.
  final String label;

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

/// Some rows with the same columns, such as the prices of a few things.
///
/// ```dart
/// StyledTable(
///   semanticLabel: 'Shopping list',
///   columns: const [
///     StyledTableColumn(label: 'Item', flex: 2),
///     StyledTableColumn(label: 'Amount', isNumeric: true),
///   ],
///   rows: [
///     for (final item in items) [Text(item.name), Text('${item.amount}')],
///   ],
/// )
/// ```
///
/// It is as wide as the space that it gets. If that is less than its columns
/// need, for example on a phone or with large letters, somebody can scroll all
/// of it to the side. In a box that is too low, the rows scroll below the
/// header.
///
/// If rows can come and go, give the first cell of each a [Widget.key]. Then a
/// new row opens, and one that is gone closes where it was.
///
/// All rows are built at once. For many of them, or if somebody should be able
/// to sort or select them, use a [StyledDataTable].
class StyledTable extends StatelessWidget {
  /// Creates a table.
  const StyledTable({
    super.key,
    required this.columns,
    required this.rows,
    this.semanticLabel,
    this.style,
    this.headerStyle,
    this.rowStyle,
  });

  /// What each row has, from the start to the end.
  final List<StyledTableColumn> columns;

  /// The cells of each row, one for each of the [columns].
  final List<List<Widget>> rows;

  /// What a screen reader calls the table.
  final String? semanticLabel;

  /// What the box around the table looks like, on top of
  /// [StyledThemeData.table].
  final Style? style;

  /// What the row with the names of the columns looks like, on top of
  /// [StyledThemeData.tableHeader].
  final Style? headerStyle;

  /// What every other row looks like, on top of [StyledThemeData.tableRow].
  final Style? rowStyle;

  @override
  Widget build(BuildContext context) {
    assert(
      rows.every((row) => row.length == columns.length),
      'Each row needs one cell for each column.',
    );
    final look = TableLook.of(
      context,
      style: style,
      headerStyle: headerStyle,
      rowStyle: rowStyle,
    );
    final spaces = look.spacesFor([
      for (final column in columns)
        (
          label: column.label,
          width: column.width,
          flex: column.flex,
          alignment: column.alignment,
          isNumeric: column.isNumeric,
          canSort: false,
        ),
    ]);
    return Place(
      look: look.box,
      child: TableBox(
        look: look,
        least: look.leastFor(spaces),
        semanticLabel: semanticLabel,
        header: HeaderRow(
          look: look,
          columns: spaces,
          labels: [
            for (final (index, column) in columns.indexed)
              HeaderLabel(
                look: look,
                column: spaces.all[index],
                label: column.label,
              ),
          ],
        ),
        rows: ComeAndGo(
          children: [
            for (final (index, cells) in rows.indexed)
              Part(
                key: switch (cells.firstOrNull?.key) {
                  final key? => PartKey(key),
                  null => PartKey(index),
                },
                look: look.row(isLast: index == rows.length - 1),
                child: Semantics(
                  container: true,
                  child: CellRow(
                    columns: spaces,
                    children: [
                      for (final (index, cell) in cells.indexed)
                        CellText(column: spaces.all[index], child: cell),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<String>('columns', columns.map((it) => it.label)))
      ..add(IntProperty('rows', rows.length))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}
