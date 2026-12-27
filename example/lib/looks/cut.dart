import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'shades.dart';

/// Every part has a shape of its own, and they turn into one another.
StyledThemeData cut(Shades shades) {
  final Shades(:strong, :isDark) = shades;
  final tint = isDark ? shades.at(0.6, 0.19) : shades.at(0.84, 0.9);
  final surface = isDark ? shades.at(0.45, 0.13) : white;
  final line = BorderSide(color: strong, width: 1.5);
  BeveledRectangleBorder cut(double size) =>
      BeveledRectangleBorder(borderRadius: BorderRadius.circular(size));
  const flower = StarShapeBorder(
    corners: 8,
    insetFraction: 0.25,
    cornerRadius: 3,
    insetRadius: 2,
  );
  const hexagon = PolygonShapeBorder(sides: 6);
  return StyledThemeData(
    pageColor: isDark ? shades.at(0.47, 0.08) : shades.at(0.76, 0.965),
    textStyle: TextStyle(
      color: isDark ? shades.at(1, 0.95) : shades.at(0.5, 0.125),
      fontSize: 15,
      height: 1.35,
    ),
    accentColor: strong,
    surfaceColor: surface,
    cornerRadius: 10,
    motion: const StyleMotion.spring(
      duration: Duration(milliseconds: 380),
      bounce: 0.35,
    ),
    fields: Style(color: surface, shape: cut(10), side: line),
    boxes: Style(shape: cut(16), side: line),
    popups: Style(shape: cut(12), side: line),
    button: Style(
      minHeight: 44,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      shape: cut(10),
      hovered: const Style(
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.horizontal(
            left: Radius.circular(22),
            right: Radius.circular(22),
          ),
        ),
      ),
    ),
    secondaryButton: Style(color: tint),
    floatingButton: Style(
      shape: cut(16),
      hovered: Style(shape: cut(28)),
    ),
    buttonGroup: Style(color: tint),
    toolbar: Style(color: surface, shape: cut(12), side: line),
    chip: Style(
      color: tint,
      shape: cut(6),
      selected: Style(shape: cut(16)),
    ),
    toggle: Style(
      color: surface,
      shape: cut(10),
      side: line,
      selected: Style(shape: cut(20)),
    ),
    checkbox: Style(
      width: 26,
      height: 26,
      shape: const PolygonShapeBorder(sides: 8),
      side: BorderSide(color: strong, width: 2),
      selected: const Style(shape: flower),
    ),
    checkboxMark: const Style(
      shape: StarShapeBorder(corners: 5, insetFraction: 0.45),
    ),
    radio: Style(
      width: 26,
      height: 26,
      shape: hexagon,
      side: BorderSide(color: strong, width: 2),
    ),
    radioMark: const Style(shape: hexagon),
    switchTrack: const Style(
      width: 56,
      height: 32,
      padding: EdgeInsets.all(3),
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(9)),
      ),
    ),
    switchThumb: const Style(
      width: 26,
      height: 26,
      shape: CircleBorder(),
      selected: Style(shape: flower, turns: 0.5),
    ),
    slider: Style(height: 8, color: tint, shape: cut(4)),
    sliderFill: Style(shape: cut(4)),
    sliderThumb: const Style(width: 30, height: 30, shape: flower),
    segmentedButton: Style(
      color: tint,
      shape: cut(10),
      padding: const EdgeInsets.all(3),
    ),
    segment: Style(shape: cut(8)),
    segmentIndicator: Style(color: strong, shape: cut(8), shadows: const []),
    dropZone: Style(shape: cut(16), side: line),
    calendarDay: Style(
      shape: cut(8),
      selected: const Style(shape: flower),
    ),
    calendarRange: Style(color: tint, shape: cut(8)),
    colorArea: Style(shape: cut(14)),
    colorTrack: Style(height: 14, shape: cut(7)),
    colorThumb: const Style(width: 24, height: 24, shape: hexagon),
    colorSwatch: const Style(shape: hexagon),
    wheelIndicator: Style(color: tint, shape: cut(8)),
    dialTrack: Style(color: tint),
    dialThumb: const Style(shape: flower),
    tabIndicator: const Style(
      width: 20,
      height: 10,
      shape: TriangleShapeBorder(
        point1: Alignment.bottomLeft,
        point2: Alignment.bottomRight,
        point3: Alignment.topCenter,
      ),
    ),
    navigationBar: Style(
      margin: const EdgeInsets.all(12),
      shape: cut(16),
      side: line,
    ),
    navigationIndicator: Style(
      color: tint,
      shape: const TrapezoidShapeBorder(insetFraction: 0.12),
    ),
    pageButton: Style(
      shape: cut(8),
      selected: const Style(shape: flower),
    ),
    pageDot: Style(
      width: 12,
      height: 12,
      shape: cut(6),
      selected: const Style(width: 26),
    ),
    stepMark: const Style(
      shape: PolygonShapeBorder(sides: 8),
      selected: Style(shape: flower),
    ),
    menuBarItem: Style(shape: cut(6)),
    menuItem: Style(shape: cut(8)),
    tooltip: Style(shape: cut(6)),
    dialog: Style(shape: cut(28)),
    iconButton: Style(
      shape: cut(8),
      selected: const Style(shape: flower),
    ),
    messageBubble: Style(color: tint, shape: cut(8)),
    timelineMark: const Style(shape: hexagon),
    media: Style(shape: cut(16)),
    banner: Style(shape: cut(14)),
    tag: Style(shape: cut(6)),
    kbd: Style(shape: cut(5)),
    avatar: Style(color: tint, shape: hexagon),
    badge: const Style(shape: PolygonShapeBorder(sides: 8)),
    sheet: const Style(
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    toast: Style(shape: cut(12)),
    disclosureTitle: Style(
      shape: cut(10),
      selected: Style(color: tint),
    ),
    progressBar: Style(height: 10, color: tint, shape: cut(5)),
    progressFill: Style(shape: cut(5)),
    meter: Style(height: 10, color: tint, shape: cut(5)),
    meterFill: Style(shape: cut(5)),
    skeleton: Style(shape: cut(4)),
    // The bars stand on their line.
    chartMark: const Style(
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
      ),
    ),
    gaugeTrack: Style(color: tint),
  );
}
