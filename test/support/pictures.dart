import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'pixels.dart';

/// Compares [images] of the same size with a picture in the folder
/// `test/pictures` that has all of them.
///
/// Each of them is compared on its own, and the names of those that have
/// changed are in the message. Edges may be a little smoother or harder than in
/// the picture, because this depends on the computer and the version of
/// Flutter. But if something has moved by half a pixel, or if a whole box has a
/// slightly different color, it is noticed.
///
/// This is how it is on a Mac, where the pictures come from. Other computers
/// don't measure letters in quite the same way. So there, something may also be
/// up to three pixels beside its place.
///
/// If something has to look different, run `flutter test --update-goldens`, and
/// look at the pictures before you commit them.
Future<void> expectPicture(
  WidgetTester tester,
  String name,
  Map<String, Pixels> images, {
  required int columns,
}) async {
  final Pixels(:width, :height) = images.values.first;
  final rows = (images.length / columns).ceil();
  final all = Pixels.empty(columns * width, rows * height);
  (int, int) placeOf(int i) => (i % columns * width, i ~/ columns * height);
  for (final (i, image) in images.values.indexed) {
    expect((image.width, image.height), (width, height));
    all.draw(image, placeOf(i));
  }

  final file = File('test/pictures/$name.png');
  Future<void> save(File file) => tester.runAsync(() async {
    final image = await _imageOf(all);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    file
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });

  if (autoUpdateGoldenFiles) return save(file);
  expect(file.existsSync(), isTrue, reason: '${file.path} is missing.');
  final expected = (await tester.runAsync(() => _read(file)))!;
  expect(
    (all.width, all.height),
    (expected.width, expected.height),
    reason: 'The number of images in ${file.path} has changed.',
  );
  final changed = [
    for (final (i, name) in images.keys.indexed)
      if (_changedPixels(all, expected, placeOf(i), width, height)
          case (final aLittle, final aLot) when aLot > 12 || aLittle > 200)
        '$name ($aLot pixels, and $aLittle a little)',
  ];
  if (changed.isEmpty) return;
  final now = File('test/failures/$name.png');
  await save(now);
  fail(
    'These look different in ${now.path} than in ${file.path}:\n'
    '${changed.join('\n')}',
  );
}

/// How many pixels something may be beside its place, and above or below it.
final (int, int) _reach = Platform.isMacOS ? (0, 0) : (3, 1);

/// How many pixels are a little different, and how many of them a lot.
(int, int) _changedPixels(
  Pixels a,
  Pixels b,
  (int, int) corner,
  int width,
  int height,
) {
  final (left, top) = corner;
  final (aside, above) = _reach;

  /// How far a color in [one] is from all those that are close to its place in
  /// the [other].
  int distance(Pixels one, Pixels other, int x, int y) {
    var most = 0;
    for (var k = 0; k < 3; k++) {
      var least = 255, highest = 0;
      for (var v = max(top, y - above); v <= y + above; v++) {
        if (v >= top + height) break;
        for (var u = max(left, x - aside); u <= x + aside; u++) {
          if (u >= left + width) break;
          final value = other.data[(v * other.width + u) * 4 + k];
          least = min(least, value);
          highest = max(highest, value);
        }
      }
      final value = one.data[(y * one.width + x) * 4 + k];
      most = max(most, max(least - value, value - highest));
    }
    return most;
  }

  var aLittle = 0, aLot = 0;
  for (var y = top; y < top + height; y++) {
    for (var x = left; x < left + width; x++) {
      final i = (y * a.width + x) * 4;
      if ([0, 1, 2].every((k) => a.data[i + k] == b.data[i + k])) continue;
      final most = max(distance(a, b, x, y), distance(b, a, x, y));
      if (most > 6) aLittle++;
      if (most > 24) aLot++;
    }
  }
  return (aLittle, aLot);
}

Future<ui.Image> _imageOf(Pixels pixels) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels.data);
  final codec = await ui.ImageDescriptor.raw(
    buffer,
    width: pixels.width,
    height: pixels.height,
    pixelFormat: ui.PixelFormat.rgba8888,
  ).instantiateCodec();
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<Pixels> _read(File file) async {
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final pixels = Pixels(data!.buffer.asUint8List(), image.width);
  image.dispose();
  codec.dispose();
  return pixels;
}
