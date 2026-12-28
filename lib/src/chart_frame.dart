import 'dart:math' show min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_table.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A series in a legend: its name, and what its mark looks like.
typedef LegendEntry = ({Object key, String label, Style mark});

/// Gives each series of a chart its own color.
///
/// A series keeps it when another one goes away. Otherwise, somebody who has
/// just learned what is blue would have to start again.
class SeriesColors extends StatefulWidget {
  /// Finds a color for each of these [keys].
  const SeriesColors({super.key, required this.keys, required this.builder});

  /// What belongs to each series.
  final List<Object> keys;

  /// Builds the chart with the places of the colors in
  /// [BaseLook.chartColors].
  final Widget Function(BuildContext context, List<int> places) builder;

  @override
  State<SeriesColors> createState() => _SeriesColorsState();
}

class _SeriesColorsState extends State<SeriesColors> {
  late Map<Object, int> _places = {
    for (final (index, key) in widget.keys.indexed) key: index,
  };

  @override
  void didUpdateWidget(SeriesColors oldWidget) {
    super.didUpdateWidget(oldWidget);
    final stay = {for (final key in widget.keys) ?_places[key]};
    var next = 0;
    int free() {
      while (stay.contains(next)) {
        next++;
      }
      return next++;
    }

    _places = {for (final key in widget.keys) key: _places[key] ?? free()};
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, [for (final key in widget.keys) _places[key]!]);
}

/// The box around a chart, with its legend, and the button that shows the same
/// numbers as a table.
class ChartFrame extends StatefulWidget {
  /// Creates the surroundings of a chart.
  const ChartFrame({
    super.key,
    required this.chart,
    required this.looks,
    this.legend,
    required this.table,
    this.belowButton = 0,
    this.heightIn,
    required this.builder,
  });

  /// What this is about.
  final BaseChart chart;

  /// What it looks like.
  final ChartLooks looks;

  /// What the colors stand for. A screen reader doesn't need that.
  final Widget? legend;

  /// The same numbers as a table. If it has no rows below the names of its
  /// columns, there is no button for it.
  final TableTexts table;

  /// How far that button is from the bottom.
  final double belowButton;

  /// How high all marks are in this width if nothing else says so, and how much
  /// space is above and below them.
  final ({double marks, double space}) Function(double width, bool hasButton)?
  heightIn;

  /// Builds the chart, which has this `size`, or is on its way to that. If it
  /// `hasButton`, there has to be some space in the corner at the bottom.
  final Widget Function(BuildContext context, Size size, bool hasButton)
  builder;

  /// How high and wide a chart is, if nothing else says so.
  static const size = Size(300, 200);

  /// Whether there is anything to see in a table.
  bool get _hasButton => chart.hasTable && table.rows.length > 1;

  /// How high the chart should be in this width, and how much of that is not
  /// for the marks, if that matters.
  ({double height, double space}) _goalIn(double width) {
    final own = heightIn?.call(width, _hasButton);
    return (
      height: switch (chart.height) {
        final height? when height.isFinite => height,
        _ => own == null ? size.height : own.marks + own.space,
      },
      space: own?.space ?? 0,
    );
  }

  @override
  State<ChartFrame> createState() => _ChartFrameState();
}

