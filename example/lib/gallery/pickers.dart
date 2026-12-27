import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'demo.dart';

final pickerDemos = <Demo>[
  Demo(
    'Color picker',
    'Any color, or one of a few that go well together.',
    (context) => Kept(
      const Color(0xFF2563EB),
      builder: (color, onChanged) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          StyledColorPicker(
            value: color,
            onChanged: onChanged,
            swatches: const [
              Color(0xFFDC2626),
              Color(0xFFEA580C),
              Color(0xFFFACC15),
              Color(0xFF16A34A),
              Color(0xFF2563EB),
              Color(0xFF7C3AED),
            ],
            semanticLabel: 'Color of the label',
          ),
          Text(_hexOf(color)),
        ],
      ),
    ),
  ),
  Demo(
    'Dial picker',
    'A number that people know from a real dial.',
    (context) => Kept(
      21.5,
      builder: (temperature, onChanged) => StyledDialPicker(
        value: temperature,
        onChanged: onChanged,
        min: 10,
        max: 30,
        step: 0.5,
        labelText: 'Living room',
        valueFormat: const RawChartValueFormat(suffix: ' °C'),
      ),
    ),
  ),
  Demo(
    'Ruler picker',
    'A long scale that slides below a mark.',
    (context) => Kept(
      68.0,
      builder: (weight, onChanged) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text('${weight.round()} kg', style: const TextStyle(fontSize: 24)),
          StyledRulerPicker(
            value: weight,
            onChanged: onChanged,
            min: 30,
            max: 150,
            valueFormat: const RawChartValueFormat(suffix: ' kg'),
            semanticLabel: 'Weight',
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Wheel picker',
    'Options that turn like the numbers of a lock.',
    (context) => Kept(
      3,
      builder: (day, onChanged) => StyledWheelPicker(
        options: const {
          1: 'Monday',
          2: 'Tuesday',
          3: 'Wednesday',
          4: 'Thursday',
          5: 'Friday',
          6: 'Saturday',
          7: 'Sunday',
        },
        value: day,
        onChanged: onChanged,
        isLooping: true,
        semanticLabel: 'Day',
      ),
    ),
  ),
];

/// How people write a color.
String _hexOf(Color color) {
  final digits = (color.toARGB32() & 0xFFFFFF).toRadixString(16);
  return '#${digits.padLeft(6, '0').toUpperCase()}';
}
