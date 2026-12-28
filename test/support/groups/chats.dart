import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../group.dart';

const _tasks = ['Water the plants', 'Call Ada', 'Pay the rent'];

/// Two words, with a silent place between them.
final _levels = [
  for (var i = 0; i < 80; i++) 0.9 * sin(i * pi / 40).abs() * (0.6 + i % 3 / 5),
];

const _whole = Duration(seconds: 10);

/// Everything that a chat needs. A recording never comes to rest, so that is in
/// sound_bars_test.dart.
final chats = Group(
  onPage: {
    'animated rows': () => Keeper(
      _tasks,
      builder: (tasks, onChanged) => StyledAnimatedRows<String>(
        items: tasks,
        spacing: 8,
        itemBuilder: (context, task) => Row(
          children: [
            Expanded(child: Text(task)),
            StyledIconButton(
              onPressed: () => onChanged([...tasks]..remove(task)),
              semanticLabel: 'Remove $task',
              showTooltip: false,
              icon: const StyledGlyph(RawGlyph.remove),
            ),
          ],
        ),
      ),
    ),
    'followed list': () =>
        Keeper(3, builder: (newCount, _) => _ScrolledUp(newCount: newCount)),
    'followed list without news': () => const _ScrolledUp(),
    'sound bars': () => Keeper(
      const Duration(seconds: 4),
      builder: (position, onChanged) => StyledSoundBars(
        levels: _levels,
        position: position,
        duration: _whole,
        onSeek: onChanged,
      ),
    ),
    'sound bars that only show something': () => StyledSoundBars(
      levels: _levels,
      position: _whole * 0.7,
      duration: _whole,
    ),
    'work mark': () => Keeper(
      RawWorkState.waiting,
      builder: (state, _) => StyledWorkMark(state: state),
    ),
    // Without that, one of them would never come to a rest.
    'all work marks': () => RawMotionScope(
      mode: RawMotionMode.reduced,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          for (final state in RawWorkState.values) StyledWorkMark(state: state),
        ],
      ),
    ),
  },
  parts: const {
    'animatedRow': ThemePart('animated rows', texts: _tasks),
    // Its margin is in front of the list, see follow_end_test.dart.
    'followEnd': ThemePart(
      'followed list',
      usual: Style(minWidth: 36, minHeight: 36, margin: EdgeInsets.all(12)),
      texts: ['3 new'],
    ),
    'soundBars': ThemePart(
      'sound bars',
      kind: PartKind.track,
      usual: Style(height: 32),
      hasMargin: true,
      least: Size(0, 40),
    ),
    // See sound_bars_test.dart, because the bars aren't boxes.
    'soundBar': ThemePart('sound bars', kind: PartKind.mark),
    'workMark': ThemePart(
      'work mark',
      kind: PartKind.mark,
      usual: Style(width: 20, height: 20),
    ),
  },
  moves: {
    'animated rows': (
      _give(['Pay the rent', 'Feed the cat', 'Water the plants']),
      _give(_tasks),
    ),
    'followed list': (_give(0), _give(3)),
    'sound bars': (_give(_whole * 0.9), _give(_whole * 0.4)),
    'work mark': (_give(RawWorkState.done), _give(RawWorkState.waiting)),
  },
  scales: const {'sound bars'},
);

/// A list that somebody has scrolled up, so there is a button in front of it.
class _ScrolledUp extends StatefulWidget {
  const _ScrolledUp({this.newCount = 0});

  final int newCount;

  @override
  State<_ScrolledUp> createState() => _ScrolledUpState();
}

class _ScrolledUpState extends State<_ScrolledUp> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    // In the first frame, the list goes to its end.
    final frames = WidgetsBinding.instance;
    frames.addPostFrameCallback(
      (_) => frames.addPostFrameCallback((_) => _controller.jumpTo(30)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 280,
    height: 128,
    child: StyledFollowEnd(
      controller: _controller,
      newCount: widget.newCount,
      child: ListView(
        controller: _controller,
        padding: EdgeInsets.zero,
        children: [
          // They are so short that the button doesn't cover them.
          for (final name in 'Ada Ben Cleo Dan Eve Finn Gus'.split(' '))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(name),
            ),
        ],
      ),
    ),
  );
}

/// Gives another value to a [Keeper].
Doing _give<T>(T value) =>
    (tester) async =>
        tester.state<KeeperState<T>>(find.byType(Keeper<T>)).set(value);
