import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_lines.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/chart_series.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// How wide a [StyledSparkline] is where nothing limits that.
const sparklineWidth = 96.0;

/// A small line without any texts, to show how a number has changed. It is made
/// for a tile, a table or a list.
///
/// ```dart
/// StyledSparkline(
///   values: const [3, 5, 4, 6, 9, 8],
///   semanticLabel: 'More visitors in the last six weeks',
/// )
/// ```
///
/// It goes from the lowest to the highest number, and there is a dot at the
/// last one. It is 32 high and as wide as it can be. Where nothing limits that,
/// such as in a [Row], it is 96 wide.
///
/// The [Style.color] or the [Style.gradient] is the one of the line, and the
/// width of the [Style.side], 2, is how thick that is. Without a color, it has
/// the first one of [StyledThemeData.chartColors]. If the side has a color,
/// too, that is the one of the line, and the other one is only for the dot.
class StyledSparkline extends StatelessWidget {
  /// Creates a small line.
  const StyledSparkline({
    super.key,
    required this.values,
    this.isFilled = false,
    this.style,
    this.semanticLabel,
  });

  /// The numbers from the start to the end. Where there is none, this is null,
  /// and there is a gap. One like `0 / 0`, which isn't finite, is also missing.
  final List<num?> values;

  /// Whether the area below the line has a little of its color. A
  /// [Style.gradient] fills only this area.
  final bool isFilled;

  /// What it looks like. With a [Style.hidden], the line grows when it appears.
  final Style? style;

  /// What a screen reader says about it. Without this, it says nothing, because
  /// the same numbers are usually also somewhere else.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = seriesLook(
      context,
      base: base,
      kind: MarkKind.line,
      plain: plainLine.merge(
        Style(
          height: 32,
          // The dot and the line are never cut off.
          padding: EdgeInsetsDirectional.fromSTEB(1, 5, 5, isFilled ? 0 : 5),
          motion: base.slowMotion,
        ),
      ),
      own: style,
    );
    final box = withoutColors(look), line = _line(context, base, look);
    return Place(
      look: box,
      usualWidth: sparklineWidth,
      hasContent: false,
      child: Semantics(
        label: semanticLabel,
        image: semanticLabel != null,
        child: Part(
          look: lookInside(box, isWide: true),
          child: MarksBox(
            marks: line,
            before: look.hidden == null ? null : line.without({0}),
            motion: look.motion,
          ),
        ),
      ),
    );
  }

  LinesPainter _line(BuildContext context, BaseLook base, Style look) {
    final numbers = [for (final value in values) known(value)];
    final all = numbers.nonNulls;
    final least = all.isEmpty ? 0.0 : all.reduce(min);
    final most = all.isEmpty ? 0.0 : all.reduce(max);
    // Below the lowest one, there is still something of the area.
    final lowest = isFilled ? 0.16 : 0.0;
    final places = AxisPlaces.points([for (final (i, _) in values.indexed) i]);
    final dot = dotLook(context, base, size: 6);
    return LinesPainter(
      canMove: canSlide(context),
      places: places,
      lines: [
        SeriesMarks(
          key: 0,
          look: isFilled
              ? areaOf(look)
              : Style(side: lineOf(look, hasGradient: true)),
          marks: linePoints(
            numbers,
            places,
            y: (value) => switch (most - least) {
              // All of them are the same.
              0 => value == 0 ? lowest : 0.5,
              final range => lowest + (1 - lowest) * (value - least) / range,
            },
            zero: 0,
          ),
        ),
      ],
      zero: 0,
      picked: places.at[numbers.lastIndexWhere((number) => number != null)],
      dots: dot.merge(
        Style(
          color: switch (look.gradient) {
            final gradient? when !isFilled => colorIn(gradient, 1),
            _ => look.color,
          },
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty('values', values))
      ..add(FlagProperty('isFilled', value: isFilled, ifTrue: 'filled'))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}
