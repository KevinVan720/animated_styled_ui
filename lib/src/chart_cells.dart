import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A cell of a heatmap: its place, and how high its number is, from 0 to 1. If
/// it has none, it is not [there]. It is [picked] while somebody points at it.
typedef CellMark = ({
  Object row,
  Object column,
  double value,
  double there,
  double picked,
});

/// Boxes in rows and columns.
///
/// The style of the box around them is the look of the highest one. All others
/// are closer to the color of the page.
class CellsPainter extends MarksPainter<CellsPainter> {
  /// Creates the cells.
  const CellsPainter({
    required super.canMove,
    required this.rows,
    required this.columns,
    required this.cells,
    required this.space,
    required this.ground,
    required this.pickedLook,
  });

  /// The rows from the bottom, and the columns from the start.
  final AxisPlaces rows, columns;

  /// The cells, in any order.
  final List<CellMark> cells;

  /// The space around each cell.
  final EdgeInsets space;

  /// The color of the page.
  final Color ground;

  /// The look of the one that somebody points at.
  final Style pickedLook;

  /// How much of the color the lowest one has.
  static const _least = 0.1;

  /// Their borders are drawn together with them.
  @override
  void paintOver(Canvas canvas, StyledBox box) {}

  @override
  List<Object?> get parts => [
    rows,
    columns,
    space,
    ground,
    pickedLook,
    ...cells,
  ];

  @override
  CellsPainter without(Set<Object> keys) => CellsPainter(
    canMove: canMove,
    rows: rows,
    columns: columns,
    cells: [
      for (final cell in cells) keys.contains(cell.row) ? _gone(cell) : cell,
    ],
    space: space,
    ground: ground,
    pickedLook: pickedLook,
  );

  /// A cell that isn't there yet, or not any more.
  static CellMark _gone(CellMark cell) => (
    row: cell.row,
    column: cell.column,
    value: cell.value,
    there: 0,
    picked: 0,
  );

  @override
  CellsPainter moveTo(CellsPainter next, double t) {
    final before = {for (final cell in cells) (cell.row, cell.column): cell};
    final after = {
      for (final cell in next.cells) (cell.row, cell.column): cell,
    };
    final columnPairs = columns.pairsWith(next.columns);
    return CellsPainter(
      canMove: true,
      rows: rows.moveTo(next.rows, t),
      columns: columns.moveTo(next.columns, t),
      cells: [
        for (final row in rows.pairsWith(next.rows))
          for (final column in columnPairs)
            if ((before[(row.from, column.from)], after[(row.to, column.to)])
                case (final a, final b) when a != null || b != null)
              if ((a ?? _gone(b!), b ?? _gone(a!)) case (final a, final b))
                (
                  row: row.key,
                  column: column.key,
                  value: between(a.value, b.value, t),
                  there: between(a.there, b.there, t),
                  picked: between(a.picked, b.picked, t),
                ),
      ],
      space: EdgeInsets.lerp(space, next.space, t)!,
      ground: Color.lerp(ground, next.ground, t)!,
      pickedLook: Style.lerp(pickedLook, next.pickedLook, t),
    );
  }

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :style, :textDirection) = box;
    final all = Offset.zero & size;
    void draw(CellMark cell, MarkPart part) {
      final x = columns.at[cell.column]!, y = rows.at[cell.row]!;
      final rect = space.deflateRect(
        Rect.fromCenter(
          center: Offset(
            (textDirection == TextDirection.rtl ? 1 - x : x) * size.width,
            (1 - y) * size.height,
          ),
          width: columns.unit * size.width,
          height: rows.unit * size.height,
        ),
      );
      final look = cell.picked == 0
          ? style
          : Style.lerp(style, pickedLook, cell.picked);
      paintMark(
        canvas,
        rect,
        Style(
          color: shadeOf(look, cell.value, ground),
          overlayColor: look.overlayColor,
          shape: look.shape,
          side: look.side,
          shadows: look.shadows,
          // The one of the box is this one, which draws all of them.
          painter: pickedLook.painter,
        ),
        opacity: cell.there,
        hovered: cell.picked,
        direction: textDirection,
        only: part,
      );
    }

    canvas.save();
    // Some come from beside the chart, or go there.
    if (rows.areMoving || columns.areMoving) canvas.clipRect(all);
    for (final part in MarkPart.besideOthers) {
      // The one that somebody points at is in front of the others.
      for (final isPicked in [false, true]) {
        for (final cell in cells) {
          if (cell.picked > 0 == isPicked && cell.there > 0) draw(cell, part);
        }
      }
    }
    canvas.restore();
  }

  /// The color of a cell with this [value] in front of the color of a page.
  static Color? shadeOf(Style look, double value, Color ground) {
    final Style(:color, :gradient) = look;
    final share = _least + (1 - _least) * value;
    final plain = color == null ? null : Color.lerp(ground, color, share);
    if (gradient == null) return plain;
    // The colors of a gradient are the ones from the lowest to the highest.
    final shade = colorIn(gradient, value);
    return plain == null ? shade : BaseLook.blend(shade, plain);
  }
}
