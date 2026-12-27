import 'dart:math' show cos, max, min, pi, sin;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/follows.dart';
import 'package:animated_styled_ui/src/in_circle.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/ring.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A ring that is open at the bottom and filled from its start up to somewhere,
/// with a text in the middle.
///
/// It turns the other way where texts are read from right to left.
class Dial extends StatelessWidget {
  /// Creates a dial.
  const Dial({
    super.key,
    required this.looks,
    this.states = const {},
    required this.fraction,
    this.isHeld = false,
    this.edge = 0,
    this.linesHeight = 0,
    this.lines,
    this.thumb,
    required this.text,
    this.textMotion,
    this.labelText,
    this.labelStyle,
  });

  /// What it looks like. The space around it is up to a [Place].
  final DialLooks looks;

  /// The states of all of it.
  final Set<WidgetState> states;

  /// How much of the ring is filled, from 0 to 1.
  final double fraction;

  /// Whether a finger moves it. Then it stays with that.
  final bool isHeld;

  /// How much space there is around the ring, because the [thumb] is wider than
  /// its line.
  final double edge;

  /// Builds some `DialLines` along the inside of the ring.
  final List<Widget> Function(Glide places)? lines;

  /// How much space the [lines] need between the ring and the texts.
  final double linesHeight;

  /// What is at the end of the filled part.
  final Widget? thumb;

  /// The text in the middle.
  final String text;

  /// How the [text] turns into another one.
  final StyleMotion? textMotion;

  /// What is below the [text].
  final String? labelText;

  /// What the [labelText] looks like, on top of the one of a field.
  final Style? labelStyle;

  /// Where the ring starts, and how much of it there is, in turns. A 0 is at
  /// the top, and it goes clockwise from there.
  static const start = -0.375, length = 0.75;

  /// How far something at the top of the dial has to turn to be this [fraction]
  /// of the way away from the start of the ring.
  static double turnsTo(double fraction, TextDirection direction) =>
      (start + length * fraction) * (direction == TextDirection.ltr ? 1 : -1);

