import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A picture of a place. It is drawn in code, so this app needs no photos.
class Landscape extends ImageProvider<Landscape> {
  const Landscape(this.draw);

  /// Draws it with the size [size].
  final void Function(Canvas canvas) draw;

  static const size = Size(1500, 1000);

  @override
  Future<Landscape> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(Landscape key, ImageDecoderCallback decode) {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder)..clipRect(Offset.zero & size));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.width.round(), size.height.round());
    picture.dispose();
    return OneFrameImageStreamCompleter(
      SynchronousFuture(ImageInfo(image: image)),
    );
  }

  @override
  bool operator ==(Object other) => other is Landscape && other.draw == draw;

  @override
  int get hashCode => draw.hashCode;
}

/// Dunes in the evening.
void dunes(Canvas canvas) {
  _sky(canvas, const [0xFF7C2D5C, 0xFFE8604C, 0xFFFDBA5B, 0xFFFFE8A3]);
  _glow(canvas, const Offset(930, 560), 420, 0xFFFFF3C4);
  _dot(canvas, const Offset(930, 560), 120, 0xFFFFF8E1);
  _hills(canvas, 640, 46, 900, 0.4, const [0xFFD9824A, 0xFFC96B3C]);
  // Each of them has a side in the light and one in the shade.
  for (final (left, top, right, light, shade) in const [
    (-260.0, 610.0, 1010.0, 0xFFF2A65A, 0xFFB4532F),
    (560.0, 690.0, 1900.0, 0xFFE8924A, 0xFF9C4327),
    (-420.0, 800.0, 1300.0, 0xFFD97B3D, 0xFF7F331F),
  ]) {
    final peak = Offset(left + (right - left) * 0.52, top);
    final light1 = Path()
      ..moveTo(left, 1040)
      ..cubicTo(left + 260, 900, peak.dx - 300, top + 20, peak.dx, peak.dy)
      ..cubicTo(peak.dx + 230, top + 30, right - 330, 930, right, 1040);
    canvas.drawPath(light1, _shaded(top, 1000, light, light, 0.86));
    final edge = Path()
      ..moveTo(peak.dx, peak.dy)
      ..cubicTo(peak.dx + 230, top + 30, right - 330, 930, right, 1040)
      ..lineTo(peak.dx - 210, 1040)
      ..cubicTo(peak.dx + 40, 900, peak.dx - 150, top + 130, peak.dx, peak.dy);
    canvas.drawPath(edge, _shaded(top, 1000, shade, shade, 0.8));
  }
}

/// A mountain behind a lake, early in the morning.
void mountain(Canvas canvas) {
  _sky(canvas, const [0xFF9DB7E8, 0xFFE9C9DD, 0xFFFBE3D3]);
  _dot(canvas, const Offset(470, 330), 150, 0xFFF26B5E);
  Path slopes(double top, double wide) => Path()
    ..moveTo(800 - wide, 700)
    ..cubicTo(800 - wide * 0.42, 610, 800 - 150, top + 120, 800 - 62, top)
    ..quadraticBezierTo(800, top - 16, 800 + 62, top)
    ..cubicTo(800 + 150, top + 120, 800 + wide * 0.42, 610, 800 + wide, 700)
    ..close();
  canvas
    ..drawPath(slopes(230, 760), _shaded(230, 700, 0xFF5B6FA8, 0xFF8FA1CF))
    ..save()
    ..clipPath(slopes(230, 760));
  // The snow ends in long teeth.
  final snow = Path()..moveTo(400, 200);
  for (final (x, y) in const [
    (520.0, 470.0), (590.0, 400.0), (640.0, 480.0), (700.0, 395.0), //
    (752.0, 500.0), (800.0, 405.0), (850.0, 510.0), (905.0, 400.0),
    (965.0, 475.0), (1015.0, 405.0), (1090.0, 480.0), (1200.0, 200.0),
  ]) {
    snow.lineTo(x, y);
  }
  canvas
    ..drawPath(snow, Paint()..color = const Color(0xFFFFFFFF))
    ..restore();
  _hills(canvas, 676, 16, 420, 0.2, const [0xFF3C5A66, 0xFF2E4852]);
  // The lake, with the sun in it.
  const lake = Rect.fromLTRB(0, 730, 1500, 1000);
  canvas.drawRect(lake, _shaded(730, 1000, 0xFFDCC5DA, 0xFF7F9CCB));
  final random = Random(3);
  for (var i = 0; i < 26; i++) {
    final y = 748 + i * 10.0;
    final x = 470 + (random.nextDouble() - 0.5) * (60 + i * 4);
    _line(canvas, x, y, 190 - i * 5, 0xCCF6A08F);
    _line(canvas, random.nextDouble() * 1500, y, 120, 0x40FFFFFF);
  }
}

