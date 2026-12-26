import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// What a whole app looks like: its pages, and a theme for everything on them.
class Look {
  const Look(
    this.name, {
    required this.page,
    required this.text,
    this.theme = const StyledThemeData(),
  });

  final String name;
  final Color page, text;
  final StyledThemeData theme;

  static final _light = _all(false), _dark = _all(true);

  /// All looks that this app has, for a light or a dark page.
  static List<Look> all({required bool isDark}) => isDark ? _dark : _light;

  static List<Look> _all(bool isDark) => [
    // Without any styles, everything fits the texts of the page.
    Look(
      'Plain',
      page: isDark ? const Color(0xFF121214) : const Color(0xFFFFFFFF),
      text: isDark ? const Color(0xFFF2F2F5) : const Color(0xFF1B1B1F),
    ),
    // One color and one number are a look of its own.
    Look(
      'Indigo',
      page: isDark ? const Color(0xFF101018) : const Color(0xFFF8F8FC),
      text: isDark ? const Color(0xFFF2F2F5) : const Color(0xFF1B1B1F),
      theme: StyledThemeData(
        accentColor: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        cornerRadius: 14,
      ),
    ),
    _soft(isDark),
    _print(isDark),
    _cut(isDark),
    _sketch(isDark),
  ];
}

/// Round, with gradients and colorful shadows.
Look _soft(bool isDark) {
  final strong = isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9);
  final surface = isDark ? const Color(0xFF271F40) : const Color(0xFFFFFFFF);
  final tint = isDark ? const Color(0xFF3B3066) : const Color(0xFFEDE9FE);
  final line = isDark ? const Color(0xFF6D5BB0) : const Color(0xFFC4B5FD);
  const gradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFFDB2777)],
  );
  List<BoxShadow> glow(double size) => [
    BoxShadow(
      color: const Color(0x407C3AED),
      blurRadius: size * 2,
      offset: Offset(0, size * 0.75),
    ),
  ];
  return Look(
    'Soft',
    page: isDark ? const Color(0xFF17122A) : const Color(0xFFFAF8FF),
    text: isDark ? const Color(0xFFF0ECFF) : const Color(0xFF1E1633),
    theme: StyledThemeData(
      accentColor: strong,
      surfaceColor: surface,
      cornerRadius: 16,
      motion: const StyleMotion.spring(
        duration: Duration(milliseconds: 320),
        bounce: 0.3,
      ),
      button: Style(
        minHeight: 44,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        gradient: gradient,
        shape: const StadiumBorder(),
        shadows: glow(8),
        textStyle: const TextStyle(color: Color(0xFFFFFFFF)),
        hovered: Style(shadows: glow(14), offset: const Offset(0, -2)),
      ),
      secondaryButton: Style(
        color: tint,
        textStyle: TextStyle(color: strong),
      ),
      toggle: Style(
        shape: const StadiumBorder(),
        color: surface,
        side: BorderSide(color: line, width: 1.5),
        selected: Style(
          color: tint,
          side: BorderSide(color: strong, width: 1.5),
          textStyle: TextStyle(color: strong),
        ),
      ),
      switchTrack: Style(
        width: 52,
        height: 30,
        color: isDark ? line : const Color(0xFF9684CC),
      ),
      switchThumb: Style(width: 24, height: 24, shadows: glow(3)),
      slider: Style(height: 8, color: tint),
      sliderFill: const Style(gradient: gradient),
      sliderThumb: Style(
        width: 26,
        height: 26,
        color: surface,
        side: BorderSide(color: strong, width: 2.5),
        shadows: glow(4),
      ),
      segmentedButton: Style(
        padding: const EdgeInsets.all(4),
        color: tint,
        shape: const StadiumBorder(),
      ),
      segment: Style(
        shape: const StadiumBorder(),
        selected: Style(textStyle: TextStyle(color: strong)),
      ),
      segmentIndicator: Style(shape: const StadiumBorder(), shadows: glow(4)),
      tabIndicator: const Style(height: 4, gradient: gradient),
      navigationBar: Style(
        margin: const EdgeInsets.all(12),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
        shadows: glow(12),
      ),
      navigationItem: Style(
        selected: Style(textStyle: TextStyle(color: strong)),
      ),
      navigationIndicator: Style(color: tint),
      textField: Style(
        color: surface,
        side: BorderSide(color: line, width: 1.5),
      ),
      select: Style(
        color: surface,
        side: BorderSide(color: line, width: 1.5),
      ),
      menu: Style(side: BorderSide.none, shadows: glow(14)),
      popover: Style(side: BorderSide.none, shadows: glow(14)),
      dialog: Style(side: BorderSide.none, shadows: glow(20)),
      tooltip: Style(
        color: strong,
        shape: const StadiumBorder(),
        textStyle: TextStyle(color: isDark ? surface : const Color(0xFFFFFFFF)),
      ),
      toast: Style(shadows: glow(12)),
      accordionItem: Style(
        margin: const EdgeInsets.only(bottom: 8),
        color: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        side: BorderSide(color: line),
        selected: Style(
          color: tint,
          side: BorderSide(color: tint),
        ),
      ),
      progressBar: Style(height: 8, color: tint),
      progressFill: const Style(gradient: gradient),
    ),
  );
}

