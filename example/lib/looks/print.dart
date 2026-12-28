import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'shades.dart';

/// Strong lines and hard shadows, like a printed poster.
StyledThemeData print(Shades shades) {
  const black = Color(0xFF111111);
  final isDark = shades.isDark;
  // Three bright colors with black texts.
  Color bright(double saturation, double lightness, [double turns = 0]) =>
      readable(
        shades.at(saturation, lightness, turns: turns),
        on: black,
        contrast: 8,
      );
  final first = bright(0.98, 0.64);
  final second = bright(0.87, 0.82, -0.23), third = bright(0.95, 0.74, 0.41);
  final ink = isDark ? const Color(0xFFF5F5F4) : black;
  final paper = isDark ? const Color(0xFF35302D) : const Color(0xFFFFFFFF);
  final edge = BorderSide(color: ink, width: 2.5);
  final drop = [BoxShadow(color: ink, offset: const Offset(4, 4))];
  const onColor = TextStyle(color: black, fontWeight: FontWeight.w800);
  final card = Style(color: paper, side: edge, shadows: drop);
  // The same for what is small.
  final mark = Style(side: BorderSide(color: ink, width: 2));
  final chosen = mark.merge(
    Style(
      color: first,
      textStyle: const TextStyle(color: black),
    ),
  );
  // A line in a chart has no black edge, so it has to be a little darker.
  Color line(double turns) =>
      readable(shades.at(0.9, 0.62, turns: turns), on: paper, contrast: 3);
  // It is pushed down onto its own shadow.
  const pushed = Style(offset: Offset(4, 4), scale: 1, shadows: []);
  return StyledThemeData(
    pageColor: isDark ? const Color(0xFF1F1B19) : const Color(0xFFFFF4E6),
    textStyle: TextStyle(color: ink, fontSize: 15, height: 1.35),
    accentColor: first,
    surfaceColor: paper,
    chartColors: [
      for (final turns in [0.41, -0.23, 0.0, 0.6, 0.2, -0.1]) line(turns),
    ],
    cornerRadius: 0,
    motion: const StyleMotion.spring(duration: Duration(milliseconds: 140)),
    fields: card.merge(
      Style(
        focused: Style(side: BorderSide(color: ink, width: 4.5)),
      ),
    ),
    boxes: card,
    popups: card,
    titles: const Style(textStyle: TextStyle(fontWeight: FontWeight.w900)),
    button: Style(
      minHeight: 44,
      side: edge,
      shadows: drop,
      textStyle: onColor,
      hovered: Style(color: second),
      pressed: pushed,
    ),
    secondaryButton: card.merge(
      Style(
        textStyle: TextStyle(color: ink),
        hovered: Style(
          color: Color.alphaBlend(ink.withValues(alpha: 0.12), paper),
        ),
        pressed: pushed,
      ),
    ),
    destructiveButton: Style(side: edge, shadows: drop, pressed: pushed),
    floatingButton: Style(
      side: edge,
      shadows: drop,
      textStyle: onColor,
      hovered: Style(color: second),
      pressed: pushed,
    ),
    slideToConfirm: Style(padding: EdgeInsets.zero, shadows: drop),
    slideToConfirmFill: Style(
      color: third,
      textStyle: const TextStyle(color: black),
    ),
    buttonGroup: card,
    toolbar: card,
    chip: mark.merge(Style(color: paper, selected: chosen)),
    mention: Style(
      color: first,
      textStyle: const TextStyle(color: black),
    ),
    link: Style(
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
      hovered: Style(
        color: first,
        textStyle: const TextStyle(color: black),
      ),
    ),
    toggle: Style(
      color: paper,
      side: edge,
      selected: Style(color: third, textStyle: onColor),
    ),
    checkbox: Style(
      color: paper,
      side: edge,
      selected: Style(color: second),
    ),
    radio: Style(
      color: paper,
      side: edge,
      shape: const CircleBorder(),
      selected: Style(color: first),
    ),
    switchTrack: Style(
      width: 50,
      height: 28,
      shape: const RoundedRectangleBorder(),
      color: paper,
      side: edge,
      padding: const EdgeInsets.all(6),
      selected: Style(color: third),
    ),
    switchThumb: Style(
      width: 16,
      height: 16,
      shape: const RoundedRectangleBorder(),
      color: ink,
      selected: const Style(color: black),
    ),
    ratingMark: mark.merge(Style(selected: Style(color: first))),
    slider: Style(
      height: 12,
      shape: const RoundedRectangleBorder(),
      color: paper,
      side: edge,
    ),
    sliderFill: Style(
      shape: const RoundedRectangleBorder(),
      color: second,
      side: edge,
    ),
    sliderThumb: Style(
      width: 18,
      height: 28,
      shape: const RoundedRectangleBorder(),
      side: edge,
    ),
    segmentedButton: Style(
      padding: const EdgeInsets.all(2.5),
      color: paper,
      side: edge,
    ),
    segment: const Style(selected: Style(textStyle: onColor)),
    segmentIndicator: Style(color: first, shadows: const []),
    dropZone: Style(color: paper, side: edge),
    dateSegment: Style(
      focused: Style(
        color: first,
        textStyle: const TextStyle(color: black),
      ),
    ),
    calendarDay: Style(selected: chosen),
    calendarRange: Style(
      color: isDark ? second.withValues(alpha: 0.3) : second,
    ),
    colorArea: Style(side: edge),
    colorTrack: Style(
      height: 16,
      shape: const RoundedRectangleBorder(),
      side: edge,
    ),
    colorThumb: Style(
      shape: const RoundedRectangleBorder(),
      side: BorderSide(color: ink, width: 2),
      outline: const BorderSide(color: Color(0xFFFFFFFF), width: 2),
    ),
    colorSwatch: mark,
    dialTrack: Style(side: const BorderSide(width: 16)),
    dialThumb: mark.merge(
      const Style(width: 22, height: 22, shape: RoundedRectangleBorder()),
    ),
    wheelItem: const Style(selected: Style(textStyle: onColor)),
    wheelIndicator: chosen,
    tabIndicator: Style(
      height: 8,
      shape: const RoundedRectangleBorder(),
      color: second,
      side: BorderSide(color: ink, width: 2),
    ),
    navigationBar: Style(
      margin: const EdgeInsets.fromLTRB(12, 12, 16, 16),
      shape: const RoundedRectangleBorder(),
      side: edge,
      shadows: drop,
    ),
    navigationRail: Style(shape: BorderDirectional(end: edge)),
    navigationDrawer: Style(shape: BorderDirectional(end: edge)),
    navigationItem: const Style(selected: Style(textStyle: onColor)),
    navigationIndicator: Style(color: first),
    pageButton: Style(selected: chosen),
    pageDot: mark.merge(
      Style(
        width: 12,
        height: 12,
        shape: const RoundedRectangleBorder(),
        color: paper,
        selected: Style(width: 26, color: first),
      ),
    ),
    stepMark: mark.merge(
      Style(
        shape: const RoundedRectangleBorder(),
        color: paper,
        focused: Style(color: first, textStyle: onColor),
        selected: Style(color: third, textStyle: onColor),
      ),
    ),
    stepLine: Style(color: ink),
    menu: const Style(padding: EdgeInsets.all(2.5)),
    menuItem: Style(
      hovered: Style(color: first, textStyle: onColor),
      focused: Style(color: first, textStyle: onColor),
    ),
    tooltip: Style(color: third, side: edge, textStyle: onColor),
    dialog: Style(
      shadows: [BoxShadow(color: ink, offset: const Offset(8, 8))],
    ),
    listTile: Style(
      selected: Style(
        color: second,
        textStyle: const TextStyle(color: black),
      ),
    ),
    iconButton: Style(
      selected: mark.merge(Style(color: first, textStyle: onColor)),
    ),
    tableHeader: Style(
      color: first,
      textStyle: const TextStyle(color: black),
    ),
    tableRow: Style(
      selected: Style(
        color: second,
        textStyle: const TextStyle(color: black),
      ),
    ),
    timelineMark: mark.merge(const Style(shape: RoundedRectangleBorder())),
    timelineLine: Style(color: ink),
    messageBubble: mark.merge(Style(color: paper, selected: chosen)),
    soundBar: mark.merge(
      Style(
        width: 8,
        color: paper,
        shape: const RoundedRectangleBorder(),
        selected: Style(color: third),
      ),
    ),
    workMark: mark.merge(const Style(shape: RoundedRectangleBorder())),
    media: Style(side: edge, shadows: drop),
    thumbnail: Style(side: edge, shadows: drop),
    imageViewerItem: mark,
    boardColumn: Style(side: edge),
    boardHeader: Style(
      color: first,
      textStyle: const TextStyle(color: black),
    ),
    scrollbarThumb: Style(shape: const RoundedRectangleBorder(), color: ink),
    tag: mark,
    badge: mark,
    kbd: mark.merge(Style(color: paper)),
    avatar: mark.merge(Style(color: second, textStyle: onColor)),
    separator: Style(height: 2, color: ink),
    sheet: Style(side: edge),
    sideSheet: Style(side: edge),
    actionSheetItem: Style(
      hovered: Style(
        color: first,
        textStyle: const TextStyle(color: black),
      ),
    ),
    banner: Style(side: edge, shadows: drop),
    toast: Style(color: second, side: edge, shadows: drop, textStyle: onColor),
    disclosure: card.merge(
      const Style(margin: EdgeInsets.only(right: 4, bottom: 14)),
    ),
    progressBar: Style(
      height: 16,
      shape: const RoundedRectangleBorder(),
      color: paper,
      side: edge,
    ),
    progressFill: Style(
      shape: const RoundedRectangleBorder(),
      color: third,
      side: edge,
    ),
    meter: Style(
      height: 16,
      shape: const RoundedRectangleBorder(),
      color: paper,
      side: edge,
    ),
    meterFill: Style(shape: const RoundedRectangleBorder(), side: edge),
    chartMark: mark.merge(const Style(shape: RoundedRectangleBorder())),
    codeBlock: card,
    // Like in an old computer.
    arrivingCursor: Style(
      width: 9,
      height: 16,
      shape: const RoundedRectangleBorder(),
      color: ink,
    ),
    // And like a counter with wheels.
    counter: const Style(
      clipBehavior: Clip.hardEdge,
      hidden: Style(opacity: 1, offsetFraction: Offset(0, 1)),
    ),
  );
}
