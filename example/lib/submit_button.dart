import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'burst.dart';
import 'shapes.dart';

/// How far something is that somebody sends.
enum Sending { not, underWay, done }

/// The button at the end of a form. While something is under way, it gets small
/// and has a ring in it, and then it turns into a seal.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.text,
    required this.sending,
    required this.onPressed,
  });

  final String text;
  final Sending sending;
  final VoidCallback onPressed;

  static const _green = Color(0xFF16A34A);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 72,
    child: Burst(
      on: sending == Sending.done,
      color: _green,
      size: 48,
      child: StyledButton(
        onPressed: sending == Sending.not ? onPressed : null,
        semanticLabel: switch (sending) {
          Sending.not => text,
          Sending.underWay => 'Sending',
          Sending.done => 'Sent',
        },
        style:
            Style(
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              motion: const StyleMotion.spring(
                duration: Duration(milliseconds: 500),
                bounce: 0.25,
              ),
              // It can't be pressed then, but it isn't pale either.
              disabled: const Style(opacity: 1),
            ).merge(switch (sending) {
              Sending.not => const Style(width: double.infinity, height: 48),
              Sending.underWay => const Style(width: 52, height: 52),
              Sending.done => const Style(
                width: 72,
                height: 72,
                color: _green,
                shape: Petals(count: 10, depth: 9),
              ),
            }),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: switch (sending) {
            Sending.not => Text(text, key: const ValueKey(0), softWrap: false),
            Sending.underWay => const _Ring(key: ValueKey(1)),
            Sending.done => const _Check(key: ValueKey(2)),
          },
        ),
      ),
    ),
  );
}

class _Ring extends StatelessWidget {
  const _Ring({super.key});

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color!;
    return ExcludeSemantics(
      child: StyledProgressRing(
        style: Style(
          width: 26,
          height: 26,
          color: color.withValues(alpha: 0.25),
          side: const BorderSide(width: 4),
          shape: const CircleBorder(),
        ),
        fillStyle: Style(color: color, side: const BorderSide(width: 4)),
      ),
    );
  }
}

/// A check mark that turns to its place.
class _Check extends StatelessWidget {
  const _Check({super.key});

  @override
  Widget build(BuildContext context) => const StyledContainer(
    animations: [
      Keyframes(
        [Style(scale: 0, turns: -0.2), Style(scale: 1.25), Style()],
        timeline: StyleTimeline.time(
          Duration(milliseconds: 420),
          delay: Duration(milliseconds: 120),
        ),
      ),
    ],
    child: Icon(Icons.check, size: 34),
  );
}
