import 'dart:math' show min, pi;

import 'package:animated_styled_ui/src/follows.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/ring.dart';
import 'package:animated_styled_ui/src/scaled.dart';
import 'package:animated_styled_ui/src/seen.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows how something stands that somebody works on: it waits, goes on, needs
/// an answer, is paused, is done, or has failed.
///
/// ```dart
/// StyledListTile(
///   leading: StyledWorkMark(
///     state: isSent ? RawWorkState.done : RawWorkState.working,
///   ),
///   title: const Text('Holiday.mov'),
/// )
/// ```
///
/// It is as high as a line of text, and grows with the letters of the device.
/// So it also fits in a button, in a [WidgetSpan], or as the icon of a
/// `StyledTimelineEntry`. Each state has a sign of its own, so nobody has to
/// know what the colors mean.
///
/// All of that is one box, which can have any [Style.shape]. While somebody
/// works, a part of its line runs around it:
///
/// ```dart
/// style: const Style(
///   shape: RoundedRectangleBorder(
///     borderRadius: BorderRadius.all(Radius.circular(6)),
///   ),
///   selected: Style(shape: CircleBorder()),
/// ),
/// ```
class StyledWorkMark extends StatelessWidget {
  /// Creates a mark for something in this [state].
  const StyledWorkMark({
    super.key,
    required this.state,
    this.semanticLabel,
    this.style,
  });

  /// How it stands. If this changes, the mark turns into the next one.
  final RawWorkState state;

  /// What a screen reader says for it. Without this, it is the [state] in the
  /// language of the app, such as "Done". If a text beside it already says
  /// that, this can be empty.
  final String? semanticLabel;

  /// What it looks like, on top of [StyledThemeData.workMark].
  final Style? style;

  /// What a mark is about that is filled.
  StyledTone? get _tone => switch (state) {
    RawWorkState.done => StyledTone.success,
    RawWorkState.failed => StyledTone.error,
    RawWorkState.needsYou => StyledTone.warning,
    RawWorkState.waiting || RawWorkState.working || RawWorkState.paused => null,
  };

  /// The states of its box.
  Set<WidgetState> get _states => switch (state) {
    RawWorkState.done => const {WidgetState.selected},
    RawWorkState.failed => const {WidgetState.error},
    RawWorkState.waiting => const {WidgetState.disabled},
    _ => const {},
  };

  Style _lookIn(BuildContext context, BaseLook base) {
    Color fillFor(StyledTone? tone) =>
        tone == null ? base.tint(0) : base.toneColor(tone);
    return lookOf(
      context,
      base: base,
      plain: Style(
        width: 20,
        height: 20,
        color: fillFor(_tone),
        shape: const CircleShapeBorder(),
        side: const BorderSide(width: 2),
        motion: base.slowMotion,
        // They stay if a style has one color for everything.
        disabled: Style(color: fillFor(null)),
        selected: Style(color: fillFor(StyledTone.success)),
        error: Style(color: fillFor(StyledTone.error)),
      ),
      part: (theme) => theme.workMark,
      own: style,
      states: _states,
    );
  }

