import 'dart:math' show min, pi;
import 'dart:ui' show lerpDouble;

import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:ui_core/ui_core.dart';

/// Draws how some work stands in a box of any shape: the part of a line that
/// runs around it, and the signs of all states that there is something left of.
///
/// Around the box, there has to be a [Follows] with the `repaint` of the
/// details.
class WorkPainter extends StylePainter {
  /// Creates a painter that shows the state of some [details].
  const WorkPainter(
    this.details, {
    required this.box,
    required this.line,
    this.colors = const {},
    this.canGrow = true,
    this.inset = 0,
  });

  /// How much there is of each state now, and where the line is.
  final RawWorkMarkDetails details;

  /// Draws the box itself.
  final StylePainter box;

  /// The line that runs around it.
  final DynamicBorderSide line;

  /// The color of the sign of this state, and of those before it that there is
  /// still something left of. A state without a color has no sign.
  final Map<RawWorkState, Color> colors;

  /// Whether the signs grow. Otherwise, they only fade.
  final bool canGrow;

  /// How far the line is from the edge of the box.
  final double inset;

  /// How much of the line runs around.
  static const _part = 0.28;

  @override
  void paint(Canvas canvas, StyledBox box) => this.box.paint(canvas, box);

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    this.box.paintOver(canvas, box);
    final StyledBox(:size, :style, :textDirection) = box;
    double visible(RawWorkState state) => min(1, details.shareOf(state));

    final working = visible(RawWorkState.working);
    if (working > 0) {
      final shape = style.shape ?? const RoundedRectangleBorder();
      MorphShapeBorder(begin: shape, end: shape, t: 0)
          .copyWith(
            side: line.copyWith(
              color: line.color.withValues(alpha: line.color.a * working),
              endFraction: _part,
              shiftFraction: details.turn % 1,
            ),
          )
          .paint(
            canvas,
            (Offset.zero & size).deflate(inset),
            textDirection: textDirection,
          );
    }

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 20);
    for (final MapEntry(key: state, value: color) in colors.entries) {
      if (visible(state) == 0) continue;
      canvas.save();
      if (canGrow) canvas.scale(details.shareOf(state));
      _paintSign(
        canvas,
        state,
        Paint()
          ..color = color.withValues(alpha: color.a * visible(state))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  /// Draws the sign of a [state] around the middle of a box of 20 by 20.
  void _paintSign(Canvas canvas, RawWorkState state, Paint paint) {
    void line(double x, double y, double toX, double toY) =>
        canvas.drawLine(Offset(x, y), Offset(toX, toY), paint);
    switch (state) {
      case RawWorkState.waiting || RawWorkState.working:
        break;
      case RawWorkState.paused:
        line(-2, -2.75, -2, 2.75);
        line(2, -2.75, 2, 2.75);
      case RawWorkState.failed:
        line(-3, -3, 3, 3);
        line(3, -3, -3, 3);
      case RawWorkState.done:
        canvas.drawPath(
          Path()
            ..moveTo(-3.4, 0.2)
            ..lineTo(-1.1, 2.5)
            ..lineTo(3.4, -2.3),
          paint,
        );
      case RawWorkState.needsYou:
        // Some languages write it the other way round.
        if (details.questionMark != '?') canvas.scale(-1, 1);
        canvas
          ..drawPath(
            Path()
              ..addArc(
                Rect.fromCircle(center: const Offset(0, -2.2), radius: 2.7),
                -pi,
                1.25 * pi,
              )
              ..quadraticBezierTo(0, 1, 0, 1.9),
            paint,
          )
          ..drawCircle(
            const Offset(0, 5),
            1.25,
            paint..style = PaintingStyle.fill,
          );
    }
  }

  @override
  StylePainter? lerpTo(StylePainter next, double t) {
    if (next is! WorkPainter || next.details != details) return null;
    final between = next.box == box ? box : box.lerpTo(next.box, t);
    return between == null
        ? null
        : WorkPainter(
            details,
            box: between,
            line: DynamicBorderSide.lerp(line, next.line, t),
            colors: {
              ...colors,
              for (final MapEntry(key: state, value: color)
                  in next.colors.entries)
                state: Color.lerp(colors[state] ?? color, color, t)!,
            },
            canGrow: next.canGrow,
            inset: lerpDouble(inset, next.inset, t)!,
          );
  }

  @override
  bool operator ==(Object other) =>
      other is WorkPainter &&
      other.details == details &&
      other.box == box &&
      other.line == line &&
      mapEquals(other.colors, colors) &&
      other.canGrow == canGrow &&
      other.inset == inset;

  @override
  int get hashCode => Object.hash(details, box, line, canGrow, inset);
}
