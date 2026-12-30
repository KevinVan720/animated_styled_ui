import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// Thin lines and small corners. Only what floats has a shadow.
const quiet = StyledThemeData(
  accentColor: Color(0xFF3B4CCA),
  pageColor: Color(0xFFFAFAF8),
  surfaceColor: Color(0xFFFFFFFF),
  textStyle: TextStyle(color: Color(0xFF1D1D1B), fontSize: 15, height: 1.35),
  cornerRadius: 7,
  boxes: Style(
    side: BorderSide(color: Color(0xFFE6E6E1)),
    shadows: [],
  ),
  titles: Style(textStyle: TextStyle(fontWeight: FontWeight.w600)),
  secondaryButton: Style(
    color: Color(0xFFFFFFFF),
    side: BorderSide(color: Color(0xFFD5D5CF)),
  ),
);

const quietDark = StyledThemeData(
  accentColor: Color(0xFFA9B4FF),
  pageColor: Color(0xFF151514),
  surfaceColor: Color(0xFF1E1E1C),
  textStyle: TextStyle(color: Color(0xFFEDEDEA)),
  boxes: Style(side: BorderSide(color: Color(0xFF33332F))),
  popups: Style(
    color: Color(0xFF292926),
    side: BorderSide(color: Color(0xFF45453F)),
  ),
  secondaryButton: Style(
    color: Color(0xFF1E1E1C),
    side: BorderSide(color: Color(0xFF45453F)),
  ),
);

/// Round, with colorful shadows instead of lines.
const soft = StyledThemeData(
  accentColor: Color(0xFF7C3AED),
  pageColor: Color(0xFFFAF8FF),
  surfaceColor: Color(0xFFFFFFFF),
  textStyle: TextStyle(color: Color(0xFF241B3A), fontSize: 15, height: 1.35),
  cornerRadius: 14,
  motion: StyleMotion.spring(
    duration: Duration(milliseconds: 320),
    bounce: 0.2,
  ),
  boxes: Style(side: BorderSide.none, shadows: glow),
  popups: Style(side: BorderSide.none, shadows: glow),
  button: Style(
    gradient: violet,
    shape: StadiumBorder(),
    textStyle: TextStyle(color: Color(0xFFFFFFFF)),
    hovered: Style(offset: Offset(0, -1), shadows: glow),
  ),
  secondaryButton: Style(
    color: Color(0xFFEFE8FF),
    textStyle: TextStyle(color: Color(0xFF6326C9)),
  ),
  floatingButton: Style(
    gradient: violet,
    shadows: glow,
    textStyle: TextStyle(color: Color(0xFFFFFFFF)),
  ),
  segmentedButton: Style(color: Color(0xFFEFE8FF), shape: StadiumBorder()),
  segment: Style(shape: StadiumBorder()),
  segmentIndicator: Style(shape: StadiumBorder()),
  chip: Style(shape: StadiumBorder()),
);

const softDark = StyledThemeData(
  accentColor: Color(0xFFC4A8FF),
  pageColor: Color(0xFF14101F),
  surfaceColor: Color(0xFF211A33),
  textStyle: TextStyle(color: Color(0xFFF1EBFF)),
  popups: Style(color: Color(0xFF2E2547)),
  secondaryButton: Style(
    color: Color(0xFF33284F),
    textStyle: TextStyle(color: Color(0xFFD9C8FF)),
  ),
  segmentedButton: Style(color: Color(0xFF33284F)),
);

const violet = LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFFC026A8)]);
const glow = [
  BoxShadow(color: Color(0x1F7C3AED), blurRadius: 18, offset: Offset(0, 6)),
];

/// Strong lines and hard shadows, like a poster.
StyledThemeData printed({bool isDark = false}) {
  const black = Color(0xFF141414), yellow = Color(0xFFFFD43B);
  final ink = isDark ? const Color(0xFFF5F2EC) : black;
  final paper = isDark ? const Color(0xFF2C2723) : const Color(0xFFFFFFFF);
  final line = BorderSide(color: ink, width: 2);
  final drop = [BoxShadow(color: ink, offset: const Offset(3, 3))];
  // A button is pushed down onto its own shadow.
  const pressed = Style(offset: Offset(3, 3), scale: 1, shadows: []);
  final box = Style(color: paper, side: line, shadows: drop);
  const square = RoundedRectangleBorder();
  return StyledThemeData(
    accentColor: yellow,
    pageColor: isDark ? const Color(0xFF1B1815) : const Color(0xFFFFF7EA),
    surfaceColor: paper,
    textStyle: TextStyle(color: ink, fontSize: 15, height: 1.35),
    chartColors: [ink, const Color(0xFFE8590C), const Color(0xFF4C7DF0)],
    cornerRadius: 0,
    motion: const StyleMotion.spring(duration: Duration(milliseconds: 160)),
    fields: Style(color: paper, side: line),
    boxes: box,
    popups: box,
    titles: const Style(textStyle: TextStyle(fontWeight: FontWeight.w900)),
    button: Style(side: line, shadows: drop, pressed: pressed),
    secondaryButton: box.merge(const Style(pressed: pressed)),
    destructiveButton: Style(side: line, shadows: drop, pressed: pressed),
    floatingButton: Style(side: line, shadows: drop, pressed: pressed),
    checkbox: Style(side: line),
    chip: Style(shape: square, side: line),
    switchTrack: Style(shape: square, side: line),
    switchThumb: const Style(
      width: 14,
      height: 14,
      margin: EdgeInsets.all(3),
      color: black,
      shape: square,
    ),
    segmentedButton: Style(color: paper, side: line),
    segmentIndicator: const Style(color: yellow, shadows: []),
    slider: Style(height: 8, color: paper, shape: square, side: line),
    sliderFill: Style(shape: square, side: line),
    sliderThumb: Style(width: 14, height: 24, shape: square, side: line),
    progressBar: Style(height: 12, color: paper, shape: square, side: line),
    progressFill: Style(shape: square, side: line),
    tabIndicator: Style(height: 4, color: ink),
    tag: Style(shape: square, side: line),
    banner: Style(side: line),
    toast: Style(side: line, shadows: drop),
    separator: Style(height: 2, color: ink),
  );
}
