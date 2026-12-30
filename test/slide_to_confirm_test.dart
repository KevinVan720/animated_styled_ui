@TestOn('vm')
library;

import 'dart:async';
import 'dart:math' show min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

/// A thumb that somebody slides to the end of a track.
void main() {
  setUpAll(loadFonts);

  final slide = find.byType(StyledSlideToConfirm);

  /// The part of it that has this color.
  Finder partIn(Color color) => find.descendant(
    of: slide,
    matching: find.byWidgetPredicate(
      (widget) => widget is Part && widget.look.color == color,
    ),
  );

  StyledSlideToConfirm coloredSlide({
    String label = 'Pay',
    RawConfirmCallback? onConfirm,
    RawConfirmErrorCallback? onError,
    Style style = const Style(),
    Style thumbStyle = const Style(),
  }) => StyledSlideToConfirm(
    label: label,
    onConfirm: onConfirm ?? () {},
    onError: onError,
    style: const Style(
      color: paper,
      selected: Style(color: paper),
    ).merge(style),
    fillStyle: const Style(color: yellow),
    thumbStyle: const Style(color: blue).merge(thumbStyle),
  );

  /// Shows it in the middle of a window, 300 pixels wide.
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    double width = 300,
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
  }) async {
    tester.resize(const Size(400, 200));
    await tester.pumpWidget(
      filmed(
        app(
          SizedBox(width: width, child: child),
          theme: theme,
          direction: direction,
          textScale: textScale,
          fontFamily: 'Roboto',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Slides the thumb by this many pixels to the end of the track. A finger
  /// first has to move a little before it takes the thumb along. After that,
  /// this calls [onStep] every 10 pixels.
  Future<TestGesture> slideBy(
    WidgetTester tester,
    double way, {
    VoidCallback? onStep,
  }) async {
    final isRtl = Directionality.of(tester.element(slide)) == TextDirection.rtl;
    final hand = await tester.startGesture(tester.getCenter(partIn(blue)));
    for (var gone = 0.0; gone < way; gone += 10) {
      await hand.moveBy(Offset(isRtl ? -10 : 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
      if (gone > 20) onStep?.call();
    }
    return hand;
  }

  for (final direction in TextDirection.values) {
    testWidgets('It is filled up to the thumb, ${direction.name}', (
      tester,
    ) async {
      final isRtl = direction == TextDirection.rtl;
      await show(tester, coloredSlide(), direction: direction);
      final track = tester.getRect(partIn(paper));
      final thumb = tester.getRect(partIn(blue));
      expect(thumb.size, const Size(44, 44));
      expect(track, track.expandToInclude(thumb.inflate(4)));
      expect(
        isRtl ? track.right - thumb.right : thumb.left - track.left,
        moreOrLessEquals(4),
      );
      var gone = 30.0;
      final hand = await slideBy(
        tester,
        160,
        onStep: () {
          gone += 10;
          final now = tester.getCenter(partIn(blue));
          final fill = tester.getRect(partIn(yellow));
          expect(
            (now - thumb.center).dx,
            moreOrLessEquals(isRtl ? -gone : gone),
          );
          expect(fill.height, 44);
          expect(
            isRtl ? track.right - fill.right : fill.left - track.left,
            moreOrLessEquals(4),
          );
          // The thumb is a little smaller while somebody holds it.
          expect(
            isRtl ? now.dx - fill.left : fill.right - now.dx,
            moreOrLessEquals(22),
          );
        },
      );
      // That is too early.
      await hand.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(partIn(blue)), thumb);
    });

    testWidgets('The words make room for the thumb, ${direction.name}', (
      tester,
    ) async {
      final isRtl = direction == TextDirection.rtl;
      await show(tester, coloredSlide(), direction: direction);
      final track = tester.getRect(partIn(paper));
      // The first one only takes the space that it needs.
      final [ahead, behind] = [
        for (final index in [1, 2]) find.text('Pay').at(index),
      ];
      expect(tester.getCenter(ahead).dx, track.center.dx);
      final hand = await slideBy(
        tester,
        240,
        onStep: () {
          final thumb = tester.getRect(partIn(blue));
          for (final (words, isAhead) in [(ahead, true), (behind, false)]) {
            final place = tester.getRect(words);
            final isRight = isAhead != isRtl;
            final space = isRight
                ? track.right - 4 - thumb.right
                : thumb.left - track.left - 4;
            // With less space than that, they aren't there.
            if (space < place.width + 24) continue;
            expect(
              isRight ? place.left - thumb.right : thumb.left - place.right,
              greaterThan(11.9),
            );
            expect(
              isRight ? track.right - place.right : place.left - track.left,
              greaterThan(15.9),
            );
          }
        },
      );
      await hand.up();
      await tester.pumpAndSettle();
      final thumb = tester.getRect(partIn(blue));
      expect(
        isRtl ? thumb.left - track.left : track.right - thumb.right,
        moreOrLessEquals(4),
      );
      expect(tester.getCenter(find.text('Done').at(1)).dx, track.center.dx);
    });
  }

  testWidgets('Nobody sees long words twice on the way', (tester) async {
    const words = 'Slide to pay for all of it';
    await tester.pumpWidget(
      pictured(
        app(
          fontFamily: 'Roboto',
          SizedBox(width: 300, child: coloredSlide(label: words)),
        ),
      ),
    );
    final track = tester.getRect(partIn(paper));
    final hand = await tester.startGesture(tester.getCenter(partIn(blue)));
    await hand.moveBy(const Offset(20, 0));
    final seen = <String>[];
    for (var i = 0; i < 24; i++) {
      await hand.moveBy(const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 100));
      final thumb = tester.getRect(partIn(blue));
      final pixels = await exactPicture(tester);
      bool hasWords(double from, double to) {
        for (var y = track.center.dy - 6; y < track.center.dy + 6; y++) {
          for (var x = from; x < to; x++) {
            final color = pixels.at(Offset(x, y));
            if (contrast(color, paper) > 2) return true;
          }
        }
        return false;
      }

      seen.add(
        [
          if (hasWords(track.left + 16, thumb.left - 8)) 'behind',
          if (hasWords(thumb.right + 8, track.right - 16)) 'ahead',
        ].join(' and '),
      );
    }
    expect(seen.first, 'ahead');
    expect(seen.last, 'behind');
    expect(seen, isNot(contains('behind and ahead')));
    await hand.up();
    await tester.pumpAndSettle();
  });

  testWidgets('It says how it goes', (tester) async {
    final payment = Completer<void>();
    Set<WidgetState> states() => tester.widget<Part>(partIn(blue)).states;
    await show(tester, coloredSlide(onConfirm: () => payment.future));
    expect(states(), isEmpty);
    final hand = await slideBy(
      tester,
      260,
      onStep: () => expect(states(), contains(WidgetState.pressed)),
    );
    await hand.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Working'), findsWidgets);
    expect(states(), {WidgetState.selected});
    payment.complete();
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsWidgets);
    expect(states(), {WidgetState.selected});
  });

  testWidgets('If it fails, somebody can try it again', (tester) async {
    final errors = <Object>[];
    await show(
      tester,
      coloredSlide(
        onConfirm: () => throw const FormatException('no'),
        onError: (error, _) => errors.add(error),
      ),
    );
    final thumb = tester.getRect(partIn(blue));
    await (await slideBy(tester, 260)).up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(errors.single, isFormatException);
    final Part(:look, :states) = tester.widget<Part>(partIn(paper));
    expect(states, contains(WidgetState.error));
    final error = look.side!.color;
    expect(error.r, greaterThan(2 * error.g));
    expect(find.text('Failed'), findsWidgets);
    expect(tester.getRect(partIn(blue)), thumb);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Pay'), findsWidgets);
    expect(tester.widget<Part>(partIn(paper)).states, isEmpty);
  });

  testWidgets('Without a function for errors, Flutter reports them', (
    tester,
  ) async {
    await show(
      tester,
      coloredSlide(onConfirm: () => throw const FormatException('no')),
    );
    await (await slideBy(tester, 260)).up();
    await tester.pump();
    expect(tester.takeException(), isFormatException);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Failed'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('If the system takes the finger away, it only goes back', (
    tester,
  ) async {
    var count = 0;
    final errors = <Object>[];
    await show(
      tester,
      coloredSlide(
        onConfirm: () => count++,
        onError: (error, _) => errors.add(error),
      ),
    );
    final thumb = tester.getRect(partIn(blue));
    void nothingHappened() {
      expect(count, 0);
      expect(errors, isEmpty);
      expect(find.text('Pay'), findsNWidgets(3));
      expect(tester.widget<Part>(partIn(paper)).states, isEmpty);
    }

    for (final way in [120.0, 260.0]) {
      final hand = await slideBy(tester, way);
      expect(tester.getRect(partIn(blue)).left, greaterThan(thumb.left + 60));
      final change = await film(
        tester,
        hand.cancel,
        onFrame: (_) => nothingHappened(),
      );
      expectSmooth(change, 'It goes back after $way');
      await tester.pumpAndSettle();
      nothingHappened();
      expect(tester.getRect(partIn(blue)), thumb);
    }
    // After that, it still works.
    await (await slideBy(tester, 260)).up();
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(errors, isEmpty);
    expect(find.text('Done'), findsWidgets);
  });

  testWidgets('After that, somebody can still use the keyboard', (
    tester,
  ) async {
    var count = 0;
    await show(
      tester,
      StyledSlideToConfirm(
        label: 'Pay',
        onConfirm: () => count++,
        thumbStyle: const Style(color: blue),
        autofocus: true,
      ),
    );
    await (await slideBy(tester, 100)).cancel();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.end);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(count, 1);
  });

  testWidgets('A tap shows the place at the end, and one on that confirms it', (
    tester,
  ) async {
    var count = 0;
    await show(tester, coloredSlide(onConfirm: () => count++));
    final track = tester.getRect(slide);
    final change = await film(
      tester,
      () => tester.tapAt(tester.getCenter(partIn(blue))),
    );
    expectSmooth(change, 'It appears');
    expect(count, 0);
    // The frame around it is dashed, and as large as the thumb.
    final end = find.descendant(
      of: slide,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is StyledContainer &&
            widget.style.side?.width == 1.5 &&
            !widget.hidden,
      ),
    );
    expect(tester.getSize(end), const Size(44, 44));
    expect(tester.getRect(end).right, track.right - 4);
    await tester.tapAt(tester.getCenter(end));
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(find.text('Done'), findsWidgets);
  });

  testWidgets('The arrow keys move it, and the enter key works at the end', (
    tester,
  ) async {
    var count = 0;
    await show(
      tester,
      StyledSlideToConfirm(
        label: 'Pay',
        onConfirm: () => count++,
        autofocus: true,
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(count, 0);
    await tester.pressKey(LogicalKeyboardKey.end);
    expect(count, 0);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(count, 1);
  });

  testWidgets('Its track can close around the thumb', (tester) async {
    await show(
      tester,
      coloredSlide(
        label: 'Slide to pay for both tickets',
        style: const Style(shape: StadiumBorder(), selected: Style(width: 52)),
      ),
    );
    final hand = await slideBy(tester, 260);
    final sizes = <Size>[];
    expectSmooth(
      await film(
        tester,
        hand.up,
        onFrame: (_) => sizes.add(tester.getSize(partIn(paper))),
      ),
      'It closes',
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(partIn(paper)), const Size(52, 52));
    expect(sizes.first.width, 300);
    // The words don't get more lines on the way.
    expect({for (final Size(:height) in sizes) height}, {52});
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('It also opens again after an error, $textScale', (
      tester,
    ) async {
      await show(
        tester,
        coloredSlide(
          // With larger letters, this has two lines.
          label: 'Slide to pay for both tickets',
          onConfirm: () async {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            throw StateError('No money');
          },
          onError: (_, _) {},
          style: const Style(shape: StadiumBorder(), selected: Style(width: 0)),
        ),
        textScale: textScale,
        width: 400,
      );
      expect(tester.getSize(partIn(paper)).height, textScale == 1 ? 52 : 82);
      final full = tester.getRect(partIn(paper));
      final thumb = tester.getRect(partIn(blue));
      final hand = await slideBy(tester, 360);
      final widths = <double>[];
      final change = await film(
        tester,
        hand.up,
        frames: 90,
        onFrame: (frame) {
          final track = tester.getRect(partIn(paper));
          final now = tester.getRect(partIn(blue));
          widths.add(track.width);
          expect(track.height, full.height, reason: 'track $frame');
          expect(
            now.size.width,
            lessThanOrEqualTo(thumb.width + 0.01),
            reason: 'thumb $frame',
          );
          // It never sticks out.
          expect(
            track.inflate(0.01).expandToInclude(now),
            track.inflate(0.01),
            reason: 'thumb $frame',
          );
        },
      );
      expectSmooth(change, 'It opens');
      expect(widths.reduce(min), lessThan(thumb.width + 12));
      await tester.pumpAndSettle();
      expect(tester.getRect(partIn(paper)), full);
      expect(tester.getRect(partIn(blue)), thumb);
    });

    testWidgets('Closed, it is as large as its thumb needs, $textScale', (
      tester,
    ) async {
      await show(
        tester,
        coloredSlide(style: const Style(selected: Style(width: 0))),
        textScale: textScale,
      );
      final thumb = tester.getSize(partIn(blue));
      await (await slideBy(tester, 260)).up();
      await tester.pumpAndSettle();
      final track = tester.getRect(partIn(paper));
      expect(tester.getSize(partIn(blue)), thumb);
      expect(tester.getRect(partIn(blue)), track.deflate(4));
    });
  }

  // Its container used to remember where it was long ago.
  testWidgets('Another look never moves what is filled', (tester) async {
    tester.resize(const Size(400, 200));
    Future<void> build({double? fontSize, Color? color}) => tester.pumpWidget(
      filmed(
        app(
          SizedBox(
            width: 300,
            child: StyledSlideToConfirm(
              label: 'Pay',
              onConfirm: () {},
              style: Style(textStyle: TextStyle(fontSize: fontSize)),
              fillStyle: Style(
                color: yellow,
                textStyle: TextStyle(color: color),
              ),
            ),
          ),
          fontFamily: 'Roboto',
        ),
      ),
    );
    await build();
    // The words are still getting larger when a finger starts to move the thumb.
    await build(fontSize: 20);
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final box = tester.getRect(slide);
    final hand = await tester.startGesture(
      box.centerLeft + const Offset(26, 0),
    );
    for (var i = 0; i < 13; i++) {
      await hand.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }

    final besideWords = box.centerLeft + const Offset(190, 0);
    await build(color: red);
    for (var i = 0; i < 12; i++) {
      expect(await colorAt(tester, besideWords), yellow, reason: '$i');
      await tester.pump(const Duration(milliseconds: 16));
    }
    await hand.up();
    await tester.pumpAndSettle();
  });

  testWidgets('A lower thumb slowly gets as high as the track', (tester) async {
    const height = 20.0;
    await show(tester, coloredSlide(thumbStyle: const Style(height: height)));
    expect(tester.getSize(partIn(blue)).height, height);
    final heights = [height];
    await film(
      tester,
      () => tester.pumpWidget(
        filmed(
          app(
            SizedBox(width: 300, child: coloredSlide()),
            fontFamily: 'Roboto',
          ),
        ),
      ),
      onFrame: (_) => heights.add(tester.getSize(partIn(blue)).height),
    );
    await tester.pumpAndSettle();
    heights.add(tester.getSize(partIn(blue)).height);
    expect(heights.last, 44);
    for (var i = 1; i < heights.length; i++) {
      expect(heights[i] - heights[i - 1], inInclusiveRange(-1, 8));
    }
  });

  testWidgets('A closed track can be wider than its thumb', (tester) async {
    await show(
      tester,
      coloredSlide(
        style: const Style(selected: Style(width: 0, minWidth: 120)),
      ),
    );
    await (await slideBy(tester, 260)).up();
    await tester.pumpAndSettle();
    expect(tester.getSize(partIn(paper)).width, 120);
  });

  testWidgets('It is as high as its words need', (tester) async {
    await show(
      tester,
      coloredSlide(label: 'Slide to delete everything in this folder'),
      width: 200,
      textScale: 1.5,
    );
    final track = tester.getRect(partIn(paper));
    final words = tester.getRect(find.textContaining('Slide').at(1));
    final thumb = tester.getRect(partIn(blue));
    expect(words.height, greaterThan(60));
    expect(track, track.expandToInclude(words.inflate(8)));
    expect(thumb.right + 11.9, lessThan(words.left));
    // The thumb is a little larger along with the letters.
    expect(thumb.width, 54);
    expect(thumb.height, track.height - 8);
  });

  testWidgets('A thumb can be larger than its track', (tester) async {
    await show(
      tester,
      coloredSlide(
        thumbStyle: const Style(width: 60, height: 70, shape: CircleBorder()),
      ),
    );
    final track = tester.getRect(partIn(paper));
    final thumb = tester.getRect(partIn(blue));
    expect(track.height, 52);
    expect(thumb.size, const Size(60, 70));
    expect(thumb.center.dy, track.center.dy);
    expect(thumb.left, track.left + 4);
    await (await slideBy(tester, 260)).up();
    await tester.pumpAndSettle();
    expect(tester.getRect(partIn(blue)).right, track.right - 4);
  });

  testWidgets('It has the shape of the buttons, but not their size', (
    tester,
  ) async {
    const shape = StadiumBorder();
    await show(
      tester,
      coloredSlide(),
      theme: const StyledThemeData(
        button: Style(shape: shape, height: 90, padding: EdgeInsets.all(30)),
      ),
    );
    final hand = await slideBy(
      tester,
      100,
      onStep: () {
        for (final color in [paper, yellow, blue]) {
          expect(tester.widget<Part>(partIn(color)).look.shape, shape);
        }
      },
    );
    expect(tester.getSize(slide), const Size(300, 52));
    await hand.up();
    await tester.pumpAndSettle();
  });

  testWidgets('What nobody can undo has the color of errors', (tester) async {
    await show(
      tester,
      StyledSlideToConfirm(
        label: 'Erase',
        onConfirm: () {},
        isDestructiveAction: true,
      ),
      theme: const StyledThemeData(errorColor: green, accentColor: blue),
    );
    expect(partIn(green), findsOne);
    expect(partIn(blue), findsNothing);
  });

  testWidgets('It has the colors of the buttons', (tester) async {
    const theme = StyledThemeData(
      button: Style(
        color: blue,
        textStyle: TextStyle(color: yellow),
      ),
      secondaryButton: Style(color: paper),
      destructiveButton: Style(color: green),
    );
    await show(
      tester,
      StyledSlideToConfirm(label: 'Pay', onConfirm: () {}),
      theme: theme,
    );
    expect(partIn(paper), findsOne);
    expect(tester.widget<Part>(partIn(blue)).look.textStyle!.color, yellow);
    await show(
      tester,
      StyledSlideToConfirm(
        label: 'Erase',
        onConfirm: () {},
        isDestructiveAction: true,
      ),
      theme: theme,
    );
    expect(partIn(green), findsOne);
    expect(partIn(blue), findsNothing);
  });

  testWidgets('What nobody can undo never has the colors of anything else', (
    tester,
  ) async {
    Widget erase({Style thumbStyle = const Style()}) => StyledSlideToConfirm(
      label: 'Erase',
      onConfirm: () {},
      isDestructiveAction: true,
      thumbStyle: thumbStyle,
    );
    const theme = StyledThemeData(
      errorColor: green,
      slideToConfirmFill: Style(color: yellow),
      slideToConfirmThumb: Style(color: blue, shape: CircleBorder()),
    );
    await show(tester, erase(), theme: theme);
    for (final color in [blue, yellow]) {
      expect(partIn(color), findsNothing);
    }
    // It still has the form that the theme wants.
    expect(tester.widget<Part>(partIn(green)).look.shape, const CircleBorder());

    // Its own style is only for this one.
    await show(
      tester,
      erase(thumbStyle: const Style(color: red)),
      theme: theme,
    );
    expect(partIn(red), findsOne);
  });

  for (final track in const [
    ink,
    yellow,
    Color(0xFF1E3A8A),
    Color(0xFF9D174D),
  ]) {
    final name = track.toARGB32().toRadixString(16);
    testWidgets('An error can be read on a track of any color, $name', (
      tester,
    ) async {
      await show(
        tester,
        StyledSlideToConfirm(
          label: 'Pay',
          onConfirm: () => throw StateError('No money'),
          onError: (_, _) {},
          thumbStyle: const Style(color: blue),
        ),
        theme: StyledThemeData(secondaryButton: Style(color: track)),
      );
      final hand = await slideBy(tester, 248);
      await hand.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final color = tester.textStyleOf('Failed').color!;
      expect(isReadable(color, track), isTrue, reason: '$color');
      await tester.pumpAndSettle();
    });
  }
}
