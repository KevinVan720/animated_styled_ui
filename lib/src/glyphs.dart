import 'dart:math' show pi;

import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph, RawGlyphs;

/// One of the icons that the components draw by themselves, such as an arrow or
/// a cross.
///
/// ```dart
/// StyledIconButton(
///   onPressed: search,
///   semanticLabel: 'Search',
///   icon: const StyledGlyph(RawGlyph.search),
/// )
/// ```
///
/// It has the size and the color of an [Icon] in the same place. A theme can
/// have other ones, for example from an icon font:
///
/// ```dart
/// const StyledThemeData(
///   glyphs: RawGlyphs.icons({RawGlyph.search: Icons.search}),
/// )
/// ```
class StyledGlyph extends StatelessWidget {
  /// Creates the icon for a [role].
  const StyledGlyph(
    this.role, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  /// The role of an icon for a picture that isn't there, such as in a
  /// `StyledMedia`.
  static const picture = RawGlyph('picture');

  /// The role of an icon for a file, such as in a `StyledFileUpload`.
  static const file = RawGlyph('file');

  /// The role of an icon for a copy, such as in a `StyledCodeBlock`.
  static const copy = RawGlyph('copy');

  /// What it stands for.
  final RawGlyph role;

  /// How large it is, if not like the icons around it.
  final double? size;

  /// Its color, if not that of the texts around it.
  final Color? color;

  /// What a screen reader says for it. Without this, it says nothing.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.merge(
      data: IconThemeData(size: size, color: color),
      child: BaseLook.of(context).glyphs.build(context, role),
    );
    return semanticLabel == null
        ? icon
        : Semantics(label: semanticLabel, image: true, child: icon);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<RawGlyph>('role', role));
  }
}

/// What the button of a chart stands for that shows its numbers as a table.
const tableGlyph = RawGlyph('table');

/// The icons without any theme: thin lines with round ends.
const drawnGlyphs = RawGlyphs({
  RawGlyph.back: _back,
  RawGlyph.forward: _forward,
  RawGlyph.close: _close,
  RawGlyph.menu: _menu,
  RawGlyph.more: _more,
  RawGlyph.expand: _expand,
  RawGlyph.collapse: _collapse,
  RawGlyph.dropdown: _expand,
  RawGlyph.chevronStart: _chevronStart,
  RawGlyph.chevronEnd: _chevronEnd,
  RawGlyph.check: _check,
  RawGlyph.indeterminate: _remove,
  RawGlyph.search: _search,
  RawGlyph.clear: _clear,
  RawGlyph.calendar: _calendar,
  RawGlyph.clock: _clock,
  RawGlyph.reveal: _reveal,
  RawGlyph.conceal: _conceal,
  RawGlyph.sortAscending: _sortAscending,
  RawGlyph.sortDescending: _sortDescending,
  RawGlyph.sortable: _sortable,
  RawGlyph.dragHandle: _dragHandle,
  RawGlyph.add: _add,
  RawGlyph.remove: _remove,
  RawGlyph.upload: _upload,
  RawGlyph.busy: _busy,
  RawGlyph.info: _info,
  RawGlyph.success: _success,
  RawGlyph.warning: _warning,
  RawGlyph.error: _error,
  StyledGlyph.picture: _picture,
  StyledGlyph.file: _file,
  StyledGlyph.copy: _copy,
  tableGlyph: _table,
});

// All of them are 24 by 24. Each line is a list of points: x, y, x, y ...

Widget _back(BuildContext context) => const _Drawing(
  lines: [
    [19, 12, 5, 12],
    [11, 6, 5, 12, 11, 18],
  ],
);

Widget _forward(BuildContext context) => const _Drawing(
  lines: [
    [5, 12, 19, 12],
    [13, 6, 19, 12, 13, 18],
  ],
);

Widget _close(BuildContext context) => const _Drawing(
  lines: [
    [6, 6, 18, 18],
    [18, 6, 6, 18],
  ],
);