class _ChartFrameState extends State<ChartFrame>
    with SingleTickerProviderStateMixin {
  bool _showsTable = false;

  /// How large the chart was in the last frame.
  Size? _shown;

  /// How high it was when it got another height, and how much is left of that,
  /// from 1 to 0.
  double _before = 0;
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  @override
  void didUpdateWidget(ChartFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If only the width changes, it follows at once.
    final Size(:width, :height) = _shown ?? Size.zero;
    if (height == 0 ||
        widget._goalIn(width).height == oldWidget._goalIn(width).height) {
      return;
    }
    _before = height;
    // The boxes in the chart start to move now, too. They only go along with
    // this from the start if they are laid out again at once. So this can't be
    // exactly the same height as before.
    _rest
      ..moveTo(const [1 - 1e-9], EdgeInsets.zero, StyleMotion.none)
      ..moveTo(
        const [0],
        EdgeInsets.zero,
        steady(slideIn(context, widget.looks.motion)),
      );
  }

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  /// If a style says how high all of it is, the chart gets the rest of that.
  bool get _fillsHeight => switch (widget.chart.height) {
    final height? => height.isInfinite,
    null => widget.looks.box.height != null,
  };

  /// How high the chart is now, if it has as much space as it wants.
  double _heightIn(double width) {
    var (:height, :space) = widget._goalIn(width);
    final rest = _rest.values.single, least = min(height, _before);
    if (least <= 0 || rest <= 0) return height;
    if (least <= space) space = 0;
    // The places in a chart move as parts of it. This way, the rows of a
    // heatmap stay as high as they are while there are more of them.
    return space +
        1 / between(1 / (height - space), 1 / (_before - space), rest);
  }

  @override
  Widget build(BuildContext context) {
    final ChartFrame(:chart, :looks, :legend, :table) = widget;
    final box = looks.box;
    return Place(
      look: box,
      usualWidth: ChartFrame.size.width,
      child: Part(
        look: lookInside(box, isWide: true),
        ground: looks.base.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ComeAndGo(
              motion: looks.motion,
              children: [
                if (legend != null)
                  Padding(
                    key: const PartKey('legend'),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ExcludeSemantics(child: legend),
                  ),
              ],
            ),
            Flexible(
              child: ListenableBuilder(
                listenable: _rest,
                builder: (context, _) => Measurable(
                  size: Size(
                    ChartFrame.size.width,
                    _heightIn(ChartFrame.size.width),
                  ),
                  heightIn: _heightIn,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final BoxConstraints(:maxWidth, :maxHeight) = constraints;
                      Size sized(double height) => Size(
                        maxWidth,
                        _fillsHeight && maxHeight.isFinite
                            ? maxHeight
                            : min(height, maxHeight),
                      );
                      return SizedBox.fromSize(
                        size: _shown = sized(_heightIn(maxWidth)),
                        child: _content(
                          context,
                          sized(widget._goalIn(maxWidth).height),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Size size) {
    final ChartFrame(
      :chart,
      :looks,
      :table,
      :belowButton,
      _hasButton: hasButton,
    ) = widget;
    final showsTable = _showsTable && hasButton;
    return Stack(
      fit: StackFit.expand,
      children: [
        _heard(
          0,
          Changing(
            value: showsTable,
            motion: looks.motion,
            child: showsTable
                ? Padding(
                    padding: EdgeInsets.only(
                      bottom: belowButton + InnerButton.size + 4,
                    ),
                    child: ChartTable(
                      looks: looks,
                      texts: table,
                      semanticLabel: chart.semanticLabel,
                    ),
                  )
                : widget.builder(context, size, hasButton),
          ),
        ),
        if (hasButton)
          PositionedDirectional(
            start: 0,
            bottom: belowButton,
            child: _heard(1, _button(context)),
          ),
      ],
    );
  }

  /// A screen reader reads the chart first, and then the button in its corner.
  static Widget _heard(double order, Widget child) =>
      Semantics(container: true, sortKey: OrdinalSortKey(order), child: child);

  Widget _button(BuildContext context) {
    final label = RawWidgetsLocalizations.of(context).chartShowTableLabel;
    return OptionalTooltip(
      // While the table is there, it would say something else than the button
      // does. Above the button, it would be in front of the last row.
      message: _showsTable ? '' : label,
      placement: const RawPopoverPlacement(
        align: RawPopoverAlign.center,
        preferredExtent: 48,
        matchAnchorWidth: false,
      ),
      child: InnerButton(
        icon: const StyledGlyph(tableGlyph),
        semanticLabel: label,
        selected: _showsTable,
        alignment: AlignmentDirectional.bottomStart,
        onPressed: () => setState(() => _showsTable = !_showsTable),
      ),
    );
  }
}

/// The names of the series above a chart.
class ChartLegend extends StatelessWidget {
  /// Creates a legend.
  const ChartLegend({super.key, required this.looks, required this.entries});

  /// What the chart looks like.
  final ChartLooks looks;

  /// The series.
  final List<LegendEntry> entries;

  @override
  Widget build(BuildContext context) => ComeAndGo(
    direction: Axis.horizontal,
    motion: looks.motion,
    builder: (context, children) => Wrap(runSpacing: 4, children: children),
    children: [
      for (final (:key, :label, :mark) in entries)
        Padding(
          key: PartKey(key),
          padding: const EdgeInsetsDirectional.only(end: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Part(look: mark),
              Flexible(
                child: Part(look: looks.label, child: Text(label)),
              ),
            ],
          ),
        ),
    ],
  );
}
