import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_frame.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_press.dart';
import 'package:animated_styled_ui/src/chart_slices.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/pie_layout.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A part of a [StyledPieChart].
@immutable
class StyledPieSlice {
  /// Creates a part of something.
  const StyledPieSlice({required this.label, required this.value, this.style});

  /// What it is called.
  ///
  /// If the numbers change, this says which slice is still the same one. Then
  /// it also keeps its color.
  final String label;

  /// How much it is. If this isn't more than zero, there is no slice. If it
  /// isn't finite, like `0 / 0`, there is no number for it, either.
  final num value;

  /// What it looks like, on top of [StyledThemeData.chartMark]. Its
  /// [Style.color] or its [Style.gradient] is enough. Without one, it has the
  /// next one of [StyledThemeData.chartColors].
  ///
  /// With a [Style.hidden], it grows when the chart appears.
  final Style? style;
}

/// The parts of something, as slices of a circle.
///
/// ```dart
/// StyledPieChart(
///   semanticLabel: 'What the money is for',
///   slices: const [
///     StyledPieSlice(label: 'Rent', value: 1200),
///     StyledPieSlice(label: 'Food', value: 600),
///     StyledPieSlice(label: 'Trips', value: 200),
///   ],
///   centerText: '2,000 €',
///   centerLabelText: 'each month',
///   valueFormat: const RawChartValueFormat(suffix: ' €'),
/// )
/// ```
///
/// This is best for a few parts. If there are more than five, or if somebody
/// has to compare them, a bar chart is easier to read. The names and numbers of
/// all slices are beside the circle, or below it if there isn't enough space.
///
/// The [height] is the one of the circle. While somebody points at a slice, it
/// is in the state [WidgetState.hovered], and its name and its numbers stand
/// out from the others.
class StyledPieChart extends BaseChart {
  /// Creates a pie chart, or a donut chart.
  const StyledPieChart({
    super.key,
    required this.slices,
    this.centerText,
    this.centerLabelText,
    this.holeFraction,
    required super.semanticLabel,
    super.semanticSummary,
    super.height,
    super.valueFormat,
    super.emptyText,
    super.style,
    this.centerStyle,
    super.labelStyle,
  }) : assert(
         holeFraction == null || (holeFraction >= 0 && holeFraction < 1),
         'The hole has to be smaller than the circle.',
       ),
       super(hasTable: false);

  /// The parts. The first one starts at the top.
  final List<StyledPieSlice> slices;

  /// A large text in the middle, usually the sum of all parts.
  final String? centerText;

  /// What the [centerText] is, below it.
  final String? centerLabelText;

  /// How large the hole in the middle is, compared with the whole circle: 0 is
  /// none, and 0.8 leaves a thin ring. Without this, there is a hole if there
  /// is a text for it.
  final double? holeFraction;

  /// What the [centerText] looks like, on top of [StyledThemeData.statValue].
  final Style? centerStyle;

  @override
  Widget build(BuildContext context) => _Pie(this);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('slices', slices.length))
      ..add(StringProperty('centerText', centerText, defaultValue: null))
      ..add(
        StringProperty('centerLabelText', centerLabelText, defaultValue: null),
      )
      ..add(DoubleProperty('holeFraction', holeFraction, defaultValue: null));
  }
}

class _Pie extends StatefulWidget {
  const _Pie(this.chart);

  final StyledPieChart chart;

  @override
  State<_Pie> createState() => _PieState();
}

class _PieState extends State<_Pie> with Picks<_Pie> {
  /// The name that a mouse is at.
  Object? _name;

  /// The slice that somebody points at, or whose name they point at. It may
  /// just have gone away.
  int? _pickedIn(List<Object> keys, List<double> shares) {
    final name = _name == null ? -1 : keys.indexOf(_name!);
    if (name >= 0) return name;
    final at = picked;
    return at != null && at < shares.length && shares[at] > 0 ? at : null;
  }