Widget _menu(BuildContext context) => const _Drawing(
  lines: [
    [4, 7, 20, 7],
    [4, 12, 20, 12],
    [4, 17, 20, 17],
  ],
);

Widget _more(BuildContext context) =>
    const _Drawing(dots: [5, 12, 12, 12, 19, 12]);

Widget _expand(BuildContext context) => const _Drawing(
  lines: [
    [6, 9, 12, 15, 18, 9],
  ],
);

Widget _collapse(BuildContext context) => const _Drawing(
  lines: [
    [6, 15, 12, 9, 18, 15],
  ],
);

Widget _chevronStart(BuildContext context) => const _Drawing(
  lines: [
    [15, 6, 9, 12, 15, 18],
  ],
);

Widget _chevronEnd(BuildContext context) => const _Drawing(
  lines: [
    [9, 6, 15, 12, 9, 18],
  ],
);

Widget _check(BuildContext context) => const _Drawing(
  lines: [
    [5, 12.5, 10, 17.5, 19, 7],
  ],
);

Widget _search(BuildContext context) => const _Drawing(
  rings: [10.5, 10.5, 6.5],
  lines: [
    [15.4, 15.4, 20, 20],
  ],
);

Widget _clear(BuildContext context) => const _Drawing(
  rings: [12, 12, 9],
  lines: [
    [9, 9, 15, 15],
    [15, 9, 9, 15],
  ],
);

Widget _calendar(BuildContext context) => const _Drawing(
  lines: [
    [4, 5.5, 20, 5.5, 20, 20, 4, 20, 4, 5.5],
    [4, 10.5, 20, 10.5],
    [8.5, 3, 8.5, 7],
    [15.5, 3, 15.5, 7],
  ],
);

Widget _clock(BuildContext context) => const _Drawing(
  rings: [12, 12, 9],
  lines: [
    [12, 7, 12, 12, 15.5, 14],
  ],
);

Widget _reveal(BuildContext context) =>
    const _Drawing(hasEye: true, rings: [12, 12, 3]);

Widget _conceal(BuildContext context) => const _Drawing(
  hasEye: true,
  lines: [
    [4, 4, 20, 20],
  ],
);

Widget _sortAscending(BuildContext context) => const _Drawing(
  lines: [
    [12, 19, 12, 5],
    [6, 11, 12, 5, 18, 11],
  ],
);

Widget _sortDescending(BuildContext context) => const _Drawing(
  lines: [
    [12, 5, 12, 19],
    [6, 13, 12, 19, 18, 13],
  ],
);

Widget _sortable(BuildContext context) => const _Drawing(
  lines: [
    [8, 9, 12, 5, 16, 9],
    [8, 15, 12, 19, 16, 15],
  ],
);

Widget _dragHandle(BuildContext context) =>
    const _Drawing(dots: [9, 6, 15, 6, 9, 12, 15, 12, 9, 18, 15, 18]);

Widget _add(BuildContext context) => const _Drawing(
  lines: [
    [12, 5, 12, 19],
    [5, 12, 19, 12],
  ],
);

Widget _remove(BuildContext context) => const _Drawing(
  lines: [
    [5, 12, 19, 12],
  ],
);

Widget _upload(BuildContext context) => const _Drawing(
  lines: [
    [12, 16, 12, 4],
    [7, 9, 12, 4, 17, 9],
    [4, 16, 4, 20, 20, 20, 20, 16],
  ],
);

Widget _busy(BuildContext context) =>
    const _Drawing(rings: [12, 12, 8], ringFraction: 0.75);

Widget _info(BuildContext context) => const _Drawing(
  rings: [12, 12, 9],
  dots: [12, 7.8],
  lines: [
    [12, 11.5, 12, 16.5],
  ],
);

Widget _success(BuildContext context) => const _Drawing(
  rings: [12, 12, 9],
  lines: [
    [8, 12.3, 11, 15.3, 16, 9.5],
  ],
);

