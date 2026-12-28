import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'shades.dart';

/// Every corner is cut off a little, and always at the same angle. What is
/// chosen or under a mouse loses a bit more.
StyledThemeData cut(Shades shades) {
  final Shades(:strong, :isDark) = shades;
  final surface = isDark ? shades.at(0.28, 0.14) : white;
  final tint = isDark ? shades.at(0.38, 0.22) : shades.at(0.42, 0.9);
  final line = BorderSide(
    color: isDark ? shades.at(0.24, 0.36) : shades.at(0.24, 0.7),
    width: 1.5,
  );
  final edge = BorderSide(color: strong, width: 2);
  return StyledThemeData(
    pageColor: isDark ? shades.at(0.3, 0.085) : shades.at(0.3, 0.965),
    textStyle: TextStyle(
      color: isDark ? shades.at(0.4, 0.95) : shades.at(0.45, 0.12),
      fontSize: 15,
      height: 1.35,
    ),
    accentColor: strong,
    surfaceColor: surface,
    cornerRadius: 5,
    motion: const StyleMotion.spring(
      duration: Duration(milliseconds: 320),
      bounce: 0.25,
    ),
    fields: Style(color: surface, shape: _cut(5), side: line),
    boxes: Style(shape: _cut(8), side: line),
    popups: Style(shape: _cut(7), side: line),
    button: Style(
      minHeight: 44,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      shape: _cut(5),
      hovered: Style(shape: _cut(8)),
    ),
    secondaryButton: Style(color: tint),
    floatingButton: Style(
      shape: _cut(7),
      hovered: Style(shape: _cut(10)),
    ),
    iconButton: Style(
      shape: _cut(5),
      selected: Style(color: tint, shape: _cut(7)),
    ),
    slideToConfirm: Style(shape: _cut(7)),
    buttonGroup: Style(color: tint, shape: _cut(5)),
    toolbar: Style(color: surface, shape: _cut(7), side: line),
    link: Style(shape: _cut(3)),
    mention: Style(shape: _cut(3)),
    chip: Style(
      color: tint,
      shape: _cut(4),
      selected: Style(shape: _cut(7)),
    ),
    toggle: Style(
      color: surface,
      shape: _cut(5),
      side: line,
      selected: Style(shape: _cut(7), side: edge),
    ),
    toggleGroup: Style(shape: _cut(5)),
    checkbox: Style(
      width: 22,
      height: 22,
      shape: _cut(3),
      side: edge,
      selected: Style(shape: _cut(5)),
    ),
    // The same number of sides as a stop sign, so it isn't a checkbox.
    radio: Style(width: 24, height: 24, shape: _cut(7), side: edge),
    radioMark: Style(width: 11, height: 11, shape: _cut(3.2)),
    switchTrack: Style(
      width: 52,
      height: 28,
      padding: const EdgeInsets.all(4),
      shape: _cut(6),
    ),
    switchThumb: Style(
      width: 20,
      height: 20,
      shape: _cut(3.5),
      pressed: const Style(scale: 1.1),
      selected: Style(shape: _cut(6)),
    ),
    rating: Style(shape: _cut(4)),
    slider: Style(height: 6, color: tint, shape: _cut(2)),
    sliderFill: Style(shape: _cut(2)),
    sliderThumb: Style(
      width: 14,
      height: 26,
      shape: _cut(3),
      pressed: Style(shape: _cut(5)),
    ),
    segmentedButton: Style(
      color: tint,
      shape: _cut(6),
      padding: const EdgeInsets.all(3),
    ),
    segment: Style(shape: _cut(4)),
    segmentIndicator: Style(color: strong, shape: _cut(7), shadows: const []),
    innerButton: Style(shape: _cut(4)),
    dropZone: Style(shape: _cut(8), side: line),
    dateSegment: Style(shape: _cut(3)),
    calendarDay: Style(
      shape: _cut(5),
      selected: Style(shape: _cut(7)),
    ),
    calendarRange: Style(color: tint, shape: _cut(5)),
    wheelPicker: Style(shape: _cut(5)),
    wheelItem: Style(shape: _cut(4)),
    wheelIndicator: Style(color: tint, shape: _cut(5)),
    rulerPicker: Style(shape: _cut(5)),
    rulerIndicator: Style(shape: _cut(1)),
    dialTrack: Style(color: tint),
    dialThumb: Style(width: 24, height: 24, shape: _cut(7)),
    colorArea: Style(shape: _cut(8)),
    colorTrack: Style(height: 12, shape: _cut(3)),
    colorThumb: Style(width: 22, height: 22, shape: _cut(5)),
    colorSwatch: Style(
      shape: _cut(5),
      selected: Style(shape: _cut(7)),
    ),
    tab: Style(shape: _cut(5)),
    tabIndicator: Style(height: 3, shape: _cut(1)),
    navigationBar: Style(
      margin: const EdgeInsets.all(12),
      shape: _cut(8),
      side: line,
    ),
    navigationItem: Style(shape: _cut(5)),
    navigationIndicator: Style(color: tint, shape: _cut(7)),
    crumb: Style(shape: _cut(4)),
    pageButton: Style(
      shape: _cut(5),
      selected: Style(shape: _cut(7)),
    ),
    pageDot: Style(
      width: 9,
      height: 9,
      shape: _cut(2.5),
      selected: const Style(width: 24),
    ),
    stepMark: Style(
      shape: _cut(5),
      selected: Style(shape: _cut(7)),
    ),
    stepLine: Style(shape: _cut(1)),
    menuBar: Style(shape: _cut(5)),
    menuBarItem: Style(shape: _cut(4)),
    menuItem: Style(shape: _cut(4)),
    commandField: Style(shape: _cut(5)),
    tooltip: Style(shape: _cut(4)),
    dialog: Style(shape: _cut(10)),
    sheet: Style(
      shape: _corners(const BorderRadius.vertical(top: Radius.circular(10))),
    ),
    sheetHandle: Style(shape: _cut(2)),
    sideSheet: Style(
      shape: _corners(
        const BorderRadiusDirectional.horizontal(start: Radius.circular(10)),
      ),
    ),
    actionSheet: Style(shape: _cut(8)),
    actionSheetItem: Style(shape: _cut(5)),
    toast: Style(shape: _cut(7)),
    banner: Style(shape: _cut(7)),
    listTile: Style(
      shape: _cut(5),
      selected: Style(shape: _cut(8)),
    ),
    reorderableItem: Style(shape: _cut(5)),
    treeItem: Style(shape: _cut(4)),
    swipeAction: Style(shape: _cut(5)),
    disclosureTitle: Style(
      shape: _cut(5),
      selected: Style(color: tint),
    ),
    timelineMark: Style(shape: _cut(3)),
    messageBubble: Style(color: tint, shape: _cut(6)),
    soundBar: Style(width: 4, shape: _cut(1.5)),
    workMark: Style(
      shape: _cut(4),
      selected: Style(shape: _cut(6)),
    ),
    boardColumn: Style(shape: _cut(8)),
    boardItem: Style(shape: _cut(5)),
    boardSlot: Style(shape: _cut(5)),
    media: Style(shape: _cut(8)),
    thumbnail: Style(shape: _cut(7)),
    imageViewerItem: Style(shape: _cut(5)),
    avatar: Style(color: tint, shape: _cut(5)),
    badge: Style(shape: _cut(4)),
    tag: Style(shape: _cut(4)),
    kbd: Style(shape: _cut(3)),
    progressBar: Style(height: 8, color: tint, shape: _cut(2.5)),
    progressFill: Style(shape: _cut(2.5)),
    meter: Style(height: 8, color: tint, shape: _cut(2.5)),
    meterFill: Style(shape: _cut(2.5)),
    skeleton: Style(shape: _cut(3)),
    scrollbarThumb: Style(shape: _cut(2)),
    chart: Style(shape: _cut(5)),
    // The bars stand on their line.
    chartMark: Style(
      shape: _corners(const BorderRadius.vertical(top: Radius.circular(3))),
    ),
    heatmapCell: Style(shape: _cut(3)),
    gaugeTrack: Style(color: tint),
    codeBlock: Style(shape: _cut(7)),
    arrivingCursor: Style(width: 8, height: 8, shape: _cut(2.4)),
  );
}

/// A box that has lost this much of every corner.
RectangleShapeBorder _cut(double size) => _corners(BorderRadius.circular(size));

RectangleShapeBorder _corners(BorderRadiusGeometry corners) =>
    RectangleShapeBorder(
      borderRadius: corners,
      cornerStyles: const RectangleCornerStyles.all(CornerStyle.straight),
    );