/// A cabin below the northern lights.
void lights(Canvas canvas) {
  _sky(canvas, const [0xFF0B1035, 0xFF15275C, 0xFF24538A]);
  final random = Random(11);
  for (var i = 0; i < 130; i++) {
    final at = Offset(random.nextDouble() * 1500, random.nextDouble() * 560);
    _dot(canvas, at, 1 + random.nextDouble() * 2.4, 0xD9FFFFFF);
  }
  for (final (y, color, height, phase) in const [
    (330.0, 0xFF34D399, 300.0, 0.0),
    (250.0, 0xFF22D3EE, 230.0, 1.7),
    (400.0, 0xFFA78BFA, 210.0, 3.1),
  ]) {
    double edge(double x) =>
        y + 70 * sin(x / 210 + phase) + 34 * sin(x / 90 + phase * 2);
    for (var x = 0.0; x < 1500; x += 10) {
      final low = edge(x), high = low - height * (0.7 + 0.3 * sin(x / 60));
      final box = Rect.fromLTRB(x, high, x + 11, low);
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Color(color).withValues(alpha: 0),
              Color(color).withValues(alpha: 0.55),
              Color(color).withValues(alpha: 0),
            ],
            stops: const [0, 0.14, 1],
          ).createShader(box),
      );
    }
  }
  for (final (x, top, wide) in const [
    (180.0, 470.0, 420.0),
    (1290.0, 420.0, 470.0),
    (760.0, 560.0, 380.0),
  ]) {
    final rock = Path()
      ..moveTo(x - wide, 760)
      ..lineTo(x - wide * 0.45, top + 130)
      ..lineTo(x - wide * 0.3, top + 150)
      ..lineTo(x, top)
      ..lineTo(x + wide * 0.28, top + 120)
      ..lineTo(x + wide * 0.42, top + 105)
      ..lineTo(x + wide, 760)
      ..close();
    canvas
      ..drawPath(rock, _shaded(top, 760, 0xFF33467E, 0xFF101B42))
      ..save()
      ..clipPath(rock)
      ..drawPath(
        Path()
          ..moveTo(x, top - 10)
          ..lineTo(x - wide * 0.3, top + 150)
          ..lineTo(x - wide * 0.12, top + 104)
          ..lineTo(x - 20, top + 150)
          ..lineTo(x + wide * 0.1, top + 92)
          ..lineTo(x + wide * 0.28, top + 126)
          ..close(),
        Paint()..color = const Color(0xFFD7E3FA),
      )
      ..restore();
  }
  canvas.drawRect(
    const Rect.fromLTRB(0, 755, 1500, 1000),
    _shaded(755, 1000, 0xFF1F5B7A, 0xFF0A1437),
  );
  for (var i = 0; i < 22; i++) {
    final x = random.nextDouble() * 1500, y = 770 + i * 10.0;
    _line(canvas, x, y, 170, i.isEven ? 0x4034D399 : 0x30A5F3FC);
  }
  // Somebody is at home.
  final wall = Paint()..color = const Color(0xFFB91C1C);
  canvas
    ..drawOval(
      const Rect.fromLTRB(380, 790, 900, 880),
      Paint()..color = const Color(0xFF0B132E),
    )
    ..drawRect(const Rect.fromLTRB(540, 710, 720, 815), wall)
    ..drawPath(
      Path()..addPolygon(const [
        Offset(518, 716),
        Offset(630, 632),
        Offset(742, 716),
      ], true),
      Paint()..color = const Color(0xFFE2E8F0),
    );
  _glow(canvas, const Offset(630, 762), 120, 0x99FDE68A);
  canvas.drawRect(
    const Rect.fromLTRB(604, 738, 656, 790),
    Paint()..color = const Color(0xFFFEF08A),
  );
}

