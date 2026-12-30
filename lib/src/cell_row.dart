import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// How much space a column of a table gets, and where its cells are in there.
@immutable
class ColumnSpace {
  /// Creates the space for a column.
  const ColumnSpace({
    this.width,
    this.flex = 1,
    this.least = 0,
    this.alignment = AlignmentDirectional.centerStart,
    this.isNumeric = false,
  });

  /// How wide it always is.
  final double? width;

  /// Without a [width], its share of what is left.
  final double flex;

  /// It never gets less than this.
  final double least;

  /// Where its cells are.
  final AlignmentGeometry alignment;

  /// Whether there are numbers in it.
  final bool isNumeric;

  /// How much it needs.
  double get need => width ?? least;

  @override
  bool operator ==(Object other) =>
      other is ColumnSpace &&
      other.width == width &&
      other.flex == flex &&
      other.least == least &&
      other.alignment == alignment &&
      other.isNumeric == isNumeric;

  @override
  int get hashCode => Object.hash(width, flex, least, alignment, isNumeric);
}

/// The columns of a table, which are the same in each of its rows.
@immutable
class ColumnSpaces {
  /// Creates the space for some columns.
  const ColumnSpaces(this.all);

  /// All of them, from the start to the end.
  final List<ColumnSpace> all;

  /// How much space there is between two of them.
  static const gap = 16.0;

  double get _gaps => gap * max(0, all.length - 1);

  /// How much space all of them need.
  double get least => all.fold(_gaps, (sum, column) => sum + column.need);

  /// How wide each of them is if they have this much [space].
  List<double> widthsIn(double space) {
    final widths = [for (final column in all) column.width ?? 0.0];
    var rest = widths.fold(space - _gaps, (rest, width) => rest - width);
    var open = [
      for (final (index, column) in all.indexed)
        if (column.width == null) index,
    ];
    while (true) {
      final parts = open.fold(0.0, (sum, index) => sum + all[index].flex);
      double shareOf(int index) => max(0, rest * all[index].flex / parts);
      final small = {
        for (final index in open)
          if (shareOf(index) < all[index].least) index,
      };
      if (small.isEmpty) {
        for (final index in open) {
          widths[index] = shareOf(index);
        }
        return widths;
      }
      // Whatever one of them gets on top of its share is missing for the rest.
      for (final index in small) {
        widths[index] = all[index].least;
        rest -= all[index].least;
      }
      open = [
        for (final index in open)
          if (!small.contains(index)) index,
      ];
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ColumnSpaces && listEquals(other.all, all);

  @override
  int get hashCode => Object.hashAll(all);
}

/// The cells of one row, each of them in its column.
class CellRow extends MultiChildRenderObjectWidget {
  /// Puts one of the [children] into each of the [columns].
  const CellRow({
    super.key,
    required this.columns,
    this.leads = const [],
    this.bleed = 0,
    this.hasWholePixels = false,
    required super.children,
  });

  /// The columns of the table.
  final ColumnSpaces columns;

  /// If there is something in front of the columns, such as a checkbox, that is
  /// what the first [children] are. This is how open the space for each of them
  /// is, from 0 to 1.
  final List<Animation<double>> leads;

  /// How much wider the cells are at both sides than their columns.
  final double bleed;

  /// Whether the cells are on whole pixels of the screen. ui_core puts small
  /// buttons there, so then a text that is one is on a line with the others.
  final bool hasWholePixels;

  /// How much space something in front of the columns takes if it is this
  /// [width] and all of the space for it is open.
  static double leadSpaceFor(double width) => _RenderCellRow.spaceFor(width);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCellRow(
    columns,
    leads,
    bleed,
    Directionality.of(context),
    _pixelsIn(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderCellRow)
      ..columns = columns
      ..leads = leads
      ..bleed = bleed
      ..direction = Directionality.of(context)
      ..pixels = _pixelsIn(context);
  }

  double? _pixelsIn(BuildContext context) =>
      hasWholePixels ? MediaQuery.devicePixelRatioOf(context) : null;
}

/// The surroundings of what is in a cell. All digits in a column with numbers
/// are as wide.
class CellText extends StatelessWidget {
  /// Creates the surroundings of what is in a [column].
  const CellText({super.key, required this.column, required this.child});

  /// Where it is.
  final ColumnSpace column;

  /// What is in the cell.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final x = column.alignment.resolve(Directionality.of(context)).x;
    return OtherFont(
      style: column.isNumeric
          ? const TextStyle(fontFeatures: [FontFeature.tabularFigures()])
          : null,
      textAlign: x == 0
          ? TextAlign.center
          : x < 0
          ? TextAlign.left
          : TextAlign.right,
      child: child,
    );
  }
}

class _CellData extends ContainerBoxParentData<RenderBox> {}

class _RenderCellRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CellData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CellData> {
  _RenderCellRow(
    this._columns,
    this._leads,
    this._bleed,
    this._direction,
    this._pixels,
  );

