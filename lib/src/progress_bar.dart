import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows how much of something is done, or only that something is going on.
///
/// ```dart
/// StyledProgressBar(
///   value: received / total,
///   semanticLabel: 'Download',
///   fillStyle: const Style(color: Color(0xFF16A34A)),
/// )
/// ```
///
/// It is as wide as it can be. With [Style.width], you can limit that.
class StyledProgressBar extends StatelessWidget {
  /// Creates a progress bar.
  const StyledProgressBar({
    super.key,
    required this.value,
    this.style,
    this.fillStyle,
    this.semanticLabel,
  });

  /// How much is done, from 0 to 1. If nobody knows, this is null.
  final double? value;

  /// What the track looks like, on top of [StyledThemeData.progressBar].
  ///
  /// The fill moves to a new [value] as the [Style.motion] of the track says.
  final Style? style;

  /// What the part looks like that is done, on top of
  /// [StyledThemeData.progressFill]. Without a [Style.height], it is as high as
  /// the track.
  final Style? fillStyle;

  /// What a screen reader calls it.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => RawProgress(
    value: value,
    semanticLabel: semanticLabel,
    builder: (context, details) {
      final base = BaseLook.of(context), fraction = details.fraction;
      final fill = lookOf(
        context,
        base: base,
        plain: Style(
          color: base.accent,
          shape: const StadiumBorder(),
          motion: base.slowMotion,
        ),
        part: (theme) => theme.progressFill,
        own: fillStyle,
      );
      final track = lookOf(
        context,
        base: base,
        plain: Style(
          height: 6,
          color: base.emptyBeside(fill),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          motion: base.slowMotion,
        ),
        part: (theme) => theme.progressBar,
        own: style,
      );
      final mode = RawMotionScope.of(context);
      final isMoving = fraction == null && mode == RawMotionMode.full;
      return Place(
        look: track,
        usualWidth: 144,
        child: Part(
          look: lookInside(track, isWide: true),
          child: Gliding(
            places: [fraction ?? (isMoving ? _part : 1)],
            motion: track.motion,
            builder: (context, places) => TrackLayout(
              places: places,
              isFillFree: fill.height != null,
              fill: StyledContainer.controlled(
                states: const {},
                style: fill,
                animations: [
                  if (isMoving)
                    _sweep(Directionality.of(context))
                  else if (fraction == null && mode == RawMotionMode.reduced)
                    _pulse,
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  /// How long the fill is while it moves through the whole track.
  static const _part = 0.3;

  static Keyframes _sweep(TextDirection direction) {
    final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
    return Keyframes(
      [
        Style(offsetFraction: Offset(-sign, 0)),
        Style(offsetFraction: Offset(sign / _part, 0)),
      ],
      curve: Curves.easeInOut,
      timeline: const StyleTimeline.repeat(Duration(milliseconds: 1300)),
    );
  }

  /// For somebody who doesn't want anything to move.
  static const _pulse = Keyframes(
    [Style(opacity: 0.35), Style(opacity: 1)],
    timeline: StyleTimeline.repeat(Duration(milliseconds: 900), reverse: true),
    isEssential: true,
  );
}
