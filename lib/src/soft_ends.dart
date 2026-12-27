import 'package:flutter/widgets.dart';

/// Lets something fade at both of its ends, because it goes on there.
class SoftEnds extends StatelessWidget {
  /// Creates something with soft ends.
  const SoftEnds({
    super.key,
    this.axis = Axis.horizontal,
    required this.length,
    required this.child,
  });

  /// The direction in which it goes on.
  final Axis axis;

  /// How long each of the ends is, as a part of the whole.
  final double length;

  /// What fades.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isHorizontal = axis == Axis.horizontal;
    return ClipRect(
      clipper: _Ends(axis),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: isHorizontal ? Alignment.centerLeft : Alignment.topCenter,
          end: isHorizontal ? Alignment.centerRight : Alignment.bottomCenter,
          // Only how opaque they are matters.
          colors: const [
            Color(0x00000000),
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0x00000000),
          ],
          stops: [0, length, 1 - length, 1],
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

/// Cuts off what is behind the ends, but nothing at the sides.
class _Ends extends CustomClipper<Rect> {
  const _Ends(this.axis);

  final Axis axis;

  @override
  Rect getClip(Size size) {
    final all = Offset.zero & size;
    const far = 1e4;
    return axis == Axis.horizontal
        ? Rect.fromLTRB(all.left, -far, all.right, far)
        : Rect.fromLTRB(-far, all.top, far, all.bottom);
  }

  @override
  bool shouldReclip(_Ends oldClipper) => oldClipper.axis != axis;
}
