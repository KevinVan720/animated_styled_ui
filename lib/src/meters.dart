import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What the color of a meter or a gauge says.
extension MeterTone on RawMeterDetails {
  /// Whether this much is good. If nobody has said where that ends, this is
  /// only the accent.
  StyledTone get tone => low <= min && high >= max
      ? StyledTone.accent
      : switch (zone) {
          RawMeterZone.optimum => StyledTone.success,
          RawMeterZone.suboptimal => StyledTone.warning,
          RawMeterZone.critical => StyledTone.error,
        };
}

/// The first line of a meter: what it is about, and how much that is.
class MeterLine extends StatelessWidget {
  /// Creates a line of these texts. See [MeterTexts].
  const MeterLine({super.key, required this.label, required this.value});

  /// What it is about.
  final Widget label;

  /// How much that is, at the end of the line.
  final Widget value;

  @override
  Widget build(BuildContext context) => Beside(texts: label, button: value);
}

/// Makes the texts above a meter.
class MeterTexts {
  const MeterTexts._(this._look, this._motion);

  /// The look of the texts in this [style]. They change with this [motion].
  factory MeterTexts.of(
    BuildContext context, {
    required Style? style,
    required StyleMotion? motion,
  }) {
    final base = BaseLook.of(context);
    return MeterTexts._(
      (weight) => lookOf(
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
        own: style,
      ),
      motion,
    );
  }

  final Style Function(FontWeight weight) _look;
  final StyleMotion? _motion;

  /// Says what the meter is about.
  Widget label(String text) => Part(
    look: _look(FontWeight.w600),
    child: Changing(
      value: text,
      alignment: AlignmentDirectional.topStart,
      motion: _motion,
      child: Text(text),
    ),
  );

  /// Says how much it is. If the [order] gets larger, the text comes from the
  /// other side than if it gets smaller.
  Widget value(String text, {required double order}) => Part(
    look: _look(FontWeight.w400),
    child: Changing(
      value: text,
      order: order,
      motion: _motion,
      child: Text(text),
    ),
  );
}

/// The text for the [value] of a meter or a gauge. Without a [format], this is
/// how much of the way from [min] to [max] it is, in percent. A number that
/// isn't [known] is a dash.
String readingOf(
  BuildContext context,
  double value, {
  required double min,
  required double max,
  required RawChartValueFormat? format,
}) {
  if (known(value) == null) return '–';
  final words = RawWidgetsLocalizations.of(context);
  return format?.format(value, words) ??
      words.formatPercent(max == min ? 0 : (value - min) / (max - min));
}
