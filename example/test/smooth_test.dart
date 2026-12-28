import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/main.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Somebody plays with a page, and nothing on it may jump.
void main() {
  Future<void> play(
    WidgetTester tester, {
    required Size window,
    String page = 'Shapes',
    required List<String> taps,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = window;
    addTearDown(tester.view.reset);
    const app = ExampleApp();
    await tester.pumpFrames(app, const Duration(seconds: 2));
    await tester.tap(find.bySemanticsLabel(RegExp('^$page\\nTab')));
    // A chat begins with an answer.
    await tester.pumpFrames(app, const Duration(seconds: 4));

    final film = _Film(tester);
    for (final label in taps) {
      final byLabel = find.bySemanticsLabel(RegExp('^$label'));
      final target = byLabel.evaluate().isEmpty ? find.text(label) : byLabel;
      if (label.startsWith('Slide')) {
        final track = tester.getRect(find.byType(StyledSlideToConfirm));
        final mouse = await tester.startGesture(
          track.centerLeft + const Offset(26, 0),
          kind: PointerDeviceKind.mouse,
        );
        for (var i = 0; i < 40; i++) {
          await mouse.moveBy(Offset(track.width / 40, 0));
          await film.wait(16);
        }
        await mouse.up();
        // It pays, turns into the ticket, and gets its stub.
        await film.wait(3000);
        continue;
      }
      expect(target, findsWidgets, reason: label);
      await tester.tap(target.first, warnIfMissed: false);
      // Sometimes, the next one comes before everything stands still.
      await film.wait(label.length.isEven ? 900 : 200);
    }
    await film.wait(1000);
    expect(film.jumps, isEmpty);
    expect(tester.takeException(), isNull);
  }

  testWidgets('Everything on the Shapes page', (tester) async {
    await play(
      tester,
      window: const Size(1440, 1700),
      taps: [
        'New',
        'Photo',
        'New',
        'Drawing',
        'Choose a color',
        'Iris',
        'Slide to pay',
        'Tear off the stub',
        'The woods',
        'The castle',
        'Dreamy',
        'Lovely',
        r'Night$',
        'Watered today',
        'My favorite',
        'Buy another ticket',
      ],
    );
  });

  testWidgets('A chat', (tester) async {
    await play(
      tester,
      window: const Size(1120, 800),
      page: 'Chat',
      taps: ['A yellow star', 'Stop', 'Pick a shape', 'Flower'],
    );
  });

  testWidgets('A song', (tester) async {
    await play(
      tester,
      window: const Size(1120, 900),
      page: 'Player',
      taps: [r'Play$', 'Next song', 'Next song', 'Favorite', r'Pause$'],
    );
  });

  for (final page in ['Shapes', 'Chat', 'Player', 'Components', 'Theme']) {
    testWidgets('$page with another look', (tester) async {
      await play(
        tester,
        window: const Size(1120, 900),
        page: page,
        taps: ['Cut', 'Print', 'Sketch', 'Dark', 'Soft', 'Bloom'],
      );
    });
  }
}

/// Where all texts and boxes are, 60 times in a second.
class _Film {
  _Film(this.tester);

  final WidgetTester tester;
  final _places = <(RenderBox, String), List<Rect?>>{};
  int _frames = 0;

  Future<void> wait(int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      _frames++;
      _look(tester.binding.rootElement!);
    }
  }

  void _look(Element element) {
    final box = element.renderObject;
    final name = switch (element.widget) {
      RichText(:final text) => text.toPlainText(),
      StyledContainer() => 'a box around ${_textIn(element)}',
      _ => null,
    };
    if (name != null && box is RenderBox && box.attached && box.hasSize) {
      final list = _places[(box, name)] ??= [];
      // It hasn't been there all the time.
      while (list.length < _frames - 1) {
        list.add(null);
      }
      if (list.length < _frames) {
        list.add(
          MatrixUtils.transformRect(
            box.getTransformTo(null),
            Offset.zero & box.size,
          ),
        );
      }
    }
    element.visitChildren(_look);
  }

  /// Any text in it, so that somebody can find it.
  static String? _textIn(Element element) {
    if (element.widget case RichText(:final text)) return text.toPlainText();
    String? found;
    element.visitChildren((child) => found ??= _textIn(child));
    return found;
  }

  /// What has moved much further in one frame than in the ones before and after
  /// it.
  List<String> get jumps {
    final window = Offset.zero & tester.view.physicalSize;
    return [
      for (final MapEntry(key: (_, name), value: rects) in _places.entries)
        for (var i = 3; i < rects.length; i++)
          if (rects.sublist(i - 3, i + 1)
              case [final a?, final b?, final c?, final d?]
              when window.overlaps(b) || window.overlaps(c))
            for (final (side, of) in _sides)
              if (_jump(of(b) - of(a), of(c) - of(b), of(d) - of(c)) > 10)
                '"$name": $side from ${of(b)} to ${of(c)} in frame $i',
    ];
  }

  static final _sides = <(String, double Function(Rect))>[
    ('left', (rect) => rect.left),
    ('top', (rect) => rect.top),
    ('right', (rect) => rect.right),
    ('bottom', (rect) => rect.bottom),
  ];

  static double _jump(double before, double now, double after) =>
      (now - before).sign == (now - after).sign
      ? min((now - before).abs(), (now - after).abs())
      : 0;
}
