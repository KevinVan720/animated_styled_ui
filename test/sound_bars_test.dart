@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/pixels.dart';

/// A bar in a picture.
typedef _Bar = ({int left, int width, int top, int bottom, Color color});

const _page = Size(120, 60);
const _whole = Duration(seconds: 10);

/// From silent to loud.
final _louder = [for (var i = 0; i < 20; i++) i / 19];

/// The bars of a voice message, or of something that is recorded.
void main() {
  /// Shows 100 pixels with bars in the middle of the page.
  Future<void> show(
    WidgetTester tester,
    Widget bars, {
    double width = 100,
    StyledThemeData? theme,
    bool isDark = false,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
  }) {
    tester.resize(_page);
    return tester.pumpWidget(
      filmed(
        pictured(
          app(
            theme: theme,
            isDark: isDark,
            direction: direction,
            disableAnimations: disableAnimations,
            SizedBox(width: width, child: bars),
          ),
        ),
      ),
    );
  }

  /// All bars in the picture, from the left to the right. There has to be some
  /// space between them.
  Future<List<_Bar>> barsIn(WidgetTester tester) async {
    final pixels = await picture(tester);
    final page = pixels.at(Offset.zero);
    final columns = [
      for (var x = 0; x < pixels.width; x++)
        [
          for (var y = 0; y < pixels.height; y++)
            // A pixel that is only a little darker is the edge of something.
            if (contrast(pixels.at(Offset(x + 0.5, y + 0.5)), page) > 1.25) y,
        ],
    ];
    final bars = <_Bar>[];
    for (var x = 0; x < columns.length; x++) {
      if (columns[x].isEmpty) continue;
      final left = x;
      while (x < columns.length && columns[x].isNotEmpty) {
        x++;
      }
      final rows = [for (var i = left; i < x; i++) ...columns[i]]..sort();
      bars.add((
        left: left,
        width: x - left,
        top: rows.first,
        bottom: rows.last + 1,
        color: pixels.at(
          Offset((left + x) / 2, (rows.first + rows.last + 1) / 2),
        ),
      ));
    }
    return bars;
  }

  /// How many bars have been heard, if those are blue.
  Future<int> heardIn(WidgetTester tester) async => [
    for (final bar in await barsIn(tester))
      if (bar.color == blue) bar,
  ].length;

  StyledSoundBars message({
    List<double> levels = const [1],
    double heard = 0.4,
    ValueChanged<Duration>? onSeek,
    String? semanticLabel,
    Style? style,
    Style barStyle = const Style(),
  }) => StyledSoundBars(
    levels: levels,
    position: _whole * heard,
    duration: _whole,
    onSeek: onSeek,
    semanticLabel: semanticLabel,
    style: style,
    barStyle: const Style(selected: Style(color: blue)).merge(barStyle),
  );

  group('Each bar', () {
    testWidgets('is as high as it is loud', (tester) async {
      await show(tester, message(levels: _louder));
      final bars = await barsIn(tester);
      expect(bars, hasLength(20));
      for (final (index, bar) in bars.indexed) {
        expect(bar.left, 11 + 5 * index);
        expect(bar.width, 3);
        expect(bar.bottom - bar.top, closeTo(3 + 29 * _louder[index], 1.5));
        expect((bar.top + bar.bottom) / 2, closeTo(30, 0.6));
      }
    });

    testWidgets('that somebody has heard is in the state selected', (
      tester,
    ) async {
      for (final (heard, count) in [(0.0, 0), (0.5, 10), (1.0, 20)]) {
        await show(tester, message(heard: heard));
        await tester.pumpAndSettle();
        final bars = await barsIn(tester);
        expect(
          [for (final bar in bars) bar.color == blue],
          [for (var i = 0; i < 20; i++) i < count],
        );
      }
      // It is in the middle of one of them.
      await show(tester, message(heard: 0.525));
      await tester.pumpAndSettle();
      final bars = await barsIn(tester);
      expect(bars[9].color, blue);
      expect(bars[10].color, isNot(anyOf(blue, bars[11].color)));
      expect(bars[11].color, bars[12].color);
    });

    testWidgets('can be a box of any size and shape', (tester) async {
      Future<List<_Bar>> barsWith(Style style, {double level = 1}) async {
        await show(tester, message(levels: [level], barStyle: style));
        await tester.pumpAndSettle();
        return barsIn(tester);
      }

      final wide = await barsWith(
        const Style(
          width: 6,
          margin: EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          shape: RoundedRectangleBorder(),
        ),
      );
      expect(wide, hasLength(10));
      expect(
        {for (final bar in wide) (bar.width, bar.top, bar.bottom)},
        {(6, 19, 41)},
      );

      final silent = await barsWith(
        const Style(minHeight: 9, selfAlignment: Alignment.bottomCenter),
        level: 0,
      );
      expect({for (final bar in silent) (bar.top, bar.bottom)}, {(37, 46)});

      // It lies on its side, and is as wide as it was high.
      final turned = await barsWith(
        const Style(
          width: 2,
          margin: EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(),
          turns: 0.25,
        ),
      );
      expect(
        {for (final bar in turned) (bar.width, bar.bottom - bar.top)},
        {(32, 2)},
      );

      // Without a width that it can have, it is as wide as usual.
      expect(
        await barsWith(const Style(width: double.infinity)),
        await barsWith(const Style()),
      );

      Future<Color> cornerWith(ShapeBorder shape) async {
        await barsWith(
          Style(
            width: 16,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            color: red,
            shape: shape,
          ),
        );
        return (await picture(tester)).at(const Offset(92.5, 14.5));
      }

      expect(await cornerWith(const RoundedRectangleBorder()), red);
      expect(await cornerWith(const StadiumBorder()), paper);
    });

    testWidgets('can be pale until somebody has heard it', (tester) async {
      await show(
        tester,
        message(
          heard: 0.5,
          barStyle: const Style(
            color: blue,
            opacity: 0.4,
            selected: Style(opacity: 1),
          ),
        ),
      );
      final bars = await barsIn(tester);
      expect(bars.first.color, blue);
      expect(contrast(bars.last.color, paper), inInclusiveRange(1.5, 2.5));
    });

    testWidgets('can be seen on every page', (tester) async {
      for (final isDark in [false, true]) {
        for (final accent in [null, blue, red, const Color(0xFFEA580C)]) {
          for (final ground in [null, blue, const Color(0xFFDCFCE7)]) {
            await show(
              tester,
              StyledSoundBars(
                levels: const [1],
                position: _whole * 0.5,
                duration: _whole,
                style: Style(color: ground, shape: const LinearBorder()),
              ),
              isDark: isDark,
              theme: StyledThemeData(accentColor: accent),
            );
            await tester.pumpAndSettle();
            final pixels = await picture(tester);
            final behind = pixels.at(const Offset(10.5, 30));
            final heard = pixels.at(const Offset(12.5, 30));
            final rest = pixels.at(const Offset(107.5, 30));
            final reason = 'dark: $isDark, accent: $accent, on $ground';
            expect(contrast(heard, behind), greaterThan(2.9), reason: reason);
            expect(contrast(rest, behind), greaterThan(1.8), reason: reason);
            expect(contrast(heard, rest), greaterThan(1.45), reason: reason);
          }
        }
      }
    });
  });

  group('Something changes', () {
    testWidgets('and all bars move there', (tester) async {
      final start = message(levels: _louder);
      final changes = {
        'another place': message(levels: _louder, heard: 0.9),
        'another sound': message(levels: [..._louder.reversed]),
        'fewer bars': message(
          levels: _louder,
          barStyle: const Style(
            width: 9,
            margin: EdgeInsets.symmetric(horizontal: 3),
            color: yellow,
            shape: RoundedRectangleBorder(),
          ),
        ),
        'more space': message(
          levels: _louder,
          style: const Style(
            height: 50,
            color: yellow,
            padding: EdgeInsets.symmetric(horizontal: 14),
          ),
        ),
      };
      for (final MapEntry(key: what, value: end) in changes.entries) {
        await show(tester, start);
        await tester.pumpAndSettle();
        expectSmooth(await film(tester, () => show(tester, end)), what);
        await tester.pumpAndSettle();
        final changed = await picture(tester);
        expectSmooth(await film(tester, () => show(tester, start)), 'back');

        await tester.pumpWidget(const SizedBox());
        await show(tester, end);
        await tester.pumpAndSettle();
        expect(changed.differencesTo(await picture(tester)), 0, reason: what);
      }
    });

    testWidgets('but if it gets narrower, they are never beside it', (
      tester,
    ) async {
      await show(tester, message(levels: _louder));
      await show(tester, message(levels: _louder), width: 60);
      for (var i = 0; i < 20; i++) {
        final bars = await barsIn(tester);
        expect(bars.first.left, greaterThanOrEqualTo(30));
        expect(bars.last.left + bars.last.width, lessThanOrEqualTo(90));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(await barsIn(tester), hasLength(12));
    });

    testWidgets('and with less motion, they only fade', (tester) async {
      tester.wantLessMotion();
      await show(tester, message(heard: 0));
      await tester.pumpAndSettle();
      final before = await barsIn(tester);
      await show(tester, message(heard: 0, levels: const [0]));
      await tester.pump(const Duration(milliseconds: 20));
      final after = await barsIn(tester);
      expect(after, hasLength(20));
      expect(after.first.top, before.first.top);
      expect(after.first.bottom, before.first.bottom);
      expect(
        (await picture(tester)).at(const Offset(12.5, 18)),
        isNot(anyOf(before.first.color, paper)),
      );
      await tester.pumpAndSettle();
      expect((await barsIn(tester)).first.bottom, 32);

      // Another place is there at once.
      await show(tester, message(heard: 0.9, levels: const [0]));
      await tester.pump();
      expect(await heardIn(tester), 18);
    });

    testWidgets('and they come from their hidden style', (tester) async {
      await show(
        tester,
        message(
          heard: 1,
          barStyle: const Style(hidden: Style(scale: 0, opacity: 0)),
        ),
      );
      expect(await barsIn(tester), isEmpty);
      await tester.pump(const Duration(milliseconds: 50));
      final grown = [for (final bar in await barsIn(tester)) bar.bottom];
      expect(grown, hasLength(20));
      await tester.pumpAndSettle();
      expect((await barsIn(tester)).first.bottom, greaterThan(grown.first));
      expect(await heardIn(tester), 20);
    });
  });

  group('Somebody', () {
    late List<Duration> sought;
    setUp(() => sought = []);

    Widget kept({Style? style}) => Keeper(
      0.4,
      builder: (heard, onChanged) => message(
        heard: heard,
        style: style,
        onSeek: (position) {
          sought.add(position);
          onChanged(position.inMilliseconds / _whole.inMilliseconds);
        },
      ),
    );

    testWidgets('can tap on a place of the sound', (tester) async {
      await show(tester, kept());
      await tester.tapAt(const Offset(80, 30));
      expect(sought, [const Duration(seconds: 7)]);
      await tester.pumpAndSettle();
      expect(await heardIn(tester), 14);
      // A finger doesn't have to be that exact.
      await tester.tapAt(const Offset(30, 11));
      expect(sought.last, const Duration(seconds: 2));
    });

    testWidgets('can also tap beside the bars', (tester) async {
      await show(
        tester,
        kept(
          style: const Style(
            padding: EdgeInsets.only(left: 30, right: 20),
            color: yellow,
          ),
        ),
      );
      await tester.tapAt(const Offset(14, 30));
      expect(sought, [Duration.zero]);
      await tester.tapAt(const Offset(106, 30));
      expect(sought.last, _whole);
      await tester.tapAt(const Offset(40 + 25, 30));
      expect(sought.last, _whole * 0.5);
      // But not beside the box.
      await tester.tapAt(const Offset(4, 30));
      expect(sought, hasLength(3));
    });

    testWidgets('can move a finger over it, and the bars stay with it', (
      tester,
    ) async {
      await show(tester, kept());
      final finger = await tester.startGesture(const Offset(40, 30));
      for (var i = 0; i < 3; i++) {
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      // They first have to get to it.
      expect(await heardIn(tester), lessThan(10));
      await tester.pumpAndSettle();
      for (var x = 75.0; x <= 100; x += 5) {
        await finger.moveTo(Offset(x, 30));
        await tester.pump();
        expect(await heardIn(tester), (x - 10) / 5);
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(sought.last, _whole * 0.9);
      expect(await heardIn(tester), 18);
    });

    testWidgets('can use the keyboard', (tester) async {
      await show(tester, kept());
      await tester.pressKey(LogicalKeyboardKey.tab);
      // There is a line around all of it now.
      final box = tester.looksIn(find.byType(StyledSoundBars));
      expect(box.where((look) => look.outline != null), hasLength(1));
      for (final (key, seconds) in [
        (LogicalKeyboardKey.arrowRight, 5),
        (LogicalKeyboardKey.arrowLeft, 4),
        (LogicalKeyboardKey.end, 10),
        (LogicalKeyboardKey.home, 0),
      ]) {
        await tester.pressKey(key);
        expect(sought.last, Duration(seconds: seconds));
      }
    });

    testWidgets('can read from the right to the left', (tester) async {
      await show(tester, kept(), direction: TextDirection.rtl);
      final bars = await barsIn(tester);
      expect(
        [for (final bar in bars) bar.color == blue],
        [for (var i = 0; i < 20; i++) i >= 12],
      );
      await tester.tapAt(const Offset(30, 30));
      expect(sought, [const Duration(seconds: 8)]);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(sought.last, const Duration(seconds: 9));
    });

    testWidgets('can use a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester, kept());
      expect(
        tester.heard('Voice message'),
        isSemantics(
          isSlider: true,
          isEnabled: true,
          isFocusable: true,
          value: '0:04 of 0:10',
          increasedValue: '0:05 of 0:10',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      await show(tester, message(semanticLabel: 'Ada, at six'));
      expect(
        tester.heard('Ada, at six'),
        isSemantics(
          value: '0:04 of 0:10',
          hasIncreaseAction: false,
          hasDecreaseAction: false,
        ),
      );
      await show(tester, const StyledSoundBars.recording(0.5));
      expect(tester.heard('Recording'), isNotNull);
      await show(
        tester,
        const StyledSoundBars.recording(0.5, semanticLabel: 'Your answer'),
      );
      expect(tester.heard('Your answer'), isNotNull);
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('still holds it when it is gone, or only shows something', (
      tester,
    ) async {
      for (final after in [const SizedBox(), message(heard: 0.4)]) {
        await show(tester, kept());
        final finger = await tester.startGesture(const Offset(40, 30));
        await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        await show(tester, after);
        sought.clear();
        await finger.moveBy(const Offset(30, 0));
        await finger.up();
        await tester.pumpAndSettle();
        expect(sought, isEmpty);
      }
      // That isn't disabled, so it looks the same.
      final shown = await picture(tester);
      await show(tester, message(heard: 0.4, onSeek: (_) {}));
      expect(shown.differencesTo(await picture(tester)), 0);
      await tester.tap(find.byType(StyledSoundBars));
    });
  });

  group('While something is recorded,', () {
    /// Goes on for some time, with 60 frames per second.
    Future<void> goOn(WidgetTester tester, double seconds) async {
      for (var i = 0; i < seconds * 60; i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
    }

    StyledSoundBars recording(double level, {Style barStyle = const Style()}) =>
        StyledSoundBars.recording(
          level,
          barStyle: const Style(selected: Style(color: blue)).merge(barStyle),
        );

    testWidgets('there are ten new bars per second', (tester) async {
      await show(tester, recording(1));
      await goOn(tester, 1.05);
      var bars = await barsIn(tester);
      final heard = [
        for (final bar in bars)
          if (bar.bottom - bar.top > 25) bar,
      ];
      expect(heard, hasLength(9));
      expect({for (final bar in heard) bar.color}, {blue});
      expect(heard.first.left, greaterThan(55));
      // The others still wait, and are only dots.
      expect(bars.first.bottom - bars.first.top, lessThan(5));
      expect(bars[2].color, isNot(blue));

      await show(tester, recording(0.2));
      await goOn(tester, 0.5);
      bars = await barsIn(tester);
      expect(bars[bars.length - 3].bottom - bars[bars.length - 3].top, 9);
      await goOn(tester, 1);
      expect(await heardIn(tester), greaterThan(17));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('they come in without a jump', (tester) async {
      await show(tester, recording(1));
      await goOn(tester, 1);
      final change = await film(tester, () async {}, frames: 30);
      expect(change.jump, lessThan(2.5), reason: '${change.changes}');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('only the bars are drawn again', (tester) async {
      await show(tester, recording(1));
      await goOn(tester, 0.5);
      final built = <Type>{};
      debugOnRebuildDirtyWidget = (element, _) {
        built.add(element.widget.runtimeType);
      };
      await goOn(tester, 0.5);
      debugOnRebuildDirtyWidget = null;
      expect(built, isNotEmpty);
      expect(built.intersection({StyledContainer, Part}), isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('they jump over with less motion, and nothing moves', (
      tester,
    ) async {
      tester.wantLessMotion();
      await show(tester, recording(1));
      await goOn(tester, 1.02);
      final before = await picture(tester);
      expect(await heardIn(tester), 10);
      await tester.pump(const Duration(milliseconds: 30));
      expect(before.differencesTo(await picture(tester)), 0);
      await goOn(tester, 0.1);
      expect(await heardIn(tester), 11);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('it stands still as long as nobody can see it', (tester) async {
      final scrolled = ScrollController();
      addTearDown(scrolled.dispose);
      await show(
        tester,
        SingleChildScrollView(
          controller: scrolled,
          child: Column(children: [recording(1), const SizedBox(height: 900)]),
        ),
      );
      await goOn(tester, 0.5);
      expect(tester.binding.hasScheduledFrame, isTrue);
      scrolled.jumpTo(400);
      await goOn(tester, 0.5);
      expect(tester.binding.hasScheduledFrame, isFalse);
      scrolled.jumpTo(0);
      await goOn(tester, 0.5);
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('it can stop, and turn into the message', (tester) async {
      await show(tester, recording(1));
      await goOn(tester, 1);
      final change = await film(
        tester,
        () => show(tester, message(levels: _louder, heard: 0)),
      );
      expectSmooth(change, 'the message');
      await tester.pumpAndSettle();
      final now = await picture(tester);
      await tester.pumpWidget(const SizedBox());
      await show(tester, message(levels: _louder, heard: 0));
      expect(now.differencesTo(await picture(tester)), 0);

      // And somebody can record another one.
      await show(tester, recording(1));
      await goOn(tester, 0.55);
      expect(await heardIn(tester), inInclusiveRange(4, 5));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('it takes on another look', (tester) async {
      await show(tester, recording(1));
      await goOn(tester, 1);
      const others = Style(
        width: 6,
        margin: EdgeInsets.symmetric(horizontal: 2),
        selected: Style(color: green),
      );
      await show(tester, recording(1, barStyle: others), isDark: true);
      await goOn(tester, 0.5);
      final bars = await barsIn(tester);
      expect(bars, hasLength(inInclusiveRange(9, 10)));
      expect(bars[bars.length - 3].width, inInclusiveRange(6, 7));
      expect(bars[bars.length - 3].color, green);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('it can be in a row or in a table', (tester) async {
      const bars = StyledSoundBars.recording(0.5);
      double width() => tester.getSize(find.byWidget(bars)).width;
      await tester.pumpWidget(app(const Row(children: [bars])));
      expect(width(), 144);
      await tester.pumpWidget(
        app(
          Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: const [
              TableRow(children: [bars, Text('0:04')]),
            ],
          ),
        ),
      );
      expect(width(), 144);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('It can have no space, no levels, or strange ones', (
    tester,
  ) async {
    await show(tester, message(levels: _louder), width: 0);
    expect(await barsIn(tester), isEmpty);
    await show(tester, const StyledSoundBars.recording(double.nan), width: 0);
    await tester.pump(const Duration(milliseconds: 300));
    await show(tester, const StyledSoundBars.recording(double.nan));
    await tester.pump(const Duration(milliseconds: 300));
    for (final levels in [
      const <double>[],
      const [double.nan, 0.0],
      const [-3.0, 0.0],
    ]) {
      await show(tester, message(levels: levels));
      await tester.pumpAndSettle();
      expect(
        {for (final bar in await barsIn(tester)) bar.bottom - bar.top},
        {3},
      );
    }
    await show(tester, message(levels: const [double.infinity]));
    await tester.pumpAndSettle();
    expect((await barsIn(tester)).first.bottom, 46);
  });
}
