import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'burst.dart';
import 'shapes.dart';

/// A heart that fills up when somebody likes something.
class HeartIcon extends StatelessWidget {
  const HeartIcon({super.key, required this.isFull, this.size = 24});

  final bool isFull;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color!;
    return SizedBox.square(
      dimension: size,
      child: Burst(
        on: isFull,
        color: StyledTheme.of(context).accentColor!,
        size: size,
        child: StyledContainer(
          states: {if (isFull) WidgetState.selected},
          style: Style(
            width: size * 0.84,
            height: size * 0.78,
            shape: heart,
            side: BorderSide(color: color, width: 1.8),
            color: color.withValues(alpha: isFull ? 1 : 0),
          ),
          animations: const [_beat],
        ),
      ),
    );
  }

  static const _beat = Keyframes(
    [Style(), Style(scale: 0.6), Style(scale: 1.25), Style()],
    trigger: StyleTrigger.enter(WidgetState.selected),
    timeline: StyleTimeline.time(Duration(milliseconds: 450)),
  );
}
