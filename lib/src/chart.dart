import 'dart:math' show max;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What all charts have.
abstract class BaseChart extends StatelessWidget {
  /// Creates a chart.
  const BaseChart({
    super.key,
    required this.semanticLabel,
    this.semanticSummary,
    this.height,
    this.valueFormat = const RawChartValueFormat(),
    this.emptyText,
    this.hasTable = true,
    this.style,
    this.labelStyle,
    this.readoutStyle,
  });

  /// What a screen reader calls it, such as `'Hours of this week'`. Nobody else
  /// sees this, so there should also be a title above the chart.
  final String semanticLabel;

  /// What a screen reader says about all of it. Without this, it says how many
  /// numbers there are, and which are the lowest and the highest one.
  final String? semanticSummary;

  /// How high it is, with the texts at its sides. The legend is above that.
  /// With [double.infinity], it takes all the space that there is.
  final double? height;

  /// How a number is written, for example with a unit.
  final RawChartValueFormat valueFormat;

  /// What is in the middle if there are no numbers yet.
  final String? emptyText;

  /// Whether there is a small button that shows the numbers as a table. Turn it
  /// off if they are also somewhere else, because not everybody can read a
  /// chart. A pie chart has all of them in its legend.
  final bool hasTable;

  /// What all of it looks like, on top of [StyledThemeData.chart].
  final Style? style;

  /// What the texts at its sides look like, on top of
  /// [StyledThemeData.chartLabel].
  final Style? labelStyle;

  /// The box with the numbers of the place that somebody points at, on top of
  /// [StyledThemeData.chartReadout].
  final Style? readoutStyle;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('semanticLabel', semanticLabel))
      ..add(DoubleProperty('height', height, defaultValue: null))
      ..add(StringProperty('emptyText', emptyText, defaultValue: null))
      ..add(FlagProperty('hasTable', value: hasTable, ifFalse: 'no table'));
  }
}

/// What a screen reader says about all of a [chart].
///
/// If it [isEmpty], this has the text that everybody else sees then.
String? summaryOf(BaseChart chart, {required bool isEmpty}) =>
    switch ((chart.semanticSummary, isEmpty ? chart.emptyText : null)) {
      (final summary?, final text?) => '$summary\n$text',
      (final summary, final text) => summary ?? text,
    };

