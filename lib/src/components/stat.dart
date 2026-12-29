import 'dart:math' show min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/sparkline.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// An important number, for example how much a shop has sold today.
///
/// ```dart
/// StyledStat(
///   labelText: 'Sales',
///   valueText: '€1,240',
///   changeText: '12%',
///   change: 0.12,
///   isGood: true,
///   detailText: 'more than yesterday',
///   history: const [820, 960, 1100, 900, 1107, 1240],
/// )
/// ```
///
/// If there is less space than the number needs, it gets smaller. Several of
/// them can be beside each other in a [Row] with [Expanded] children. With
/// [CrossAxisAlignment.baseline], all numbers are at the same height, even if
/// one of the labels needs two lines.
class StyledStat extends StatelessWidget {
  /// Creates a tile with a number.
  const StyledStat({
    super.key,
    required this.labelText,
    required this.valueText,
    this.changeText,
    this.change,
    this.isGood,
    this.detailText,
    this.icon,
    this.history,
    this.onPressed,
    this.style,
    this.labelStyle,
    this.valueStyle,
    this.historyStyle,
    this.focusNode,
    this.autofocus = false,
  });

  /// What the number is.
  final String labelText;

  /// The number, for example with a unit.
  final String valueText;

  /// How much it has changed, without a sign. The [change] says whether this is
  /// more or less.
  final String? changeText;

  /// If this is more than 0, there is an arrow up beside the [changeText], and
  /// if it is less, there is one down. How much it is doesn't matter.
  final num? change;

  /// Whether the change is good, which gives it the
  /// [StyledThemeData.successColor], or bad, with the
  /// [StyledThemeData.errorColor]. With null, it has the color of the other
  /// texts.
  final bool? isGood;

  /// A text after the change, for example what the number is compared with.
  final String? detailText;

  /// What is before the [labelText], such as an [Icon].
  final Widget? icon;

  /// The numbers of the last days or weeks, for a small line below everything
  /// else. The last one is the one of now.
  final List<num?>? history;

  /// Called for a tap, and for the enter key or the space bar. Without it, the
  /// tile only shows something.
  final VoidCallback? onPressed;

  /// What the box looks like, on top of [StyledThemeData.stat].
  final Style? style;

  /// What the [labelText], the [changeText] and the [detailText] look like, on
  /// top of [StyledThemeData.statLabel].
  final Style? labelStyle;

  /// What the [valueText] looks like, on top of [StyledThemeData.statValue].
  final Style? valueStyle;

  /// What the line of the [history] looks like. See [StyledSparkline.style].
  final Style? historyStyle;

  /// Lets you give the tile the focus, if it has an [onPressed].
  final FocusNode? focusNode;

