import 'package:flutter/widgets.dart';

/// A check mark as a shape, for a `StyledCheckbox` or any other box.
///
/// Like every other shape, it can move into another one.
class CheckShape extends OutlinedBorder {
  /// Creates a check mark.
  const CheckShape({super.side});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addPolygon([
        for (final (x, y) in const [
          (0.0, 0.54),
          (0.15, 0.39),
          (0.37, 0.61),
          (0.85, 0.12),
          (1.0, 0.27),
          (0.37, 0.91),
        ])
          rect.topLeft + Offset(x * rect.width, y * rect.height),
      ], true);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(
      getOuterPath(rect, textDirection: textDirection),
      side.toPaint(),
    );
  }

  @override
  CheckShape copyWith({BorderSide? side}) =>
      CheckShape(side: side ?? this.side);

  @override
  CheckShape scale(double t) => CheckShape(side: side.scale(t));

  @override
  bool operator ==(Object other) => other is CheckShape && other.side == side;

  @override
  int get hashCode => side.hashCode;
}

/// A small arrow that points down, for everything that opens.
class DownArrow extends StatelessWidget {
  /// Creates an arrow.
  const DownArrow({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(10, 6),
    painter: _ArrowPainter(
      DefaultTextStyle.of(context).style.color ?? const Color(0xFFFFFFFF),
    ),
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => color != oldDelegate.color;
}