  @override
  Widget build(BuildContext context) {
    final chart = widget.chart, slices = chart.slices;
    final keys = keysOf([for (final slice in slices) slice.label]);
    final values = [
      for (final slice in slices)
        if (known(slice.value) case final value?) max(0.0, value) else null,
    ];
    final sum = values.nonNulls.fold(0.0, (sum, value) => sum + value);
    final shares = [
      for (final value in values) sum == 0 ? 0.0 : (value ?? 0) / sum,
    ];
    final at = _pickedIn(keys, shares);
    return SeriesColors(
      keys: keys,
      builder: (context, colors) {
        final looks = ChartLooks.of(context, chart), box = looks.box;
        Style lookAt(int index, [Set<WidgetState> states = const {}]) =>
            looks.ofSeries(
              context,
              color: colors[index],
              plain: const Style(),
              kind: MarkKind.slice,
              own: slices[index].style,
              states: states,
            );
        final own = [for (final (i, _) in slices.indexed) lookAt(i)];
        final circle = _circle(
          context,
          looks,
          values: values,
          sum: sum,
          marks: [
            for (final (i, share) in shares.indexed)
              SeriesMarks(
                key: keys[i],
                look: boxOf(own[i]),
                pickedLook: boxOf(lookAt(i, {WidgetState.hovered})),
                marks: [(share: share, picked: at == i ? 1 : 0)],
              ),
          ],
          growing: {
            for (final (i, look) in own.indexed)
              if (look.hidden != null) keys[i],
          },
        );
        final legend = _Legend(
          looks: looks,
          format: chart.valueFormat,
          slices: [
            for (final (i, slice) in slices.indexed)
              (
                key: keys[i],
                mark: looks.legendBox(own[i]),
                name: slice.label,
                value: values[i],
                share: shares[i],
              ),
          ],
          picked: at == null ? null : keys[at],
          onHover: (key) => setState(() => _name = key),
        );
        final size =
            chart.height ?? (box.height == null ? null : double.infinity);
        return Place(
          look: box,
          usualWidth: ChartFrame.size.width,
          child: Part(
            look: lookInside(box, isWide: true),
            ground: looks.base.page,
            child: Morphing(
              value: Mix(size),
              between: Mix.between<double?>,
              motion: slideIn(context, looks.motion),
              builder: (context, now) => ListenableBuilder(
                listenable: now,
                builder: (context, _) => PieLayout(
                  size: now.value,
                  // This only depends on the letters. Otherwise, the names
                  // could go to another place because of a new slice.
                  legendWidth: 13.5 * looks.sizeOf('0').height,
                  pie: circle,
                  legend: OwnPlaces(
                    child: SingleChildScrollView(primary: false, child: legend),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _circle(
    BuildContext context,
    ChartLooks looks, {
    required List<double?> values,
    required double sum,
    required List<SeriesMarks<SliceMark>> marks,
    required Set<Object> growing,
  }) {
    final StyledPieChart(
      :slices,
      :semanticLabel,
      :emptyText,
      :centerText,
      :centerLabelText,
      :valueFormat,
    ) = widget.chart;
    final hasText = centerText != null || centerLabelText != null;
    final hole = widget.chart.holeFraction ?? (hasText ? 0.64 : 0.0);
    final painter = SlicesPainter(
      canMove: canSlide(context),
      slices: marks,
      rest: looks.line.color ?? looks.base.tint(0.1),
      hole: hole,
    );
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        ExcludeFocus(
          // There is nothing to find out.
          excluding: sum == 0,
          child: RawPieChart(
            semanticLabel: semanticLabel,
            semanticSummary:
                summaryOf(widget.chart, isEmpty: sum == 0) ??
                (values.contains(null) ? _summaryOf(values.nonNulls) : null),
            slices: [
              for (final (i, slice) in slices.indexed)
                RawPieSlice(label: slice.label, value: values[i] ?? 0),
            ],
            valueFormat: valueFormat,
            padding: const EdgeInsets.all(SlicesPainter.lift),
            holeRadius: hole,
            // The slices move by themselves.
            motion: RawMotion.none,
            onActiveSliceChanged: onPicked,
            builder: (context, details) => ChartRing(
              looks: looks,
              shape: const CircleBorder(),
              isFocused: details.states.contains(WidgetState.focused),
              child: MarksBox(
                marks: painter,
                before: growing.isEmpty ? null : painter.without(growing),
                motion: marks.any((slice) => slice.marks.single.picked > 0)
                    ? looks.line.motion
                    : looks.motion,
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: _InMiddle(
            fraction: hole == 0 ? 0.7 : hole * 0.76,
            looks: looks,
            texts: sum == 0 && emptyText != null
                ? [(null, emptyText, looks.label)]
                : [
                    if (centerText != null)
                      (sum, centerText, _centerLook(context, looks)),
                    if (centerLabelText != null)
                      (null, centerLabelText, looks.label),
                  ],
          ),
        ),
      ],
    );
  }

  /// What a screen reader hears about the numbers that there are. Otherwise, it
  /// would say that the other ones are zero.
  String _summaryOf(Iterable<double> values) {
    final words = RawWidgetsLocalizations.of(context);
    final format = widget.chart.valueFormat;
    return [
      words.chartSliceCountLabel(values.length),
      if (values.isNotEmpty)
        words.chartExtremesLabel(
          format.format(values.reduce(min), words),
          format.format(values.reduce(max), words),
        ),
    ].join(words.listSeparator);
  }

  Style _centerLook(BuildContext context, ChartLooks looks) => lookOf(
    context,
    base: looks.base,
    plain: Style(
      textStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: looks.base.ink,
      ),
      motion: looks.base.motion,
    ),
    part: (theme) => theme.statValue,
    own: widget.chart.centerStyle,
  );
}

/// The texts in the middle of a circle. If they need more space than there is,
/// all of them get smaller.
class _InMiddle extends StatelessWidget {
  const _InMiddle({
    required this.fraction,
    required this.looks,
    required this.texts,
  });

  /// How much of the circle they can take.
  final double fraction;
  final ChartLooks looks;
  final List<(num? order, String text, Style look)> texts;

  @override
  Widget build(BuildContext context) => Center(
    child: FractionallySizedBox(
      widthFactor: fraction,
      heightFactor: fraction,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            // Something without any size is never drawn, so it could not open.
            minWidth: 1,
            minHeight: 1,
            maxWidth: 10 * looks.sizeOf('0').height,
          ),
          child: MergeSemantics(
            child: ComeAndGo(
              motion: looks.motion,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (final (order, text, look) in texts)
                  Part(
                    key: PartKey(look == looks.label),
                    look: look,
                    child: Changing(
                      value: text,
                      order: order,
                      motion: looks.motion,
                      child: Text(text, textAlign: TextAlign.center),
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

/// What a legend says about one slice.
typedef _Name = ({
  Object key,
  Style mark,
  String name,
  double? value,
  double share,
});

/// The names and numbers of all slices. Somebody who can't see the circle finds
/// them here.
class _Legend extends StatelessWidget {
  const _Legend({
    required this.looks,
    required this.format,
    required this.slices,
    required this.picked,
    required this.onHover,
  });

  final ChartLooks looks;
  final RawChartValueFormat format;
  final List<_Name> slices;

  /// The one that somebody points at.
  final Object? picked;

  /// Called with the one that a mouse is at.
  final ValueChanged<Object?> onHover;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final values = [
      for (final _Name(:value) in slices)
        value == null ? '' : format.format(value, words),
    ];
    final shares = [
      for (final _Name(:value, :share) in slices)
        value == null ? '' : words.formatPercent(share),
    ];
    final valueWidth = looks.widestOf(values, isStrong: true);
    final shareWidth = looks.widestOf(shares);
    return ComeAndGo(
      motion: looks.motion,
      children: [
        for (final (i, slice) in slices.indexed)
          MouseRegion(
            key: PartKey(slice.key),
            onEnter: (_) => onHover(slice.key),
            onExit: (_) => onHover(null),
            child: Part(
              look: Style(
                padding: const EdgeInsets.symmetric(vertical: 4),
                opacity: picked == null || picked == slice.key ? 1 : 0.4,
                motion: looks.line.motion,
              ),
              child: MergeSemantics(
                child: Beside(
                  texts: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      Part(look: slice.mark),
                      Flexible(
                        child: Part(look: looks.label, child: Text(slice.name)),
                      ),
                    ],
                  ),
                  button: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    children: [
                      _number(
                        values[i],
                        slice.value,
                        looks.strongLabel,
                        valueWidth,
                      ),
                      _number(shares[i], slice.share, looks.label, shareWidth),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// A number with its last digit below the ones of the others.
  Widget _number(String text, double? value, Style look, double width) =>
      MovingBox(
        style: Style(width: width.ceilToDouble(), motion: looks.motion),
        child: Align(
          alignment: Alignment.centerRight,
          heightFactor: 1,
          child: Changing(
            value: text,
            order: value,
            motion: looks.motion,
            child: Part(
              look: look,
              child: Text(text, maxLines: 1, softWrap: false),
            ),
          ),
        ),
      );
}
