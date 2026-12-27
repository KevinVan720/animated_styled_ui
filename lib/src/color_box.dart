import 'dart:math' show max;

import 'package:animated_styled_ui/src/follows.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Something with a color for each place in it.
enum ColorField {
  /// All colors with the same hue: the strong ones on the right, and the light
  /// ones at the top.
  area,

  /// All hues, from the left to the right.
  hue,

  /// The same color, from transparent to opaque.
  opacity;

  /// Where a [color] is: from 0 at the left to 1 at the right, and from 0 at
  /// the top to 1 at the bottom.
  Offset placeOf(HSVColor color) => switch (this) {
    area => Offset(color.saturation, 1 - color.value),
    hue => Offset(color.hue / 360, 0.5),
    opacity => Offset(color.alpha, 0.5),
  };

  /// How far away from the edges the middle of a [thumb] stays, if the field
  /// has this [look].
  EdgeInsets insetFor(BuildContext context, Style look, Style thumb) {
    double half(double? length) =>
        length != null && length.isFinite ? length / 2 : 0;
    return paddingOf(context, look) +
        EdgeInsets.symmetric(
          horizontal: half(thumb.width),
          vertical: this == area ? half(thumb.height) : 0,
        );
  }

  /// Draws all colors in a box of this [size]. The first and the last ones are
  /// at the edges of [inside], and go on from there.
  void _draw(Canvas canvas, Size size, Rect inside, HSVColor color) {
    final box = Offset.zero & size;
    void row(List<Color> colors, {Alignment? from, Alignment? to}) {
      final gradient = LinearGradient(
        begin: from ?? Alignment.centerLeft,
        end: to ?? Alignment.centerRight,
        colors: colors,
      );
      canvas.drawRect(box, Paint()..shader = gradient.createShader(inside));
    }

    switch (this) {
      case area:
        // Without a layer, the lowest color would shine through all others at
        // the edge of round corners.
        canvas.saveLayer(box, Paint());
        _fill(canvas, size, _hueOf(color));
        row([BaseLook.white, BaseLook.white.withValues(alpha: 0)]);
        row(
          [BaseLook.black, BaseLook.black.withValues(alpha: 0)],
          from: Alignment.bottomCenter,
          to: Alignment.topCenter,
        );
        canvas.restore();
      case hue:
        row([
          for (var hue = 0.0; hue <= 360; hue += 60) _hueOf(color.withHue(hue)),
        ]);
      case opacity:
        final opaque = color.withAlpha(1).toColor();
        _drawSquares(canvas, size);
        row([opaque.withValues(alpha: 0), opaque]);
    }
  }

  /// The color at the [placeOf] this one.
  Color _colorAt(HSVColor color) => switch (this) {
    area => color.withAlpha(1).toColor(),
    hue => _hueOf(color),
    opacity => color.withAlpha(1).toColor().withValues(alpha: color.alpha),
  };

  static Color _hueOf(HSVColor color) =>
      HSVColor.fromAHSV(1, color.hue, 1, 1).toColor();
}

/// Shows a [ColorField] with a thumb on one of its colors.
class ColorBox extends StatelessWidget {
  /// Creates a box.
  const ColorBox(
    this.field, {
    super.key,
    required this.color,
    required this.inset,
    required this.motion,
    required this.isHeld,
    required this.look,
    required this.states,
    required this.thumb,
    required this.thumbStates,
  });

  /// What is in the box.
  final ColorField field;

  /// The chosen color. Everything that comes from it moves smoothly to a new
  /// one, so the colors in between can be seen, too.
  final HSVColor color;

  /// See [ColorField.insetFor].
  final EdgeInsets inset;

  /// How everything moves.
  final StyleMotion? motion;

  /// Whether a finger chooses the color. Then everything stays with that.
  final bool isHeld;

  /// What the box looks like around the colors.
  final Style look;

  /// The states of the box.
  final Set<WidgetState> states;

  /// What the thumb looks like. Without a color of its own, it has the one that
  /// it is on.
  final Style thumb;

  /// The states of the thumb.
  final Set<WidgetState> thumbStates;

