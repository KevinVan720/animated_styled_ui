import 'dart:math';
import 'dart:typed_data';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app.dart';

/// Every frame of a change, to find out whether something jumps.
class Film {
  Film._(this._frames);

  final List<Uint8List> _frames;

  /// How much is different between two frames, in pixels from black to white.
  static double _difference(Uint8List a, Uint8List b) {
    var sum = 0.0;
    for (var i = 0; i < a.length; i += 4) {
      final red = (a[i] - b[i]).abs(), green = (a[i + 1] - b[i + 1]).abs();
      sum += max(max(red, green), (a[i + 2] - b[i + 2]).abs()) / 255;
    }
    return sum;
  }

  /// How much changes in each frame.
  late final changes = [
    for (var i = 1; i < _frames.length; i++)
      _difference(_frames[i - 1], _frames[i]),
  ];

  /// How much changes in all of them.
  double get change => changes.fold(0, (sum, change) => sum + change);

  /// The share of the whole change that happens in the frame that changes most.
  /// If something snaps, this is almost all of it.
  double get biggestStep => change < 1 ? 0 : changes.reduce(max) / change;

  /// How much more changes in one frame than in those around it.
  ///
  /// Letters are always drawn at whole pixels. So when a text slowly comes to a
  /// rest, it changes in one frame, and not in the next one. That is much less
  /// than what changed in the middle of the way, so it doesn't count.
  double get jump {
    final noise = 60 + changes.reduce(max) / 10;
    var most = 0.0;
    for (var i = 0; i < changes.length; i++) {
      final around = [
        for (final k in [i - 2, i - 1, i + 1, i + 2])
          if (k >= 0 && k < changes.length) changes[k],
      ]..sort();
      most = max(most, changes[i] / (around[around.length ~/ 2] + noise));
    }
    return most;
  }
}

const _screen = ValueKey('film');

/// What a [film] shows.
Widget filmed(Widget app) => RepaintBoundary(key: _screen, child: app);

/// The color of the pixel at this place in everything that is [filmed].
Future<Color> colorAt(WidgetTester tester, Offset place) async {
  final screen = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_screen),
  );
  final color = await tester.runAsync(() async {
    final image = await screen.toImage();
    final data = (await image.toByteData())!;
    final (x, y) = (place.dx.floor(), place.dy.floor());
    final rgba = data.getUint32((y * image.width + x) * 4);
    image.dispose();
    return Color((rgba >> 8) | ((rgba & 0xFF) << 24));
  });
  return color!;
}

/// Films everything that is [filmed] after an [action]. Each frame takes [step].
///
/// With [next], there is another action after some frames. And [onFrame] is
/// told the number of each frame when it is there.
Future<Film> film(
  WidgetTester tester,
  Future<void> Function() action, {
  Future<void> Function()? next,
  void Function(int frame)? onFrame,
  int frames = 36,
  Duration step = const Duration(milliseconds: 16),
}) async {
  final pixels = <Uint8List>[];
  Future<void> shoot() => tester.runAsync(() async {
    // This is what somebody sees now, also if something in there has just asked
    // for the next frame.
    final screen = tester.renderObject(find.byKey(_screen));
    final layer = screen.debugLayer! as OffsetLayer;
    final image = await layer.toImage(screen.paintBounds);
    pixels.add((await image.toByteData())!.buffer.asUint8List());
    image.dispose();
  });

  await shoot();
  await action();
  for (var i = 0; i < frames; i++) {
    if (next != null && i == 6) await next();
    await tester.pump(i == 0 ? Duration.zero : step);
    onFrame?.call(i);
    await shoot();
  }
  return Film._(pixels);
}

/// Shows something in a window with 420 by 420 pixels, for a [film].
Future<void> showFilmed(
  WidgetTester tester,
  Widget child, {
  StyledThemeData? theme,
  bool isDark = false,
}) async {
  tester.resize(const Size(420, 420));
  await tester.pumpWidget(
    filmed(
      app(
        isDark: isDark,
        theme: theme,
        fontFamily: 'Roboto',
        Padding(padding: const EdgeInsets.all(40), child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Something has to happen, but never most of it at once.
void expectSmooth(Film film, String what) {
  expect(film.change, greaterThan(2), reason: '$what: nothing happens');
  expect(
    film.biggestStep,
    lessThan(0.4),
    reason: '$what: ${film.changes.map((c) => c.round()).toList()}',
  );
}

/// Something fades for somebody who wants less motion. That is short, but the
/// [text] is always at the same place.
///
/// If this isn't about less motion, it can take [long].
Future<void> expectToFade(
  WidgetTester tester,
  Finder text,
  Future<void> Function() action, {
  bool long = false,
}) async {
  final places = <Rect>{};
  final change = await film(
    tester,
    action,
    frames: 46,
    step: const Duration(milliseconds: 5),
    // Something can still look for its place before anybody can see it.
    onFrame: (frame) {
      if (frame > 1 && tester.any(text)) places.add(tester.getRect(text));
    },
  );
  expect(places, hasLength(1));
  expect(change.change, greaterThan(20));
  expect(change.biggestStep, lessThan(0.5), reason: '${change.changes}');
  if (!long) {
    // What has opened it can stay pressed for the first half of this time.
    final last = change.changes.skip(42);
    expect(last, everyElement(0), reason: 'It takes more than 210 ms');
  }
  await tester.pumpAndSettle();
}
