import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/ring.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows how much of something is done with a ring, or only that something is
/// going on.
///
/// ```dart
/// StyledProgressRing(
///   value: received / total,
///   semanticLabel: 'Download',
///   child: Text('${(100 * received / total).round()} %'),
/// )
/// ```
///
/// The [Style.color] or the [Style.gradient] is the one of the ring, and the
/// width of its [Style.side] is how thick it is:
///
/// ```dart
/// style: const Style(
///   width: 80,
///   height: 80,
///   color: Color(0xFFDBEAFE),
///   side: BorderSide(width: 8),
/// ),
/// fillStyle: const Style(
///   color: Color(0xFF2563EB),
///   side: BorderSide(width: 8),
/// ),
/// ```
class StyledProgressRing extends StatelessWidget {
  /// Creates a progress ring.
  const StyledProgressRing({
    super.key,
    this.value,
    this.style,
    this.fillStyle,
    this.semanticLabel,
    this.child,
  });

  /// How much is done, from 0 to 1. If nobody knows, this is null, or a number
  /// like `0 / 0`. Then a part of the ring turns around.
  final double? value;

  /// What the whole ring looks like, on top of [StyledThemeData.progressRing].
  /// With another [Style.shape], it doesn't have to be a circle.
  final Style? style;

  /// What the part looks like that is done, on top of
  /// [StyledThemeData.progressRingFill]. Its [Style.motion] says how it gets to
  /// a new [value].
  final Style? fillStyle;

  /// What a screen reader calls it.
  final String? semanticLabel;

  /// What is in the middle of it, such as a number.
  final Widget? child;

  /// How much of the ring turns around.
  static const _part = 0.28;

  static const _turning = Keyframes(
    [Style(turns: 0), Style(turns: 1)],
    curve: Curves.linear,
    timeline: StyleTimeline.repeat(Duration(milliseconds: 900)),
  );

  /// For somebody who doesn't want anything to move.
  static const _pulse = Keyframes(
    [Style(opacity: 0.35), Style(opacity: 1)],
    timeline: StyleTimeline.repeat(Duration(milliseconds: 900), reverse: true),
    isEssential: true,
  );

  @override
  Widget build(BuildContext context) => RawProgress(
    value: known(value),
    semanticLabel: semanticLabel,
    builder: (context, details) {
      final base = BaseLook.of(context), fraction = details.fraction;
      final fill = withUsualLine(
        lookOf(
          context,
          base: base,
          plain: Style(
            side: BorderSide(color: base.accentLine, width: 4),
            motion: base.slowMotion,
          ),
          part: (theme) => theme.progressRingFill,
          own: fillStyle,
        ),
        color: base.accentLine,
      );
      final empty = base.emptyBeside(
        Style(color: fill.color ?? fill.side?.color),
      );
      final ring = withUsualLine(
        lookOf(
          context,
          base: base,
          plain: Style(
            width: 40,
            height: 40,
            shape: const CircleShapeBorder(),
            side: BorderSide(color: empty, width: 4),
            motion: base.slowMotion,
          ),
          part: (theme) => theme.progressRing,
          own: style,
        ),
        color: empty,
      );
      final mode = RawMotionScope.of(context);
      final isTurning = fraction == null && mode == RawMotionMode.full;
      final line = ringLook(ring);
      return Place(
        look: ring,
        child: Part(
          look: Track.movesOf(ring).merge(
            Style(
              width: ring.width,
              height: ring.height,
              minWidth: ring.minWidth,
              maxWidth: ring.maxWidth,
              minHeight: ring.minHeight,
              maxHeight: ring.maxHeight,
              textStyle: ring.textStyle,
              textAlign: ring.textAlign,
            ),
          ),
          child: Stack(
            fit: StackFit.passthrough,
            alignment: Alignment.center,
            children: [
              // A border is in front of what is in its box. So the line has a
              // box of its own, and the filled part lies on that.
              Positioned.fill(
                child: Part(
                  look: Style(
                    shape: line.shape,
                    side: line.side,
                    outline: line.outline,
                    painter: line.painter,
                    motion: ring.motion,
                  ),
                ),
              ),
              Positioned.fill(
                child: MovingBox(
                  style: ringLook(
                    // It lies on the ring, whatever form that has.
                    Style(shape: ring.shape).merge(fill),
                    end: fraction ?? (isTurning ? _part : 1),
                  ),
                  animations: [
                    if (isTurning)
                      _turning
                    else if (fraction == null && mode == RawMotionMode.reduced)
                      _pulse,
                  ],
                ),
              ),
              if (child case final child?)
                Part(
                  look: Style(padding: ring.padding, motion: ring.motion),
                  child: Hug(child: child),
                ),
            ],
          ),
        ),
      );
    },
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(PercentProperty('value', value))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}