/// Strong lines and hard shadows, like a printed poster.
Look _print(bool isDark) {
  const black = Color(0xFF111111);
  const yellow = Color(0xFFFDE047), pink = Color(0xFFF9A8D4);
  const sky = Color(0xFF7DD3FC);
  final ink = isDark ? const Color(0xFFF5F5F4) : black;
  final paper = isDark ? const Color(0xFF35302D) : const Color(0xFFFFFFFF);
  final edge = BorderSide(color: ink, width: 2.5);
  final drop = [BoxShadow(color: ink, offset: const Offset(4, 4))];
  const onColor = TextStyle(color: black, fontWeight: FontWeight.w800);
  final card = Style(color: paper, side: edge, shadows: drop);
  final field = card.merge(
    Style(
      focused: Style(side: BorderSide(color: ink, width: 4.5)),
    ),
  );
  // It is pushed down onto its own shadow.
  const pushed = Style(offset: Offset(4, 4), scale: 1, shadows: []);
  return Look(
    'Print',
    page: isDark ? const Color(0xFF1F1B19) : const Color(0xFFFFF4E6),
    text: ink,
    theme: StyledThemeData(
      accentColor: yellow,
      surfaceColor: paper,
      cornerRadius: 0,
      motion: const StyleMotion.spring(duration: Duration(milliseconds: 140)),
      button: Style(
        minHeight: 44,
        side: edge,
        shadows: drop,
        textStyle: onColor,
        hovered: const Style(color: pink),
        pressed: pushed,
      ),
      secondaryButton: card.merge(
        Style(
          textStyle: TextStyle(color: ink),
          hovered: Style(
            color: Color.alphaBlend(ink.withValues(alpha: 0.12), paper),
          ),
          pressed: pushed,
        ),
      ),
      destructiveButton: Style(side: edge, shadows: drop, pressed: pushed),
      toggle: Style(
        color: paper,
        side: edge,
        selected: const Style(color: sky, textStyle: onColor),
      ),
      checkbox: Style(
        color: paper,
        side: edge,
        selected: const Style(color: pink),
      ),
      radio: Style(
        color: paper,
        side: edge,
        shape: const CircleBorder(),
        selected: const Style(color: yellow),
      ),
      switchTrack: Style(
        width: 50,
        height: 28,
        shape: const RoundedRectangleBorder(),
        color: paper,
        side: edge,
        padding: const EdgeInsets.all(6),
        selected: const Style(color: sky),
      ),
      switchThumb: Style(
        width: 16,
        height: 16,
        shape: const RoundedRectangleBorder(),
        color: ink,
        selected: const Style(color: black),
      ),
      slider: Style(
        height: 12,
        shape: const RoundedRectangleBorder(),
        color: paper,
        side: edge,
      ),
      sliderFill: Style(
        shape: const RoundedRectangleBorder(),
        color: pink,
        side: edge,
      ),
      sliderThumb: Style(
        width: 18,
        height: 28,
        shape: const RoundedRectangleBorder(),
        side: edge,
      ),
      segmentedButton: Style(
        padding: const EdgeInsets.all(2.5),
        color: paper,
        side: edge,
      ),
      segment: const Style(selected: Style(textStyle: onColor)),
      segmentIndicator: const Style(color: yellow, shadows: []),
      tabIndicator: Style(
        height: 8,
        shape: const RoundedRectangleBorder(),
        color: pink,
        side: BorderSide(color: ink, width: 2),
      ),
      navigationBar: Style(
        margin: const EdgeInsets.fromLTRB(12, 12, 16, 16),
        shape: const RoundedRectangleBorder(),
        side: edge,
        shadows: drop,
      ),
      navigationItem: const Style(selected: Style(textStyle: onColor)),
      navigationIndicator: const Style(color: yellow),
      textField: field,
      select: field,
      menu: card.merge(const Style(padding: EdgeInsets.all(2.5))),
      menuItem: const Style(
        hovered: Style(color: yellow, textStyle: onColor),
        focused: Style(color: yellow, textStyle: onColor),
      ),
      popover: card,
      tooltip: Style(color: sky, side: edge, textStyle: onColor),
      dialog: Style(
        side: edge,
        shadows: [BoxShadow(color: ink, offset: const Offset(8, 8))],
      ),
      sheet: Style(side: edge),
      toast: Style(color: pink, side: edge, shadows: drop, textStyle: onColor),
      accordionItem: card.merge(
        const Style(margin: EdgeInsets.only(right: 4, bottom: 14)),
      ),
      progressBar: Style(
        height: 16,
        shape: const RoundedRectangleBorder(),
        color: paper,
        side: edge,
      ),
      progressFill: Style(
        shape: const RoundedRectangleBorder(),
        color: sky,
        side: edge,
      ),
    ),
  );
}

