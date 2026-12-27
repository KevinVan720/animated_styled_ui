import 'package:animated_styled_ui/src/dial.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/meters.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows a number on a part of a ring, for example how fast something is.
///
/// ```dart
/// StyledGauge(
///   value: speed,
///   max: 100,
///   high: 80,
///   labelText: 'Speed',
///   valueFormat: const RawChartValueFormat(suffix: ' km/h'),
/// )
/// ```
///
/// Its color says whether that is good, as with a `StyledMeter`: with [low] and
/// [high], it is green between them, and yellow outside. If more is always
/// better, or always worse, say so with the [optimum]. Then it is red at the
/// other end.
///
/// The [Style.color] or the [Style.gradient] is the one of the ring, and the
/// width of its [Style.side] is how thick it is.
class StyledGauge extends StatelessWidget {
  /// Creates a gauge.
  const StyledGauge({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.low,
    this.high,
    this.optimum,
    this.labelText,
    this.valueFormat,
    this.size,
    this.style,
    this.fillStyle,
    this.labelStyle,
    this.semanticLabel,
    this.semanticValue,
  }) : assert(min <= max, 'The min of a gauge is at most its max.');

  /// The number, from [min] to [max]. If it is even less or more, the ring is
  /// empty or full, and the text still says how much it is. For a number like
  /// `0 / 0`, the ring is empty, and the text is a dash.
  final double value;

  /// The number at the start.
  final double min;

  /// The number at the end.
  final double max;

  /// Everything below this is little.
  final double? low;

  /// Everything above this is much.
  final double? high;

  /// The best number. Without one, this is the middle. If it is below [low],
  /// little is good, and if it is above [high], much is.
  final double? optimum;

  /// What this is about. It is below the [value].
  final String? labelText;

  /// Writes the [value], for example with a unit. Otherwise, it is a
  /// percentage.
  final RawChartValueFormat? valueFormat;

  /// How wide and high it is. The line of the ring and the number in the middle
  /// have a size that fits.
  final double? size;

  /// What the ring looks like, on top of [StyledThemeData.gaugeTrack]. Its
  /// [Style.textStyle] is the one of the number.
  ///
  /// The fill moves to a new [value] as its [Style.motion] says.
  final Style? style;

  /// What the ring looks like up to the [value], on top of
  /// [StyledThemeData.gaugeFill]. With a color, it always has this one.
  ///
  /// In the red part, it is in the state [WidgetState.error].
  final Style? fillStyle;

  /// What the [labelText] looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What a screen reader calls it, if there is no [labelText].
  final String? semanticLabel;

  /// What a screen reader says in place of the [value], for example "30 of 40
  /// hours".
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    final text = readingOf(
      context,
      value,
      min: min,
      max: max,
      format: valueFormat,
    );
    return RawGauge(
      value: value.isNaN ? min : value,
      min: min,
      max: max,
      low: low,
      high: high,
      optimum: optimum,
      semanticLabel: semanticLabel ?? labelText,
      semanticValue: semanticValue ?? text,
      builder: (context, details) {
        final base = BaseLook.of(context), tone = details.tone;
        final looks = DialLooks.of(
          context,
          base: base,
          size: 160,
          color: tone == StyledTone.accent
              ? base.accentLine
              : base.readable(base.toneColor(tone), contrast: 3),
          motion: base.slowMotion,
          track: (theme) => theme.gaugeTrack,
          fill: (theme) => theme.gaugeFill,
          ownTrack: Style(width: size, height: size).merge(style),
          ownFill: fillStyle,
          fillStates: {if (tone == StyledTone.error) WidgetState.error},
        );
        return Place(
          look: looks.track,
          // It stays a circle where something wants it to be larger.
          child: Hug(
            child: Dial(
              looks: looks,
              fraction: details.fraction,
              text: text,
              labelText: labelText,
              labelStyle: labelStyle,
            ),
          ),
        );
      },
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('value', value))
      ..add(DoubleProperty('min', min, defaultValue: 0))
      ..add(DoubleProperty('max', max, defaultValue: 1))
      ..add(DoubleProperty('low', low, defaultValue: null))
      ..add(DoubleProperty('high', high, defaultValue: null))
      ..add(DoubleProperty('optimum', optimum, defaultValue: null))
      ..add(StringProperty('labelText', labelText, defaultValue: null));
  }
}
