import 'dart:math' show max;
import 'dart:ui' show lerpDouble;

import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Everything that a chart draws at once: its lines, bars, points, slices or
/// cells.
///
/// It is the painter of a box. So if the numbers change, or the look of a
/// series, all of it is on its way there like any other style.
///
/// All places are fractions of the box. If only its size changes, everything is
/// where it belongs at once.
abstract class MarksPainter<P extends MarksPainter<P>> extends StylePainter {
  /// Creates something that can turn into the same with other numbers.
  const MarksPainter({required this.canMove});

  /// Whether it can go to other places. If somebody wants less motion, the old
  /// one fades into the new one instead.
  final bool canMove;

  /// Everything that makes it another one if it changes.
  List<Object?> get parts;

  /// What it looks like on the way to the [next] one.
  P moveTo(P next, double t);

  /// What it looks like before the series with these [keys] are there. They
  /// grow out of that.
  P without(Set<Object> keys);

  @override
  StylePainter? lerpTo(StylePainter next, double t) =>
      next is P && next.canMove ? moveTo(next, t) : null;

  @override
  bool operator ==(Object other) =>
      other is P && other.canMove == canMove && listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(canMove, Object.hashAll(parts));
}

/// The box of some [marks] that have nothing beside them.
class MarksBox extends StatelessWidget {
  /// Creates a box that is as large as it can be.
  const MarksBox({
    super.key,
    required this.marks,
    this.before,
    required this.motion,
  });

  /// What is drawn, or will be soon.
  final StylePainter marks;

  /// What was drawn before anything was there, if it should come from
  /// somewhere.
  final StylePainter? before;

  /// How they get there.
  final StyleMotion? motion;

  @override
  Widget build(BuildContext context) => Morphing(
    value: Style(painter: marks),
    from: before == null ? null : Style(painter: before),
    between: Style.lerp,
    motion: motionIn(context, motion ?? const StyleMotion.spring()),
    builder: (context, now) => ListenableBuilder(
      listenable: now,
      builder: (context, _) =>
          Part(look: now.value.merge(const Style(motion: StyleMotion.none))),
    ),
  );
}

/// All marks of one series.
@immutable
class SeriesMarks<M extends Object> {
  /// Creates the marks of a series.
  const SeriesMarks({
    required this.key,
    this.look = const Style(),
    this.pickedLook,
    this.there = 1,
    required this.marks,
  });

  /// What stays the same if the series changes.
  final Object key;

  /// What each of them looks like.
  final Style look;

  /// What the one looks like that somebody points at, if that is different.
  final Style? pickedLook;

  /// How much of the series is there, from 0 to 1.
  final double there;

  /// Its marks. They need an `==`, such as records have.
  final List<M> marks;

  /// What one of them looks like that somebody points at as much as this, from
  /// 0 to 1.
  Style lookOf(double picked) => switch (pickedLook) {
    final pickedLook? when picked > 0 => Style.lerp(look, pickedLook, picked),
    _ => look,
  };

  /// The series on the way to the [next] one, which has these [marks] by now.
  SeriesMarks<M> moveTo(SeriesMarks<M> next, double t, List<M> marks) =>
      SeriesMarks(
        key: next.key,
        look: Style.lerp(look, next.look, t),
        pickedLook: Style.lerp(
          pickedLook ?? look,
          next.pickedLook ?? next.look,
          t,
        ),
        there: between(there, next.there, t),
        marks: marks,
      );

  @override
  bool operator ==(Object other) =>
      other is SeriesMarks<M> &&
      other.key == key &&
      other.look == look &&
      other.pickedLook == pickedLook &&
      other.there == there &&
      listEquals(other.marks, marks);

  @override
  int get hashCode =>
      Object.hash(key, look, pickedLook, there, Object.hashAll(marks));
}

/// A number on the way from [a] to [b].
double between(double a, double b, double t) => lerpDouble(a, b, t)!;

