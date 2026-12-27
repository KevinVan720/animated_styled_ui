import 'dart:math' as math;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_axes.dart';
import 'package:animated_styled_ui/src/chart_cells.dart';
import 'package:animated_styled_ui/src/chart_frame.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/chart_readout.dart';
import 'package:animated_styled_ui/src/chart_ticks.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Numbers in rows and columns as colors, to show where most of them are.
///
/// ```dart
/// StyledHeatmap(
///   semanticLabel: 'Tasks by day and time',
///   rowLabels: const ['Mon', 'Tue', 'Wed'],
///   columnLabels: const ['9 AM', '12 PM', '3 PM', '6 PM'],
///   values: const [
///     [4, 6, 3, 0],
///     [2, 5, 7, 1],
///     [3, null, 4, 2],
///   ],
/// )
/// ```
///
/// Its cells are squares, or a little lower than wide if there are only a few
/// columns. While somebody points at one of them, it is in the state
/// [WidgetState.hovered].
class StyledHeatmap extends BaseChart {
  /// Creates a heatmap.
  const StyledHeatmap({
    super.key,
    required this.values,
    this.rowLabels = const [],
    this.columnLabels = const [],
    this.min,
    this.max,
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    super.valueFormat,
    super.emptyText,
    super.hasTable,
    super.style,
    this.cellStyle,
    super.labelStyle,
    super.readoutStyle,
  });

  /// The numbers of each row, from the top. Where there is none, this is null,
  /// and there is no cell. One like `0 / 0`, which isn't finite, is also
  /// missing.
  final List<List<num?>> values;

  /// The names of the rows and of the columns. If there isn't enough space for
  /// all of them, some are left out.
  final List<String> rowLabels, columnLabels;

  /// The number with the lightest color, and everything below it. Without this,
  /// it is the lowest one.
  final num? min;

  /// The number with the strongest color, and everything above it. Without
  /// this, it is the highest one.
  final num? max;

  /// What the cells look like, on top of [StyledThemeData.heatmapCell]. The
  /// color is the one of the highest number, and lower ones are closer to the
  /// color of the page. Without one, it is the first one of
  /// [StyledThemeData.chartColors]. With a gradient, they go through its
  /// colors.
  final Style? cellStyle;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final columnCount = [
      columnLabels.length,
      for (final row in values) row.length,
    ].reduce(math.max);
    final rowCount = math.max(rowLabels.length, values.length);
    final numbers = [
      for (var row = 0; row < rowCount; row++)
        [
          for (var column = 0; column < columnCount; column++)
            known(values.elementAtOrNull(row)?.elementAtOrNull(column)),
        ],
    ];
    final all = [for (final row in numbers) ...row.nonNulls];
    final isEmpty = all.isEmpty;
    final least = known(min) ?? (isEmpty ? 0.0 : all.reduce(math.min));
    final most = known(max) ?? (isEmpty ? 1.0 : all.reduce(math.max));
    double fractionOf(double value) => most > least
        ? ((value - least) / (most - least)).clamp(0, 1)
        // All of them are the same. Then it is either nothing or something.
        : (value > 0 ? 1 : 0);

    List<String> named(List<String> labels, int count) => [
      for (var i = 0; i < count; i++)
        labels.elementAtOrNull(i) ?? words.formatDecimal(i + 1),
    ];
    final rows = named(rowLabels, rowCount);
    final columns = named(columnLabels, columnCount);
    final rowKeys = keysOf(rows), columnKeys = keysOf(columns);
    final x = AxisPlaces.bands(columnKeys);
    final y = AxisPlaces.bands([...rowKeys.reversed]);
    final looks = ChartLooks.of(context, this);
    final cell = _cellLook(context, looks);

    AxisSpace spaceOf({required bool hasButton}) => AxisSpace(
      looks,
      hasLabels: columnLabels.isNotEmpty,
      hasButton: hasButton,
      hasNumbers: false,
      hasBands: true,
    );

