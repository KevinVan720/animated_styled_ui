import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// An icon that is cut into two halves: a triangle, or two bars while something
/// plays.
class PlayPause extends StatelessWidget {
  const PlayPause({super.key, required this.isPlaying, this.size = 24});

  final bool isPlaying;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        _half(
          context,
          -1,
          const TrapezoidShapeBorder(
            edge: ShapeSide.right,
            insetFraction: 0.25,
          ),
        ),
        _half(
          context,
          1,
          const TriangleShapeBorder(
            point1: Alignment(-1, -0.52),
            point2: Alignment.centerRight,
            point3: Alignment(-1, 0.52),
          ),
        ),
      ],
    ),
  );

  Widget _half(BuildContext context, int side, ShapeBorder shape) {
    final unit = size / 24;
    return StyledContainer(
      style: Style(
        width: (isPlaying ? 4.5 : 7) * unit,
        height: 15 * unit,
        // The two halves of the triangle overlap a little, so there is no gap.
        offset: Offset(isPlaying ? side * 4 : side * 3.3 + 1, 0) * unit,
        color: IconTheme.of(context).color,
        shape: isPlaying
            ? const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(1.5)),
              )
            : shape,
        motion: const StyleMotion.spring(
          duration: Duration(milliseconds: 380),
          bounce: 0.2,
        ),
      ),
    );
  }
}
