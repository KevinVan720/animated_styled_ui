import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../play_pause.dart';
import '../scenes/scene.dart';
import 'daisy.dart';
import 'drawing.dart';

/// One message in the chat, whoever it is from.
class MessageView extends StatelessWidget {
  const MessageView(this.message, {super.key});

  final Message message;

  @override
  Widget build(BuildContext context) => switch (message) {
    Written(:final text) => StyledMessageBubble(
      text: text,
      outgoing: true,
      // The list already has some space between two messages.
      style: const Style(margin: EdgeInsets.zero),
    ),
    final Spoken message => _SpokenView(message),
    final Answer answer => _AnswerView(answer),
  };
}

/// What Daisy does and says. Everything comes in a row of its own.
class _AnswerView extends StatelessWidget {
  const _AnswerView(this.answer);

  final Answer answer;

  @override
  Widget build(BuildContext context) {
    final Answer(:steps, :stepsDone, :textSoFar, :drawing) = answer;
    return StyledAnimatedRows<Object>(
      spacing: 12,
      items: [
        for (final (index, step) in steps.indexed)
          if (index <= stepsDone) step,
        if (textSoFar.isNotEmpty) #text,
        if (answer.showsDrawing) #drawing,
      ],
      itemBuilder: (context, item) => switch (item) {
        #text => StyledArrivingText(
          textSoFar,
          isNew: true,
          done: answer.isDone || textSoFar.length == answer.text.length,
        ),
        #drawing => _DrawingView(drawing!, before: answer.before),
        _ => Row(
          spacing: 10,
          children: [
            StyledWorkMark(
              state: steps.indexOf('$item') < stepsDone
                  ? RawWorkState.done
                  : answer.isStopped
                  ? RawWorkState.failed
                  : RawWorkState.working,
            ),
            Expanded(child: Text('$item')),
          ],
        ),
      },
    );
  }
}

/// A shape on a sheet of paper, and its code.
class _DrawingView extends StatelessWidget {
  const _DrawingView(this.drawing, {required this.before});

  final Drawing drawing;
  final Drawing? before;

  @override
  Widget build(BuildContext context) {
    final color = colors[drawing.color]!;
    // It starts as what was there before, or as a sheet of paper.
    final steps = [
      before?.style ??
          const Style(
            width: 116,
            height: 116,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
          ),
      const Style(),
    ];
    final picture = Semantics(
      image: true,
      label: 'A ${drawing.color} ${drawing.kind.name}',
      child: StyledCard(
        style: Style(
          height: 152,
          color: Color.alphaBlend(
            color.withValues(alpha: 0.16),
            StyledTheme.of(context).surfaceColor!,
          ),
        ),
        child: Center(
          child: StyledContainer(
            style: drawing.style,
            // Once when it comes, and again if somebody taps it.
            animations: [
              for (final (trigger, wait) in const [
                (StyleTrigger.visible(), 450),
                (StyleTrigger.tap(), 0),
              ])
                Keyframes(
                  steps,
                  trigger: trigger,
                  curve: Curves.easeOutBack,
                  timeline: StyleTimeline.time(
                    const Duration(milliseconds: 750),
                    delay: Duration(milliseconds: wait),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final code = StyledCodeBlock.lines(
      drawing.changesFrom(before),
      label: 'Dart',
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 560
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [picture, code],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: picture),
                  Expanded(child: code),
                ],
              ),
            ),
    );
  }
}

/// A recording that can be played.
class _SpokenView extends StatefulWidget {
  const _SpokenView(this.message);

  final Spoken message;

  @override
  State<_SpokenView> createState() => _SpokenViewState();
}

class _SpokenViewState extends State<_SpokenView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _place = AnimationController(
    vsync: this,
    duration: widget.message.duration,
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.message.duration;
    final (:accent, :onAccent) = (
      accent: context.accent,
      onAccent: context.onAccent,
    );
    final isPlaying = _place.isAnimating;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: StyledContainer(
        // It looks like the bubble of a text.
        states: const {WidgetState.selected},
        style:
            Style(
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  selected: Style(
                    color: accent,
                    textStyle: TextStyle(color: onAccent),
                  ),
                )
                .merge(StyledTheme.of(context).messageBubble)
                .merge(
                  const Style(
                    width: 264,
                    padding: EdgeInsetsDirectional.fromSTEB(6, 4, 14, 4),
                  ),
                ),
        child: Row(
          spacing: 6,
          children: [
            StyledIconButton(
              icon: PlayPause(isPlaying: isPlaying),
              semanticLabel: isPlaying ? 'Pause' : 'Play',
              showTooltip: false,
              onPressed: () => setState(() {
                isPlaying
                    ? _place.stop()
                    : _place.forward(from: _place.isCompleted ? 0 : null);
              }),
              style: Style(
                color: onAccent.withValues(alpha: 0),
                textStyle: TextStyle(color: onAccent),
              ),
            ),
            Expanded(
              child: StyledSoundBars(
                levels: widget.message.levels,
                position: duration * _place.value,
                duration: duration,
                onSeek: (place) => setState(() {
                  _place.value = place.inMicroseconds / duration.inMicroseconds;
                }),
                barStyle: Style(
                  color: onAccent.withValues(alpha: 0.4),
                  selected: Style(color: onAccent),
                ),
              ),
            ),
            Text(timeOf(duration.inSeconds)),
          ],
        ),
      ),
    );
  }
}

/// Such as 0:07.
String timeOf(num seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).floor().toString().padLeft(2, '0')}';
