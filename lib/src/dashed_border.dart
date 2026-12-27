import 'dart:math' show max;
import 'dart:ui' show lerpDouble;

import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Cuts the border of a [Style] into dashes.
///
/// ```dart
/// const Style(
///   side: BorderSide(color: Color(0xFF1D4ED8), width: 2),
///   painter: DashedBorder(),
/// )
/// ```
///
/// The [Style.side] still says what the border looks like, and it goes along
/// with any [Style.shape]. With another painter, such as
/// `const StylePainter()`, it is a line again.
@immutable
class DashedBorder extends StylePainter {
  /// Creates a border with dashes.
  const DashedBorder({this.dash = 5, this.gap = 4})
    : assert(dash > 0 && gap >= 0, 'A dash needs a length.');

  /// How long a dash is. All of them are a little longer or shorter than that,
  /// so that they fit around the box.
  final double dash;

  /// How much space there is between two dashes.
  final double gap;

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    final Style(:side, :shape) = box.style;
    final BorderSide(:width, :strokeInset, :strokeOutset) =
        side ?? (shape is OutlinedBorder ? shape.side : BorderSide.none);
    if (width == 0 || gap == 0) return super.paintOver(canvas, box);
    final gaps = Path();
    for (final line in box.path.computeMetrics()) {
      final count = max(1, (line.length / (dash + gap)).round());
      final step = line.length / count, half = step * gap / (dash + gap) / 2;
      // A line can begin in a corner, so there is a dash and not a gap.
      for (var i = 0; i < count; i++) {
        final middle = (i + 0.5) * step;
        gaps.addPath(
          line.extractPath(middle - half, middle + half),
          Offset.zero,
        );
      }
    }
    // The outline is a little outside of that, and it stays as it is.
    Paint nothing(double width) => Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * (width + 1);
    canvas.saveLayer(null, Paint());
    super.paintOver(canvas, box);
    canvas
      ..drawPath(gaps, nothing(strokeOutset))
      ..clipPath(box.path)
      ..drawPath(gaps, nothing(strokeInset))
      ..restore();
  }

  @override
  StylePainter? lerpTo(StylePainter next, double t) => next is DashedBorder
      ? DashedBorder(
          dash: lerpDouble(dash, next.dash, t)!,
          gap: lerpDouble(gap, next.gap, t)!,
        )
      : null;

  @override
  bool operator ==(Object other) =>
      other is DashedBorder && other.dash == dash && other.gap == gap;

  @override
  int get hashCode => Object.hash(dash, gap);
}
