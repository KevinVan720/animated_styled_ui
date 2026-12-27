import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/filled_bar.dart';
import 'package:animated_styled_ui/src/look.dart';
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
  }) : assert(min <= max, 'The min of a meter is at most its max.');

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
  /// percentage.
  final RawChartValueFormat? valueFormat;

  /// What the track looks like, on top of [StyledThemeData.meter].
  ///
  /// The fill moves to a new [value] as the [Style.motion] of the track says.
  final Style? style;

  /// What the track looks like up to the [value], on top of
  /// [StyledThemeData.meterFill]. With a color, it always has this one.
  ///
  /// In the red part, it is in the state [WidgetState.error].
  final Style? fillStyle;

  /// What the two texts look like, on top of [StyledThemeData.fieldLabel].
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
        Widget label(Widget text, FontWeight weight) => Part(
          look: lookOf(
            context,
            base: base,
            plain: Style(
              padding: const EdgeInsets.only(bottom: 6),
              textStyle: TextStyle(
                fontSize: 13,
                fontWeight: weight,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              motion: base.motion,
            ),
            part: (theme) => theme.fieldLabel,
            own: labelStyle,
          ),
          child: text,
        );
        return Place(
          look: track,
          usualWidth: Place.fieldWidth,
          hasContent: false,
          child: ComeAndGo(
            children: [
              if (labelText case final name?)
                Beside(
                  key: const PartKey('texts'),
                  texts: label(
                    Changing(
                      value: name,
                      alignment: AlignmentDirectional.topStart,
                      motion: track.motion,
                      child: Text(name),
                    ),
                    FontWeight.w600,
                  ),
                  button: label(
                    Changing(
                      value: text,
                      order: value,
                      motion: track.motion,
                      child: Text(text),
                    ),
                    FontWeight.w400,
                  ),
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
      ..add(StringProperty('labelText', labelText, defaultValue: null));
  }
}
