import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/tone.dart';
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
