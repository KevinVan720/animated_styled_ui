import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// Throws a few drops in all directions as soon as something is [on].
class Burst extends StatelessWidget {
  const Burst({
    super.key,
    required this.on,
    required this.color,
    required this.size,
    required this.child,
  });

  final bool on;
  final Color color;

  /// How large the [child] is about. They fly further than that.
  final double size;

  final Widget child;

  static const _count = 9;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      for (var i = 0; i < _count; i++)
        StyledContainer(
          states: {if (on) WidgetState.selected},
          style: Style(
            width: 6,
            height: 6,
            opacity: 0,
            color: color,
            shape: const CircleBorder(),
          ),
          animations: [_fly(2 * pi * (i + 0.5) / _count)],
        ),
      child,
    ],
  );

  Keyframes _fly(double angle) {
    Offset away(double part) => Offset.fromDirection(angle, size * part);
    return Keyframes(
      [
        Style(opacity: 1, scale: 0.3, offset: away(0.3)),
        Style(opacity: 1, offset: away(1.2)),
        Style(opacity: 0, scale: 0.2, offset: away(1.5)),
      ],
      curve: Curves.easeOut,
      trigger: const StyleTrigger.enter(WidgetState.selected),
      timeline: const StyleTimeline.time(Duration(milliseconds: 650)),
    );
  }
}