Widget _warning(BuildContext context) => const _Drawing(
  dots: [12, 16.8],
  lines: [
    [12, 4, 21, 19.8, 3, 19.8, 12, 4],
    [12, 9.8, 12, 13.4],
  ],
);

Widget _error(BuildContext context) => const _Drawing(
  rings: [12, 12, 9],
  dots: [12, 16.2],
  lines: [
    [12, 7.3, 12, 12.6],
  ],
);

Widget _picture(BuildContext context) => const _Drawing(
  dots: [15.5, 9.3],
  lines: [
    [3, 5, 21, 5, 21, 19, 3, 19, 3, 5],
    [3, 17, 8.5, 11.5, 13, 16, 15.5, 13.5, 21, 18],
  ],
);

Widget _file(BuildContext context) => const _Drawing(
  lines: [
    [5, 3, 14, 3, 19, 8, 19, 21, 5, 21, 5, 3],
    [13.5, 3.5, 13.5, 8.5, 18.5, 8.5],
  ],
);

Widget _copy(BuildContext context) => const _Drawing(
  lines: [
    [9, 7, 19, 7, 19, 21, 9, 21, 9, 7],
    [5, 17, 5, 3, 15, 3],
  ],
);

Widget _table(BuildContext context) => const _Drawing(
  lines: [
    [4, 5, 20, 5, 20, 19, 4, 19, 4, 5],
    [4, 10, 20, 10],
    [10, 5, 10, 19],
  ],
);

class _Drawing extends StatelessWidget {
  const _Drawing({
    this.lines = const [],
    this.dots = const [],
    this.rings = const [],
    this.ringFraction = 1,
    this.hasEye = false,
  });

  final List<List<double>> lines;

  /// The middle of each dot.
  final List<double> dots;

  /// The middle and the radius of each circle, and how much of it there is.
  final List<double> rings;
  final double ringFraction;

  /// Whether there is the outline of an eye.
  final bool hasEye;

  @override
  Widget build(BuildContext context) {
    final icons = IconTheme.of(context);
    var size = icons.size ?? 24;
    if (icons.applyTextScaling ?? false) {
      size = MediaQuery.textScalerOf(context).scale(size);
    }
    final color = icons.color ?? const Color(0xFF000000);
    return CustomPaint(
      size: Size.square(size),
      painter: _Pen(
        this,
        color.withValues(alpha: color.a * (icons.opacity ?? 1)),
      ),
    );
  }
}

class _Pen extends CustomPainter {
  const _Pen(this.drawing, this.color);

  final _Drawing drawing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.shortestSide / 24);
    final _Drawing(:lines, :dots, :rings, :ringFraction) = drawing;
    final all = Path();
    for (final line in lines) {
      final isClosed =
          line.length > 4 &&
          line[0] == line[line.length - 2] &&
          line[1] == line.last;
      all.addPolygon([
        for (var i = 0; i < line.length - (isClosed ? 2 : 0); i += 2)
          Offset(line[i], line[i + 1]),
      ], isClosed);
    }
    for (var i = 0; i < rings.length; i += 3) {
      final ring = Rect.fromCircle(
        center: Offset(rings[i], rings[i + 1]),
        radius: rings[i + 2],
      );
      // An arc of a whole circle would be nothing.
      ringFraction < 1
          ? all.addArc(ring, -pi / 2, 2 * pi * ringFraction)
          : all.addOval(ring);
    }
    if (drawing.hasEye) {
      all
        ..moveTo(2, 12)
        ..cubicTo(5, 6.7, 8.5, 5, 12, 5)
        ..cubicTo(15.5, 5, 19, 6.7, 22, 12)
        ..cubicTo(19, 17.3, 15.5, 19, 12, 19)
        ..cubicTo(8.5, 19, 5, 17.3, 2, 12)
        ..close();
    }
    canvas.drawPath(
      all,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < dots.length; i += 2) {
      canvas.drawCircle(
        Offset(dots[i], dots[i + 1]),
        1.6,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Pen oldDelegate) =>
      color != oldDelegate.color || drawing != oldDelegate.drawing;
}
