import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/filled_bar.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/meter_parts.dart';
import 'package:animated_styled_ui/src/meters.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows how much of something is in use.
///
/// ```dart
/// StyledMeter(
///   value: used,
///   max: 100,
///   high: 85,
///   labelText: 'Storage',
///   valueFormat: const RawChartValueFormat(suffix: ' of 100 GB'),
/// )
/// ```
///
/// Its color says whether that is good, if it knows [low] or [high]. With both,
/// it is green between them, and yellow outside.
///
/// If more is always better, or always worse, say so with the [optimum]. For
/// example, with a [low] of 60, a [high] of 85 and an [optimum] of 0, it is
/// green up to 60, then yellow, and red from 85 on. With only one limit, there
/// is no red part.
///
/// It is as wide as it can be. With [Style.width], you can limit that.
///
/// For something with several parts, there is a [StyledMeter.parts].
class StyledMeter extends StatelessWidget {
  /// Creates a meter.
  const StyledMeter({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.low,
    this.high,
    this.optimum,
    this.labelText,
    this.valueFormat,
    this.style,
    this.fillStyle,
    this.labelStyle,
    this.semanticLabel,
    this.semanticValue,
  }) : assert(min <= max, 'The min of a meter is at most its max.'),
       parts = null,
       total = null,
       freeLabel = null,
       legend = false,
       valueText = null,
       onActivePartChanged = null;

  /// Creates a meter for something with several [parts]. Each one has its own
  /// color.
  ///
  /// ```dart
  /// StyledMeter.parts(
  ///   const [
  ///     RawMeterPart('Photos', 84),
  ///     RawMeterPart('Videos', 61),
  ///     RawMeterPart('Music', 20),
  ///   ],
  ///   total: 256,
  ///   labelText: 'Storage',
  ///   valueText: '165 of 256 GB',
  ///   freeLabel: 'Free',
  ///   valueFormat: const RawChartValueFormat(suffix: ' GB'),
  /// )
  /// ```
  ///
  /// The names of the parts are below the bar. If somebody points at a part or
  /// at its name, or goes to it with the arrow keys, all others fade.
  ///
  /// If the numbers change, the labels say which part is still the same one.
  /// Then it also keeps its color.
  const StyledMeter.parts(
    List<RawMeterPart> this.parts, {
    super.key,
    this.total,
    this.freeLabel,
    this.legend = true,
    this.onActivePartChanged,
    this.labelText,
    this.valueText,
    this.valueFormat,
    this.style,
    this.fillStyle,
    this.labelStyle,
    this.semanticLabel,
  }) : value = 0,
       min = 0,
       max = 1,
       low = null,
       high = null,
       optimum = null,
       semanticValue = null;

  /// The parts of a [StyledMeter.parts], from the start of the bar.
  ///
  /// Without a [RawMeterPart.color], a part has the next one of
  /// [StyledThemeData.chartColors].
  final List<RawMeterPart>? parts;

  /// How much all of the bar is. Without this, or if it is less than all
  /// [parts] together, there is nothing left after them.
  final double? total;

  /// What the rest of the [total] is called, such as "Free". Then this is
  /// another part that somebody can point at.
  final String? freeLabel;

  /// Whether the names and numbers of all [parts] are below the bar. Without
  /// them, the first line is about the part that somebody points at.
  final bool legend;

  /// The text at the end of the first line, such as "165 of 256 GB". Without
  /// this, it is the sum of all [parts].
  ///
  /// If an app has its own text for that, this can be empty. Without a
  /// [labelText] and a [legend], there is only the bar then.
  final String? valueText;

  /// Called with the place of the part that somebody points at, or with null if
  /// nobody does any more. What is left of the [total] is behind the last one.
  final ValueChanged<int?>? onActivePartChanged;

  /// How much it is, from [min] to [max]. If it is even less or more, the bar
  /// is empty or full, and the text still says how much it is. For a number like
  /// `0 / 0`, the bar is empty, and the text is a dash.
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

  /// What this is about. It is above the bar, together with the [value].
  final String? labelText;

  /// Writes the [value], for example with a unit. Otherwise, it is a
  /// percentage. With several [parts], this writes each of their numbers.
  final RawChartValueFormat? valueFormat;

  /// What the track looks like, on top of [StyledThemeData.meter].
  ///
  /// The fill moves to a new [value] as the [Style.motion] of the track says.
  final Style? style;

  /// What the track looks like up to the [value], on top of
  /// [StyledThemeData.meterFill]. With a color, it always has this one.
  ///
  /// In the red part, it is in the state [WidgetState.error].
  ///
  /// With several [parts], this is what each of them looks like. But its color
  /// is up to the part. It is in the state [WidgetState.hovered] while somebody
  /// points at it.
  final Style? fillStyle;

  /// What the two texts look like, on top of [StyledThemeData.fieldLabel]. The
  /// names below several [parts] have this on top of
  /// [StyledThemeData.chartLabel].
  final Style? labelStyle;

  /// What a screen reader calls it, if there is no [labelText].
  final String? semanticLabel;

  /// What a screen reader says in place of the [value], for example "30 of 40
  /// hours".
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    if (parts != null) return MeterParts(this);
    final text = readingOf(
      context,
      value,
      min: min,
      max: max,
      format: valueFormat,
    );
    return RawMeter(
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
        final fill = lookOf(
          context,
          base: base,
          plain: FilledBar.plainFill(base, base.toneColor(tone)),
          part: (theme) => theme.meterFill,
          own: fillStyle,
          states: {if (tone == StyledTone.error) WidgetState.error},
        );
        final track = lookOf(
          context,
          base: base,
          plain: FilledBar.plainTrack(base, fill),
          part: (theme) => theme.meter,
          own: style,
        );
        final texts = MeterTexts.of(
          context,
          style: labelStyle,
          motion: track.motion,
        );
        return Place(
          look: track,
          usualWidth: Place.fieldWidth,
          hasContent: false,
          child: ComeAndGo(
            children: [
              if (labelText case final name?)
                MeterLine(
                  key: const PartKey('texts'),
                  label: texts.label(name),
                  value: texts.value(text, order: value),
                ),
              FilledBar(
                key: const PartKey('bar'),
                fraction: details.fraction,
                track: track,
                fill: fill,
              ),
            ],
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
      ..add(StringProperty('labelText', labelText, defaultValue: null))
      ..add(IterableProperty<RawMeterPart>('parts', parts, defaultValue: null))
      ..add(DoubleProperty('total', total, defaultValue: null))
      ..add(StringProperty('freeLabel', freeLabel, defaultValue: null))
      ..add(StringProperty('valueText', valueText, defaultValue: null));
  }
}