/// What all parts of a chart look like.
class ChartLooks {
  /// Finds out what is around the [context] of a [chart].
  factory ChartLooks.of(
    BuildContext context,
    BaseChart chart, {
    Style? gridStyle,
  }) {
    final around = BaseLook.of(context);
    Style box([Set<WidgetState> states = const {}]) => lookOf(
      context,
      base: around,
      plain: Style(
        textStyle: TextStyle(color: around.ink),
        motion: around.slowMotion,
        focused: around.focusRing,
      ),
      part: (theme) => theme.chart,
      own: chart.style,
      states: states,
    );
    final all = box();
    final base = around.inside(all);
    Style grid([Set<WidgetState> states = const {}]) => lookOf(
      context,
      base: base,
      plain: Style(
        width: double.infinity,
        height: 1,
        color: base.tint(0.1),
        motion: base.motion,
        hovered: Style(color: base.tint(0.5)),
        selected: Style(color: base.tint(0.3)),
      ),
      part: (theme) => theme.chartGrid,
      own: gridStyle,
      states: states,
    );
    final label = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(fontSize: 12, color: base.tint(0.72)),
        motion: base.motion,
      ),
      part: (theme) => theme.chartLabel,
      own: chart.labelStyle,
    );
    return ChartLooks._(
      base: base,
      box: all,
      ring: Style(outline: box({WidgetState.focused}).outline),
      line: grid(),
      zeroLine: grid({WidgetState.selected}),
      pickedLine: grid({WidgetState.hovered}),
      label: label,
      readout: lookOf(
        context,
        base: base,
        plain: plainSurface(base).merge(
          Style(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            shape: base.corners(),
            textStyle: const TextStyle(fontSize: 13),
            hidden: const Style(opacity: 0),
          ),
        ),
        kind: (theme) => theme.popups,
        part: (theme) => theme.chartReadout,
        own: chart.readoutStyle,
      ),
      letters: _Letters(
        style: shownStyleOf(
          context,
          lettersOf(context).merge(all.textStyle).merge(label.textStyle),
        ),
        scaler: MediaQuery.textScalerOf(context),
        isBold: MediaQuery.boldTextOf(context),
        padding: paddingOf(context, label),
      ),
    );
  }

  const ChartLooks._({
    required this.base,
    required this.box,
    required this.ring,
    required this.line,
    required this.zeroLine,
    required this.pickedLine,
    required this.label,
    required this.readout,
    required this._letters,
  });

  /// What the parts in the box are made of.
  final BaseLook base;

  /// The look of the box around everything, and of its ring while the chart has
  /// the focus.
  final Style box, ring;

  /// The look of a line of the grid, of the one at zero, and of the one at the
  /// place that somebody points at.
  final Style line, zeroLine, pickedLine;

  /// The look of the texts at the sides.
  final Style label;

  /// The look of the box with the numbers of one place.
  final Style readout;

  final _Letters _letters;

  /// How marks go to another place.
  StyleMotion? get motion => box.motion;

  /// What a mark of a series looks like: the [plain] look in this [color] of
  /// [BaseLook.chartColors], then what the theme has for all marks of this
  /// [kind], and its [own] style on top. If that has a gradient, but no color,
  /// then it is the first one of those.
  Style ofSeries(
    BuildContext context, {
    required int color,
    required Style plain,
    required MarkKind kind,
    Style? own,
    Set<WidgetState> states = const {},
  }) => seriesLook(
    context,
    base: base,
    color: color,
    plain: plain,
    kind: kind,
    own: own,
    states: states,
  );

  /// The mark in a legend for a box with this [look]. It is as large as the
  /// letters beside it.
  Style legendBox(Style look) =>
      legendMark(base, look, (sizeOf('0').height * 0.7).roundToDouble());

  /// A short [line] as a mark. There is more space for the numbers beside that
  /// than beside a box.
  Style legendLine(BorderSide line, {double? opacity}) =>
      boxOf(
        Style(
          color: line.color,
          gradient: line is DynamicBorderSide ? line.gradient : null,
        ),
      ).merge(
        Style(
          width: 14,
          height: line.width.clamp(2.0, 6.0),
          shape: const StadiumBorder(),
          opacity: opacity,
          motion: base.motion,
        ),
      );

  /// How large the [text] of a label is, or of a number that is more important
  /// than the others.
  Size sizeOf(String text, {bool isStrong = false}) =>
      _letters.sizeOf(text, isStrong: isStrong);

  /// How wide the widest one of these [texts] is.
  double widestOf(Iterable<String> texts, {bool isStrong = false}) =>
      texts.fold(
        0,
        (widest, text) => max(widest, sizeOf(text, isStrong: isStrong).width),
      );

  /// The look of a label with a number that is more important than the others.
  Style get strongLabel => label.merge(
    Style(
      textStyle: TextStyle(color: base.ink, fontWeight: _Letters.strongWeight),
    ),
  );
}

/// A small box in this [size] that stands for something with this [look], such
/// as beside its name in a legend.
Style legendMark(BaseLook base, Style look, double size) => Style(
  width: size,
  height: size,
  color: look.gradient == null ? look.color : null,
  gradient: look.gradient,
  overlayColor: look.overlayColor,
  shape: base.corners(0.3, size * 0.3),
  side: thinBorderOf(look),
  opacity: look.opacity,
  painter: look.painter,
  motion: base.motion,
);

/// The border of a mark with this [look] that is only about 10 wide, such as
/// those in a legend. A thick one would leave nothing of its color.
BorderSide? thinBorderOf(Style look) => switch (borderOf(look)) {
  final border? when border.width > 1.5 => border.copyWith(width: 1.5),
  final border => border,
};

/// What something in a chart is. This decides what it has of
/// [StyledThemeData.chartMark].
enum MarkKind {
  /// A bar, which can have any form.
  bar,

  /// A slice of a circle, which always has the same form.
  slice,

  /// A point, or a dot on a line. Its form says which series it belongs to. It
  /// is small, so a border is around it.
  point,

  /// A line or an area, which has no border at all.
  line;