  @override
  Widget build(BuildContext context) {
    final DialLooks(:track, :fill, :line) = looks;
    final base = BaseLook.of(context);
    final ring = ringLook(track, begin: start, end: start + length);
    return Part(
      look: Track.movesOf(track).merge(
        Style(
          width: track.width,
          height: track.height,
          minWidth: track.minWidth,
          maxWidth: track.maxWidth,
          minHeight: track.minHeight,
          maxHeight: track.maxHeight,
          padding: EdgeInsets.all(edge),
          textStyle: track.textStyle,
          textAlign: track.textAlign,
          mouseCursor: track.mouseCursor,
          hidden: track.hidden,
        ),
      ),
      states: states,
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Gliding(
            places: [fraction],
            padding: EdgeInsets.all(line / 2),
            motion: track.motion,
            isHeld: isHeld,
            builder: (context, places) => Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                Part(
                  look: Style(
                    shape: ring.shape,
                    side: ring.side,
                    outline: ring.outline,
                    painter: ring.painter,
                    motion: ring.motion,
                  ),
                  states: states,
                ),
                Follows(
                  places: places,
                  child: Part(
                    look: ringLook(
                      Style(shape: track.shape).merge(fill),
                      begin: start,
                      end: start + length,
                    ).merge(Style(painter: _UpTo(places))),
                    states: states,
                  ),
                ),
                ...?lines?.call(places),
                MovingBox(
                  states: states,
                  style: Style(
                    padding: EdgeInsets.all(line + linesHeight)
                        .add(track.padding ?? EdgeInsets.zero),
                    motion: track.motion,
                  ),
                  child: ComeAndGo(
                    motion: track.motion,
                    builder: (context, children) => InCircle(
                      // The label is about as large as this.
                      zoom: MediaQuery.textScalerOf(context).scale(13) / 13,
                      children: children,
                    ),
                    children: [
                      Changing(
                        key: const PartKey('text'),
                        value: text,
                        order: fraction,
                        motion: textMotion ?? track.motion,
                        child: Text(text, maxLines: 1),
                      ),
                      if (labelText case final label?)
                        Changing(
                          key: const PartKey('label'),
                          value: label,
                          motion: track.motion,
                          child: WholeWords(
                            child: Part(
                              look: lookOf(
                                context,
                                base: base,
                                plain: Style(
                                  textStyle: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: base.tint(0.7),
                                  ),
                                  textAlign: TextAlign.center,
                                  motion: base.motion,
                                ),
                                part: (theme) => theme.fieldLabel,
                                own: labelStyle,
                              ),
                              child: Text(
                                label,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (thumb case final thumb?)
                  CustomSingleChildLayout(
                    delegate: _AtTheEnd(places, Directionality.of(context)),
                    child: thumb,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the ring of a [Dial] looks like.
class DialLooks {
  const DialLooks._(this.track, this.fill, this.width);

  /// Finds it. The [size] and the [color] are what it has without a style.
  factory DialLooks.of(
    BuildContext context, {
    required BaseLook base,
    required double size,
    required Color color,
    required StyleMotion motion,
    required PartOfTheme track,
    required PartOfTheme fill,
    Style? ownTrack,
    Style? ownFill,
    Set<WidgetState> states = const {},
    Set<WidgetState> fillStates = const {},
  }) {
    BorderSide side(Color color, double width) => DynamicBorderSide(
      color: color,
      width: width,
      strokeCap: StrokeCap.round,
    );
    // A large ring has a thicker line and a larger text.
    Style trackIn(Color color, double width) => withUsualLine(
      lookOf(
        context,
        base: base,
        plain: Style(
          width: size,
          height: size,
          padding: const EdgeInsets.all(4),
          shape: const CircleShapeBorder(),
          side: side(color, max(4, (width / 16).roundToDouble())),
          textStyle: TextStyle(
            fontSize: (width / 5).roundToDouble(),
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          motion: motion,
          disabled: BaseLook.disabled,
        ),
        part: track,
        own: ownTrack,
        states: states,
      ),
      color: color,
    );
    final look = trackIn(color, size);
    final most = min(look.width ?? size, look.height ?? size);
    final width = most.isFinite ? most : size;
    final line = _lineOf(trackIn(color, width));
    final fillLook = withUsualLine(
      lookOf(
        context,
        base: base,
        plain: Style(side: side(color, line), motion: motion),
        part: fill,
        own: ownFill,
        states: fillStates,
      ),
      color: color,
    );
    final empty = base.emptyBeside(
      Style(color: fillLook.color ?? fillLook.side?.color),
    );
    return DialLooks._(trackIn(empty, width), fillLook, width);
  }

  /// The look of the whole ring, and the one of its filled part.
  final Style track, fill;

  /// How wide the dial wants to be.
  final double width;

  /// How thick the line of the whole ring is.
  double get line => _lineOf(track);

  /// The color of the filled part, at its end.
  Color get fillColor =>
      fill.gradient?.colors.last ?? fill.color ?? fill.side!.color;

  static double _lineOf(Style track) => ringLook(track).side!.width;
}

/// Draws the border of a box only up to somewhere.
///
/// The style could also say where it ends. But a finger that moves it doesn't
/// want to wait for the motion of that.
class _UpTo extends StylePainter {
  const _UpTo(this.places);

  /// How much of the border there is to see.
  final Glide places;

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :style, :textDirection) = box;
    final side = DynamicBorderSide.fromBorderSide(
      style.side ?? BorderSide.none,
    );
    final part = places.values.first.clamp(0.0, 1.0);
    if (part == 0 || side.style == BorderStyle.none) return;
    var width = side.width, align = side.strokeAlign;
    if (side.strokeCap != StrokeCap.butt && width > 0) {
      // A line that has just started would already be as long as it is wide. So
      // it starts as a small dot, in the middle of where the line will be.
      final length = part * side.endFraction * pi * size.shortestSide;
      width = min(width, 2 * length);
      align *= side.width / width;
    }
    final shape = style.shape ?? const CircleShapeBorder();
    final OutlinedBorder border = shape is MorphableShapeBorder
        ? shape
        : MorphShapeBorder(begin: shape, end: shape, t: 0);
    canvas.save();
    if (textDirection == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    border
        .copyWith(
          side: side.copyWith(
            width: width,
            strokeAlign: align,
            endFraction: side.endFraction * part,
          ),
        )
        .paint(canvas, Offset.zero & size, textDirection: TextDirection.ltr);
    canvas.restore();
  }

  @override
  bool operator ==(Object other) => other is _UpTo && other.places == places;

  @override
  int get hashCode => places.hashCode;
}

/// Puts a thumb at the end of the filled part.
class _AtTheEnd extends SingleChildLayoutDelegate {
  _AtTheEnd(this.places, this.direction) : super(relayout: places);

  final Glide places;
  final TextDirection direction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final angle = Dial.turnsTo(places.values.first, direction) * 2 * pi;
    final far = size.shortestSide / 2 - places.padding.left;
    return size.center(Offset(sin(angle), -cos(angle)) * far) -
        childSize.center(Offset.zero);
  }

  @override
  bool shouldRelayout(_AtTheEnd oldDelegate) => true;
}