/// Every part has a shape of its own, and they turn into one another.
Look _cut(bool isDark) {
  final teal = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
  final mint = isDark ? const Color(0xFF134E4A) : const Color(0xFFCCFBF1);
  final surface = isDark ? const Color(0xFF12302D) : const Color(0xFFFFFFFF);
  final line = BorderSide(color: teal, width: 1.5);
  BeveledRectangleBorder cut(double size) =>
      BeveledRectangleBorder(borderRadius: BorderRadius.circular(size));
  const flower = StarShapeBorder(
    corners: 8,
    insetFraction: 0.25,
    cornerRadius: 3,
    insetRadius: 2,
  );
  const hexagon = PolygonShapeBorder(sides: 6);
  return Look(
    'Cut',
    page: isDark ? const Color(0xFF0B1F1D) : const Color(0xFFF0FDFA),
    text: isDark ? const Color(0xFFE6FFFA) : const Color(0xFF10302D),
    theme: StyledThemeData(
      accentColor: teal,
      surfaceColor: surface,
      cornerRadius: 10,
      motion: const StyleMotion.spring(
        duration: Duration(milliseconds: 380),
        bounce: 0.35,
      ),
      button: Style(
        minHeight: 44,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: cut(10),
        hovered: const Style(
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(22),
              right: Radius.circular(22),
            ),
          ),
        ),
      ),
      secondaryButton: Style(color: mint),
      toggle: Style(
        color: surface,
        shape: cut(10),
        side: line,
        selected: Style(shape: cut(20)),
      ),
      checkbox: Style(
        width: 26,
        height: 26,
        shape: const PolygonShapeBorder(sides: 8),
        side: BorderSide(color: teal, width: 2),
        selected: const Style(shape: flower),
      ),
      checkboxMark: const Style(
        shape: StarShapeBorder(corners: 5, insetFraction: 0.45),
      ),
      radio: Style(
        width: 26,
        height: 26,
        shape: hexagon,
        side: BorderSide(color: teal, width: 2),
      ),
      radioMark: const Style(shape: hexagon),
      switchTrack: const Style(
        width: 56,
        height: 32,
        padding: EdgeInsets.all(3),
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(9)),
        ),
      ),
      switchThumb: const Style(
        width: 26,
        height: 26,
        shape: CircleBorder(),
        selected: Style(shape: flower, turns: 0.5),
      ),
      slider: Style(height: 8, color: mint, shape: cut(4)),
      sliderFill: Style(shape: cut(4)),
      sliderThumb: const Style(width: 30, height: 30, shape: flower),
      segmentedButton: Style(
        color: mint,
        shape: cut(10),
        padding: const EdgeInsets.all(3),
      ),
      segment: Style(shape: cut(8)),
      segmentIndicator: Style(color: teal, shape: cut(8), shadows: const []),
      tabIndicator: const Style(
        width: 20,
        height: 10,
        shape: TriangleShapeBorder(
          point1: Alignment.bottomLeft,
          point2: Alignment.bottomRight,
          point3: Alignment.topCenter,
        ),
      ),
      navigationBar: Style(
        margin: const EdgeInsets.all(12),
        shape: cut(16),
        side: line,
      ),
      navigationIndicator: Style(
        color: mint,
        shape: const TrapezoidShapeBorder(insetFraction: 0.12),
      ),
      textField: Style(color: surface, shape: cut(10), side: line),
      select: Style(color: surface, shape: cut(10), side: line),
      menu: Style(shape: cut(12), side: line),
      menuItem: Style(shape: cut(8)),
      popover: Style(shape: cut(12), side: line),
      tooltip: Style(shape: cut(6)),
      dialog: Style(shape: cut(28), side: line),
      sheet: const Style(
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      toast: Style(shape: cut(12)),
      accordionTitle: Style(
        shape: cut(10),
        selected: Style(color: mint),
      ),
      progressBar: Style(height: 10, color: mint, shape: cut(5)),
      progressFill: Style(shape: cut(5)),
    ),
  );
}