/// A lighthouse at the sea.
void lighthouse(Canvas canvas) {
  _sky(canvas, const [0xFF38A3DB, 0xFF9BD8F0, 0xFFE8F8FB]);
  for (final (x, y, large) in const [
    (260.0, 220.0, 1.0),
    (640.0, 140.0, 0.7),
    (900.0, 300.0, 0.55),
  ]) {
    for (final (dx, dy, r) in const [
      (-110.0, 10.0, 44.0), (-46.0, -18.0, 62.0), (36.0, -30.0, 72.0), //
      (112.0, 6.0, 48.0),
    ]) {
      final at = Offset(x + dx * large, y + dy * large);
      _dot(canvas, at, r * large, 0xF2FFFFFF);
    }
    canvas.drawRRect(
      RRect.fromLTRBR(
        x - 160 * large,
        y,
        x + 165 * large,
        y + 54 * large,
        const Radius.circular(40),
      ),
      Paint()..color = const Color(0xF2FFFFFF),
    );
  }
  canvas.drawRect(
    const Rect.fromLTRB(0, 610, 1500, 1000),
    _shaded(610, 1000, 0xFF2C9BC0, 0xFF0B4A74),
  );
  final random = Random(5);
  for (var i = 0; i < 46; i++) {
    final y = 630 + i * 8.0;
    _line(canvas, random.nextDouble() * 1500, y, 60 + i * 2, 0x59FFFFFF);
  }
  // A boat on its way.
  canvas
    ..drawPath(
      Path()..addPolygon(const [
        Offset(330, 470),
        Offset(330, 640),
        Offset(220, 640),
      ], true),
      Paint()..color = const Color(0xFFFFFFFF),
    )
    ..drawPath(
      Path()..addPolygon(const [
        Offset(344, 500),
        Offset(344, 640),
        Offset(420, 640),
      ], true),
      Paint()..color = const Color(0xFFFECACA),
    )
    ..drawPath(
      Path()
        ..moveTo(200, 652)
        ..lineTo(440, 652)
        ..quadraticBezierTo(410, 700, 360, 700)
        ..lineTo(262, 700)
        ..quadraticBezierTo(218, 700, 200, 652),
      Paint()..color = const Color(0xFF7C2D12),
    );
  // The rock, with the tower on it.
  canvas.translate(-210, 0);
  canvas.drawPath(
    Path()
      ..moveTo(820, 1000)
      ..cubicTo(850, 860, 900, 800, 960, 760)
      ..cubicTo(1010, 700, 1080, 690, 1130, 680)
      ..lineTo(1320, 672)
      ..cubicTo(1400, 680, 1450, 720, 1510, 750)
      ..cubicTo(1580, 800, 1640, 830, 1710, 840)
      ..lineTo(1710, 1000)
      ..close(),
    _shaded(670, 1000, 0xFF6B8E4E, 0xFF334155),
  );
  final tower = Path()
    ..addPolygon(const [
      Offset(1172, 300),
      Offset(1268, 300),
      Offset(1300, 690),
      Offset(1140, 690),
    ], true);
  canvas
    ..drawPath(tower, Paint()..color = const Color(0xFFFDFDFD))
    ..save()
    ..clipPath(tower);
  for (var y = 330.0; y < 690; y += 130) {
    canvas.drawRect(
      Rect.fromLTWH(1100, y, 240, 65),
      Paint()..color = const Color(0xFFDC2626),
    );
  }
  canvas
    ..drawRect(
      const Rect.fromLTRB(1220, 280, 1340, 700),
      Paint()..color = const Color(0x1F0F172A),
    )
    ..restore();
  _glow(canvas, const Offset(1220, 256), 150, 0xB3FEF9C3);
  canvas
    ..drawRect(
      const Rect.fromLTRB(1150, 292, 1290, 308),
      Paint()..color = const Color(0xFF1E293B),
    )
    ..drawRect(
      const Rect.fromLTRB(1184, 220, 1256, 292),
      Paint()..color = const Color(0xFFFEF08A),
    )
    ..drawPath(
      Path()..addPolygon(const [
        Offset(1166, 224),
        Offset(1220, 160),
        Offset(1274, 224),
      ], true),
      Paint()..color = const Color(0xFFB91C1C),
    );
}