/// What was there [before] and what is there [after] a change, with what
/// belongs together in pairs.
///
/// That is what has the same key. If there is no such thing, for example
/// because these are other months, then the first one belongs to the first one,
/// and so on. This is also so if they have to stay [inOrder] and don't, because
/// a line would go back and forth.
///
/// The pairs are in the new order. What is gone is behind the one that it was
/// behind.
List<(T?, T?)> pairsOf<T extends Object>(
  List<T> before,
  List<T> after,
  Object Function(T one) keyOf, {
  bool inOrder = false,
}) {
  final old = {for (final one in before) keyOf(one): one};
  final places = {
    for (final (index, one) in after.indexed)
      if (old.containsKey(keyOf(one))) keyOf(one): index,
  };
  bool isInOrder() {
    var last = -1;
    for (final key in old.keys) {
      final place = places[key];
      if (place == null) continue;
      if (place < last) return false;
      last = place;
    }
    return true;
  }

  if (places.isEmpty || inOrder && !isInOrder()) {
    return [
      for (var i = 0; i < max(before.length, after.length); i++)
        (before.elementAtOrNull(i), after.elementAtOrNull(i)),
    ];
  }
  final gone = <Object?, List<T>>{};
  Object? last;
  for (final MapEntry(:key, value: one) in old.entries) {
    if (places.containsKey(key)) {
      last = key;
    } else {
      (gone[last] ??= []).add(one);
    }
  }
  return [
    for (final one in gone[null] ?? const <Never>[]) (one, null),
    for (final one in after) ...[
      (old[keyOf(one)], one),
      for (final other in gone[keyOf(one)] ?? const <Never>[]) (other, null),
    ],
  ];
}

/// The [names] of some things in a chart as keys. If two of them have the same
/// one, it says how many there were before it.
List<Object> keysOf(Iterable<String> names) {
  final counts = <String, int>{};
  return [
    for (final name in names)
      switch (counts[name] = (counts[name] ?? -1) + 1) {
        0 => name,
        final count => (name, count),
      },
  ];
}

/// What there is to see of a mark with this [look]. If it has a gradient, that
/// is in place of its color.
Style boxOf(Style look) => Style(
  width: look.width,
  height: look.height,
  color: look.gradient == null ? look.color : null,
  gradient: look.gradient,
  overlayColor: look.overlayColor,
  shape: look.shape,
  side: look.side,
  shadows: look.shadows,
  opacity: look.opacity,
  scale: look.scale,
  painter: look.painter,
);

/// The border of something with this [look], if there is one. Without a side,
/// its shape can also have some lines.
BorderSide? borderOf(Style look) => switch ((look.side, look.shape)) {
  (final side?, _) || (null, OutlinedBorder(:final side))
      when side.style != BorderStyle.none && side.width > 0 =>
    side,
  _ => null,
};

/// What [paintMark] draws, if that isn't everything.
enum MarkPart {
  /// Its shadows. If a [Style.painter] draws it, they are with the [box].
  shadows,

  /// Everything else.
  box,

  /// What is behind its content: the shadows, and what it is filled with.
  behind,

  /// What is in front of its content: the border.
  lines;

  /// For marks beside each other: first the shadows of all of them, and then
  /// the boxes. So no shadow falls on another mark.
  static const besideOthers = [shadows, box];
}

/// Draws a box with this [look] at a place in a chart: its shadows, what it is
/// filled with, and its border. If it has a [Style.painter], that does it. It
/// can also be [only] one part of that.
///
/// It has the form of its shape, unless there is a [pathOf] for it. That says
/// what it looks like, and what it looks like if it is larger at all sides, for
/// a shadow. Then its border is always inside of it. If the box is very small,
/// the border gets thinner, so that there is still something of its color. It
/// is as [hovered] as somebody points at it.
void paintMark(
  Canvas canvas,
  Rect rect,
  Style look, {
  Path Function(double larger)? pathOf,
  double opacity = 1,
  double hovered = 0,
  TextDirection? direction,
  MarkPart? only,
}) {
  final visible = (opacity * (look.opacity ?? 1)).clamp(0.0, 1.0);
  if (visible == 0) return;
  final painter = look.painter;
  if (only == MarkPart.shadows &&
      (painter != null || (look.shadows ?? const []).isEmpty)) {
    return;
  }
  final border = borderOf(look), most = rect.shortestSide / 4;
  final box = _MarkBox(
    pathOf == null && border != null && border.strokeInset > most
        ? look.merge(
            Style(
              side: border.copyWith(
                width: border.width * most / border.strokeInset,
              ),
            ),
          )
        : look,
    rect.size,
    given: pathOf == null
        ? null
        : (larger) => pathOf(larger).shift(-rect.topLeft),
    visible: painter == null ? visible : 1,
    hovered: hovered.clamp(0, 1),
    hidden: 1 - opacity.clamp(0, 1),
    textDirection: direction,
    only: painter == null ? only : null,
  );
  if (painter == null || visible == 1) {
    canvas.save();
  } else {
    // It has colors of its own, so all of it fades.
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, visible));
  }
  canvas.translate(rect.left, rect.top);
  final draw = painter ?? const StylePainter();
  if (only != MarkPart.lines) draw.paint(canvas, box);
  if (only != MarkPart.behind) draw.paintOver(canvas, box);
  canvas.restore();
}

