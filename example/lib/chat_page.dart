import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'chat/composer.dart';
import 'chat/daisy.dart';
import 'chat/drawing.dart';
import 'chat/messages.dart';
import 'scenes/scene.dart';
import 'section.dart';
import 'shapes.dart';

/// A chat with somebody who cuts shapes out of paper. Everything in it comes,
/// grows and changes without a jump.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _daisy = Daisy();
  final _scroll = ScrollController();
  final _voice = ValueNotifier<double?>(null);
  static const _list = ValueKey('list'), _composer = ValueKey('composer');

  /// How many messages there were when somebody last saw the end.
  int _seen = 0;
  bool _isAtEnd = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // She waits until somebody comes to this page.
    if (TickerMode.valuesOf(context).enabled) _daisy.greet();
  }

  @override
  void dispose() {
    _daisy.dispose();
    _scroll.dispose();
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    // The keyboard of a phone is on top of everything.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: LayoutBuilder(
      builder: (context, constraints) {
        // On a phone that lies on its side, the keyboard only leaves space for
        // what somebody writes.
        final isLow = constraints.maxHeight < 320;
        return ListenableBuilder(
          listenable: _daisy,
          builder: (context, _) => Column(
            children: [
              if (!isLow)
                _Middle(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: _Header(daisy: _daisy, voice: _voice),
                ),
              Expanded(key: _list, child: _messages(context)),
              if (!isLow) _Middle(child: _Ideas(daisy: _daisy)),
              _Middle(
                key: _composer,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Composer(daisy: _daisy, voice: _voice),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _messages(BuildContext context) => StyledFollowEnd(
    controller: _scroll,
    // After a new question, the end is there again. A long answer stands still
    // as soon as its question is at the top, so nobody has to scroll back.
    keepInView: switch (_daisy.question) {
      null => null,
      final question => GlobalObjectKey(question),
    },
    newCount: _isAtEnd ? 0 : _daisy.messages.length - _seen,
    onFollowingChanged: (isAtEnd) => setState(() {
      _isAtEnd = isAtEnd;
      _seen = _daisy.messages.length;
    }),
    child: SingleChildScrollView(
      controller: _scroll,
      child: _Middle(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: StyledAnimatedRows(
          spacing: 12,
          items: [..._daisy.messages],
          itemBuilder: (context, message) =>
              MessageView(message, key: GlobalObjectKey(message)),
        ),
      ),
    ),
  );
}

/// The middle of a wide window.
class _Middle extends StatelessWidget {
  const _Middle({
    super.key,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Who it is, and what she does right now.
class _Header extends StatelessWidget {
  const _Header({required this.daisy, required this.voice});

  final Daisy daisy;
  final ValueNotifier<double?> voice;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: voice,
    builder: (context, level, _) {
      final now = switch (daisy.answer) {
        _ when level != null => 'Listening',
        null => 'Ready',
        Answer(:final stepsDone, :final steps) when stepsDone < steps.length =>
          'Cutting',
        _ => 'Writing',
      };
      return Row(
        spacing: 14,
        children: [
          _Flower(isBusy: daisy.isBusy, level: level),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Heading('Daisy', size: 20),
                // What comes after a word that changes makes room for it.
                MergeSemantics(
                  child: Wrap(
                    spacing: 5,
                    children: [
                      StyledSwap(
                        value: now,
                        builder: (context, now) => Text(now),
                      ),
                      const Text('·'),
                      StyledCounter(daisy.shapes),
                      const Text('cut out'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Daisy herself. Her petals wander while she works, and get longer while
/// somebody speaks.
class _Flower extends StatelessWidget {
  const _Flower({required this.isBusy, required this.level});

  final bool isBusy;
  final double? level;

  static const _petals = 9;

  @override
  Widget build(BuildContext context) {
    final depth = switch (level) {
      final level? => 4 + 14 * level,
      _ => isBusy ? 11.0 : 8.0,
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 52,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: StyledContainer(
                style: Style(
                  color: context.accent,
                  shape: Petals(count: _petals, depth: depth),
                  motion: StyleMotion.spring(
                    duration: Duration(milliseconds: level == null ? 600 : 160),
                    bounce: level == null ? 0.3 : 0,
                  ),
                ),
                // After the way from one petal to the next, it looks the same.
                animations: [
                  if (isBusy)
                    const Keyframes(
                      [Style(), Style(turns: 1 / _petals)],
                      timeline: StyleTimeline.repeat(
                        Duration(milliseconds: 700),
                      ),
                    ),
                ],
              ),
            ),
            StyledContainer(
              style: Style(
                width: 18,
                height: 18,
                color: context.onAccent,
                shape: const CircleBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What somebody could say next, with a small picture of what comes out then.
/// All of it is in one line, however small the window is.
class _Ideas extends StatelessWidget {
  const _Ideas({required this.daisy});

  final Daisy daisy;

  @override
  Widget build(BuildContext context) => StyledAnimatedRows(
    items: [if (daisy.ideas case final ideas when ideas.isNotEmpty) ideas],
    keyOf: (ideas) => ideas.join('|'),
    itemBuilder: (context, ideas) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: StyledChipGroup(
        children: [
          for (final idea in ideas)
            StyledChip(
              label: idea,
              icon: switch (daisy.preview(idea)) {
                null => null,
                final drawing => SmallDrawing(drawing),
              },
              onSelected: (_) => daisy.read(idea),
            ),
        ],
      ),
    ),
  );
}
