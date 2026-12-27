import 'dart:math' show max, pi;

import 'package:animated_styled_ui/src/copies.dart';
import 'package:animated_styled_ui/src/dial.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Some lines along the inside of the ring of a [Dial].
class DialLines extends StatefulWidget {
  /// Creates lines that all look the same.
  const DialLines({
    super.key,
    required this.look,
    this.states = const {},
    required this.fractions,
    required this.places,
  });

  /// What each line looks like, at the top of the dial. It is that far away
  /// from the ring as its margin says.
  final Style look;

  /// The states of the dial.
  final Set<WidgetState> states;

  /// Where they are on the scale, from 0 to 1.
  final List<double> fractions;

  /// What [Dial.lines] gets. Its padding is how far the middle of the ring's
  /// line is away from the edges of the square around it.
  final Glide places;

  @override
  State<DialLines> createState() => _DialLinesState();
}

class _DialLinesState extends State<DialLines> {
  final _turns = _Turns();

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    _turns.all = [
      for (final fraction in widget.fractions)
        Dial.turnsTo(fraction, direction),
    ];
    return _LineAtTheTop(
      places: widget.places,
      turns: _turns,
      child: Copies(
        look: widget.look,
        states: widget.states,
        spread: _turns.spread,
      ),
    );
  }
}

/// Turns a line from the top of a ring to all its places.
class _Turns {
  List<double> all = const [];

  /// The middle of the ring, from the corner of the line with its margin.
  Offset middle = Offset.zero;

  void spread(Canvas canvas, StyledBox box, VoidCallback draw) {
    final margin = box.style.margin?.resolve(box.textDirection);
    final Offset(:dx, :dy) = middle - (margin ?? EdgeInsets.zero).topLeft;
    for (final turn in all) {
      canvas
        ..save()
        ..translate(dx, dy)
        ..rotate(turn * 2 * pi)
        ..translate(-dx, -dy);
      draw();
      canvas.restore();
    }
  }
}

class _LineAtTheTop extends SingleChildRenderObjectWidget {
  const _LineAtTheTop({
    required this.places,
    required this.turns,
    required super.child,
  });

  final Glide places;
  final _Turns turns;

  @override
  _RenderLineAtTheTop createRenderObject(BuildContext context) =>
      _RenderLineAtTheTop(places, turns);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLineAtTheTop renderObject,
  ) => renderObject
    ..places = places
    ..markNeedsLayout();
}

class _RenderLineAtTheTop extends RenderShiftedBox {
  _RenderLineAtTheTop(this._places, this.turns) : super(null);

  final _Turns turns;

  Glide _places;
  set places(Glide value) {
    if (value == _places) return;
    if (attached) _places.removeListener(markNeedsLayout);
    _places = value;
    if (attached) _places.addListener(markNeedsLayout);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _places.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _places.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final line = child!..layout(const BoxConstraints(), parentUsesSize: true);
    // The ring's line is twice as thick as its middle is away from the edge.
    final corner = Offset(
      (size.width - line.size.width) / 2,
      2 * _places.padding.top,
    );
    (line.parentData! as BoxParentData).offset = corner;
    turns.middle = size.center(-corner);
    line.markNeedsPaint();
  }
}

/// How many steps of a scale are between two of its lines, if only so many of
/// them have enough space.
///
/// There is always one after [majorEvery] steps, unless even those are too
/// many.
int strideOf(double steps, {required int majorEvery, required double most}) {
  for (var stride = 1; stride < majorEvery; stride++) {
    if (majorEvery % stride == 0 && steps / stride <= most) return stride;
  }
  var stride = majorEvery;
  while (steps / stride > max(1, most)) {
    stride *= 2;
  }
  return stride;
}