  /// How many times larger than usual the letters around it are.
  static double _lettersIn(BuildContext context) =>
      context.findAncestorRenderObjectOfType<RenderParagraph>() == null
      ? MediaQuery.textScalerOf(context).scale(14) / 14
      // The text already makes everything in it larger.
      : 1;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context), look = _lookIn(context, base);
    final inside = base.inside(look), fill = look.color ?? base.tint(0);
    final isFilled = look.gradient != null || fill.a > 0.3;
    final isWorking = state == RawWorkState.working;
    final line = DynamicBorderSide.fromBorderSide(
      withUsualLine(
        look,
        // Something that is filled only has a line for what runs around it.
        color: isWorking
            ? base.on(look, base.accentLine, contrast: 3)
            : isFilled
            ? fill.withValues(alpha: 0)
            : _tone == null
            ? inside.tint(base.wantsContrast ? 0.8 : 0.5)
            : inside.toneText(_tone!),
      ).side!,
    );
    final letters = _lettersIn(context), canMove = canSlide(context);
    return Place(
      look: look,
      child: StillUnlessSeen(
        isEndless: isWorking && canMove,
        child: RawWorkMark(
          state: state,
          semanticLabel: semanticLabel,
          motion: rawMotionOf(look.motion),
          builder: (context, details) => Scaled(
            child: Align(
              widthFactor: letters,
              heightFactor: letters,
              child: Transform.scale(
                scale: letters,
                child: Follows(
                  places: details.repaint,
                  child: Part(
                    look: lookInside(look).merge(
                      Style(
                        side: isWorking
                            ? line.copyWith(
                                color: inside.emptyBeside(
                                  Style(color: line.color),
                                ),
                              )
                            : line,
                        painter: _WorkPainter(
                          details,
                          box: look.painter ?? const StylePainter(),
                          line: line,
                          colors: {
                            state:
                                look.textStyle?.color ??
                                (isFilled ? inside.ink : line.color),
                          },
                          canGrow: canMove,
                        ),
                      ),
                    ),
                    states: _states,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<RawWorkState>('state', state))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

/// How much space a [mark] takes here. This is for something that has to know
/// it in advance.
Size sizeOfWorkMark(BuildContext context, StyledWorkMark mark) {
  final look = mark._lookIn(context, BaseLook.of(context));
  final margin = look.margin?.collapsedSize ?? Size.zero;
  final letters = StyledWorkMark._lettersIn(context);
  return Size(
    look.width! * letters + margin.width,
    look.height! * letters + margin.height,
  );
}

/// Draws what is in the box of a mark: the part of its line that runs around it,
/// and the signs of all states that there is something left of.
class _WorkPainter extends StylePainter {
  const _WorkPainter(
    this.details, {
    required this.box,
    required this.line,
    required this.colors,
    required this.canGrow,
  });

  /// How much there is of each state now, and where the line is.
  final RawWorkMarkDetails details;

  /// Draws the box itself.
  final StylePainter box;

  /// The line that runs around it.
  final DynamicBorderSide line;

  /// The color of the sign of this state, and of those before it that there is
  /// still something left of.
  final Map<RawWorkState, Color> colors;

  /// Whether the signs grow. Otherwise, they only fade.
  final bool canGrow;

  /// How much of the line runs around.
  static const _part = 0.28;

  @override
  void paint(Canvas canvas, StyledBox box) => this.box.paint(canvas, box);

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    this.box.paintOver(canvas, box);
    final StyledBox(:size, :style, :textDirection) = box;
    double visible(RawWorkState state) => min(1, details.shareOf(state));

    final working = visible(RawWorkState.working);
    if (working > 0) {
      final shape = style.shape ?? const RoundedRectangleBorder();
      MorphShapeBorder(begin: shape, end: shape, t: 0)
          .copyWith(
            side: line.copyWith(
              color: line.color.withValues(alpha: line.color.a * working),
              endFraction: _part,
              shiftFraction: details.turn % 1,
            ),
          )
          .paint(canvas, Offset.zero & size, textDirection: textDirection);
    }

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 20);
    for (final MapEntry(key: state, value: color) in colors.entries) {
      if (visible(state) == 0) continue;
      canvas.save();
      if (canGrow) canvas.scale(details.shareOf(state));
      _paintSign(
        canvas,
        state,
        Paint()
          ..color = color.withValues(alpha: color.a * visible(state))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  /// Draws the sign of a [state] around the middle of a box of 20 by 20.
  void _paintSign(Canvas canvas, RawWorkState state, Paint paint) {
    void line(double x, double y, double toX, double toY) =>
        canvas.drawLine(Offset(x, y), Offset(toX, toY), paint);
    switch (state) {
      case RawWorkState.waiting || RawWorkState.working:
        break;
      case RawWorkState.paused:
        line(-2, -2.75, -2, 2.75);
        line(2, -2.75, 2, 2.75);
      case RawWorkState.failed:
        line(-3, -3, 3, 3);
        line(3, -3, -3, 3);
      case RawWorkState.done:
        canvas.drawPath(
          Path()
            ..moveTo(-3.4, 0.2)
            ..lineTo(-1.1, 2.5)
            ..lineTo(3.4, -2.3),
          paint,
        );
      case RawWorkState.needsYou:
        // Some languages write it the other way round.
        if (details.questionMark != '?') canvas.scale(-1, 1);
        canvas
          ..drawPath(
            Path()
              ..addArc(
                Rect.fromCircle(center: const Offset(0, -2.2), radius: 2.7),
                -pi,
                1.25 * pi,
              )
              ..quadraticBezierTo(0, 1, 0, 1.9),
            paint,
          )
          ..drawCircle(
            const Offset(0, 5),
            1.25,
            paint..style = PaintingStyle.fill,
          );
    }
  }

  @override
  StylePainter? lerpTo(StylePainter next, double t) {
    if (next is! _WorkPainter || next.details != details) return null;
    final between = next.box == box ? box : box.lerpTo(next.box, t);
    return between == null
        ? null
        : _WorkPainter(
            details,
            box: between,
            line: DynamicBorderSide.lerp(line, next.line, t),
            colors: {
              ...colors,
              for (final MapEntry(key: state, value: color)
                  in next.colors.entries)
                state: Color.lerp(colors[state] ?? color, color, t)!,
            },
            canGrow: next.canGrow,
          );
  }

  @override
  bool operator ==(Object other) =>
      other is _WorkPainter &&
      other.details == details &&
      other.box == box &&
      other.line == line &&
      mapEquals(other.colors, colors) &&
      other.canGrow == canGrow;

  @override
  int get hashCode => Object.hash(details, box, line, canGrow);
}