  @override
  Widget build(BuildContext context) => Gliding(
    places: [color.hue / 360, color.saturation, color.value, color.alpha],
    padding: inset,
    motion: motion,
    isHeld: isHeld,
    builder: (context, places) => MovingBox(
      style: Track.movesOf(look),
      states: states,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Follows(
            places: places,
            child: Filled(
              look: Track.withoutMoves(look),
              states: states,
              painter: _FieldPainter(field, places, look.painter),
            ),
          ),
          Positioned.fill(
            child: CustomSingleChildLayout(
              delegate: _AtItsColor(field, places),
              child: Follows(
                places: places,
                child: Filled(
                  look: thumb,
                  states: thumbStates,
                  painter: thumb.color == null && thumb.gradient == null
                      ? _ThumbPainter(field, places, thumb.painter)
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Puts a thumb on the color that it is about.
class _AtItsColor extends SingleChildLayoutDelegate {
  _AtItsColor(this.field, this.places) : super(relayout: places);

  final ColorField field;
  final Glide places;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final inside = _insideOf(places, size);
    final place = field.placeOf(_colorNow(places));
    return inside.topLeft +
        Offset(place.dx * inside.width, place.dy * inside.height) -
        childSize.center(Offset.zero);
  }

  @override
  bool shouldRelayout(_AtItsColor oldDelegate) => true;
}

/// The color on its way. Something that bounces goes a little too far.
HSVColor _colorNow(Glide places) {
  double part(int index) => places.values[index].clamp(0.0, 1.0);
  return HSVColor.fromAHSV(part(3), part(0) * 360, part(1), part(2));
}

/// Where the middle of a thumb can be in a box of this [size].
Rect _insideOf(Glide places, Size size) {
  final EdgeInsets(:left, :top, :horizontal, :vertical) = places.padding;
  return Offset(left, top) &
      Size(max(0, size.width - horizontal), max(0, size.height - vertical));
}

/// A box that is filled with colors. These are on top of the color in its
/// [look], but below everything else that it has.
class Filled extends StatelessWidget {
  /// Creates a box.
  const Filled({
    super.key,
    required this.look,
    required this.states,
    required this.painter,
    this.child,
  });

  /// What the box looks like.
  final Style look;

  /// The states of the component.
  final Set<WidgetState> states;

  /// Draws the colors. Without it, there is only the one of the [look].
  final ColorPainter? painter;

  /// What is on top of them.
  final Widget? child;

  @override
  Widget build(BuildContext context) => Part(
    look: lookInside(look, isAligned: false).merge(
      Style(
        padding: EdgeInsets.zero,
        overlayColor: const Color(0x00000000),
        insetShadows: const [],
        painter: painter,
      ),
    ),
    states: states,
    // The colors would hide these.
    child: Part(
      look: Style(
        padding: look.padding,
        childAlignment: look.childAlignment ?? Alignment.center,
        shape: look.shape,
        overlayColor: look.overlayColor,
        insetShadows: look.insetShadows,
        motion: look.motion,
      ),
      states: states,
      child: child,
    ),
  );
}

/// Draws colors on top of the background of a box.
abstract class ColorPainter extends StylePainter {
  /// Creates a painter. The [box] draws what the style says.
  const ColorPainter(StylePainter? box) : box = box ?? const StylePainter();

  /// What a style can have by itself.
  final StylePainter box;

  /// Draws the colors in a box of this [size].
  void draw(Canvas canvas, Size size);

  @override
  void paint(Canvas canvas, StyledBox box) {
    this.box.paint(canvas, box);
    canvas
      ..save()
      ..clipPath(box.path);
    draw(canvas, box.size);
    canvas.restore();
  }

  @override
  void paintOver(Canvas canvas, StyledBox box) =>
      this.box.paintOver(canvas, box);
}

/// Draws a field in a box that [Follows] some places.
class _FieldPainter extends ColorPainter {
  const _FieldPainter(this.field, this.places, super.box);

  final ColorField field;
  final Glide places;

  @override
  void draw(Canvas canvas, Size size) =>
      field._draw(canvas, size, _insideOf(places, size), _colorNow(places));

  @override
  bool operator ==(Object other) =>
      other is _FieldPainter &&
      other.field == field &&
      other.places == places &&
      other.box == box;

  @override
  int get hashCode => Object.hash(field, places, box);
}

/// Fills a thumb with the color that it is on.
class _ThumbPainter extends ColorPainter {
  const _ThumbPainter(this.field, this.places, super.box);

  final ColorField field;
  final Glide places;

  @override
  void draw(Canvas canvas, Size size) =>
      _fill(canvas, size, field._colorAt(_colorNow(places)));

  @override
  bool operator ==(Object other) =>
      other is _ThumbPainter &&
      other.field == field &&
      other.places == places &&
      other.box == box;

  @override
  int get hashCode => Object.hash(field, places, box);
}

/// Fills a box with one color.
class OneColor extends ColorPainter {
  /// Creates a painter for this [color].
  const OneColor(this.color, super.box);

  /// The color.
  final Color color;

  @override
  void draw(Canvas canvas, Size size) => _fill(canvas, size, color);

  @override
  bool operator ==(Object other) =>
      other is OneColor && other.color == color && other.box == box;

  @override
  int get hashCode => Object.hash(color, box);
}

/// Fills all of it with a [color], on a pattern if that is translucent.
void _fill(Canvas canvas, Size size, Color color) {
  if (color.a < 1) _drawSquares(canvas, size);
  canvas.drawRect(Offset.zero & size, Paint()..color = color);
}

/// Draws a pattern that can be seen through a translucent color, on any other
/// color below it.
void _drawSquares(Canvas canvas, Size size) {
  const side = 4.0;
  final squares = Path();
  for (var y = 0; y * side < size.height; y++) {
    for (var x = y % 2; x * side < size.width; x += 2) {
      squares.addRect(Rect.fromLTWH(x * side, y * side, side, side));
    }
  }
  canvas.drawPath(squares, Paint()..color = const Color(0x66808080));
}