/// A mark as a box of its own, for everything that can draw a box.
class _MarkBox implements StyledBox {
  _MarkBox(
    this.style,
    this.size, {
    required this.given,
    required this.visible,
    required this.hovered,
    required this.hidden,
    required this.textDirection,
    required this.only,
  });

  @override
  final Style style;
  @override
  final Size size;
  @override
  final double hovered, hidden;
  @override
  final TextDirection? textDirection;

  // Nothing else can happen to a mark.
  @override
  final double focused = 0, pressed = 0, dragged = 0, selected = 0;
  @override
  final double scrolledUnder = 0, error = 0, disabled = 0, value = 0;

  /// The outline, if it isn't the one of the shape, and the same if all of it
  /// is larger.
  final Path Function(double larger)? given;

  /// How much there is to see of its colors.
  final double visible;

  /// What is drawn, if that isn't everything.
  final MarkPart? only;

  Rect get _rect => Offset.zero & size;

  ShapeBorder get _shape => style.shape ?? const RoundedRectangleBorder();

  Path _pathIn(Rect rect) =>
      _shape.getOuterPath(rect, textDirection: textDirection);

  @override
  late final Path path = given?.call(0) ?? _pathIn(_rect);

  Color _faded(Color color) => color.withValues(alpha: color.a * visible);

  @override
  void paintBackground(Canvas canvas) {
    if (only != MarkPart.box) _paintShadows(canvas);
    if (only != MarkPart.shadows) _paintFill(canvas);
  }

  void _paintShadows(Canvas canvas) {
    for (final shadow in style.shadows ?? const <BoxShadow>[]) {
      final BoxShadow(:offset, :spreadRadius) = shadow;
      final rect = _rect.shift(offset).inflate(spreadRadius);
      if (rect.isEmpty) continue;
      canvas.drawPath(
        given?.call(spreadRadius).shift(offset) ?? _pathIn(rect),
        shadow.toPaint()
          ..color = _faded(shadow.color)
          ..shader = shadow is ShapeShadow
              ? shadow.gradient?.createShader(
                  rect,
                  textDirection: textDirection,
                )
              : null,
      );
    }
  }

  void _paintFill(Canvas canvas) {
    void fill(Paint paint) => canvas.drawPath(path, paint);
    if (style.color case final color?) fill(Paint()..color = _faded(color));
    if (style.gradient case final gradient?) {
      fill(
        Paint()
          ..shader = gradient.createShader(_rect, textDirection: textDirection)
          ..color = Color.fromRGBO(0, 0, 0, visible),
      );
    }
    if (style.overlayColor case final color?) {
      fill(Paint()..color = _faded(color));
    }
  }

  @override
  void paintLines(Canvas canvas) {
    final border = borderOf(style);
    if (border == null || only == MarkPart.shadows) return;
    final side = DynamicBorderSide.fromBorderSide(border)
        .copyWith(color: _faded(border.color));
    if (given == null) {
      MorphShapeBorder(
        begin: _shape,
        end: _shape,
        t: 0,
      ).copyWith(side: side).paint(canvas, _rect, textDirection: textDirection);
      return;
    }
    canvas
      ..save()
      ..clipPath(path)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * side.width
          ..color = side.color
          ..shader = side.gradient?.createShader(
            _rect,
            textDirection: textDirection,
          ),
      )
      ..restore();
  }
}

/// The color of a [gradient] at a [place] from 0 to 1.
Color colorIn(Gradient gradient, double place) {
  final colors = gradient.colors;
  final stops =
      gradient.stops ??
      [for (final (i, _) in colors.indexed) i / max(1, colors.length - 1)];
  final next = stops.indexWhere((stop) => stop >= place);
  if (next < 0) return colors.last;
  if (next == 0) return colors.first;
  final from = stops[next - 1], to = stops[next];
  return Color.lerp(
    colors[next - 1],
    colors[next],
    to == from ? 1 : (place - from) / (to - from),
  )!;
}
