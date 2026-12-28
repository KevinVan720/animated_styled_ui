import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'shades.dart';

/// Drawn by hand: with a pen on paper, or with chalk on a blackboard.
StyledThemeData sketch(Shades shades) {
  final Shades(:strong, :isDark) = shades;
  final pen = isDark ? const Color(0xFFE8ECE9) : const Color(0xFF33363B);
  final red = isDark ? const Color(0xFFFFA9A0) : const Color(0xFFC0281C);
  final paper = isDark ? const Color(0xFF2B3A34) : const Color(0xFFFFFEFA);
  final line = BorderSide(color: pen, width: 1.7);
  final strongLine = BorderSide(color: strong, width: 1.7);
  final box = Style(color: paper, side: line, painter: const HandDrawn());
  const hatched = HandDrawn(isHatched: true);
  // Something small gets thinner lines.
  final mark = Style(
    side: BorderSide(color: pen, width: 1.2),
    painter: const HandDrawn(),
  );
  final chosen = Style(
    color: strong.withValues(alpha: 0.25),
    side: strongLine,
    painter: hatched,
    textStyle: TextStyle(color: strong),
  );
  final strongText = TextStyle(color: strong);
  return StyledThemeData(
    pageColor: isDark ? const Color(0xFF22302B) : const Color(0xFFF6F4EE),
    textStyle: TextStyle(color: pen, fontSize: 15, height: 1.35),
    accentColor: strong,
    surfaceColor: paper,
    cornerRadius: 3,
    motion: const StyleMotion.spring(duration: Duration(milliseconds: 260)),
    fields: box.merge(Style(focused: Style(side: strongLine))),
    boxes: box,
    popups: box,
    button: const Style(minHeight: 44).merge(chosen),
    secondaryButton: box,
    destructiveButton: Style(
      color: red.withValues(alpha: 0.25),
      side: BorderSide(color: red, width: 1.7),
      painter: hatched,
      textStyle: TextStyle(color: red),
    ),
    floatingButton: box.merge(Style(side: strongLine, textStyle: strongText)),
    slideToConfirmFill: const Style(painter: hatched),
    buttonGroup: box,
    toolbar: box,
    chip: mark.merge(Style(color: paper, selected: chosen)),
    toggle: box.merge(Style(selected: chosen)),
    checkbox: box.merge(
      Style(
        selected: Style(color: paper, side: strongLine),
      ),
    ),
    // A check mark that draws itself.
    checkboxMark: Style(
      width: 24,
      height: 22,
      scale: 1,
      color: strong,
      painter: const DrawnCheck(),
    ),
    radio: box.merge(
      Style(
        selected: Style(color: paper, side: strongLine),
      ),
    ),
    radioMark: Style(width: 12, height: 12, color: strong),
    switchTrack: box.merge(
      Style(
        selected: Style(
          color: strong.withValues(alpha: 0.25),
          side: strongLine,
          painter: hatched,
        ),
      ),
    ),
    switchThumb: Style(
      color: pen,
      selected: Style(color: strong),
    ),
    ratingMark: mark.merge(
      Style(
        color: paper,
        selected: Style(color: strong, side: strongLine, painter: hatched),
      ),
    ),
    slider: Style(
      height: 3,
      color: pen.withValues(alpha: 0),
      side: line,
      painter: const HandDrawn(),
    ),
    sliderFill: Style(
      height: 9,
      color: strong.withValues(alpha: 0.4),
      side: strongLine,
      painter: hatched,
    ),
    sliderThumb: Style(
      width: 22,
      height: 22,
      color: paper,
      side: strongLine,
      painter: const HandDrawn(),
    ),
    segmentedButton: box,
    segment: Style(selected: Style(textStyle: strongText)),
    segmentIndicator: Style(
      color: strong.withValues(alpha: 0.25),
      side: strongLine,
      shadows: const [],
      painter: hatched,
    ),
    dateSegment: Style(
      focused: Style(
        color: strong.withValues(alpha: 0.25),
        painter: hatched,
        textStyle: strongText,
      ),
    ),
    calendarDay: Style(shape: const CircleBorder(), selected: chosen),
    calendarRange: Style(color: strong.withValues(alpha: 0.12)),
    wheelItem: Style(selected: Style(textStyle: strongText)),
    wheelIndicator: chosen,
    dialThumb: Style(
      color: paper,
      side: strongLine,
      painter: const HandDrawn(),
    ),
    colorArea: Style(side: line, painter: const HandDrawn()),
    colorTrack: Style(height: 14, side: line, painter: const HandDrawn()),
    colorSwatch: mark,
    tabIndicator: Style(
      height: 5,
      color: strong.withValues(alpha: 0),
      side: strongLine,
      painter: const HandDrawn(),
    ),
    navigationBar: box.merge(
      const Style(
        margin: EdgeInsets.all(12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
    ),
    navigationItem: Style(selected: Style(textStyle: strongText)),
    navigationIndicator: Style(
      color: strong.withValues(alpha: 0.25),
      painter: hatched,
    ),
    pageButton: Style(selected: chosen),
    pageDot: mark.merge(
      Style(
        width: 11,
        height: 11,
        color: paper,
        selected: Style(width: 24, color: strong, side: strongLine),
      ),
    ),
    stepMark: box.merge(
      Style(
        focused: Style(side: strongLine, textStyle: strongText),
        selected: chosen,
      ),
    ),
    messageBubble: mark.merge(Style(color: paper, selected: chosen)),
    soundBar: mark.merge(
      Style(
        width: 7,
        color: paper,
        selected: Style(color: strong, side: strongLine, painter: hatched),
      ),
    ),
    workMark: mark.merge(
      Style(
        painter: hatched,
        textStyle: TextStyle(color: pen),
      ),
    ),
    timelineMark: mark,
    media: Style(side: line, painter: const HandDrawn()),
    thumbnail: Style(side: line, painter: const HandDrawn()),
    imageViewerItem: mark,
    banner: Style(side: line, painter: const HandDrawn()),
    skeleton: Style(color: pen.withValues(alpha: 0.5), painter: hatched),
    sheet: box,
    sideSheet: box,
    iconButton: Style(selected: chosen),
    tag: mark,
    badge: mark,
    kbd: mark.merge(Style(color: paper)),
    avatar: mark,
    toast: box.merge(Style(textStyle: TextStyle(color: pen))),
    tooltip: box.merge(Style(textStyle: TextStyle(color: pen))),
    disclosure: box.merge(const Style(margin: EdgeInsets.only(bottom: 10))),
    progressBar: Style(
      height: 12,
      color: paper,
      side: line,
      painter: const HandDrawn(),
    ),
    progressFill: Style(
      color: strong.withValues(alpha: 0.4),
      side: strongLine,
      painter: hatched,
    ),
    meter: Style(
      height: 12,
      color: paper,
      side: line,
      painter: const HandDrawn(),
    ),
    chartMark: mark.merge(const Style(painter: hatched)),
    codeBlock: box,
  );
}

/// Draws the border of any shape as if by hand, also while the shape changes.
class HandDrawn extends StylePainter {
  const HandDrawn({this.isHatched = false});

  /// Whether lines fill the box, instead of a color.
  final bool isHatched;

  @override
  void paint(Canvas canvas, StyledBox box) {
    final color = box.style.color;
    if (!isHatched || color == null) return super.paint(canvas, box);
    final Size(:width, :height) = box.size;
    // There are more lines while it is hovered, and even more while it is
    // pressed.
    final gap = 5 - 1.2 * box.hovered - 1.2 * box.pressed;
    // A color that comes out of nothing gets stronger, and so do its lines.
    final strength = min(1.0, color.a * 4);
    canvas
      ..save()
      ..clipPath(box.path)
      ..drawPath(
        box.path,
        Paint()..color = color.withValues(alpha: 0.08 * strength),
      );
    final pen = Paint()
      ..color = color.withValues(alpha: 0.4 * strength)
      ..strokeWidth = 1.1;
    for (var x = gap / 2; x < width + height; x += gap) {
      canvas.drawLine(Offset(x, -1), Offset(x - height, height + 1), pen);
    }
    canvas.restore();
  }

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    final StyledBox(:side, :path, style: Style(:outline)) = box;
    if (side.style != BorderStyle.none) {
      // What has the focus gets a ring around it. If there is no space for one,
      // it gets a stronger line.
      final strength = outline == null ? 1 + box.focused : 1;
      _draw(canvas, path, side.copyWith(width: side.width * strength));
    }
    if (outline != null) _draw(canvas, path, outline, distance: 4);
  }

  /// Draws a [line] along a [path], or at some [distance] around it.
  void _draw(Canvas canvas, Path path, BorderSide line, {double distance = 0}) {
    if (line.width == 0) return;
    final pen = line.toPaint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final edge in path.computeMetrics()) {
      Offset at(double way) {
        final place = edge.getTangentForOffset(way % edge.length)!;
        final (dx, dy) = (place.vector.dx, place.vector.dy);
        // Two waves that never fit together, so it looks like a hand that
        // isn't quite steady.
        final wave = 0.7 * sin(way / 9 + 1) + 0.8 * sin(way / 23);
        return place.position + Offset(dy, -dx) * (distance - wave);
      }

      // It goes a little further than to where it started.
      final end = edge.length + min(10, edge.length / 8);
      canvas.drawPath(
        Path()..addPolygon([
          for (var way = 0.0; way < end; way += 3) at(way),
        ], false),
        pen,
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is HandDrawn && other.isHatched == isHatched;

  @override
  int get hashCode => isHatched.hashCode;
}

/// A check mark that draws itself while its box is selected.
class DrawnCheck extends StylePainter {
  const DrawnCheck();

  @override
  void paint(Canvas canvas, StyledBox box) {
    if (box.selected <= 0) return;
    final Size(:width, :height) = box.size;
    final path = Path()
      ..moveTo(width * 0.1, height * 0.45)
      ..quadraticBezierTo(
        width * 0.3,
        height * 0.6,
        width * 0.36,
        height * 0.85,
      )
      ..quadraticBezierTo(width * 0.55, height * 0.3, width, 0);
    final line = path.computeMetrics().single;
    canvas.drawPath(
      line.extractPath(0, line.length * box.selected.clamp(0, 1)),
      Paint()
        ..color = box.style.color!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void paintOver(Canvas canvas, StyledBox box) {}
}
