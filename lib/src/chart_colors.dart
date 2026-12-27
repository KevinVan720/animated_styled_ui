import 'package:flutter/painting.dart';

/// Eight colors for a light page, in an order in which everybody can tell each
/// one from the next, also somebody who can't tell red from green.
const _onLight = [
  Color(0xFF257DE0),
  Color(0xFFF47230),
  Color(0xFF00B894),
  Color(0xFFF2A600),
  Color(0xFFEE7FAC),
  Color(0xFF008A17),
  Color(0xFF6A4CE2),
  Color(0xFFEC4647),
];

/// The same for a dark page.
const _onDark = [
  Color(0xFF338CED),
  Color(0xFFE76624),
  Color(0xFF00A888),
  Color(0xFFD28E05),
  Color(0xFFE24D8B),
  Color(0xFF0AAC23),
  Color(0xFF9887EF),
  Color(0xFFEB6263),
];

/// The colors of the series in a chart, of which the [first] one is given.
///
/// The others start beside the color that is most like it, and leave that one
/// out. So the order stays as it is above, whatever the first color is.
List<Color> chartColorsAfter(Color first, {required bool isDark}) {
  final colors = isDark ? _onDark : _onLight;
  final HSVColor(:hue, :saturation, :value) = HSVColor.fromColor(first);
  // Black, white and grays aren't like any of them.
  if (saturation * value < 0.12) return [first, ...colors];

  var nearest = 0;
  var least = double.infinity;
  for (final (index, color) in colors.indexed) {
    final turn = (HSVColor.fromColor(color).hue - hue).abs();
    final distance = turn > 180 ? 360 - turn : turn;
    if (distance < least) (nearest, least) = (index, distance);
  }
  List<Color> others(int step) => [
    for (var i = 1; i < colors.length; i++)
      colors[(nearest + i * step) % colors.length],
  ];
  // Both directions are fine. The better one starts with a color that is much
  // lighter or much darker.
  final (after, before) = (others(1), others(-1));
  double contrast(Color color) {
    final light = color.computeLuminance() + 0.05;
    final other = first.computeLuminance() + 0.05;
    return light > other ? light / other : other / light;
  }

  return [
    first,
    ...contrast(after.first) >= contrast(before.first) ? after : before,
  ];
}
