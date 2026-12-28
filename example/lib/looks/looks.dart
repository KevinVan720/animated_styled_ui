import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'bloom.dart';
import 'cut.dart';
import 'print.dart';
import 'shades.dart';
import 'sketch.dart';
import 'soft.dart';

/// What a whole app can look like, in any color.
///
/// Take the one that is closest to what you want, copy its file, and change
/// what you like.
class Look {
  const Look(
    this.name, {
    required this.color,
    required this.darkColor,
    required this._themeOf,
  });

  final String name;

  /// The color that it has if nobody picks another one, on a light and on a
  /// dark page.
  final Color color, darkColor;

  final StyledThemeData Function(Shades shades) _themeOf;

  /// The whole theme for a light or a dark page, in its own color or in
  /// another.
  StyledThemeData theme({required bool isDark, Color? color}) => _themeOf(
    Shades(color ?? (isDark ? darkColor : this.color), isDark: isDark),
  ).merge(_code);

  static const _code = StyledThemeData(
    codeBlock: Style(textStyle: TextStyle(fontFamily: 'Roboto Mono')),
  );

  /// All of them.
  static const all = [
    Look(
      'Plain',
      color: Color(0xFF1B1B1F),
      darkColor: Color(0xFFF2F2F5),
      themeOf: _plain,
    ),
    Look(
      'Round',
      color: Color(0xFF4F46E5),
      darkColor: Color(0xFF818CF8),
      themeOf: _round,
    ),
    Look(
      'Bloom',
      color: Color(0xFFBE185D),
      darkColor: Color(0xFFF9A8D4),
      themeOf: bloom,
    ),
    Look(
      'Soft',
      color: Color(0xFF6D28D9),
      darkColor: Color(0xFFC4B5FD),
      themeOf: soft,
    ),
    Look(
      'Print',
      color: Color(0xFFFDE047),
      darkColor: Color(0xFFFDE047),
      themeOf: print,
    ),
    Look(
      'Cut',
      color: Color(0xFF0F766E),
      darkColor: Color(0xFF2DD4BF),
      themeOf: cut,
    ),
    Look(
      'Sketch',
      color: Color(0xFF1D4FBF),
      darkColor: Color(0xFF8CC6FF),
      themeOf: sketch,
    ),
  ];
}

/// No styles at all.
StyledThemeData _plain(Shades shades) {
  final Shades(:strong, :isDark) = shades;
  return StyledThemeData(
    accentColor: strong,
    pageColor: isDark ? const Color(0xFF121214) : white,
    textStyle: TextStyle(
      color: isDark ? const Color(0xFFF2F2F5) : const Color(0xFF1B1B1F),
      fontSize: 15,
      height: 1.35,
    ),
  );
}

/// One color and one number are a look of their own.
StyledThemeData _round(Shades shades) => _plain(shades).merge(
  StyledThemeData(
    pageColor: shades.isDark ? shades.at(0.2, 0.08) : shades.at(0.4, 0.98),
    cornerRadius: 14,
  ),
);
