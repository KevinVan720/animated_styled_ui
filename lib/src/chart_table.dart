import 'dart:ui' show SemanticsRole;

import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What is in a [ChartTable]: its rows, and how many of its first columns are
/// names. The others are numbers. The first row has the names of the columns.
typedef TableTexts = ({int names, List<List<String>> rows});

/// The numbers of a chart as a table, for whoever can't read the chart.
///
/// It is as large as the chart. If there is more of it, there is a scrollbar,
/// and the arrow keys scroll it, too.
class ChartTable extends StatefulWidget {
  /// Creates a table.
  const ChartTable({
    super.key,
    required this.looks,
    required this.texts,
    required this.semanticLabel,
  });

  /// What the chart looks like.
  final ChartLooks looks;

  /// What is in it.
  final TableTexts texts;

  /// What a screen reader calls it.
  final String semanticLabel;

  @override
  State<ChartTable> createState() => _ChartTableState();
}

class _ChartTableState extends State<ChartTable> {
  // They start at the beginning, also in a list that remembers its place.
  final _down = ScrollController(keepScrollOffset: false);
  final _sideways = ScrollController(keepScrollOffset: false);

  /// Whether there is more below, and at the side.
  bool _hasMoreBelow = false, _hasMoreBeside = false;
  bool _isFocused = false;

  @override
  void dispose() {
    _down.dispose();
    _sideways.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    final ScrollMetrics(:axis, :maxScrollExtent) = notification.metrics;
    final hasMore = maxScrollExtent > 0;
    if (axis == Axis.vertical) {
      if (hasMore != _hasMoreBelow) setState(() => _hasMoreBelow = hasMore);
    } else {
      if (hasMore != _hasMoreBeside) setState(() => _hasMoreBeside = hasMore);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final ChartTable(:looks, :texts, :semanticLabel) = widget;
    final words = RawWidgetsLocalizations.of(context);
    final table = Semantics(
      container: true,
      label: semanticLabel,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
        children: [
          for (final (index, row) in texts.rows.indexed)
            TableRow(
              children: [
                for (final (column, text) in row.indexed)
                  _cell(
                    text.isEmpty && index > 0 ? words.emptyValueLabel : text,
                    isHeader: index == 0,
                    isName: column < texts.names,
                    isEmpty: text.isEmpty,
                  ),
              ],
            ),
        ],
      ),
    );
    return ChartRing(
      looks: looks,
      isFocused: _isFocused,
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowUp): ScrollIntent(
            direction: AxisDirection.up,
          ),
          SingleActivator(LogicalKeyboardKey.arrowDown): ScrollIntent(
            direction: AxisDirection.down,
          ),
          SingleActivator(LogicalKeyboardKey.arrowLeft): ScrollIntent(
            direction: AxisDirection.left,
          ),
          SingleActivator(LogicalKeyboardKey.arrowRight): ScrollIntent(
            direction: AxisDirection.right,
          ),
        },
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: _onMetrics,
          child: LayoutBuilder(
            builder: (context, constraints) => WithScrollbar(
              controller: _down,
              axis: Axis.vertical,
              depth: 1,
              isAlwaysVisible: _hasMoreBelow,
              // The last column has enough space for it, at its end.
              isInFront: !_hasMoreBeside,
              isFocusable: false,
              child: WithScrollbar(
                controller: _sideways,
                axis: Axis.horizontal,
                isAlwaysVisible: _hasMoreBeside,
                isFocusable: false,
                child: SingleChildScrollView(
                  controller: _sideways,
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: _down,
                    child: FocusableActionDetector(
                      enabled: _hasMoreBelow || _hasMoreBeside,
                      onShowFocusHighlight: (isFocused) =>
                          setState(() => _isFocused = isFocused),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: table,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cell(
    String text, {
    required bool isHeader,
    required bool isName,
    required bool isEmpty,
  }) {
    final looks = widget.looks;
    return Semantics(
      container: true,
      role: isHeader ? SemanticsRole.columnHeader : SemanticsRole.cell,
      label: text,
      child: ExcludeSemantics(
        child: Stack(
          // In every language, the last digits are below each other.
          alignment: isName
              ? AlignmentDirectional.topStart
              : Alignment.topRight,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                end: 12,
                top: 5,
                bottom: 6,
              ),
              child: Part(
                look: isHeader
                    ? looks.label
                    : looks.label.merge(
                        Style(textStyle: TextStyle(color: looks.base.ink)),
                      ),
                child: Text(
                  // Without any letter, a text can have another height. Then
                  // the line below it wouldn't meet the others.
                  isEmpty ? ' ' : text,
                  textAlign: isName ? TextAlign.start : TextAlign.right,
                ),
              ),
            ),
            Positioned.fill(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Part(look: looks.line),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