/// Drawn by hand: with a pen on paper, or with chalk on a blackboard.
Look _sketch(bool isDark) {
  final pen = isDark ? const Color(0xFFE8ECE9) : const Color(0xFF33363B);
  final blue = isDark ? const Color(0xFF8CC6FF) : const Color(0xFF1D4FBF);
  final red = isDark ? const Color(0xFFFFA9A0) : const Color(0xFFC0281C);
  final paper = isDark ? const Color(0xFF2B3A34) : const Color(0xFFFFFEFA);
  final line = BorderSide(color: pen, width: 1.7);
  final blueLine = BorderSide(color: blue, width: 1.7);
  final box = Style(color: paper, side: line, painter: const HandDrawn());
  const hatched = HandDrawn(isHatched: true);
  final blueText = TextStyle(color: blue);
  return Look(
    'Sketch',
    page: isDark ? const Color(0xFF22302B) : const Color(0xFFF6F4EE),
    text: pen,
    theme: StyledThemeData(
      accentColor: blue,
      surfaceColor: paper,
      cornerRadius: 3,
      motion: const StyleMotion.spring(duration: Duration(milliseconds: 260)),
      button: Style(
        minHeight: 44,
        color: blue.withValues(alpha: 0.25),
        side: blueLine,
        painter: hatched,
        textStyle: blueText,
      ),
      secondaryButton: box,
      destructiveButton: Style(
        color: red.withValues(alpha: 0.25),
        side: BorderSide(color: red, width: 1.7),
        painter: hatched,
        textStyle: TextStyle(color: red),
      ),
      toggle: box.merge(
        Style(
          selected: Style(
            color: blue.withValues(alpha: 0.25),
            side: blueLine,
            painter: hatched,
            textStyle: blueText,
          ),
        ),
      ),
      checkbox: box.merge(
        Style(
          selected: Style(color: paper, side: blueLine),
        ),
      ),
      // A check mark that draws itself.
      checkboxMark: Style(
        width: 24,
        height: 22,
        scale: 1,
        color: blue,
        painter: const DrawnCheck(),
      ),
      radio: box.merge(
        Style(
          selected: Style(color: paper, side: blueLine),
        ),
      ),
      radioMark: Style(width: 12, height: 12, color: blue),
      switchTrack: box.merge(
        Style(
          selected: Style(
            color: blue.withValues(alpha: 0.25),
            side: blueLine,
            painter: hatched,
          ),
        ),
      ),
      switchThumb: Style(
        color: pen,
        selected: Style(color: blue),
      ),
      slider: Style(
        height: 3,
        color: pen.withValues(alpha: 0),
        side: line,
        painter: const HandDrawn(),
      ),
      sliderFill: Style(
        height: 9,
        color: blue.withValues(alpha: 0.4),
        side: blueLine,
        painter: hatched,
      ),
      sliderThumb: Style(
        width: 22,
        height: 22,
        color: paper,
        side: blueLine,
        painter: const HandDrawn(),
      ),
      segmentedButton: box,
      segment: Style(selected: Style(textStyle: blueText)),
      segmentIndicator: Style(
        color: blue.withValues(alpha: 0.25),
        side: blueLine,
        shadows: const [],
        painter: hatched,
      ),
      tabIndicator: Style(
        height: 5,
        color: blue.withValues(alpha: 0),
        side: blueLine,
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
      navigationItem: Style(selected: Style(textStyle: blueText)),
      navigationIndicator: Style(
        color: blue.withValues(alpha: 0.25),
        painter: hatched,
      ),
      textField: box.merge(Style(focused: Style(side: blueLine))),
      select: box.merge(Style(focused: Style(side: blueLine))),
      menu: box,
      popover: box,
      dialog: box,
      sheet: box,
      toast: box.merge(Style(textStyle: TextStyle(color: pen))),
      tooltip: box.merge(Style(textStyle: TextStyle(color: pen))),
      accordionItem: box.merge(
        const Style(margin: EdgeInsets.only(bottom: 10)),
      ),
      progressBar: Style(
        height: 12,
        color: paper,
        side: line,
        painter: const HandDrawn(),
      ),
      progressFill: Style(
        color: blue.withValues(alpha: 0.4),
        side: blueLine,
        painter: hatched,
      ),
    ),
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
    canvas
      ..save()
      ..clipPath(box.path)
      ..drawPath(box.path, Paint()..color = color.withValues(alpha: 0.08));
    final pen = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..strokeWidth = 1.1;
    for (var x = gap / 2; x < width + height; x += gap) {
      canvas.drawLine(Offset(x, -1), Offset(x - height, height + 1), pen);
    }
    canvas.restore();
  }

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    final side = box.style.side;
    if (side == null || side.width == 0) return;
    // Something that has the focus gets a stronger line.
    final pen = side.toPaint()
      ..strokeWidth = side.width * (1 + box.focused)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in box.path.computeMetrics()) {
      Offset at(double distance) {
        final place = line.getTangentForOffset(distance % line.length)!;
        final (dx, dy) = (place.vector.dx, place.vector.dy);
        // Two waves that never fit together, so it looks like a hand that
        // isn't quite steady.
        final wave = 0.7 * sin(distance / 9 + 1) + 0.8 * sin(distance / 23);
        return place.position + Offset(-dy, dx) * wave;
      }

      // It goes a little further than to where it started.
      final end = line.length + min(10, line.length / 8);
      canvas.drawPath(
        Path()..addPolygon([
          for (var distance = 0.0; distance < end; distance += 3) at(distance),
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
