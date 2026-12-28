import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../play_pause.dart';
import '../section.dart';
import 'demo.dart';

/// Something to buy, and whether it is in the basket.
typedef _Item = ({String name, bool isDone});

const _groceries = ['Apricots', 'Bread', 'Olives', 'Coffee', 'Rice', 'Mint'];

/// What two people write to each other, one after the other, again and again.
const _lines = [
  'Are you still at the market?',
  'Yes, at the one with the good apricots.',
  'The small ones?',
  'They are the best! I take two bags.',
  'And bread?',
  'It is in the basket already.',
  'Then I put the coffee on.',
  'I am there in ten minutes.',
];

/// The steps of a trip, and how they stand from one moment to the next.
const _steps = ['Find a train to the coast', 'Choose the seats', 'Buy tickets'];
const _moments = <List<RawWorkState>>[
  [.working, .waiting, .waiting],
  [.done, .needsYou, .waiting],
  [.done, .done, .working],
  [.done, .done, .paused],
  [.done, .done, .failed],
  [.done, .done, .done],
];

final chatDemos = [
  Demo(
    'Animated rows',
    'Rows that come, go, and move to another place.',
    (context) => Kept(
      <_Item>[
        for (final (index, name) in _groceries.take(3).indexed)
          (name: name, isDone: index == 2),
      ],
      builder: (items, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          StyledAnimatedRows<_Item>(
            items: items,
            keyOf: (item) => item.name,
            itemBuilder: (context, item) => StyledCheckbox(
              value: item.isDone,
              // What is in the basket goes to the end.
              onChanged: (isDone) => onChanged([
                if (!isDone) (name: item.name, isDone: false),
                ...items.where((other) => other != item),
                if (isDone) (name: item.name, isDone: true),
              ]),
              label: Text(item.name),
            ),
          ),
          Items([
            StyledButton.secondary(
              onPressed: items.length == _groceries.length
                  ? null
                  : () => onChanged([
                      (
                        name: _groceries.firstWhere(
                          (name) => items.every((item) => item.name != name),
                        ),
                        isDone: false,
                      ),
                      ...items,
                    ]),
              child: const Text('Add something'),
            ),
            StyledButton.plain(
              onPressed: items.any((item) => item.isDone)
                  ? () => onChanged([...items.where((item) => !item.isDone)])
                  : null,
              child: const Text('Pay'),
            ),
          ]),
        ],
      ),
    ),
  ),
  Demo(
    'Follow end',
    'A chat that stays at its end, until somebody scrolls up to read.',
    (context) => const _Chat(),
  ),
  Demo(
    'Sound bars',
    'How loud a voice message is, or somebody who records one.',
    (context) => const _VoiceMessage(),
  ),
  Demo(
    'Work mark',
    'How some work stands that the app does by itself.',
    (context) => Kept(
      0,
      builder: (moment, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledTimeline(
            entries: [
              for (final (index, step) in _steps.indexed)
                StyledTimelineEntry(
                  title: Text(step),
                  icon: StyledWorkMark(state: _moments[moment][index]),
                ),
            ],
          ),
          StyledButton.secondary(
            onPressed: () => onChanged((moment + 1) % _moments.length),
            child: const Text('What comes next'),
          ),
        ],
      ),
    ),
  ),
];

/// Two people who write to each other.
class _Chat extends StatefulWidget {
  const _Chat();

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  final _scroll = ScrollController();
  int _count = _lines.length, _newCount = 0;
  bool _isAtEnd = true;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      SizedBox(
        height: 220,
        child: StyledFollowEnd(
          controller: _scroll,
          newCount: _newCount,
          onFollowingChanged: (isAtEnd) => setState(() {
            _isAtEnd = isAtEnd;
            _newCount = 0;
          }),
          child: SingleChildScrollView(
            controller: _scroll,
            child: StyledAnimatedRows<int>(
              spacing: 8,
              items: [for (var index = 0; index < _count; index++) index],
              itemBuilder: (context, index) => StyledMessageBubble(
                text: _lines[index % _lines.length],
                outgoing: index.isOdd,
              ),
            ),
          ),
        ),
      ),
      StyledButton.secondary(
        onPressed: () => setState(() {
          _count++;
          if (!_isAtEnd) _newCount++;
        }),
        child: const Text('Next message'),
      ),
    ],
  );
}

/// A voice message, and a microphone for another one. Nobody can hear it, but
/// everybody can see it.
class _VoiceMessage extends StatefulWidget {
  const _VoiceMessage();

  @override
  State<_VoiceMessage> createState() => _VoiceMessageState();
}

class _VoiceMessageState extends State<_VoiceMessage>
    with SingleTickerProviderStateMixin {
  /// Where it is, in seconds.
  late final AnimationController _time =
      AnimationController.unbounded(vsync: this, value: 3)
        ..addStatusListener((status) {
          if (status.isCompleted) _isRecording ? _record() : _stopAt(0);
        });
  bool _isRecording = false;

  /// How loud the message is, ten times per second.
  List<double> _levels = _listen(9);
  double get _length => _levels.length / 10;

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  static double _loudnessAt(double time) =>
      (0.6 + 0.4 * sin(time * 1.7)) * sin(time * 9 + sin(time * 4)).abs();

  static List<double> _listen(double seconds) => [
    for (var i = 0; i < seconds * 10; i++) _loudnessAt(i / 10),
  ];

  static Duration _seconds(double time) =>
      Duration(milliseconds: (time * 1000).round());

  void _goTo(double end) {
    _time.animateTo(
      end,
      duration: _seconds(end - _time.value),
      curve: Curves.linear,
    );
    setState(() {});
  }

  void _stopAt(double time) => setState(() => _time.value = time);

  /// Starts to record, or makes a message of it.
  void _record() {
    if (_isRecording) _levels = _listen(max(1, _time.value));
    _isRecording = !_isRecording;
    _stopAt(0);
    if (_isRecording) _goTo(60);
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _time.isAnimating && !_isRecording;
    return StyledCard(
      child: Row(
        spacing: 8,
        children: [
          StyledIconButton(
            icon: PlayPause(isPlaying: isPlaying),
            semanticLabel: isPlaying ? 'Pause' : 'Play',
            onPressed: _isRecording
                ? null
                : () => isPlaying ? _stopAt(_time.value) : _goTo(_length),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _time,
              builder: (context, _) => _isRecording
                  ? StyledSoundBars.recording(_loudnessAt(_time.value))
                  : StyledSoundBars(
                      levels: _levels,
                      position: _seconds(_time.value),
                      duration: _seconds(_length),
                      onSeek: (position) {
                        _time.value = position.inMilliseconds / 1000;
                        if (isPlaying) _goTo(_length);
                      },
                    ),
            ),
          ),
          StyledIconButton(
            icon: Icon(_isRecording ? Icons.stop : Icons.mic_none),
            semanticLabel: _isRecording ? 'Stop' : 'Record a new one',
            selected: _isRecording,
            onPressed: _record,
          ),
        ],
      ),
    );
  }
}