/// Hills with a farm, on a warm morning.
void farm(Canvas canvas) {
  _sky(canvas, const [0xFFFDC98B, 0xFFFEE2AE, 0xFFFFF6DC]);
  _glow(canvas, const Offset(330, 330), 330, 0xFFFFFBEB);
  _dot(canvas, const Offset(330, 330), 74, 0xFFFFFFFF);
  _hills(canvas, 470, 44, 760, 0.9, const [0xFFB8C99A, 0xFFA3B98A]);
  _hills(canvas, 560, 62, 940, 2.6, const [0xFF93AF6B, 0xFF7E9C58]);
  // The house is on the second hill.
  canvas
    ..drawRect(
      const Rect.fromLTRB(930, 470, 1090, 580),
      Paint()..color = const Color(0xFFF5DFC0),
    )
    ..drawRect(
      const Rect.fromLTRB(1090, 505, 1190, 585),
      Paint()..color = const Color(0xFFE7C79E),
    )
    ..drawPath(
      Path()..addPolygon(const [
        Offset(912, 474),
        Offset(1010, 414),
        Offset(1108, 474),
      ], true),
      Paint()..color = const Color(0xFFC2613A),
    )
    ..drawPath(
      Path()..addPolygon(const [
        Offset(1084, 508),
        Offset(1108, 470),
        Offset(1190, 470),
        Offset(1208, 508),
      ], true),
      Paint()..color = const Color(0xFFA94E2E),
    );
  for (final x in const [958.0, 1032.0]) {
    canvas.drawRect(
      Rect.fromLTWH(x, 502, 26, 40),
      Paint()..color = const Color(0xFF7C4A32),
    );
  }
  void cypress(double x, double foot, double high) => canvas.drawPath(
    Path()
      ..moveTo(x, foot - high)
      ..quadraticBezierTo(x + high * 0.17, foot - high * 0.3, x, foot)
      ..quadraticBezierTo(x - high * 0.17, foot - high * 0.3, x, foot - high),
    _shaded(foot - high, foot, 0xFF3F6212, 0xFF1F3D13),
  );
  for (final (x, foot, high) in const [
    (838.0, 588.0, 190.0), (880.0, 586.0, 150.0), (1232.0, 600.0, 200.0), //
    (1290.0, 612.0, 170.0), (1346.0, 624.0, 150.0),
  ]) {
    cypress(x, foot, high);
  }
  _hills(canvas, 690, 70, 820, 4.4, const [0xFFD9B65A, 0xFFC19A3F]);
  // The rows of a field go to one point.
  canvas
    ..save()
    ..clipRect(const Rect.fromLTRB(0, 800, 1500, 1000));
  for (var x = -500.0; x < 1800; x += 130) {
    canvas.drawLine(
      Offset(620 + (x - 620) * 0.16, 800),
      Offset(x, 1000),
      Paint()
        ..color = const Color(0x33713F12)
        ..strokeWidth = 14,
    );
  }
  canvas.restore();
  cypress(170, 900, 330);
  cypress(260, 930, 270);
}

