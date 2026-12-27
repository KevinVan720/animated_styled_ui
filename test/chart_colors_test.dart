import 'dart:math';

import 'package:animated_styled_ui/src/chart_colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// How people see red, green and blue who can't tell red from green. There are
/// two kinds: Machado, Oliveira and Fernandes, 2009.
const _protan = [
  [0.152286, 1.052583, -0.204868],
  [0.114503, 0.786281, 0.099216],
  [-0.003882, -0.048116, 1.051998],
];
const _deutan = [
  [0.367322, 0.860646, -0.227968],
  [0.280085, 0.672501, 0.047413],
  [-0.011820, 0.042940, 0.968881],
];

/// The color in OKLab, in which two that look alike are close to each other.
List<double> _seen(Color color, [List<List<double>>? eyes]) {
  double linear(double value) => value <= 0.04045
      ? value / 12.92
      : pow((value + 0.055) / 1.055, 2.4).toDouble();
  double root(double value) => pow(max(value, 0), 1 / 3).toDouble();

  var [r, g, b] = [linear(color.r), linear(color.g), linear(color.b)];
  if (eyes != null) {
    [r, g, b] = [
      for (final [x, y, z] in eyes) (x * r + y * g + z * b).clamp(0.0, 1.0),
    ];
  }
  final l = root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return [
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  ];
}

double _distance(Color a, Color b, [List<List<double>>? eyes]) {
  final ([x1, y1, z1], [x2, y2, z2]) = (_seen(a, eyes), _seen(b, eyes));
  return 100 * sqrt(pow(x1 - x2, 2) + pow(y1 - y2, 2) + pow(z1 - z2, 2));
}

/// Whether everybody can tell them from each other.
bool _areDifferent(Color a, Color b) =>
    _distance(a, b) >= 15 &&
    _distance(a, b, _protan) >= 8 &&
    _distance(a, b, _deutan) >= 8;

bool _areFine(List<Color> colors) => [
  for (var i = 1; i < colors.length; i++)
    _areDifferent(colors[i - 1], colors[i]),
].every((it) => it);

void main() {
  test('Neighbors are easy to tell apart, whatever color an app has', () {
    for (final (isDark, accents) in [
      (
        false,
        [0xFF1B1B1F, 0xFF4F46E5, 0xFF6D28D9, 0xFF0F766E, 0xFF1D4FBF]
            .followedBy([0xFFE11D48, 0xFFEA580C, 0xFF15803D, 0xFF2563EB])
            .followedBy([0xFFDB2777, 0xFF92400E, 0xFF0369A1, 0xFF6B7280]),
      ),
      (
        true,
        [0xFFF2F2F5, 0xFF818CF8, 0xFFC4B5FD, 0xFF2DD4BF, 0xFF8CC6FF]
            .followedBy([0xFFFDE047, 0xFFFB923C, 0xFF4ADE80, 0xFFF472B6])
            .followedBy([0xFFF87171, 0xFF60A5FA, 0xFF38BDF8, 0xFFA3E635]),
      ),
    ]) {
      for (final accent in accents) {
        final colors = chartColorsAfter(Color(accent), isDark: isDark);
        expect(colors.first, Color(accent));
        expect(colors.toSet(), hasLength(greaterThanOrEqualTo(8)));
        expect(
          _areFine(colors),
          isTrue,
          reason: '${accent.toRadixString(16)}, dark: $isDark: $colors',
        );
      }
    }
  });

  test('This is also true for nearly every random color', () {
    final random = Random(3);
    for (final isDark in [false, true]) {
      final page = isDark ? const Color(0xFF1B1B1F) : paper;
      var tries = 0, failures = 0;
      while (tries < 1000) {
        final color = Color(0xFF000000 | random.nextInt(0x1000000));
        // That is what a line in a chart has to have.
        if (contrast(color, page) < 3) continue;
        tries++;
        if (!_areFine(chartColorsAfter(color, isDark: isDark))) failures++;
      }
      expect(failures, lessThan(50), reason: 'dark: $isDark');
    }
  });
}