  /// Whether the tile has the focus at the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style look(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.all(16),
        color: base.surface,
        shape: base.corners(1.5),
        side: BorderSide(color: base.onSurface.withValues(alpha: 0.14)),
        textStyle: TextStyle(color: base.onSurface),
        motion: base.motion,
        focused: base.focusRing,
      ),
      kind: (theme) => theme.boxes,
      part: (theme) => theme.stat,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
    Widget box(Set<WidgetState> states, [Opener? opener]) {
      final inside = lookInside(look(states)), ground = base.inside(inside);
      return Part(
        look: inside,
        states: states,
        ground: ground.page,
        opener: opener,
        child: RawStat(
          label: labelText,
          value: valueText,
          change: change == null ? null : changeText,
          trend: switch (change) {
            null => null,
            > 0 => RawStatTrend.up,
            < 0 => RawStatTrend.down,
            _ => RawStatTrend.flat,
          },
          // Without a direction, a screen reader just reads it.
          comparison: change == null ? changeText : detailText,
          footnote: change == null ? detailText : null,
          builder: (context, _) => _content(context, ground),
        ),
      );
    }

    return Place(
      look: look(const {}),
      child: switch (onPressed) {
        final onPressed? => RawTapTargetPadding(
          child: CanOpen(
            builder: (context, opener) => RawButton(
              onPressed: opener.around(onPressed),
              focusNode: focusNode,
              autofocus: autofocus,
              builder: (context, states, _) => box(states, opener),
            ),
          ),
        ),
        null => box(const {}),
      },
    );
  }

  Widget _content(BuildContext context, BaseLook base) {
    final label = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(fontSize: 13, color: base.tint(0.72)),
        motion: base.motion,
      ),
      part: (theme) => theme.statLabel,
      own: labelStyle,
    );
    final value = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w600,
          color: base.ink,
        ),
        motion: base.motion,
      ),
      part: (theme) => theme.statValue,
      own: valueStyle,
    );
    return IntrinsicWidth(
      // Without this, there could be a little too little space for the texts.
      stepWidth: 1,
      child: _Texts(
        children: [
          Part(
            look: label,
            child: IconsLikeText(
              child: IconAndText(
                icon: icon,
                spacing: 6,
                child: Text(labelText),
              ),
            ),
          ),
          Part(
            look: value,
            child: RawStatValue(
              fit: true,
              child: Changing(
                value: valueText,
                order: _sizeOf(valueText),
                motion: base.slowMotion,
                child: Text(valueText, maxLines: 1, softWrap: false),
              ),
            ),
          ),
          ComeAndGo(
            motion: base.slowMotion,
            children: [
              if (changeText != null || detailText != null)
                Padding(
                  key: const PartKey('change'),
                  padding: const EdgeInsets.only(top: 2),
                  child: ComeAndGo(
                    direction: Axis.horizontal,
                    motion: base.slowMotion,
                    builder: (context, children) => Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: children,
                    ),
                    children: [
                      if (changeText case final text?)
                        _change(text, label, base),
                      if (detailText case final text?)
                        Part(
                          key: const PartKey('detail'),
                          look: label,
                          child: ChangingText(text),
                        ),
                    ],
                  ),
                ),
              if (history case final history?)
                Padding(
                  key: const PartKey('history'),
                  padding: const EdgeInsets.only(top: 10),
                  // Also below a very short number.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: min(
                        historyStyle?.width ?? double.infinity,
                        sparklineWidth,
                      ),
                    ),
                    child: StyledSparkline(
                      values: history,
                      // Only the last number has the color of the app.
                      style: switch (historyStyle) {
                        Style(:final color, :final gradient)
                            when color != null || gradient != null =>
                          historyStyle,
                        _ => Style(
                          side: BorderSide(color: base.tint(0.5), width: 2),
                        ).merge(historyStyle),
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The change, with an arrow that turns around if the direction changes.
  Widget _change(String text, Style label, BaseLook base) {
    final color = switch (isGood) {
      null => null,
      true => base.toneText(StyledTone.success),
      false => base.toneText(StyledTone.error),
    };
    return Part(
      key: const PartKey('change'),
      look: label.merge(
        Style(
          padding: const EdgeInsetsDirectional.only(end: 6),
          textStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ),
      child: IconsLikeText(
        child: ComeAndGo(
          direction: Axis.horizontal,
          motion: base.slowMotion,
          // In a narrow tile, the text needs several lines.
          builder: (context, children) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...children.take(children.length - 1),
              Flexible(child: children.last),
            ],
          ),
          children: [
            // Nobody knows where something like `0 / 0` has gone.
            if (change != null && change != 0 && !change!.isNaN)
              Padding(
                key: const PartKey('arrow'),
                padding: const EdgeInsetsDirectional.only(end: 2),
                child: Part(
                  look: Style(
                    turns: change! > 0 ? 0 : 0.5,
                    motion: base.slowMotion,
                  ),
                  // It belongs to the text, and starts where the others do.
                  child: Align(
                    widthFactor: 0.7,
                    heightFactor: 1,
                    child: IconTheme.merge(
                      data: const IconThemeData(applyTextScaling: true),
                      child: const StyledGlyph(RawGlyph.sortAscending),
                    ),
                  ),
                ),
              ),
            ChangingText(text, key: const PartKey('text')),
          ],
        ),
      ),
    );
  }

  /// About how much a [text] says, to know whether it gets more. If this is
  /// wrong, the new text only comes from the other side.
  static double? _sizeOf(String text) {
    double? sum;
    var weight = text.startsWith(RegExp(r'\D*[-−]')) ? -1.0 : 1.0;
    // Such as 1,284.5, or 9 h 45 min.
    for (final match in RegExp(
      r'(\d{1,3}(?:[.,\s]\d{3})+|\d+)(?:[.,](\d+))?',
    ).allMatches(text)) {
      final whole = match[1]!.replaceAll(RegExp(r'\D'), '');
      sum = (sum ?? 0) + double.parse('$whole.${match[2] ?? 0}') * weight;
      weight /= 1e4;
    }
    return sum;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('labelText', labelText))
      ..add(StringProperty('valueText', valueText))
      ..add(StringProperty('changeText', changeText, defaultValue: null))
      ..add(DiagnosticsProperty('change', change, defaultValue: null))
      ..add(DiagnosticsProperty('isGood', isGood, defaultValue: null))
      ..add(StringProperty('detailText', detailText, defaultValue: null))
      ..add(IterableProperty('history', history, defaultValue: null))
      ..add(FlagProperty('button', value: onPressed != null, ifTrue: 'button'));
  }
}

/// The texts of a stat below each other. If there are several stats in a row,
/// this says where the second one is, the number.
class _Texts extends Column {
  const _Texts({required super.children})
    : super(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
      );

  @override
  RenderFlex createRenderObject(BuildContext context) => _RenderTexts(
    direction: direction,
    mainAxisSize: mainAxisSize,
    crossAxisAlignment: crossAxisAlignment,
    textDirection: getEffectiveTextDirection(context),
  );
}

class _RenderTexts extends RenderFlex {
  _RenderTexts({
    super.direction,
    super.mainAxisSize,
    super.crossAxisAlignment,
    super.textDirection,
  });

  RenderBox get _label => firstChild!;
  RenderBox get _number => childAfter(_label)!;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _number.getDistanceToActualBaseline(baseline);
    if (line == null) return null;
    return line + (_number.parentData! as FlexParentData).offset.dy;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final width = BoxConstraints.tightFor(width: constraints.maxWidth);
    final line = _number.getDryBaseline(width, baseline);
    if (line == null) return null;
    return line + _label.getDryLayout(width).height;
  }
}
