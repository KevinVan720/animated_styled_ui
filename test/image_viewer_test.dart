@TestOn('vm')
library;

import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/flying_picture.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/drawn.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

/// A picture that can only be loaded the second time.
class _Shy extends Drawn {
  int _count = 0;

  @override
  ImageStreamCompleter loadImage(Drawn key, ImageDecoderCallback decode) =>
      _count++ > 0
      ? super.loadImage(key, decode)
      : Drawn(isLoaded: Future.error('offline')).loadImage(key, decode);
}

/// Small pictures that open large in front of the app.
void main() {
  setUpAll(loadFonts);

  late List<RawViewerImage> images;
  setUp(() {
    images = [
      for (final (index, color) in [blue, yellow, red, ink, blue].indexed)
        RawViewerImage(
          Drawn(color: color),
          title: 'Hill $index',
          caption: index == 1 ? 'In May' : null,
        ),
    ];
  });

  final viewer = find.byType(FlyingPicture);
  Finder label(String label) => find.bySemanticsLabel(label);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(420, 420),
    StyledThemeData? theme,
    bool isDark = false,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
  }) async {
    tester.resize(size);
    await tester.pumpWidget(
      filmed(
        pictured(
          app(
            child,
            theme: theme,
            isDark: isDark,
            direction: direction,
            textScale: textScale,
            fontFamily: 'Roboto',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Two small pictures, side by side.
  Widget pair({Style? style, Style? other}) => Wrap(
    spacing: 40,
    children: [
      StyledThumbnail(images: images, index: 0, style: style),
      StyledThumbnail(images: images, index: 1, style: other ?? style),
    ],
  );

  /// A button that opens the viewer, without any small picture.
  Widget button({
    int initialIndex = 0,
    List<Widget> Function(BuildContext context, int index)? actionsBuilder,
    ValueChanged<int>? onIndexChanged,
    ValueChanged<int?>? onClosed,
    Style? style,
    Style? barStyle,
    Style? titleStyle,
    Style? itemStyle,
  }) => Builder(
    builder: (context) => StyledButton(
      onPressed: () async {
        final last = await showStyledImageViewer(
          context: context,
          images: images,
          initialIndex: initialIndex,
          actionsBuilder: actionsBuilder,
          onIndexChanged: onIndexChanged,
          style: style,
          barStyle: barStyle,
          titleStyle: titleStyle,
          itemStyle: itemStyle,
        );
        onClosed?.call(last);
      },
      child: const Text('Open'),
    ),
  );

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(StyledButton).first);
    await tester.pumpAndSettle();
  }

  Future<void> addMouse(WidgetTester tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await tester.pumpAndSettle();
  }

  group('A small picture', () {
    const looks = {
      'usual': Style(),
      'a star': Style(shape: StarShapeBorder(corners: 8, insetFraction: 0.2)),
      'a turned print': Style(
        color: paper,
        padding: EdgeInsets.fromLTRB(6, 6, 6, 20),
        shape: RoundedRectangleBorder(),
        side: BorderSide(color: ink),
        turns: -0.03,
        shadows: [BoxShadow(blurRadius: 10, color: Color(0x44000000))],
      ),
      'a circle with a frame': Style(
        shape: CircleBorder(),
        side: BorderSide(color: red, width: 6),
        scale: 1.2,
      ),
      'wide': Style(width: 140, height: 60, shape: StadiumBorder()),
    };
    for (final MapEntry(key: name, value: style) in looks.entries) {
      for (final direction in TextDirection.values) {
        testWidgets('opens and closes, $name, ${direction.name}', (
          tester,
        ) async {
          await show(tester, pair(style: style), direction: direction);
          final small = find.byType(StyledThumbnail).first;
          final before = await exactPicture(tester);

          // At first, there is nothing to see of the start.
          await tester.tap(small, warnIfMissed: false);
          await tester.pump();
          await tester.pump();
          final first = await exactPicture(tester);
          final opening = await film(tester, () async {}, frames: 40);
          await tester.pumpAndSettle();
          expect(viewer, findsOne);
          expect(opening.biggestStep, lessThan(0.3), reason: 'It opens');
          expect(before.changeTo(first), lessThan(opening.change / 12));

          final open = await exactPicture(tester);
          final closing = await film(
            tester,
            () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
            frames: 60,
          );
          expect(closing.biggestStep, lessThan(0.3), reason: 'It closes');
          // The last frames are almost what is there in the end.
          await tester.pumpAndSettle();
          expect(viewer, findsNothing);
          expect(closing.changes.last, lessThan(closing.change / 40));
          final after = await exactPicture(tester);
          // Only the focus is new.
          expect(before.changeTo(after), lessThan(before.changeTo(open) / 12));
        });
      }
    }

    testWidgets('opens with its focus ring and its opacity', (tester) async {
      await show(tester, pair(style: const Style(opacity: 0.4)));
      await tester.pressKey(LogicalKeyboardKey.tab);
      final small = tester.getRect(find.byType(StyledThumbnail).first);
      final ring = small.centerLeft - const Offset(3, 0);
      final before = await exactPicture(tester);
      expect(before.at(ring), isNot(paper));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      final first = await exactPicture(tester);
      expect(contrast(before.at(ring), first.at(ring)), lessThan(1.1));
      await tester.pumpAndSettle();
      final open = await exactPicture(tester);
      expect(before.changeTo(first), lessThan(before.changeTo(open) / 100));
    });

    testWidgets('keeps its frame on the way', (tester) async {
      images = images.take(2).toList();
      await show(
        tester,
        StyledThumbnail(
          images: images,
          index: 0,
          style: const Style(side: BorderSide(color: red, width: 6)),
        ),
      );
      Future<int> reds() async {
        final pixels = await exactPicture(tester);
        return [
          for (var y = 0.5; y < pixels.height; y += 2)
            for (var x = 0.5; x < pixels.width; x += 2)
              if (pixels.at(Offset(x, y)) case final color
                  when color.r > color.g + 0.2 && color.r > color.b + 0.2)
                (x, y),
        ].length;
      }

      expect(await reds(), greaterThan(400));
      await tester.tap(find.byType(StyledThumbnail));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));
      expect(await reds(), greaterThan(200));
      await tester.pumpAndSettle();
      expect(await reds(), 0);
    });

    testWidgets('gets the picture back that somebody has seen last', (
      tester,
    ) async {
      await show(tester, pair());
      final second = tester.getCenter(find.byType(StyledThumbnail).last);
      await tester.tap(find.byType(StyledThumbnail).first);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('Hill 1'), findsOne);
      final change = await film(
        tester,
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        frames: 60,
      );
      expect(change.biggestStep, lessThan(0.3));
      await tester.pumpAndSettle();
      final pixels = await exactPicture(tester);
      expect(pixels.at(second - const Offset(0, 30)), yellow);
    });

    testWidgets('only fades with less motion', (tester) async {
      tester.wantLessMotion();
      await show(tester, pair());
      await tester.tap(find.byType(StyledThumbnail).first);
      final places = <Rect>{};
      final change = await film(
        tester,
        () async {},
        onFrame: (_) {
          final large = find.descendant(
            of: viewer,
            matching: find.byWidgetPredicate(
              (widget) => widget is RawImage || widget is Image,
            ),
          );
          if (tester.any(large)) places.add(tester.getRect(large.first));
        },
      );
      await tester.pumpAndSettle();
      expect(change.biggestStep, lessThan(0.6));
      expect(places, hasLength(1));
    });

    testWidgets('fades to another picture', (tester) async {
      await show(
        tester,
        Keeper(
          0,
          builder: (index, onChanged) => StyledThumbnail(
            images: images,
            index: index,
            onPressed: () => onChanged(1),
          ),
        ),
      );
      final small = find.byType(StyledThumbnail);
      expectSmooth(await film(tester, () => tester.tap(small)), 'It changes');
      final pixels = await exactPicture(tester);
      expect(pixels.at(tester.getCenter(small) - const Offset(0, 30)), yellow);
    });

    testWidgets('can be anything, and do something else', (tester) async {
      var count = 0;
      await show(
        tester,
        StyledThumbnail(
          images: images,
          index: 2,
          semanticLabel: 'My hill',
          onPressed: () => count++,
          child: const Center(child: Text('Hill')),
        ),
      );
      expect(find.text('Hill'), findsOne);
      expect(label('My hill'), findsOne);
      await tester.tap(find.text('Hill'));
      await tester.pumpAndSettle();
      expect(count, 1);
      expect(viewer, findsNothing);
    });

    testWidgets('has a style in the theme', (tester) async {
      await show(
        tester,
        StyledThumbnail(images: images, index: 0),
        theme: const StyledThemeData(
          thumbnail: Style(width: 60, height: 50, shape: CircleBorder()),
        ),
      );
      final small = find.byType(StyledThumbnail);
      expect(tester.getSize(small), const Size(60, 50));
      expect(tester.lookIn(small).shape, const CircleBorder());
    });
  });

  group('The viewer', () {
    testWidgets('comes smoothly without a small picture', (tester) async {
      int? last = -1;
      await show(
        tester,
        button(initialIndex: 1, onClosed: (index) => last = index),
      );
      expectSmooth(
        await film(tester, () => tester.tap(find.byType(StyledButton))),
        'It opens',
      );
      await tester.pumpAndSettle();
      expect(find.text('Hill 1'), findsOne);
      expect(find.text('2 of 5 · In May'), findsOne);
      expectSmooth(
        await film(
          tester,
          () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        ),
        'It closes',
      );
      await tester.pumpAndSettle();
      expect(last, 1);
    });

    testWidgets('has the picture between its bars', (tester) async {
      for (final (scale, style) in [
        (1.0, const Style()),
        (2.0, const Style()),
        (1.0, const Style(margin: EdgeInsets.all(20))),
      ]) {
        await show(tester, button(barStyle: style), textScale: scale);
        await open(tester);
        final title = tester.getRect(find.text('Hill 0'));
        final small = tester.getRect(find.byType(ListView));
        final pixels = await exactPicture(tester);
        // The picture is 4 to 3, and as wide as the window or less.
        final blues = [
          for (var y = 0; y < pixels.height; y++)
            if (pixels.at(Offset(211, y + 0.5)) case blue || green) y,
        ].where((y) => y < small.top - 1);
        expect(blues.first, greaterThanOrEqualTo(title.bottom.floor()));
        expect(blues.last, lessThan(small.top));
        expect(blues.length, greaterThan(100));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('hides its bars after a tap', (tester) async {
      await show(tester, button());
      await open(tester);
      final title = tester.getRect(find.text('Hill 0'));
      final before = await exactPicture(tester);
      // It waits for a second tap.
      await tester.tapAt(const Offset(210, 210));
      await tester.pump(const Duration(milliseconds: 350));
      expectSmooth(await film(tester, () async {}), 'They go');
      await tester.pumpAndSettle();
      final without = await exactPicture(tester);
      final page = without.at(const Offset(210, 4));
      for (var x = title.left; x < title.right; x++) {
        expect(without.at(Offset(x, title.center.dy)), page);
      }
      await tester.tapAt(const Offset(210, 210));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect((await exactPicture(tester)).differencesTo(before), 0);
    });

    testWidgets('has bars with a color when the picture is large', (
      tester,
    ) async {
      await show(
        tester,
        button(
          style: const Style(color: paper),
          barStyle: const Style(scrolledUnder: Style(color: green)),
        ),
      );
      await open(tester);
      const inBar = Offset(300, 3);
      expect((await exactPicture(tester)).at(inBar), paper);
      final change = await film(tester, () async {
        await tester.sendKeyEvent(LogicalKeyboardKey.equal);
        await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      });
      expectSmooth(change, 'It gets larger');
      await tester.pumpAndSettle();
      expect((await exactPicture(tester)).at(inBar), green);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pumpAndSettle();
      expect((await exactPicture(tester)).at(inBar), paper);
    });

    testWidgets('has more buttons for a mouse', (tester) async {
      final semantics = tester.ensureSemantics();
      final seen = <int>[];
      await show(
        tester,
        button(onIndexChanged: seen.add),
        size: const Size(900, 500),
      );
      await open(tester);
      expect(label('Close'), findsOne);
      expect(label('Zoom in'), findsNothing);
      expect(label('Next image'), findsNothing);
      await addMouse(tester);
      expect(label('Zoom in'), findsOne);
      expect(label('Zoom out'), findsOne);
      // They are beside the picture, and not on it.
      final next = tester.getRect(label('Next image'));
      expect(next.right, closeTo(900 - 16, 3));
      final pixels = await exactPicture(tester);
      expect(pixels.at(next.centerLeft - const Offset(3, 60)), isNot(blue));

      expectSmooth(
        await film(tester, () => tester.tap(label('Next image'))),
        'The next one',
      );
      await tester.pumpAndSettle();
      expect(seen, [1]);
      expect(find.text('Hill 1'), findsOne);
      await tester.tap(label('Previous image'));
      await tester.pumpAndSettle();
      expect(seen, [1, 0]);
      await tester.tap(label('Close'));
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);
      semantics.dispose();
    });

    testWidgets('shows all of them in a row, and this one in the middle', (
      tester,
    ) async {
      images = [
        for (var i = 0; i < 30; i++)
          RawViewerImage(Drawn(color: i.isEven ? blue : red), title: '$i'),
      ];
      for (final direction in TextDirection.values) {
        await show(tester, button(), direction: direction);
        await open(tester);
        final isRtl = direction == TextDirection.rtl;
        final row = tester.getRect(find.byType(ListView));
        Rect placeOf(int index) => tester.getRect(
          find.descendant(
            of: find.byType(ListView),
            matching: find.bySemanticsLabel('$index'),
          ),
        );
        // The first one is at the edge.
        final first = placeOf(0);
        expect(first.size, const Size(56, 40));
        expect(isRtl ? row.right - first.right : first.left - row.left, 0);
        expect(placeOf(1).size, const Size(40, 40));
        // The one in the middle stays there.
        await tester.tapAt(placeOf(8).center);
        await tester.pumpAndSettle();
        expect(find.text('8'), findsOne);
        expect(placeOf(8).width, 56);
        expect(placeOf(8).center.dx, moreOrLessEquals(210, epsilon: 0.6));
        final widths = <double>[], middles = <double>[];
        final change = await film(
          tester,
          () => tester.sendKeyEvent(
            isRtl
                ? LogicalKeyboardKey.arrowLeft
                : LogicalKeyboardKey.arrowRight,
          ),
          onFrame: (_) {
            widths.add(placeOf(9).width);
            middles.add((placeOf(8).left + placeOf(9).right) / 2);
          },
        );
        await tester.pumpAndSettle();
        expect(change.biggestStep, lessThan(0.3));
        expect(placeOf(9).center.dx, moreOrLessEquals(210, epsilon: 0.6));
        for (var i = 1; i < widths.length; i++) {
          expect((widths[i] - widths[i - 1]).abs(), lessThan(6));
          expect((middles[i] - middles[i - 1]).abs(), lessThan(12));
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('goes on when it is open, if that is too early', (
      tester,
    ) async {
      await show(tester, pair(), size: const Size(900, 500));
      await addMouse(tester);
      final change = await film(
        tester,
        () => tester.tap(find.byType(StyledThumbnail).first),
        next: () => tester.tap(label('Next image')),
        frames: 70,
      );
      expect(change.biggestStep, lessThan(0.3));
      expect(change.jump, lessThan(2));
      await tester.pumpAndSettle();
      expect(find.text('Hill 1'), findsOne);
    });

    testWidgets('closes smoothly on the way to the next one', (tester) async {
      await show(tester, pair(), size: const Size(600, 420));
      await tester.tap(find.byType(StyledThumbnail).first);
      await tester.pumpAndSettle();
      Future<void> pumpFrames(int count) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      /// Where the first picture ends above its hill, and the next one starts.
      Future<(int, int)> edges() async {
        final pixels = await exactPicture(tester);
        final line = [
          for (var x = 0.5; x < 600; x++) pixels.at(Offset(x, 110)),
        ];
        return (
          // It is paler while it fades.
          line.lastIndexWhere((color) => color.b - color.r > 0.2),
          line.indexWhere((color) => color.r - color.b > 0.5),
        );
      }

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await pumpFrames(5);
      final (blueEnd, yellowStart) = await edges();
      expect(blueEnd, greaterThan(60));
      expect(yellowStart, inInclusiveRange(blueEnd + 1, 500));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await pumpFrames(2);
      final (blueNow, yellowNow) = await edges();
      expect(blueNow, closeTo(blueEnd, 20));
      expect(yellowNow, closeTo(yellowStart, 20));
      final change = await film(tester, () async {}, frames: 60);
      expect(change.biggestStep, lessThan(0.3));
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);
    });

    for (final isSameList in [false, true]) {
      testWidgets('can delete a picture, isSameList: $isSameList', (
        tester,
      ) async {
        await show(
          tester,
          Keeper<List<RawViewerImage>>(
            images,
            builder: (images, onChanged) => Wrap(
              children: [
                for (final (index, image) in images.indexed)
                  Builder(
                    key: ValueKey(image),
                    builder: (context) => StyledThumbnail(
                      images: images,
                      index: index,
                      onPressed: () => showStyledImageViewer(
                        context: context,
                        images: images,
                        initialIndex: index,
                        actionsBuilder: (context, index) => [
                          StyledIconButton(
                            semanticLabel: 'Delete',
                            icon: const StyledGlyph(StyledGlyph.copy),
                            onPressed: () {
                              final next = isSameList ? images : [...images];
                              onChanged(next..removeAt(index));
                              Navigator.pop(context);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        await tester.tap(find.byType(StyledThumbnail).last);
        await tester.pumpAndSettle();
        await tester.tap(label('Delete'));
        await tester.pumpAndSettle();
        expect(viewer, findsNothing);
        expect(find.byType(StyledThumbnail), findsNWidgets(4));
      });
    }

    testWidgets('can zoom while its bar gets higher', (tester) async {
      await show(
        tester,
        button(),
        theme: const StyledThemeData(
          imageViewerBar: Style(
            scrolledUnder: Style(padding: EdgeInsets.all(16)),
          ),
        ),
      );
      await open(tester);
      final large = find.descendant(
        of: viewer,
        matching: find.byType(RawImage),
      );
      double width() => tester.getRect(large.first).width;
      final before = width();
      await tester.pressKey(LogicalKeyboardKey.equal);
      expect(width(), greaterThan(before * 1.4));
      // Then there is a new place for a whole picture.
      await tester.pressKey(LogicalKeyboardKey.digit0);
      expect(width(), before);
    });

    testWidgets('lets somebody try it again after an error', (tester) async {
      images = [RawViewerImage(_Shy(), title: 'Hill')];
      await show(tester, button());
      await open(tester);
      expect(find.byType(StyledStatusView), findsOne);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(StyledStatusView), findsNothing);
      final pixels = await exactPicture(tester);
      expect(pixels.at(const Offset(100, 150)), blue);
      // One picture alone has no row, and no number.
      expect(find.byType(ListView), findsNothing);
      expect(find.textContaining(' of '), findsNothing);
    });

    testWidgets('says that it waits for a picture', (tester) async {
      final loaded = Completer<void>();
      images = [RawViewerImage(Drawn(isLoaded: loaded.future), title: 'Hill')];
      await show(tester, button());
      await tester.tap(find.byType(StyledButton));
      await tester.pump();
      final waiting = find.byType(StyledProgressRing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(waiting, findsNothing);
      for (var i = 0; i < 100 && !tester.any(waiting); i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expectSmooth(await film(tester, () async {}), 'It appears');
      loaded.complete();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(StyledProgressRing), findsNothing);
    });

    testWidgets('can have any color behind the pictures', (tester) async {
      for (final color in [ink, paper, yellow]) {
        await show(tester, button(style: Style(color: color)));
        await open(tester);
        final pixels = await exactPicture(tester);
        expect(pixels.at(const Offset(210, 3)), color);
        for (final text in ['Hill 0', '1 of 5']) {
          expect(
            isReadable(
              Color.alphaBlend(tester.textStyleOf(text).color!, color),
              color,
            ),
            isTrue,
            reason: '$text on $color',
          );
        }
        final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(
            of: viewer,
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        );
        expect(
          region.value,
          color == ink ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('has a style for each part, and more buttons', (tester) async {
      await show(
        tester,
        button(
          actionsBuilder: (context, index) => [
            StyledIconButton(
              onPressed: () {},
              semanticLabel: 'Copy $index',
              icon: const StyledGlyph(StyledGlyph.copy),
            ),
          ],
          barStyle: const Style(color: yellow),
          titleStyle: const Style(textStyle: TextStyle(color: red)),
          itemStyle: const Style(height: 30, shape: StadiumBorder()),
        ),
        size: const Size(420, 600),
        theme: const StyledThemeData(
          imageViewer: Style(color: paper),
          imageViewerTitle: Style(
            textStyle: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      );
      await open(tester);
      final pixels = await exactPicture(tester);
      expect(pixels.at(const Offset(300, 3)), yellow);
      expect(pixels.at(const Offset(210, 80)), paper);
      final title = tester.textStyleOf('Hill 0');
      expect(title.color, red);
      expect(title.fontWeight, FontWeight.w800);
      expect(tester.getSize(find.byType(ListView)).height, 30);
      expect(label('Copy 0'), findsOne);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(label('Copy 1'), findsOne);
      expect(label('Copy 0'), findsNothing);
    });
  });
}
