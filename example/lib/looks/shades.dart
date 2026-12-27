import 'dart:math' show max, min;

import 'package:flutter/widgets.dart';

const white = Color(0xFFFFFFFF);

/// All shades that a look makes from one color, for a light or a dark page.
class Shades {
  Shades(this.color, {required this.isDark}) : _hsl = HSLColor.fromColor(color);

  /// The color itself.
  final Color color;

  /// Whether the page is dark.
  final bool isDark;

  final HSLColor _hsl;

  /// The [color], as dark or as light as it has to be to read it on the page.
  Color get strong => isDark
      ? readable(color, on: const Color(0xFF17171B), contrast: 6)
      : readable(color, on: white, contrast: 5);

  /// Whether it is a red, an orange or a yellow.
  bool get isWarm => _hsl.hue < 75 || _hsl.hue > 330;

  /// The same color, but as strong and as light as it says here, from 0 to 1.
  ///
  /// With [turns] it has another hue: 0.5 is the one on the other side of the
  /// color wheel.
  Color at(double saturation, double lightness, {double turns = 0}) =>
      HSLColor.fromAHSL(
        1,
        (_hsl.hue + turns * 360) % 360,
        // Every shade of a gray is a gray.
        saturation * min(1, _hsl.saturation * 4),
        lightness,
      ).toColor();
}

/// Makes the [color] lighter or darker until it can be read on another one.
Color readable(Color color, {required Color on, double contrast = 4.5}) {
  final step = on.computeLuminance() > 0.18 ? -0.02 : 0.02;
  var hsl = HSLColor.fromColor(color);
  while (_contrast(hsl.toColor(), on) < contrast) {
    final lightness = hsl.lightness + step;
    if (lightness < 0 || lightness > 1) break;
    hsl = hsl.withLightness(lightness);
  }
  return hsl.toColor();
}

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}
