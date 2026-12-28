import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'shades.dart';

/// Round, with gradients and colorful shadows.
StyledThemeData soft(Shades shades) {
  final Shades(:strong, :isDark) = shades;
  final surface = isDark ? shades.at(0.35, 0.19) : white;
  final tint = isDark ? shades.at(0.36, 0.29) : shades.at(0.9, 0.95);
  final line = isDark ? shades.at(0.38, 0.53) : shades.at(0.9, 0.85);
  final onTint = TextStyle(color: readable(strong, on: tint));
  // Violet goes to pink, green to blue, and orange to red. White can be read
  // on all of them.
  Color end(double turns) =>
      readable(shades.at(0.83, 0.58, turns: turns), on: white);
  final gradient = LinearGradient(
    colors: [end(0), end(shades.isWarm ? -0.12 : 0.2)],
  );
  List<BoxShadow> glow(double size) => [
    BoxShadow(
      color: end(0).withValues(alpha: 0.25),
      blurRadius: size * 2,
      offset: Offset(0, size * 0.75),
    ),
  ];
  return StyledThemeData(
    pageColor: isDark ? shades.at(0.4, 0.12) : shades.at(1, 0.985),
    textStyle: TextStyle(
      color: isDark ? shades.at(1, 0.96) : shades.at(0.4, 0.14),
      fontSize: 15,
      height: 1.35,
    ),
    accentColor: strong,
    surfaceColor: surface,
    cornerRadius: 16,
    motion: const StyleMotion.spring(
      duration: Duration(milliseconds: 320),
      bounce: 0.3,
    ),
    fields: Style(
      color: surface,
      side: BorderSide(color: line, width: 1.5),
    ),
    boxes: Style(side: BorderSide.none, shadows: glow(9)),
    popups: Style(side: BorderSide.none, shadows: glow(14)),
    button: Style(
      minHeight: 44,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      gradient: gradient,
      shape: const StadiumBorder(),
      shadows: glow(8),
      textStyle: const TextStyle(color: white),
      hovered: Style(shadows: glow(14), offset: const Offset(0, -2)),
    ),
    secondaryButton: Style(color: tint, textStyle: onTint),
    floatingButton: Style(
      gradient: gradient,
      shadows: glow(10),
      textStyle: const TextStyle(color: white),
    ),
    buttonGroup: Style(color: tint),
    buttonGroupItem: Style(textStyle: onTint),
    chip: Style(
      color: tint,
      shape: const StadiumBorder(),
      textStyle: onTint,
      selected: Style(
        gradient: gradient,
        textStyle: const TextStyle(color: white),
      ),
    ),
    toggle: Style(
      shape: const StadiumBorder(),
      color: surface,
      side: BorderSide(color: line, width: 1.5),
      selected: Style(
        color: tint,
        side: BorderSide(color: strong, width: 1.5),
        textStyle: onTint,
      ),
    ),
    switchTrack: Style(
      width: 52,
      height: 30,
      color: isDark ? line : shades.at(0.4, 0.66),
    ),
    switchThumb: Style(width: 24, height: 24, shadows: glow(3)),
    slider: Style(height: 8, color: tint),
    sliderFill: Style(gradient: gradient),
    sliderThumb: Style(
      width: 26,
      height: 26,
      color: surface,
      side: BorderSide(color: strong, width: 2.5),
      shadows: glow(4),
    ),
    segmentedButton: Style(
      padding: const EdgeInsets.all(4),
      color: tint,
      shape: const StadiumBorder(),
    ),
    segment: Style(
      shape: const StadiumBorder(),
      selected: Style(textStyle: onTint),
    ),
    segmentIndicator: Style(shape: const StadiumBorder(), shadows: glow(4)),
    tabIndicator: Style(height: 4, gradient: gradient),
    navigationBar: Style(
      margin: const EdgeInsets.all(12),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      shadows: glow(12),
    ),
    navigationItem: Style(selected: Style(textStyle: onTint)),
    navigationIndicator: Style(color: tint),
    pageDot: Style(selected: Style(gradient: gradient)),
    stepMark: Style(selected: Style(gradient: gradient)),
    stepLine: Style(
      color: tint,
      selected: Style(gradient: gradient),
    ),
    searchField: const Style(shape: StadiumBorder()),
    dropZone: Style(
      color: surface,
      side: BorderSide(color: line, width: 1.5),
    ),
    calendarRange: Style(color: tint),
    wheelIndicator: Style(color: tint),
    dialTrack: Style(color: tint),
    messageBubble: Style(
      color: surface,
      shadows: glow(4),
      selected: Style(
        gradient: gradient,
        textStyle: const TextStyle(color: white),
      ),
    ),
    followEnd: Style(shadows: glow(10)),
    soundBar: Style(width: 4, selected: Style(gradient: gradient)),
    listTile: Style(selected: Style(color: tint)),
    tableRow: Style(selected: Style(color: tint)),
    dialog: Style(shadows: glow(20)),
    iconButton: const Style(shape: CircleBorder()),
    avatar: Style(color: tint, textStyle: onTint),
    kbd: Style(color: tint, side: BorderSide.none, textStyle: onTint),
    progressRing: Style(color: tint),
    tooltip: Style(
      color: strong,
      shape: const StadiumBorder(),
      textStyle: TextStyle(color: isDark ? surface : white),
    ),
    toast: Style(shadows: glow(12)),
    disclosure: Style(
      margin: const EdgeInsets.only(bottom: 8),
      color: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      side: BorderSide(color: line),
      selected: Style(
        color: tint,
        side: BorderSide(color: tint),
      ),
    ),
    skeleton: Style(color: tint),
    progressBar: Style(height: 8, color: tint),
    progressFill: Style(gradient: gradient),
    meter: Style(height: 8, color: tint),
    gaugeTrack: Style(color: tint),
    boardItem: Style(shadows: glow(4)),
    codeBlock: Style(color: surface, shadows: glow(9)),
    arrivingCursor: Style(gradient: gradient),
  );
}
