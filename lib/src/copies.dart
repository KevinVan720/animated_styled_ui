import 'dart:math' show pi;

import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Moves the [canvas] to all places where a box should be, and calls [draw] at
/// each of them. The [canvas] starts at the top left corner of the [box].
typedef Spread = void Function(Canvas canvas, StyledBox box, VoidCallback draw);

/// The same box at many places, such as the lines of a ruler.
///
/// There is only one of them, which is drawn again and again. So it doesn't
/// matter how many there are. And a new one looks like all others, also while
/// they are on their way to another style.
class Copies extends StatelessWidget {
  /// Creates a box that is drawn at many places.
  const Copies({
    super.key,
    required this.look,
    this.states = const {},
    required this.spread,
  });

  /// What each of them looks like. This has to come from `lookOf`.
  final Style look;

  /// The states of the component.
  final Set<WidgetState> states;

  /// Finds their places. This has to be the same function after each build.
  ///
  /// If the places change, somebody has to draw the box again.
  final Spread spread;

  @override
  Widget build(BuildContext context) => Part(
    look: look.merge(
      Style(
        offset: Offset.zero,
        offsetFraction: Offset.zero,
        scale: 1,
        turns: 0,
        painter: _Copier(
          spread,
          look.painter ?? const StylePainter(),
          Style(
            offset: look.offset ?? Offset.zero,
            offsetFraction: look.offsetFraction ?? Offset.zero,
            scale: look.scale ?? 1,
            turns: look.turns ?? 0,
            transformAlignment: look.transformAlignment ?? Alignment.center,
          ),
        ),
      ),
    ),
    states: states,
    appears: false,
  );
}

class _Copier extends StylePainter {
  const _Copier(this.spread, this.painter, this.moves);

  final Spread spread;

  /// Draws each of them.
  final StylePainter painter;

  /// How each of them is moved, turned and scaled. If the box itself was, all
  /// of them would turn around that one.
  final Style moves;

  void _drawAll(Canvas canvas, StyledBox box, VoidCallback draw) {
    final Style(:offset!, :offsetFraction!, :scale!, :turns!) = moves;
    final StyledBox(:size, :textDirection) = box;
    if (scale == 1 && turns == 0 && offset + offsetFraction == Offset.zero) {
      return spread(canvas, box, draw);
    }
    final Offset(:dx, :dy) = moves.transformAlignment!
        .resolve(textDirection)
        .alongSize(size);
    spread(canvas, box, () {
      canvas
        ..translate(
          dx + offset.dx + offsetFraction.dx * size.width,
          dy + offset.dy + offsetFraction.dy * size.height,
        )
        ..rotate(turns * 2 * pi)
        ..scale(scale)
        ..translate(-dx, -dy);
      draw();
    });
  }

  @override
  void paint(Canvas canvas, StyledBox box) =>
      _drawAll(canvas, box, () => painter.paint(canvas, box));

  @override
  void paintOver(Canvas canvas, StyledBox box) =>
      _drawAll(canvas, box, () => painter.paintOver(canvas, box));

  @override
  StylePainter? lerpTo(StylePainter next, double t) {
    if (next is! _Copier || next.spread != spread) return null;
    final between = next.painter == painter
        ? painter
        : painter.lerpTo(next.painter, t);
    return between == null
        ? null
        : _Copier(spread, between, Style.lerp(moves, next.moves, t));
  }

  @override
  bool operator ==(Object other) =>
      other is _Copier &&
      other.spread == spread &&
      other.painter == painter &&
      other.moves == moves;

  @override
  int get hashCode => Object.hash(spread, painter, moves);
}
