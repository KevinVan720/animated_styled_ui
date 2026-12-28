import 'dart:async';
import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../heart_icon.dart';
import '../shapes.dart';
import 'demo.dart';

/// The weather of the next days, and what stands for it.
final _days = <(String, String, Style)>[
  ('Friday', 'Sunny, 24\u00a0°C', _weather(46, 46, sun(46), 0xFFFFA62B)),
  ('Saturday', 'Cloudy, 19\u00a0°C', _weather(54, 35, cloud, 0xFF8FA9BF)),
  ('Sunday', 'Rain, 15\u00a0°C', _weather(33, 46, drop, 0xFF3B82F6)),
  ('Monday', 'Thunder, 13\u00a0°C', _weather(33, 47, bolt, 0xFFF5B700)),
];

Style _weather(double width, double height, ShapeBorder shape, int color) =>
    Style(
      width: width,
      height: height,
      shape: shape,
      color: Color(color),
      motion: const StyleMotion.spring(
        duration: Duration(milliseconds: 600),
        bounce: 0.25,
      ),
    );

/// A change in the code of an app.
const _change = [
  RawCodeLine('class Train {'),
  RawCodeLine('  final int speed = 80;', change: RawLineChange.removed),
  RawCodeLine('  final int speed = 120;', change: RawLineChange.added),
  RawCodeLine('  final bool isLate = false;', change: RawLineChange.added),
  RawCodeLine('}'),
];

final textDemos = [
  Demo(
    'Swap',
    'One thing takes the place of another, such as a word or a whole card.',
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Kept(
          0,
          builder: (day, onChanged) => StyledCard(
            child: Row(
              spacing: 14,
              children: [
                SizedBox.square(
                  dimension: 56,
                  child: Center(child: StyledContainer(style: _days[day].$3)),
                ),
                Expanded(
                  child: StyledSwap(
                    value: _days[day],
                    alignment: AlignmentDirectional.centerStart,
                    builder: (context, day) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(day.$1), Text(day.$2)],
                    ),
                  ),
                ),
                StyledIconButton(
                  icon: const Icon(Icons.arrow_forward),
                  semanticLabel: 'The next day',
                  onPressed: () => onChanged((day + 1) % _days.length),
                ),
              ],
            ),
          ),
        ),
        Kept(
          false,
          builder: (isFollowing, onChanged) => StyledButton.secondary(
            onPressed: () => onChanged(!isFollowing),
            child: StyledSwap(
              value: isFollowing,
              builder: (context, isFollowing) =>
                  Text(isFollowing ? 'Following' : 'Follow'),
            ),
          ),
        ),
      ],
    ),
  ),
  Demo(
    'Counter',
    'A number whose digits roll to the next one.',
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Kept(
          false,
          builder: (isLiked, onChanged) => StyledButton.secondary(
            onPressed: () => onChanged(!isLiked),
            icon: HeartIcon(isFull: isLiked, size: 20),
            child: StyledCounter(isLiked ? 1240 : 1239),
          ),
        ),
        Kept(
          4.0,
          builder: (people, onChanged) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DefaultTextStyle.merge(
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                ),
                child: StyledCounter(
                  people * 18.5,
                  format: (price) => '${price.toStringAsFixed(2)} €',
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'for a boat with '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: StyledCounter(people),
                    ),
                    const TextSpan(text: ' seats'),
                  ],
                ),
              ),
              StyledSlider(
                value: people,
                min: 2,
                max: 12,
                divisions: 10,
                onChanged: onChanged,
                semanticLabel: 'Seats',
              ),
            ],
          ),
        ),
      ],
    ),
  ),
  Demo(
    'Arriving text',
    'A text that is still being written, such as an answer of an AI.',
    (context) => const _Answer(),
  ),
  Demo(
    'Code block',
    'Code or a command that somebody may want to copy.',
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const StyledCodeBlock('flutter pub add animated_styled_ui'),
        Kept(
          true,
          builder: (isShown, onChanged) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              StyledCodeBlock.lines(
                [
                  for (final RawCodeLine(:text, :change) in _change)
                    if (isShown)
                      RawCodeLine(text, change: change)
                    else if (change != RawLineChange.removed)
                      RawCodeLine(text),
                ],
                label: 'train.dart',
                lineNumbers: true,
              ),
              StyledSwitch(
                value: isShown,
                onChanged: onChanged,
                label: const Text('What has changed'),
              ),
            ],
          ),
        ),
      ],
    ),
  ),
];

/// A question, and an answer that comes in a few letters at a time.
class _Answer extends StatefulWidget {
  const _Answer();

  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState extends State<_Answer> {
  static const _all =
      'Take the train at 8:10. It goes along the sea for an hour, so sit on '
      'the left side. The old town is ten minutes on foot from the station, '
      'and the café at the corner opens at nine.';

  /// How many letters of each answer are there.
  final _lengths = [_all.length];
  Timer? _timer;

  void _ask() {
    _timer?.cancel();
    setState(() => _lengths.add(0));
    _timer = Timer.periodic(const Duration(milliseconds: 90), (timer) {
      setState(() => _lengths.last = min(_lengths.last + 8, _all.length));
      if (_lengths.last == _all.length) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: [
      StyledButton.secondary(
        onPressed: _ask,
        icon: const Icon(Icons.auto_awesome),
        child: const Text('How do I get to the coast?'),
      ),
      // A new answer takes the place of the one before.
      StyledSwap(
        value: _lengths.length - 1,
        alignment: AlignmentDirectional.topStart,
        builder: (context, answer) => SizedBox(
          width: double.infinity,
          child: StyledArrivingText(
            _all.substring(0, _lengths[answer]),
            done: _lengths[answer] == _all.length,
          ),
        ),
      ),
    ],
  );
}