/// Balloons above strange rocks.
void balloons(Canvas canvas) {
  _sky(canvas, const [0xFF6D83C9, 0xFFE3A5B8, 0xFFFCD9B0]);
  _hills(canvas, 720, 24, 600, 1.2, const [0xFFCB8F86, 0xFFB67A74]);
  for (final (x, top, wide, light, dark) in const [
    (150.0, 640.0, 130.0, 0xFFE2AF8F, 0xFFA86D5B),
    (330.0, 700.0, 110.0, 0xFFD9A183, 0xFF9B6152),
    (620.0, 740.0, 150.0, 0xFFE2AF8F, 0xFFA86D5B),
    (1130.0, 690.0, 140.0, 0xFFD9A183, 0xFF9B6152),
    (1350.0, 620.0, 170.0, 0xFFE2AF8F, 0xFFA86D5B),
  ]) {
    canvas.drawPath(
      Path()
        ..moveTo(x - wide, 1000)
        ..cubicTo(x - wide * 0.7, 860, x - wide * 0.34, top + 60, x, top)
        ..cubicTo(
          x + wide * 0.34,
          top + 60,
          x + wide * 0.7,
          860,
          x + wide,
          1000,
        ),
      _shaded(top, 1000, light, dark),
    );
  }
  _hills(canvas, 900, 26, 700, 3, const [0xFF94584C, 0xFF6E3D38]);
  for (final (x, y, r, a, b) in const [
    (780.0, 330.0, 190.0, 0xFFDC2626, 0xFFFDE68A),
    (290.0, 300.0, 112.0, 0xFF0F766E, 0xFFF0FDFA),
    (1230.0, 260.0, 126.0, 0xFF6D28D9, 0xFFFBCFE8),
    (520.0, 600.0, 62.0, 0xFFEA580C, 0xFFFFEDD5),
    (1060.0, 560.0, 54.0, 0xFF1D4ED8, 0xFFDBEAFE),
  ]) {
    final skin = Path()
      ..moveTo(x - r * 0.24, y + r * 1.34)
      ..cubicTo(x - r * 0.5, y + r * 0.9, x - r, y + r * 0.5, x - r, y)
      ..arcToPoint(Offset(x + r, y), radius: Radius.circular(r))
      ..cubicTo(
        x + r,
        y + r * 0.5,
        x + r * 0.5,
        y + r * 0.9,
        x + r * 0.24,
        y + r * 1.34,
      )
      ..close();
    canvas
      ..drawPath(skin, Paint()..color = Color(a))
      ..save()
      ..clipPath(skin);
    // The stripes get smaller to the sides, so it looks round.
    for (final (at, wide) in const [(-0.82, 0.2), (-0.36, 0.3), (0.0, 0.0)]) {
      if (wide == 0) continue;
      for (final side in const [-1, 1]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x + side * at * r, y + r * 0.1),
            width: wide * r,
            height: r * 3,
          ),
          Paint()..color = Color(b),
        );
      }
    }
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(x + r * 0.62, y + r * 0.2),
          width: r * 1.5,
          height: r * 3.2,
        ),
        Paint()..color = const Color(0x1F0F172A),
      )
      ..restore();
    final rope = Paint()
      ..color = const Color(0xFF57342A)
      ..strokeWidth = max(2, r * 0.025);
    for (final side in const [-1, 1]) {
      canvas.drawLine(
        Offset(x + side * r * 0.2, y + r * 1.34),
        Offset(x + side * r * 0.14, y + r * 1.62),
        rope,
      );
    }
    canvas.drawRRect(
      RRect.fromLTRBR(
        x - r * 0.17,
        y + r * 1.6,
        x + r * 0.17,
        y + r * 1.86,
        Radius.circular(r * 0.05),
      ),
      Paint()..color = const Color(0xFF8B5A3C),
    );
  }
}

/// The sky, from the top to the bottom.
void _sky(Canvas canvas, List<int> colors) {
  const box = Rect.fromLTRB(0, 0, 1500, 760);
  canvas.drawRect(
    Offset.zero & Landscape.size,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [for (final color in colors) Color(color)],
      ).createShader(box),
  );
}

/// A line of hills that go up and down by [swing] around [y].
void _hills(
  Canvas canvas,
  double y,
  double swing,
  double length,
  double phase,
  List<int> colors,
) {
  final hills = Path()..moveTo(0, 1000);
  for (var x = 0.0; x <= 1500; x += 10) {
    final at = x / length * 2 * pi + phase;
    hills.lineTo(x, y + swing * (sin(at) + 0.4 * sin(at * 2.3 + phase)));
  }
  canvas.drawPath(
    hills..lineTo(1500, 1000),
    _shaded(y - swing, 1000, colors.first, colors.last),
  );
}

/// Something that shines. It gets paler to its edge.
void _glow(Canvas canvas, Offset center, double radius, int color) {
  final box = Rect.fromCircle(center: center, radius: radius);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [Color(color), Color(color).withValues(alpha: 0)],
      ).createShader(box),
  );
}

void _dot(Canvas canvas, Offset center, double radius, int color) =>
    canvas.drawCircle(center, radius, Paint()..color = Color(color));

/// Light on the water.
void _line(Canvas canvas, double x, double y, double length, int color) =>
    canvas.drawLine(
      Offset(x - length / 2, y),
      Offset(x + length / 2, y),
      Paint()
        ..color = Color(color)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

/// A color at the top that turns into another one at the bottom, which is
/// [dimmed] as well.
Paint _shaded(
  double top,
  double bottom,
  int first,
  int last, [
  double dimmed = 1,
]) => Paint()
  ..shader = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(first),
      Color.lerp(const Color(0xFF000000), Color(last), dimmed)!,
    ],
  ).createShader(Rect.fromLTRB(0, top, 1500, bottom));