  ColumnSpaces _columns;
  set columns(ColumnSpaces value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  List<Animation<double>> _leads;
  set leads(List<Animation<double>> value) {
    if (listEquals(value, _leads)) return;
    if (attached) _unfollow();
    _leads = value;
    if (attached) _follow();
    markNeedsLayout();
  }

  void _follow() {
    for (final lead in _leads) {
      lead.addListener(markNeedsLayout);
    }
  }

  void _unfollow() {
    for (final lead in _leads) {
      lead.removeListener(markNeedsLayout);
    }
  }

  double _bleed;
  set bleed(double value) {
    if (value == _bleed) return;
    _bleed = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// How many pixels of the screen are in one of ours, if the cells have to be on
  /// whole ones.
  double? _pixels;
  set pixels(double? value) {
    if (value == _pixels) return;
    _pixels = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _CellData) child.parentData = _CellData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _follow();
  }

  @override
  void detach() {
    _unfollow();
    super.detach();
  }

  /// Where the middle of something in front of the columns is, if it is this
  /// wide.
  ///
  /// Somebody sees the 20 pixels in the middle of a checkbox, which are at the
  /// start. The rest is for a finger, and reaches into the padding of the row.
  static double _middleOf(double width) => max(10, width / 2 - 12);

  /// How much of the height it needs. The padding has space for the rest.
  static double _heightOf(double height) => max(0, height - 16);

  /// How much space it takes if that is open. A name that can be tapped reaches
  /// a little out of its column.
  static double spaceFor(double width) => _middleOf(width) + width / 2 + 8;

  /// How much space these take now, if each of them is so wide.
  double _leadWidth(
    List<RenderBox> firsts,
    double Function(RenderBox child) widthOf,
  ) => firsts.indexed.fold(0, (sum, first) {
    final (index, child) = first;
    return sum + spaceFor(widthOf(child)) * _leads[index].value;
  });

  /// What is in front of the cells, and the cells.
  (List<RenderBox>, List<RenderBox>) get _parts {
    final children = getChildrenAsList();
    final count = min(_leads.length, children.length);
    return (children.sublist(0, count), children.sublist(count));
  }

  /// How wide it is if each cell has the width that it wants to have.
  double _widthFor(double Function(RenderBox child) widthOf) {
    final (firsts, cells) = _parts;
    var width =
        ColumnSpaces.gap * max(0, cells.length - 1) +
        _leadWidth(firsts, widthOf);
    var parts = 0.0, part = 0.0;
    for (final (index, cell) in cells.indexed) {
      final column = _columns.all[index];
      if (column.width case final fixed?) {
        width += fixed;
      } else {
        parts += column.flex;
        final need = max(column.least, widthOf(cell) - 2 * _bleed);
        part = max(part, need / column.flex);
      }
    }
    return width + parts * part;
  }

  /// The highest one of all children, if this is the width.
  double _heightFor(
    double width,
    double Function(RenderBox child, double width) heightOf,
  ) {
    final (firsts, cells) = _parts;
    var height = 0.0;
    for (final (index, first) in firsts.indexed) {
      height = max(
        height,
        _heightOf(heightOf(first, double.infinity)) * _leads[index].value,
      );
    }
    final widths = _columns.widthsIn(
      width -
          _leadWidth(
            firsts,
            (child) => child.getMaxIntrinsicWidth(double.infinity),
          ),
    );
    for (final (index, cell) in cells.indexed) {
      height = max(height, heightOf(cell, widths[index] + 2 * _bleed));
    }
    return height;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _columns.least +
      _leadWidth(_parts.$1, (child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widthFor((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(
    width.isFinite ? width : computeMaxIntrinsicWidth(double.infinity),
    (child, width) => child.getMinIntrinsicHeight(width),
  );

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(
    width.isFinite ? width : computeMaxIntrinsicWidth(double.infinity),
    (child, width) => child.getMaxIntrinsicHeight(width),
  );

  double _widthIn(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : constraints.constrainWidth(computeMaxIntrinsicWidth(double.infinity));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = _widthIn(constraints);
    return constraints.constrain(
      Size(
        width,
        _heightFor(
          width,
          (child, width) =>
              child.getDryLayout(BoxConstraints(maxWidth: width)).height,
        ),
      ),
    );
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  @override
  void performLayout() {
    final width = _widthIn(constraints);
    final (firsts, cells) = _parts;
    var height = 0.0, start = 0.0;
    final starts = <double>[];
    for (final (index, first) in firsts.indexed) {
      first.layout(const BoxConstraints(), parentUsesSize: true);
      final Size(width: wide, height: high) = first.size;
      final space = spaceFor(wide), open = _leads[index].value;
      height = max(height, _heightOf(high) * open);
      start += space * open;
      // It comes from the start.
      starts.add(start - space + _middleOf(wide) - wide / 2);
    }
    final widths = _columns.widthsIn(width - start);
    for (final (index, cell) in cells.indexed) {
      cell.layout(
        BoxConstraints(maxWidth: widths[index] + 2 * _bleed),
        parentUsesSize: true,
      );
      height = max(height, cell.size.height);
    }
    size = constraints.constrain(Size(width, height));

    final isMirrored = _direction == TextDirection.rtl;
    void place(RenderBox child, double start) {
      final free = (size.height - child.size.height) / 2;
      (child.parentData! as _CellData).offset = Offset(
        isMirrored ? width - start - child.size.width : start,
        switch (_pixels) {
          final pixels? => (free * pixels + 1e-6).floorToDouble() / pixels,
          null => free,
        },
      );
    }

    for (final (index, first) in firsts.indexed) {
      place(first, starts[index]);
    }
    for (final (index, cell) in cells.indexed) {
      final free = widths[index] + 2 * _bleed - cell.size.width;
      final x = _columns.all[index].alignment.resolve(_direction).x;
      place(cell, start - _bleed + free * (1 + (isMirrored ? -x : x)) / 2);
      start += widths[index] + ColumnSpaces.gap;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  /// What is in front of the columns can reach into the padding around them.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!defaultHitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
