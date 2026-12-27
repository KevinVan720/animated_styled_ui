import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A bar that is filled from its start up to somewhere, such as the one that
/// shows how much of something is done.
class FilledBar extends StatelessWidget {
  /// Creates a bar.
  const FilledBar({
    super.key,
    required this.fraction,
    required this.track,
    required this.fill,
    this.animations = const [],
  });

  /// How much of it is filled, from 0 to 1.
  final double fraction;

  /// What all of the bar looks like. This has to come from `lookOf`, with
  /// [plainTrack] below everything else. What is around it is up to a [Place].
  ///
  /// The fill moves to a new [fraction] as its motion says.
  final Style track;

  /// What the filled part looks like, with [plainFill] below everything else.
  /// Without a height, it is as high as the bar.
  final Style fill;

  /// What the filled part does besides that.
  final List<Keyframes> animations;

  /// How wide a bar is where nothing limits it.
  static const usualWidth = 144.0;

  /// The look of a filled part in this [color].
  static Style plainFill(BaseLook base, Color color) => Style(
    color: color,
    shape: const StadiumBorder(),
    motion: base.slowMotion,
  );

  /// The look of a bar with this [fill].
  static Style plainTrack(BaseLook base, Style fill) => Style(
    height: 6,
    color: base.emptyBeside(fill),
    shape: const StadiumBorder(),
    clipBehavior: Clip.antiAlias,
    motion: base.slowMotion,
  );

  @override
  Widget build(BuildContext context) => Part(
    look: lookInside(track, isWide: true),
    child: Gliding(
      places: [fraction],
      motion: track.motion,
      builder: (context, places) => TrackLayout(
        places: places,
        isFillFree: fill.height != null,
        fill: MovingBox(style: fill, animations: animations),
      ),
    ),
  );
}
