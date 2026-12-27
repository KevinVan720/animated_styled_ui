import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../shapes.dart';
import 'scene.dart';

/// Something that loads, in one box that goes through a list of shapes.
class LoadingScene extends StatelessWidget {
  const LoadingScene({super.key});

  @override
  Widget build(BuildContext context) => Scene(
    title: 'One moment …',
    about: 'The same box again and again, with another shape each time.',
    child: Semantics(
      label: 'Loading',
      child: SizedBox(
        height: 120,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Loader(size: 72, color: context.accent),
            for (var i = 0; i < 3; i++)
              StyledContainer(
                style: Style(
                  width: 18,
                  height: 18,
                  color: context.accent,
                  shape: const CircleBorder(),
                ),
                animations: [_hop(Duration(milliseconds: 180 * i))],
              ),
            StyledContainer(
              style: Style(
                width: 60,
                height: 60,
                side: BorderSide(color: context.accent, width: 6),
                shape: const Petals(count: 8, depth: 0),
              ),
              animations: const [_wander],
            ),
          ],
        ),
      ),
    ),
  );

  /// A ring whose waves go around.
  static const _wander = Keyframes(
    [
      Style(shape: Petals(count: 8, depth: 5)),
      Style(shape: Petals(count: 8, depth: 7, shift: 0.5)),
      Style(shape: Petals(count: 8, depth: 5, shift: 1)),
    ],
    curve: Curves.linear,
    timeline: StyleTimeline.repeat(Duration(milliseconds: 900)),
  );

  /// Up as a circle, and down as a square.
  static Keyframes _hop(Duration delay) => Keyframes(
    const [
      Style(),
      Style(offset: Offset(0, -26), shape: _square, turns: 0.25),
      Style(turns: 0.5),
      Style(turns: 0.5),
    ],
    timeline: StyleTimeline.repeat(
      const Duration(milliseconds: 1500),
      delay: delay,
    ),
  );

  static const _square = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(3)),
  );
}

/// Turns, and is another shape after each quarter.
class Loader extends StatelessWidget {
  const Loader({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final shapes = [
      const Petals(depth: 0, count: 8),
      Petals(depth: size / 9, count: 8),
      PolygonShapeBorder(sides: 5, cornerRadius: size / 9),
      Petals(depth: size / 5, count: 4),
      sun(size),
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(size / 5)),
      const Petals(depth: 0, count: 8),
    ];
    return StyledContainer(
      style: Style(width: size, height: size, color: color),
      animations: [
        Keyframes(
          [
            for (final (i, shape) in shapes.indexed)
              Style(shape: shape, turns: i / (shapes.length - 1) * 1.5),
          ],
          curve: Curves.easeInOutBack,
          timeline: const StyleTimeline.repeat(Duration(milliseconds: 5400)),
        ),
      ],
    );
  }
}
