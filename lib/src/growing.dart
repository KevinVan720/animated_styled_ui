import 'dart:math' show max;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something that gets larger or smaller by itself, such as a text that is
/// still being written.
///
/// It has its new size at once, but its place gets there smoothly, from its top
/// and the side where a text begins. So nothing around it jumps. If there is
/// more or less space for it, the place follows at once.
class Growing extends StatefulWidget {
  /// Creates a place that is as large as its [child].
  const Growing({
    super.key,
    required this.motion,
    this.line,
    this.space = 0,
    required this.child,
  });

  /// How the place gets as large as the [child].
  final StyleMotion? motion;

  /// How high each of its lines is, if that is always the same. Then it only
  /// grows smoothly if there are more of them. With another style, it goes along
  /// with that.
  final double? line;

  /// How much space is above and below all lines.
  final double space;

  /// What grows.
  final Widget child;

  @override
  State<Growing> createState() => _GrowingState();
}

class _GrowingState extends State<Growing> with SingleTickerProviderStateMixin {
  /// The width and the height of the place.
  late final _size = Glide(
    vsync: this,
    places: const [0, 0],
    padding: EdgeInsets.zero,
  );

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Growing(
    place: _size,
    direction: Directionality.of(context),
    motion: slideIn(context, widget.motion),
    line: widget.line,
    space: widget.space,
    child: widget.child,
  );
}

class _Growing extends SingleChildRenderObjectWidget {
  const _Growing({
    required this.place,
    required this.direction,
    required this.motion,
    required this.line,
    required this.space,
    required super.child,
  });

  final Glide place;
  final TextDirection direction;
  final StyleMotion motion;
  final double? line;
  final double space;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGrowing(place, direction, motion)..setLines(line, space);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderGrowing)
        ..direction = direction
        ..motion = motion
        ..setLines(line, space);
}

class _RenderGrowing extends RenderShiftedBox {
  _RenderGrowing(this._place, this._direction, this.motion) : super(null);

  final Glide _place;

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// How it gets to its next size.
  StyleMotion motion;

  /// How high a line is, and what is above and below all of them.
  double? _line;
  double _around = 0;

  void setLines(double? line, double around) {
    if (line == _line && around == _around) return;
    _line = line;
    _around = around;
    markNeedsLayout();
  }

  /// The space that there was in the last layout.
  BoxConstraints? _space;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _place.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _place.removeListener(markNeedsLayout);
    super.detach();
  }

  Size _sizeIn(BoxConstraints constraints) {
    final [width, lines] = _place.values;
    final height = max(0.0, lines) * (_line ?? 1) + _around;
    return constraints.constrain(Size(max(0, width), height));
  }

  // Whoever asks how large it wants to be gives it exactly that size. With less
  // than it needs, a text would get more lines. So it says where it ends.

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints == _space && motion != StyleMotion.none
      ? _sizeIn(constraints)
      : constraints.constrain(child!.getDryLayout(constraints));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(constraints, baseline);

  @override
  void performLayout() {
    final child = this.child!..layout(constraints, parentUsesSize: true);
    final Size(:width, :height) = child.size;
    final lines = height - _around;
    _place.moveTo(
      [
        width,
        switch (_line) {
          final line? => (lines / line).roundToDouble(),
          null => lines,
        },
      ],
      EdgeInsets.zero,
      constraints == _space ? motion : StyleMotion.none,
    );
    _space = constraints;
    size = _sizeIn(constraints);
    (child.parentData! as BoxParentData).offset = Offset(
      _direction == TextDirection.rtl ? size.width - width : 0,
      0,
    );
  }
}