  /// What a mark of this kind has of the [shared] style of all marks.
  ///
  /// Each series has a color of its own. So that only changes in a state, for
  /// example while somebody points at a mark.
  Style? of(Style? shared, {bool isState = false}) {
    if (shared == null) return null;
    final isBar = this == bar, isBox = this != line;
    // The others don't take its shape, but the lines of that.
    final side = shared.side ?? (isBar ? null : borderOf(shared));
    return Style(
      width: isBar ? shared.width : null,
      shape: isBar ? shared.shape : null,
      color: isState ? shared.color : null,
      gradient: isState ? shared.gradient : null,
      overlayColor: shared.overlayColor,
      side: switch (this) {
        bar || slice => side,
        point => side?.copyWith(strokeAlign: BorderSide.strokeAlignOutside),
        line => null,
      },
      shadows: isBox ? shared.shadows : null,
      painter: isBox ? shared.painter : null,
      opacity: shared.opacity,
      scale: shared.scale,
      hovered: of(shared.hovered, isState: true),
      pressed: of(shared.pressed, isState: true),
      hidden: shared.hidden,
    );
  }
}

/// The look of a dot on a line. It has some space around it, and the color of
/// its line. If it is very small, its border is thin.
Style dotLook(
  BuildContext context,
  BaseLook base, {
  double size = 8,
  Set<WidgetState> states = const {},
}) {
  final space = spaceAround(base.page);
  final look = boxOf(
    lookOf(
      context,
      base: base,
      plain: Style(
        width: size,
        height: size,
        shape: const CircleBorder(),
        side: space,
      ),
      part: (theme) => MarkKind.point.of(theme.chartMark),
      states: states,
    ),
  );
  return size >= 8 || look.side == space
      ? look
      : look.merge(Style(side: thinBorderOf(look)));
}

/// A line around a point in the color of the [page], so that it can be told
/// apart from others behind it.
BorderSide spaceAround(Color page) => BorderSide(
  color: page,
  width: 2,
  strokeAlign: BorderSide.strokeAlignOutside,
);

/// What a mark of a series looks like. See [ChartLooks.ofSeries].
Style seriesLook(
  BuildContext context, {
  required BaseLook base,
  int color = 0,
  required Style plain,
  required MarkKind kind,
  Style? own,
  Set<WidgetState> states = const {},
}) {
  final colors = base.chartColors;
  return lookOf(
    context,
    base: base,
    plain: plain.merge(
      Style(
        color: switch (own?.gradient) {
          final gradient? => gradient.colors.first.withValues(alpha: 1),
          null => colors[color % colors.length],
        },
      ),
    ),
    part: (theme) => kind.of(theme.chartMark),
    own: own,
    states: states,
    answersTo: answersToPress,
  );
}

/// Measures the labels of a chart, because the others get what they leave.
class _Letters {
  _Letters({
    required this.style,
    required this.scaler,
    required this.isBold,
    required this.padding,
  });

  final TextStyle style;
  final TextScaler scaler;
  final bool isBold;
  final EdgeInsets padding;

  static const strongWeight = FontWeight.w600;

  /// What it has measured. A chart is built again for each place that somebody
  /// points at, and there can be hundreds of texts.
  final _sizes = <(String, bool), Size>{};

  Size sizeOf(String text, {bool isStrong = false}) =>
      _sizes[(text, isStrong)] ??= _measure(text, isStrong: isStrong);

  Size _measure(String text, {required bool isStrong}) {
    final weight = isBold
        ? FontWeight.bold
        : isStrong
        ? strongWeight
        : null;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final size = padding.inflateSize(painter.size);
    painter.dispose();
    return size;
  }
}

/// Something in a chart that can have the focus. The ring around it has a
/// little space to its texts.
class ChartRing extends StatelessWidget {
  /// Creates a ring that is only there with the focus.
  const ChartRing({
    super.key,
    required this.looks,
    this.shape,
    required this.isFocused,
    required this.child,
  });

  /// What the chart looks like.
  final ChartLooks looks;

  /// The shape of the ring, if it isn't a box.
  final OutlinedBorder? shape;

  /// Whether it has the focus.
  final bool isFocused;

  /// What is in the ring.
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.none,
    children: [
      child,
      Positioned(
        left: -4,
        top: -4,
        right: -4,
        bottom: -4,
        child: IgnorePointer(
          child: Part(
            look: Style(
              outline: isFocused ? looks.ring.outline : null,
              shape: shape ?? looks.base.corners(),
              motion: looks.line.motion,
            ),
          ),
        ),
      ),
    ],
  );
}
