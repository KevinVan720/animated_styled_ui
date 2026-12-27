import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'scene.dart';

/// Somebody is typing, and the bubble with the three dots turns into what they
/// have written.
class ChatScene extends StatefulWidget {
  const ChatScene({super.key});

  @override
  State<ChatScene> createState() => _ChatSceneState();
}

class _ChatSceneState extends State<ChatScene> {
  static const _answers = {
    'On my way!': 'Great, see you at the door.',
    'Not today': 'Too bad. Tomorrow, then!',
  };

  /// How far the talk is. They type at 0 and 3, and at 1 it is your turn.
  int _step = 0;
  String? _answer;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _next(const Duration(milliseconds: 1800));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next(Duration after, {VoidCallback? then}) => _timer = Timer(after, () {
    setState(() => _step++);
    then?.call();
  });

  void _say(String answer) {
    setState(() {
      _answer = answer;
      _step = 2;
    });
    _next(
      const Duration(milliseconds: 700),
      then: () => _next(const Duration(milliseconds: 1600)),
    );
  }

  void _startAgain() {
    setState(() => _step = 0);
    _next(const Duration(milliseconds: 1800));
  }

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Ada',
    about: 'Three dots turn into a message.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Bubble(_step == 0 ? null : 'Are you coming tonight?'),
        _Bubble(_answer ?? '', isMine: true, isHidden: _step < 2),
        _Bubble(_step < 4 ? null : _answers[_answer], isHidden: _step < 3),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: _step < 4
              ? [
                  for (final answer in _answers.keys)
                    StyledButton.secondary(
                      onPressed: _step == 1 ? () => _say(answer) : null,
                      child: Text(answer),
                    ),
                ]
              : [
                  StyledButton.secondary(
                    onPressed: _startAgain,
                    child: const Text('Again'),
                  ),
                ],
        ),
      ],
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {this.isMine = false, this.isHidden = false});

  /// What it says, or null while somebody types.
  final String? text;

  final bool isMine, isHidden;

  static const _motion = StyleMotion.spring(
    duration: Duration(milliseconds: 420),
    bounce: 0.3,
  );

  @override
  Widget build(BuildContext context) => StyledContainer(
    hidden: isHidden,
    style: Style(
      transformAlignment: isMine
          ? AlignmentDirectional.bottomEnd
          : AlignmentDirectional.bottomStart,
      motion: _motion,
      hidden: const Style(scale: 0, opacity: 0),
    ),
    child: StyledMessageBubble(
      text: text ?? 'Ada is typing',
      outgoing: isMine,
      style: Style(
        // Without a size, it is as large as its text.
        width: text == null ? 74 : null,
        minHeight: 42,
        // The side with the arrow has more.
        padding: text == null
            ? const EdgeInsets.symmetric(horizontal: 18, vertical: 10)
            : EdgeInsetsDirectional.fromSTEB(
                isMine ? 14 : 22,
                10,
                isMine ? 22 : 14,
                10,
              ),
        clipBehavior: Clip.antiAlias,
        shape: BubbleShapeBorder(
          edge: isMine ? ShapeSide.right : ShapeSide.left,
          cornerRadius: text == null ? 21 : 14,
          arrowHeight: text == null ? 0 : 8,
          arrowWidth: text == null ? 0 : 14,
        ),
        motion: _motion,
      ),
      child: switch (text) {
        null => const _Dots(),
        final text => Text(text),
      },
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      // So the bubble is as high as one with a text.
      const Text(' '),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          for (var i = 0; i < 3; i++)
            StyledContainer(
              style: Style(
                width: 7,
                height: 7,
                color: DefaultTextStyle.of(context).style.color,
                shape: const CircleBorder(),
              ),
              animations: [
                Keyframes(
                  const [
                    Style(opacity: 0.3),
                    Style(opacity: 1, offset: Offset(0, -5)),
                    Style(opacity: 0.3),
                    Style(opacity: 0.3),
                  ],
                  timeline: StyleTimeline.repeat(
                    const Duration(milliseconds: 1000),
                    delay: Duration(milliseconds: i * 150),
                  ),
                ),
              ],
            ),
        ],
      ),
    ],
  );
}