    return ChartFrame(
      chart: this,
      looks: looks,
      legend: isEmpty || most <= least
          ? null
          : _Scale(
              looks: looks,
              cell: cell,
              least: valueFormat.format(least, words),
              most: valueFormat.format(most, words),
            ),
      table: (
        names: 1,
        rows: [
          ['', ...columns],
          if (!isEmpty)
            for (final (i, row) in numbers.indexed)
              [
                rows[i],
                for (final value in row)
                  value == null ? '' : valueFormat.format(value, words),
              ],
        ],
      ),
      heightIn: (width, hasButton) {
        final space = spaceOf(hasButton: hasButton)
            .around(rowLabels, width: width);
        final side = (width - space.horizontal) / math.max(1, columnCount);
        return (
          marks: math.max(1, rowCount) * side.clamp(4, cell.height ?? 32),
          space: space.vertical,
        );
      },
      builder: (context, size, hasButton) {
        final space = spaceOf(hasButton: hasButton)
            .around(rowLabels, width: size.width);
        return ExcludeFocus(
          excluding: isEmpty,
          child: RawHeatmap(
            semanticLabel: semanticLabel,
            semanticSummary: summaryOf(this, isEmpty: isEmpty),
            values: numbers,
            rowLabels: rows,
            columnLabels: columns,
            valueFormat: valueFormat,
            padding: space,
            builder: (context, details) {
              final picked = details.active;
              final cells = CellsPainter(
                canMove: canSlide(context),
                rows: y,
                columns: x,
                cells: [
                  for (final (i, row) in numbers.indexed)
                    for (final (j, value) in row.indexed)
                      (
                        row: rowKeys[i],
                        column: columnKeys[j],
                        value: value == null ? 0 : fractionOf(value),
                        there: value == null ? 0 : 1,
                        picked: picked == RawHeatmapCell(i, j) ? 1 : 0,
                      ),
                ],
                space: (cell.margin ?? EdgeInsets.zero).resolve(
                  Directionality.of(context),
                ),
                ground: looks.base.page,
                pickedLook: _onlyBox(
                  _cellLook(context, looks, {WidgetState.hovered}),
                ),
              );
              return ChartAxes(
                looks: looks,
                size: size,
                space: space,
                x: AxisTexts(x, {
                  for (final (i, label) in columnLabels.indexed)
                    columnKeys[i]: label,
                }),
                y: AxisTexts(y, {
                  for (final (i, label) in rowLabels.indexed) rowKeys[i]: label,
                }),
                isPicked: picked != null,
                marks: cells,
                marksBefore: cell.hidden == null
                    ? null
                    : cells.without({...rowKeys}),
                marksStyle: _onlyBox(cell),
                emptyText: isEmpty ? emptyText : null,
                readout: picked == null
                    ? null
                    : ReadoutText(
                        title: [
                          rows[picked.row],
                          columns[picked.column],
                        ].join(words.listSeparator),
                        rows: [
                          (
                            mark: null,
                            value: valueFormat.format(
                              details.valueAt(picked)!,
                              words,
                            ),
                            name: null,
                          ),
                        ],
                      ),
                readoutAt: picked == null
                    ? null
                    : (
                        x.at[columnKeys[picked.column]]!,
                        y.at[rowKeys[picked.row]]!,
                      ),
                readoutGap: details.grid.width / columnCount / 2 + 6,
                isFocused: details.states.contains(WidgetState.focused),
              );
            },
          ),
        );
      },
    );
  }

  /// The look of the cell with the highest number.
  Style _cellLook(
    BuildContext context,
    ChartLooks looks, [
    Set<WidgetState> states = const {},
  ]) => lookOf(
    context,
    base: looks.base,
    plain: Style(
      margin: const EdgeInsets.all(1),
      color: looks.base.chartColors.first,
      shape: looks.base.corners(0.375, 6),
      motion: looks.motion,
      hovered: Style(side: BorderSide(color: looks.base.ink, width: 2)),
    ),
    part: (theme) => theme.heatmapCell,
    own: cellStyle,
    states: states,
    answersTo: answersToPress,
  );

  /// What the box of all cells has of this [look].
  static Style _onlyBox(Style look) => Style(
    color: look.gradient == null ? look.color : null,
    gradient: look.gradient,
    overlayColor: look.overlayColor,
    shape: look.shape,
    side: look.side,
    shadows: look.shadows,
    opacity: look.opacity,
    painter: look.painter,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('rows', values.length))
      ..add(DiagnosticsProperty('min', min, defaultValue: null))
      ..add(DiagnosticsProperty('max', max, defaultValue: null));
  }
}

/// The colors from the lowest to the highest number.
class _Scale extends StatelessWidget {
  const _Scale({
    required this.looks,
    required this.cell,
    required this.least,
    required this.most,
  });

  final ChartLooks looks;
  final Style cell;
  final String least, most;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      _text(least),
      Part(
        look: looks
            .legendBox(
              cell.merge(
                Style(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      for (var i = 0; i <= 8; i++)
                        ?CellsPainter.shadeOf(cell, i / 8, looks.base.page),
                    ],
                  ),
                ),
              ),
            )
            .merge(const Style(width: 64)),
      ),
      _text(most),
    ],
  );

  Widget _text(String text) => Changing(
    value: text,
    motion: looks.motion,
    child: Part(look: looks.label, child: Text(text)),
  );
}
