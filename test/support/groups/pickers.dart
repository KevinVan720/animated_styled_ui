import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';
import '../group.dart';

/// Everything to choose a number, a color or something else by hand.
final pickers = Group(
  onPage: {
    'color picker': () => Keeper(
      const Color(0xCC2563EB),
      builder: (value, onChanged) => StyledColorPicker(
        value: value,
        onChanged: onChanged,
        showAlpha: true,
        swatches: const [
          Color(0xFFF9A8D4),
          Color(0xFFFACC15),
          Color(0xCC2563EB),
          Color(0xFFFFFFFF),
          Color(0xFF000000),
        ],
        semanticLabel: 'Color of the label',
      ),
    ),
    'color picker without swatches': () => Keeper(
      const Color(0xFF9CA3AF),
      builder: (value, onChanged) =>
          StyledColorPicker(value: value, onChanged: onChanged),
    ),
    'dial picker': () => Keeper(
      21.5,
      builder: (value, onChanged) => StyledDialPicker(
        value: value,
        onChanged: onChanged,
        min: 10,
        max: 30,
        step: 0.5,
        labelText: 'Bedroom',
        valueFormat: const RawChartValueFormat(suffix: ' °C'),
      ),
    ),
    'dial picker without a text': () => Keeper(
      3.0,
      builder: (value, onChanged) => StyledDialPicker(
        value: value,
        onChanged: onChanged,
        max: 11,
        size: 120,
        semanticLabel: 'Volume',
      ),
    ),
    'ruler picker': () => Keeper(
      68.0,
      builder: (value, onChanged) => StyledRulerPicker(
        value: value,
        onChanged: onChanged,
        min: 30,
        max: 150,
        valueFormat: const RawChartValueFormat(suffix: ' kg'),
        semanticLabel: 'Weight',
      ),
    ),
    'wheel picker': () => Keeper(
      3,
      builder: (value, onChanged) => StyledWheelPicker(
        options: const {
          1: 'Mon',
          2: 'Tue',
          3: 'Wed',
          4: 'Thu',
          5: 'Fri',
          6: 'Sat',
          7: 'Sun',
        },
        value: value,
        onChanged: onChanged,
        isOptionEnabled: (day) => day != 5,
        semanticLabel: 'Day',
      ),
    ),
    'wheel picker without an end': () => Keeper(
      0,
      builder: (value, onChanged) => StyledWheelPicker(
        options: {for (var hour = 0; hour < 24; hour++) hour: '$hour'},
        value: value,
        onChanged: onChanged,
        isLooping: true,
        visibleCount: 3,
        semanticLabel: 'Hour',
      ),
    ),
  },
  parts: const {
    'colorArea': ThemePart(
      'color picker',
      kind: PartKind.track,
      usual: Style(height: 160),
      hasMargin: true,
      least: Size(100, 100),
    ),
    'colorTrack': ThemePart(
      'color picker',
      kind: PartKind.track,
      usual: Style(height: 12),
    ),
    'colorThumb': ThemePart(
      'color picker',
      kind: PartKind.mark,
      usual: Style(width: 20, height: 20),
      slides: true,
    ),
    'colorSwatch': ThemePart(
      'color picker',
      kind: PartKind.mark,
      usual: Style(width: 32, height: 32),
    ),
    'dialTrack': ThemePart(
      'dial picker',
      kind: PartKind.mark,
      usual: Style(width: 180, height: 180),
      hasMargin: true,
      least: Size(100, 100),
    ),
    'dialFill': ThemePart('dial picker', kind: PartKind.color),
    'dialThumb': ThemePart(
      'dial picker',
      kind: PartKind.mark,
      usual: Style(width: 24, height: 24),
      slides: true,
    ),
    'dialTick': ThemePart(
      'dial picker',
      kind: PartKind.mark,
      usual: Style(width: 2, height: 4),
    ),
    'rulerPicker': ThemePart(
      'ruler picker',
      usual: Style(padding: EdgeInsets.symmetric(vertical: 4)),
      texts: ['60 kg', '70 kg'],
      hasMargin: true,
    ),
    'rulerTick': ThemePart(
      'ruler picker',
      kind: PartKind.mark,
      usual: Style(width: 2, height: 12, margin: EdgeInsets.all(4)),
    ),
    'rulerLabel': ThemePart(
      'ruler picker',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 13)),
      texts: ['60 kg', '70 kg'],
    ),
    'rulerIndicator': ThemePart(
      'ruler picker',
      kind: PartKind.mark,
      usual: Style(width: 3, height: 32),
    ),
    'wheelPicker': ThemePart(
      'wheel picker',
      usual: Style(padding: EdgeInsets.all(4)),
      texts: ['Tue', 'Thu'],
      hasMargin: true,
    ),
    'wheelItem': ThemePart(
      'wheel picker',
      kind: PartKind.text,
      usual: Style(minHeight: 36, textStyle: TextStyle(fontSize: 16)),
      texts: ['Tue', 'Wed', 'Thu'],
    ),
    'wheelIndicator': ThemePart(
      'wheel picker',
      kind: PartKind.indicator,
      texts: ['Wed'],
    ),
  },
  moves: {
    'color picker': (tapAt(56, 333), tapAt(136, 333)),
    'dial picker': (tapAt(288, 210), tapAt(132, 210)),
    'ruler picker': (tapAt(270, 210), tapAt(150, 210)),
    'wheel picker': (tapAt(210, 246), tapAt(210, 174)),
  },
  scales: const {'ruler picker'},
  size: const Size(300, 320),
);
