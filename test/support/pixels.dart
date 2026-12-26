import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What something looks like.
class Pixels {
  Pixels(this.data, this.width);

  /// Nothing, of this size.
  Pixels.empty(this.width, int height) : data = Uint8List(width * height * 4);

  final Uint8List data;
  final int width;

  int get height => data.length ~/ 4 ~/ width;

  /// Puts another [image] on top of this one.
  void draw(Pixels image, (int, int) corner) {
    final (left, top) = corner;
    for (var y = 0; y < image.height; y++) {
      final start = ((top + y) * width + left) * 4;
      data.setRange(
        start,
        start + image.width * 4,
        image.data,
        y * image.width * 4,
      );
    }
  }

  /// Fills a rectangle.
  void fill(Rect rect, Color color) {
    final argb = color.toARGB32();
    final pixel = [argb >> 16 & 0xFF, argb >> 8 & 0xFF, argb & 0xFF, 0xFF];
    final right = min(width, rect.right.round());
    final bottom = min(height, rect.bottom.round());
    for (var y = max(0, rect.top.round()); y < bottom; y++) {
      for (var x = max(0, rect.left.round()); x < right; x++) {
        final start = (y * width + x) * 4;
        data.setRange(start, start + 4, pixel);
      }
    }
  }
}

const _screen = ValueKey('picture');

/// What a picture shows.
Widget pictured(Widget app) => RepaintBoundary(key: _screen, child: app);

/// A picture of everything that is [pictured].
///
/// Each computer draws letters a little differently. So there is only a bar in
/// the color of the text for each line. It is a pixel larger on every side,
/// because letters have soft edges on a Mac, and hard ones on Linux.
Future<Pixels> picture(WidgetTester tester) async {
  final screen = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screen),
  );
  final data = await tester.runAsync(() async {
    final image = await screen.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  final pixels = Pixels(data!, screen.size.width.toInt());
  void cover(RenderObject object) {
    final (lines, color) = switch (object) {
      final RenderParagraph text => (
        text.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: text.text.toPlainText().length,
          ),
        ),
        text.text.style?.color,
      ),
      final RenderEditable text => (
        text.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: text.text!.toPlainText().length,
          ),
        ),
        text.text!.style?.color,
      ),
      _ => (const <TextBox>[], null),
    };
    final place = object.getTransformTo(screen);
    for (final line in lines) {
      final bar = MatrixUtils.transformRect(place, line.toRect()).inflate(1);
      pixels.fill(bar, color!);
    }
    object.visitChildrenForSemantics(cover);
  }

  cover(screen);
  return pixels;
}
