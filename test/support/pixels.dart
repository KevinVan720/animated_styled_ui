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

  /// The color of one pixel.
  Color at(Offset place) {
    final start = (place.dy.floor() * width + place.dx.floor()) * 4;
    return Color.fromARGB(0xFF, data[start], data[start + 1], data[start + 2]);
  }

  /// Where all pixels are that have a color like that. Null if there are none.
  Rect? placeOf(bool Function(Color color) isLike) {
    Rect? place;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final corner = Offset(x.toDouble(), y.toDouble());
        if (!isLike(at(corner))) continue;
        final pixel = corner & const Size.square(1);
        place = place?.expandToInclude(pixel) ?? pixel;
      }
    }
    return place;
  }

  /// What is in a part of it.
  Pixels cut(Rect area) {
    final part = Pixels.empty(area.width.ceil(), area.height.ceil());
    for (var y = 0; y < part.height; y++) {
      final start = ((area.top.floor() + y) * width + area.left.floor()) * 4;
      part.data.setRange(
        y * part.width * 4,
        (y + 1) * part.width * 4,
        data,
        start,
      );
    }
    return part;
  }

  /// How many pixels are different in the [other] picture. A shade that nobody
  /// can see doesn't count.
  int differencesTo(Pixels other) {
    if (other.data.length != data.length) return max(width * height, 1);
    var count = 0;
    for (var i = 0; i < data.length; i += 4) {
      if ([i, i + 1, i + 2].any((i) => (data[i] - other.data[i]).abs() > 3)) {
        count++;
      }
    }
    return count;
  }

  /// How much there is to see of a change to the [other] picture. One pixel that
  /// goes from black to white is 1. A shade that nobody can see doesn't count.
  double changeTo(Pixels other) {
    var sum = 0;
    for (var i = 0; i < data.length; i += 4) {
      final change = [
        for (var color = i; color < i + 3; color++)
          (data[color] - other.data[color]).abs(),
      ].reduce(max);
      if (change > 3) sum += change;
    }
    return sum / 255;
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

RenderRepaintBoundary _pictured(WidgetTester tester) =>
    tester.renderObject<RenderRepaintBoundary>(find.byKey(_screen));

/// A picture of everything that is [pictured], to compare it with another one
/// from the same test.
Future<Pixels> exactPicture(WidgetTester tester) async {
  final screen = _pictured(tester);
  final data = await tester.runAsync(() async {
    final image = await screen.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return Pixels(data!, screen.size.width.toInt());
}

/// A picture of everything that is [pictured], to compare it with one from
/// another computer.
///
/// Each computer draws letters a little differently: they have soft edges on a
/// Mac, and hard ones on Linux. So there is only a bar for each line of text,
/// and for each icon. It has the color of the first letter, which is a block in
/// tests.
Future<Pixels> picture(WidgetTester tester) async {
  final screen = _pictured(tester), pixels = await exactPicture(tester);
  void cover(RenderObject object, Rect visible) {
    final text = switch (object) {
      RenderParagraph(:final text) || RenderEditable(:final text?) => text,
      _ => null,
    };
    final length = text?.toPlainText().length ?? 0;
    final all = TextSelection(baseOffset: 0, extentOffset: length);
    final lines = switch (object) {
      RenderParagraph() => object.getBoxesForSelection(all),
      RenderEditable() => object.getBoxesForSelection(all),
      _ => const <TextBox>[],
    };
    // Without the font of an icon, there is only an empty frame.
    final icon = length == 1 ? text!.style!.color! : null;
    final place = object.getTransformTo(screen);
    for (final line in lines) {
      final Rect(:left, :top, :right, :bottom, :height) =
          MatrixUtils.transformRect(place, line.toRect());
      final letter = Offset(left + height / 2, top + height / 2);
      if (!visible.contains(letter)) continue;
      final bar = Rect.fromLTRB(
        left.floorToDouble() - 1,
        top.floorToDouble() - 1,
        right.ceilToDouble() + 1,
        bottom.ceilToDouble() + 1,
      );
      final behind = pixels.at(letter);
      pixels.fill(
        bar.intersect(visible),
        icon == null ? behind : Color.alphaBlend(icon, behind),
      );
    }
    object.visitChildren((child) {
      if (!object.paintsChild(child)) return;
      final clip = object.describeApproximatePaintClip(child);
      cover(
        child,
        clip == null
            ? visible
            : MatrixUtils.transformRect(place, clip).intersect(visible),
      );
    });
  }

  cover(screen, Offset.zero & screen.size);
  return pixels;
}

/// No frame of a [film] changes much more than the ones around it. Something that
/// comes or goes at once would do that.
void expectNoJumps(List<Pixels> film) {
  final changes = [
    for (var i = 1; i < film.length; i++) film[i].changeTo(film[i - 1]),
  ];
  for (final (i, change) in changes.indexed) {
    // Whenever it turns around, there is one frame in which nothing moves.
    final others = [
      ...changes.sublist(max(0, i - 2), i),
      ...changes.sublist(i + 1, min(changes.length, i + 3)),
    ];
    expect(
      change,
      lessThan(600 + 2 * others.reduce(max)),
      reason: '$i of ${changes.map((change) => change.round()).toList()}',
    );
  }
}
