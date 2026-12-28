import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../shapes.dart';
import 'shades.dart';

/// Everything is round, until it is chosen or held. Then it grows petals. And
/// what opens grows out of its button.
StyledThemeData bloom(Shades shades) {
  final Shades(:strong, :isDark) = shades;
  final surface = isDark ? shades.at(0.22, 0.15) : white;
  final tint = isDark ? shades.at(0.32, 0.27) : shades.at(0.72, 0.925);
  final line = isDark ? shades.at(0.28, 0.42) : shades.at(0.5, 0.8);
  final onTint = TextStyle(color: readable(strong, on: tint));
  final onStrong = TextStyle(color: isDark ? shades.at(0.5, 0.12) : white);
  return StyledThemeData(
    pageColor: isDark ? shades.at(0.26, 0.09) : shades.at(0.6, 0.975),
    textStyle: TextStyle(
      color: isDark ? shades.at(0.6, 0.96) : shades.at(0.5, 0.13),
      fontSize: 15,
      height: 1.35,
    ),
    accentColor: strong,
    surfaceColor: surface,
    cornerRadius: 16,
    // The petals swing a little before they are at rest.
    motion: const StyleMotion.spring(
      duration: Duration(milliseconds: 420),
      bounce: 0.5,
    ),
    popupsMorph: true,
    fields: Style(
      color: surface,
      side: BorderSide(color: line, width: 1.5),
    ),
    boxes: Style(shape: _box(24), side: BorderSide.none, shadows: const []),
    popups: Style(shape: _box(22)),
    button: const Style(
      minHeight: 44,
      padding: EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      shape: _pill,
      hovered: Style(shape: Petals()),
      pressed: Style(shape: Petals(depth: 5), scale: 0.97),
    ),
    secondaryButton: Style(color: tint, textStyle: onTint),
    // The one flower that is always there, until it turns into its menu.
    floatingButton: const Style(
      shape: Petals(depth: 5, length: 18),
      hovered: Style(shape: Petals(depth: 6.5, length: 18)),
      pressed: Style(shape: Petals(depth: 8, length: 18)),
    ),
    iconButton: Style(
      shape: _pill,
      hovered: const Style(shape: Petals()),
      pressed: const Style(shape: Petals(depth: 5)),
      selected: Style(
        color: tint,
        shape: const Petals(depth: 4),
        textStyle: onTint,
      ),
    ),
    slideToConfirmThumb: const Style(
      shape: Petals(depth: 0, count: 8),
      hovered: Style(shape: Petals(depth: 3, count: 8)),
      pressed: Style(shape: Petals(depth: 5, count: 8)),
    ),
    buttonGroup: Style(color: tint, shape: _pill),
    buttonGroupItem: Style(textStyle: onTint),
    toolbar: Style(color: surface, shape: _pill),
    chip: Style(
      color: tint,
      shape: _smallPill,
      textStyle: onTint,
      selected: Style(
        color: strong,
        shape: const Petals(depth: 2.5, length: 12),
        textStyle: onStrong,
      ),
    ),
    toggle: Style(
      color: surface,
      shape: _pill,
      side: BorderSide(color: line, width: 1.5),
      selected: Style(
        color: strong,
        shape: const Petals(),
        side: BorderSide(color: strong, width: 1.5),
        textStyle: onStrong,
      ),
    ),
    checkbox: Style(
      width: 24,
      height: 24,
      shape: const Petals(depth: 0, count: 8, radius: 8),
      side: BorderSide(color: strong, width: 2),
      selected: const Style(shape: Petals(depth: 2.5, count: 8)),
    ),
    radio: Style(
      width: 24,
      height: 24,
      side: BorderSide(color: strong, width: 2),
    ),
    radioMark: const Style(
      width: 14,
      height: 14,
      shape: Petals(depth: 2.5, count: 6),
    ),
    switchTrack: Style(
      width: 54,
      height: 32,
      padding: const EdgeInsets.all(4),
      color: isDark ? line : shades.at(0.22, 0.6),
      selected: Style(color: strong),
    ),
    switchThumb: const Style(
      width: 24,
      height: 24,
      shape: Petals(depth: 0, count: 8),
      pressed: Style(scale: 1.1),
      selected: Style(shape: Petals(depth: 3, count: 8)),
    ),
    ratingMark: Style(
      width: 26,
      height: 26,
      color: tint,
      side: BorderSide.none,
      shape: const Petals(depth: 0, count: 6),
      scale: 0.7,
      selected: Style(
        color: strong,
        shape: const Petals(depth: 5, count: 6),
        scale: 1,
      ),
    ),
    slider: Style(height: 10, color: tint, shape: _pill),
    sliderThumb: const Style(
      width: 28,
      height: 28,
      shape: Petals(depth: 0, count: 8),
      hovered: Style(shape: Petals(depth: 3, count: 8)),
      pressed: Style(shape: Petals(depth: 4, count: 8), scale: 1.15),
    ),
    segmentedButton: Style(
      padding: const EdgeInsets.all(4),
      color: tint,
      shape: _pill,
    ),
    segment: Style(
      shape: _pill,
      textStyle: onTint,
      selected: Style(textStyle: onStrong),
    ),
    segmentIndicator: Style(
      color: strong,
      shape: const Petals(depth: 2.5, length: 12),
      shadows: const [],
    ),
    calendarDay: const Style(
      shape: _pill,
      selected: Style(shape: Petals(depth: 3.5)),
    ),
    calendarRange: Style(color: tint, shape: _pill),
    wheelIndicator: Style(color: tint, shape: _box(14)),
    dialTrack: Style(color: tint),
    dialThumb: const Style(
      width: 28,
      height: 28,
      shape: Petals(depth: 0, count: 8),
      pressed: Style(shape: Petals(depth: 4, count: 8), scale: 1.15),
    ),
    colorThumb: const Style(
      shape: Petals(depth: 0, count: 8),
      pressed: Style(shape: Petals(depth: 3, count: 8), scale: 1.15),
    ),
    colorSwatch: const Style(
      shape: Petals(depth: 0, count: 8),
      selected: Style(shape: Petals(depth: 3.5, count: 8)),
    ),
    // A small flower on the line.
    tabIndicator: const Style(
      width: 11,
      height: 11,
      shape: Petals(depth: 1.6, count: 6),
    ),
    navigationItem: Style(selected: Style(textStyle: onTint)),
    navigationIndicator: Style(color: tint, shape: const Petals(radius: 22)),
    pageButton: const Style(
      shape: _pill,
      selected: Style(shape: Petals(depth: 3.5)),
    ),
    pageDot: const Style(
      width: 9,
      height: 9,
      shape: Petals(depth: 0, count: 6),
      selected: Style(
        width: 18,
        height: 18,
        shape: Petals(depth: 2.4, count: 6),
      ),
    ),
    stepMark: const Style(
      shape: Petals(depth: 0, count: 8),
      selected: Style(shape: Petals(count: 8)),
    ),
    stepLine: Style(color: tint),
    menuItem: Style(shape: _box(14)),
    dialog: Style(shape: _box(30)),
    toast: Style(shape: _box(22)),
    listTile: Style(
      shape: const Petals(depth: 0, radius: 18),
      selected: Style(color: tint, shape: const Petals(radius: 18)),
    ),
    disclosureTitle: Style(shape: _box(18)),
    timelineMark: const Style(
      shape: Petals(depth: 0, count: 6),
      selected: Style(shape: Petals(count: 6)),
    ),
    messageBubble: Style(color: tint, shape: _box(20)),
    soundBar: const Style(width: 4),
    workMark: const Style(
      shape: Petals(depth: 0, count: 8),
      selected: Style(shape: Petals(depth: 2.2, count: 8)),
    ),
    boardItem: Style(shape: _box(16)),
    media: Style(shape: _box(24)),
    imageViewerItem: Style(shape: _box(12)),
    avatar: Style(color: tint, textStyle: onTint),
    progressBar: Style(height: 10, color: tint, shape: _pill),
    progressRing: Style(
      width: 46,
      height: 46,
      color: tint,
      shape: const Petals(depth: 4, count: 9),
      side: const BorderSide(width: 5),
    ),
    progressRingFill: const Style(side: BorderSide(width: 5)),
    meter: Style(height: 10, color: tint, shape: _pill),
    gaugeTrack: Style(color: tint),
    skeleton: Style(color: tint, shape: _pill),
    codeBlock: Style(shape: _box(20)),
    arrivingCursor: const Style(
      width: 11,
      height: 11,
      margin: EdgeInsetsDirectional.only(start: 3),
      shape: Petals(depth: 1.6, count: 6),
    ),
  );
}

/// Round, with the places where petals can grow.
const _pill = Petals(depth: 0);

/// The same for something that is not as high.
const _smallPill = Petals(depth: 0, length: 12);

RoundedRectangleBorder _box(double radius) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
