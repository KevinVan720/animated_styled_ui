import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/written.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/seen.dart';

/// One frame.
const _frame = Duration(milliseconds: 16);

/// Always as fast, so that a test knows where everything is.
const _motion = StyleMotion.curve(Duration(milliseconds: 160), Curves.linear);

/// The time after which words with this motion are half there.
const _half = Duration(milliseconds: 80);

// Each letter is a block of 14 by 14 pixels in these tests.
void main() {
  final component = find.byType(StyledArrivingText);
  final cursor = find.descendant(
    of: find.byType(Written),
    matching: find.byType(StyledContainer),
  );

  RenderParagraph paragraph(WidgetTester tester) => tester.renderObject(
    find.descendant(of: component, matching: find.bySubtype<RichText>()).first,
  );

  /// What somebody can read, also if it is still on its way.
  String shown(WidgetTester tester) =>
      paragraph(tester).text.toPlainText(includeSemanticsLabels: false);

  /// Where some of the letters stand.
  Rect placeOf(WidgetTester tester, String letters) {
    final text = paragraph(tester), start = shown(tester).indexOf(letters);
    final boxes = text.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: start + letters.length),
    );
    return MatrixUtils.transformRect(
      text.getTransformTo(null),
      [for (final box in boxes) box.toRect()]
          .reduce((a, b) => a.expandToInclude(b)),
    );
  }

  /// A page with something at its top, with 50 pixels around it.
  Widget around(
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    double? width,
    bool disableAnimations = false,
    StyledThemeData? theme,
  }) => filmed(
    app(
      isCentered: false,
      direction: direction,
      textScale: textScale,
      disableAnimations: disableAnimations,
      theme: theme,
      Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsets.all(50),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width ?? double.infinity),
            child: child,
          ),
        ),
      ),
    ),
  );

  Widget page(
    String text, {
    bool done = false,
    bool isNew = false,
    Style style = const Style(motion: _motion),
    Style? cursorStyle,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    double? width,
    bool disableAnimations = false,
    StyledThemeData? theme,
  }) => around(
    direction: direction,
    textScale: textScale,
    width: width,
    disableAnimations: disableAnimations,
    theme: theme,
    StyledArrivingText(
      text,
      done: done,
      isNew: isNew,
      style: style,
      cursorStyle: cursorStyle,
    ),
  );

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(page);
    await tester.pumpAndSettle();
  }

  group('The last word', () {
    testWidgets('only comes when it is complete', (tester) async {
      await tester.pumpWidget(page('The fir'));
      expect(shown(tester), 'The ');
      await tester.pumpWidget(page('The first tr'));
      expect(shown(tester), 'The first ');
      await tester.pumpWidget(page('The first train', done: true));
      expect(shown(tester), 'The first train');
      await tester.pumpAndSettle();
    });
  });

  group('Words come from', () {
    /// Shows a page on which a word is half there, as an [e2e] from its hidden
    /// look. It is as wide as six letters, with the space at its end.
    Future<Rect> comeFrom(WidgetTester tester, Style hidden) async {
      final style = Style(motion: _motion, hidden: hidden);
      await tester.pumpWidget(page('One ', style: style, cursorStyle: _none));
      await tester.pumpWidget(
        page('One three ', style: style, cursorStyle: _none),
      );
      await tester.pump(_half);
      return placeOf(tester, 'three ');
    }

    /// Everything around is where it stays, and the word gets there.
    Future<void> expectToStay(WidgetTester tester) async {
      final one = placeOf(tester, 'One').center;
      expect(await colorAt(tester, one), ink);
      await tester.pumpAndSettle();
      expect(await colorAt(tester, one), ink);
      final three = placeOf(tester, 'three');
      for (final place in [
        three.topLeft + const Offset(2, 2),
        three.center,
        three.bottomRight - const Offset(3, 3),
      ]) {
        expect(await colorAt(tester, place), ink);
      }
    }

    testWidgets('an opacity', (tester) async {
      final place = await comeFrom(tester, const Style(opacity: 0.4));
      // It also comes from below if nothing says how it moves.
      final color = await colorAt(tester, place.center);
      expect(
        color,
        isSameColorAs(Color.lerp(paper, ink, 0.7)!, threshold: .02),
      );
      await expectToStay(tester);
    });

    testWidgets('an offset', (tester) async {
      final place = await comeFrom(
        tester,
        const Style(opacity: 1, offset: Offset(0, 40)),
      );
      expect(await colorAt(tester, place.center), paper);
      expect(await colorAt(tester, place.center + const Offset(0, 20)), ink);
      await expectToStay(tester);
    });

    testWidgets('an offset as a share of their size', (tester) async {
      final place = await comeFrom(
        tester,
        const Style(opacity: 1, offsetFraction: Offset(0, -2)),
      );
      expect(await colorAt(tester, place.center), paper);
      expect(await colorAt(tester, place.center - const Offset(0, 14)), ink);
      await expectToStay(tester);
    });

    testWidgets('a scale', (tester) async {
      final place = await comeFrom(tester, const Style(opacity: 1, scale: 0));
      expect(await colorAt(tester, place.center), ink);
      expect(
        await colorAt(tester, place.centerLeft + const Offset(18, 0)),
        paper,
      );
      expect(
        await colorAt(tester, place.centerLeft + const Offset(24, 0)),
        ink,
      );
      await expectToStay(tester);
    });

    testWidgets('a scale around a corner', (tester) async {
      final place = await comeFrom(
        tester,
        const Style(
          opacity: 1,
          scale: 0,
          transformAlignment: AlignmentDirectional.bottomStart,
        ),
      );
      expect(
        await colorAt(tester, place.bottomLeft + const Offset(3, -4)),
        ink,
      );
      expect(await colorAt(tester, place.topLeft + const Offset(3, 4)), paper);
      await expectToStay(tester);
    });

    testWidgets('some turns', (tester) async {
      final place = await comeFrom(tester, const Style(opacity: 1, turns: 0.5));
      final center = place.center;
      expect(await colorAt(tester, center - const Offset(0, 25)), ink);
      expect(await colorAt(tester, center - const Offset(25, 0)), paper);
      await expectToStay(tester);
    });

    testWidgets('a color', (tester) async {
      final place = await comeFrom(
        tester,
        const Style(opacity: 1, textStyle: TextStyle(color: red)),
      );
      final color = await colorAt(tester, place.center);
      expect(color, isSameColorAs(Color.lerp(ink, red, 0.5)!, threshold: .02));
      await expectToStay(tester);
    });

    testWidgets('a box, and somebody can read them in there', (tester) async {
      const hidden = Style(opacity: 1, offset: Offset.zero, color: blue);
      final place = await comeFrom(tester, hidden);
      // There is no letter at the end, only a space.
      final end = place.centerRight - const Offset(5, 0);
      expect(
        await colorAt(tester, end),
        isSameColorAs(Color.lerp(paper, blue, 0.5)!, threshold: .02),
      );
      expect(
        await colorAt(tester, place.center),
        isSameColorAs(Color.lerp(ink, paper, 0.5)!, threshold: .02),
      );
      await expectToStay(tester);
      expect(await colorAt(tester, end), paper);
    });

    testWidgets('a box with another shape', (tester) async {
      final place = await comeFrom(
        tester,
        const Style(
          opacity: 1,
          offset: Offset.zero,
          color: yellow,
          shape: StadiumBorder(),
          textStyle: TextStyle(color: Color(0x00000000)),
        ),
      );
      final right = place.centerRight;
      expect(await colorAt(tester, right - const Offset(2, 0)), isNot(paper));
      expect(await colorAt(tester, right - const Offset(2, -6)), paper);
      await expectToStay(tester);
    });

    testWidgets('below without any style, while they fade in', (tester) async {
      await tester.pumpWidget(page('One ', style: const Style()));
      await tester.pumpWidget(page('One three ', style: const Style()));
      await tester.pump(const Duration(milliseconds: 30));
      final place = placeOf(tester, 'three');
      final early = await colorAt(tester, place.center);
      expect(early, isNot(anyOf(ink, paper)));
      // The letters are blocks, so they are too low by some pixels.
      expect(
        await colorAt(tester, place.bottomCenter + const Offset(0, 1)),
        isNot(paper),
      );
      await tester.pumpAndSettle();
      expect(await colorAt(tester, place.center), ink);
      expect(
        await colorAt(tester, place.bottomCenter + const Offset(0, 1)),
        paper,
      );
    });
  });

  group('The words that it starts with', () {
    testWidgets('are just there', (tester) async {
      await tester.pumpWidget(page('One two '));
      expect(await colorAt(tester, placeOf(tester, 'two').center), ink);
    });

    testWidgets('also come in if it is new', (tester) async {
      await tester.pumpWidget(page('One two ', isNew: true));
      expect(await colorAt(tester, placeOf(tester, 'two').center), paper);
      // The cursor sets out with them.
      expect(tester.getTopLeft(cursor).dx, 50);
      await tester.pumpAndSettle();
      expect(await colorAt(tester, placeOf(tester, 'two').center), ink);
      expect(tester.getTopLeft(cursor).dx, 50 + 8 * 14);
    });
  });

  testWidgets('What is written over keeps everything that is the same', (
    tester,
  ) async {
    await tester.pumpWidget(page('One two four '));
    await tester.pumpWidget(page('One two three '));
    await tester.pump(_frame);
    expect(await colorAt(tester, placeOf(tester, 'two').center), ink);
    expect(await colorAt(tester, placeOf(tester, 'three').center), isNot(ink));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(cursor).dx, 50 + 14 * 14);
  });

  group('The cursor', () {
    testWidgets('is a small dot after the last word', (tester) async {
      await tester.pumpWidget(page('One two '));
      final rect = tester.getRect(cursor), text = placeOf(tester, 'One two ');
      expect(rect.left, text.right);
      expect(rect.center.dy, text.center.dy);
      final style = tester.styleNow(cursor);
      expect((style.width, style.height), (7, 7));
      expect(style.shape, const CircleBorder());
      expect(rect.width, 7 + 7 / 4);
    });

    testWidgets('is as large as the letters', (tester) async {
      await tester.pumpWidget(page('One two ', textScale: 2));
      expect(tester.styleNow(cursor).width, 14);
      await tester.pumpWidget(
        page('One ', style: const Style(textStyle: TextStyle(fontSize: 40))),
      );
      await tester.pumpAndSettle();
      expect(tester.styleNow(cursor).width, 20);
      await tester.pumpWidget(
        app(
          const StyledArrivingText.rich(
            TextSpan(text: 'One ', style: TextStyle(fontSize: 60)),
            done: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.styleNow(cursor).width, 30);
    });

    testWidgets('is on the other side from right to left', (tester) async {
      const direction = TextDirection.rtl;
      await tester.pumpWidget(page('واحد اثنان ', direction: direction));
      expect(tester.getRect(cursor).right, placeOf(tester, 'واحد اثنان ').left);
      // Also after words that somebody reads from left to right.
      await tester.pumpWidget(page('واحد one two ', direction: direction));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(cursor).right,
        placeOf(tester, 'واحد one two ').left,
      );
    });

    testWidgets('is after a letter that has several parts', (tester) async {
      // The last letter only comes when it is clear that nothing is added to it.
      for (final text in ['𠮷𠮷𠮷', 'ที่นี่นี้']) {
        await tester.pumpWidget(page(text));
        await tester.pumpAndSettle();
        final letters = shown(tester);
        expect(letters, text.characters.skipLast(1).string);
        expect(tester.getRect(cursor).left, placeOf(tester, letters).right);
        expect(tester.getRect(cursor).left, greaterThan(60));
      }
    });

    testWidgets('is where the text will begin, before that', (tester) async {
      await tester.pumpWidget(page(''));
      expect(tester.getRect(cursor).left, 50);
      expect(tester.getRect(cursor).center.dy, 50 + 14 / 2);
      expect(tester.getSize(component).height, 14);
      const middle = Style(width: 200, textAlign: TextAlign.center);
      await tester.pumpWidget(page('', style: middle));
      await tester.pumpAndSettle();
      expect(tester.getRect(cursor).center.dx, 150);
      await tester.pumpWidget(page('One ', style: middle));
      await tester.pumpAndSettle();
      expect(tester.getRect(cursor).left, placeOf(tester, 'One ').right);
    });

    testWidgets('goes along with new words', (tester) async {
      await tester.pumpWidget(page('One '));
      await tester.pumpWidget(page('One two three '));
      final places = [tester.getRect(cursor).left];
      await tester.everyFrame(() {
        places.add(tester.getRect(cursor).left);
      });
      expect(places.first, 50 + 4 * 14);
      expect(places.last, 50 + 14 * 14);
      for (var i = 1; i < places.length; i++) {
        expect(
          places[i] - places[i - 1],
          inInclusiveRange(0, 40),
          reason: '$places',
        );
      }
    });

    testWidgets('goes on when there are more words on the way', (tester) async {
      await tester.pumpWidget(page('One '));
      final places = [tester.getRect(cursor).left];
      for (final text in [
        'One two ',
        'One two three ',
        'One two three four ',
      ]) {
        await tester.pumpWidget(page(text));
        for (var i = 0; i < 4; i++) {
          await tester.pump(_frame);
          places.add(tester.getRect(cursor).left);
        }
      }
      for (var i = 1; i < places.length; i++) {
        expect(
          places[i] - places[i - 1],
          inInclusiveRange(-0.01, 45),
          reason: '$places',
        );
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(cursor).left, 50 + 19 * 14);
    });

    testWidgets('gets smaller at the end of a line, and larger on the next', (
      tester,
    ) async {
      // There is space for ten letters.
      await show(tester, page('One two ', width: 140));
      await tester.pumpWidget(page('One two three six ', width: 150));
      var before = tester.paintedRectOf(cursor);
      var smallest = before.width;
      await tester.everyFrame(() {
        final now = tester.paintedRectOf(cursor);
        if (now.width < smallest) smallest = now.width;
        if ((now.center.dy - before.center.dy).abs() > 1) {
          expect(now.width, lessThan(5));
          expect(before.width, lessThan(5));
        }
        before = now;
      });
      expect(smallest, lessThan(4));
      expect(before.top, greaterThan(50 + 14));
      expect(before.width, moreOrLessEquals(7 + 7 / 4));
    });

    testWidgets('has its own line if there is no space for it', (tester) async {
      await tester.pumpWidget(page('One two th', width: 8 * 14));
      expect(tester.getRect(cursor).left, 50);
      expect(tester.getRect(cursor).center.dy, 50 + 14 * 1.5);
      expect(tester.getSize(component), const Size(8 * 14, 28));
      // The next word is on the same line.
      await tester.pumpWidget(page('One two three ', width: 8 * 14));
      final places = [tester.getRect(cursor)];
      await tester.everyFrame(() => places.add(tester.getRect(cursor)));
      for (var i = 1; i < places.length; i++) {
        expect(places[i].center.dy, 50 + 14 * 1.5);
        expect(places[i].width, moreOrLessEquals(7 + 7 / 4));
        expect(places[i].left - places[i - 1].left, inInclusiveRange(0, 40));
      }
      expect(places.last.left, moreOrLessEquals(50 + 6 * 14));
    });

    testWidgets('gives its line back when the text is done', (tester) async {
      await tester.pumpWidget(page('One two th', width: 8 * 14));
      await tester.pumpWidget(page('One two ', width: 8 * 14, done: true));
      await tester.pumpAndSettle();
      expect(tester.getSize(component), const Size(8 * 14, 14));
    });

    testWidgets('slowly goes away when the text is done', (tester) async {
      await show(tester, page('One two '));
      await tester.pumpWidget(page('One two three', done: true));
      final seen = [tester.visibilityOf(cursor)];
      await tester.everyFrame(() {
        if (tester.any(cursor)) seen.add(tester.visibilityOf(cursor));
      });
      expect(cursor, findsNothing);
      expect(seen.first, 1);
      expect(seen.length, greaterThan(6));
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i - 1] - seen[i], inInclusiveRange(0, 0.4));
      }
      await tester.pumpAndSettle();
      expect(tester.getSize(component), const Size(13 * 14, 14));
    });

    testWidgets('comes back if there is more', (tester) async {
      await tester.pumpWidget(page('One two', done: true));
      expect(cursor, findsNothing);
      await tester.pumpWidget(page('One two three '));
      await tester.pump(_frame);
      expect(tester.visibilityOf(cursor), inExclusiveRange(0, 0.6));
      await tester.pumpAndSettle();
      expect(tester.visibilityOf(cursor), 1);
      // Also while it goes away.
      await tester.pumpWidget(page('One two three ', done: true));
      await tester.pump(_frame);
      await tester.pump(_frame * 3);
      final left = tester.visibilityOf(cursor);
      expect(left, inExclusiveRange(0, 1));
      await tester.pumpWidget(page('One two three '));
      await tester.pump(_frame);
      expect(tester.visibilityOf(cursor), closeTo(left, 0.3));
      await tester.pumpAndSettle();
      expect(tester.visibilityOf(cursor), 1);
    });

    testWidgets('can be anything', (tester) async {
      const style = Style(
        width: 2,
        height: double.infinity,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(),
        color: red,
      );
      await show(tester, page('One two ', cursorStyle: style));
      final rect = tester.getRect(cursor);
      expect(rect, const Rect.fromLTWH(50 + 8 * 14, 50, 2, 14));
      expect(await colorAt(tester, rect.center), red);
      await tester.pumpWidget(
        page(
          'One two ',
          theme: const StyledThemeData(arrivingCursor: style),
          cursorStyle: const Style(color: blue),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(cursor), rect);
      expect(await colorAt(tester, rect.center), blue);
    });

    testWidgets('moves to another look', (tester) async {
      await tester.pumpWidget(page('One '));
      await tester.pumpWidget(
        page(
          'One ',
          cursorStyle: const Style(
            width: 14,
            height: 14,
            shape: RoundedRectangleBorder(),
            motion: _motion,
          ),
        ),
      );
      await tester.pump(_half);
      expect(tester.styleNow(cursor).width, moreOrLessEquals(10.5));
      await tester.pumpAndSettle();
      expect(tester.styleNow(cursor).width, 14);
    });
  });

  group('Its place', () {
    testWidgets('grows slowly with a new line', (tester) async {
      await tester.pumpWidget(page('One two ', width: 150));
      final sizes = [tester.getSize(component)];
      await tester.pumpWidget(page('One two three six ', width: 150));
      await tester.everyFrame(() => sizes.add(tester.getSize(component)));
      expect(sizes.first, const Size(8 * 14 + 7 + 7 / 4, 14));
      expect(sizes.last, const Size(150, 28));
      for (var i = 1; i < sizes.length; i++) {
        final Offset(:dx, :dy) = sizes[i] - sizes[i - 1] as Offset;
        expect(dx, inInclusiveRange(0, 5), reason: '$sizes');
        expect(dy, inInclusiveRange(0, 3), reason: '$sizes');
      }
    });

    testWidgets('takes more or less space at once', (tester) async {
      await show(tester, page('One two three ', width: 150));
      expect(tester.getSize(component), const Size(150, 28));
      await tester.pumpWidget(page('One two three ', width: 230));
      expect(tester.getSize(component), const Size(14 * 14 + 7 + 7 / 4, 14));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('has space for the cursor in a box that is as wide as it', (
      tester,
    ) async {
      Widget page(Widget Function(Widget text) around) =>
          app(around(const StyledArrivingText('One two ', done: false)));
      await tester.pumpWidget(page((text) => IntrinsicWidth(child: text)));
      expect(tester.getSize(component), const Size(8 * 14 + 7 + 7 / 4, 14));
      expect(tester.getRect(cursor).left, placeOf(tester, 'One two ').right);
      await tester.pumpWidget(
        page(
          (text) => SizedBox(
            width: 8 * 14,
            child: IntrinsicHeight(child: text),
          ),
        ),
      );
      expect(tester.getSize(component), const Size(8 * 14, 28));
    });

    testWidgets('stands on the same line as the texts beside it', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('beside', style: TextStyle(fontSize: 40)),
              StyledArrivingText('One two ', done: false),
            ],
          ),
        ),
      );
      expect(
        placeOf(tester, 'One').bottom - 14 / 4,
        moreOrLessEquals(tester.getRect(find.text('beside')).bottom - 40 / 4),
      );
    });
  });

  testWidgets('Its look is around the text', (tester) async {
    const theme = StyledThemeData(
      arrivingText: Style(color: blue, padding: EdgeInsets.all(20)),
    );
    await tester.pumpWidget(page('One ', theme: theme));
    expect(await colorAt(tester, const Offset(55, 55)), blue);
    expect(placeOf(tester, 'One').topLeft, const Offset(70, 70));
    // One color is enough: everybody can read the text, and see the cursor.
    expect(await colorAt(tester, placeOf(tester, 'One').center), paper);
    expect(
      contrast(tester.styleNow(cursor).color!, blue),
      greaterThanOrEqualTo(3),
    );
    await tester.pumpWidget(
      page(
        'One ',
        theme: theme,
        style: const Style(color: yellow),
      ),
    );
    await tester.pumpAndSettle();
    expect(await colorAt(tester, placeOf(tester, 'One').center), ink);
  });

  group('With other styles', () {
    testWidgets('a link still works', (tester) async {
      var taps = 0;
      final link = TapGestureRecognizer()..onTap = () => taps++;
      addTearDown(link.dispose);
      Widget page(bool hasMore) => app(
        StyledArrivingText.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'See '),
              TextSpan(text: 'here', recognizer: link),
              TextSpan(text: hasMore ? ' for more ' : ' '),
            ],
          ),
          done: false,
        ),
      );
      await tester.pumpWidget(page(false));
      await tester.tapAt(placeOf(tester, 'here').center);
      expect(taps, 1);
      await tester.tapAt(placeOf(tester, 'See').center);
      expect(taps, 1);
      await tester.pumpWidget(page(true));
      await tester.pumpAndSettle();
      await tester.tapAt(placeOf(tester, 'here').center);
      expect(taps, 2);
    });

    /// A text with something in it that somebody can press, and [end] after it.
    Widget pressed(Widget child, {String end = ' ', bool hasIt = true}) =>
        around(
          StyledArrivingText.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Press '),
                if (hasIt) ...[
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: child,
                  ),
                  TextSpan(text: end),
                ],
              ],
            ),
            done: false,
            style: const Style(
              motion: _motion,
              hidden: Style(opacity: 0, offset: Offset(0, 40)),
            ),
          ),
        );

    testWidgets('a widget comes in along with its words', (tester) async {
      const box = SizedBox(
        width: 14,
        height: 14,
        child: ColoredBox(color: red),
      );
      await tester.pumpWidget(pressed(box, hasIt: false));
      await tester.pumpWidget(pressed(box));
      final place = tester.getCenter(find.byType(ColoredBox).last);
      final seen = <(double, double)>[];
      for (var i = 0; i < 12; i++) {
        await tester.pump(_frame);
        // How far below it is in this frame.
        final below = (40 * (1 - (i + 1) / 10)).clamp(0.0, 40.0);
        final color = await colorAt(tester, place + Offset(0, below));
        seen.add((below, 1 - (color.g - red.g) / (paper.g - red.g)));
      }
      final visible = [for (final (_, visible) in seen) visible];
      expect(visible.first, 0);
      expect(visible.last, moreOrLessEquals(1, epsilon: 0.01));
      for (var i = 1; i < visible.length; i++) {
        expect(
          visible[i] - visible[i - 1],
          inInclusiveRange(-0.01, 0.25),
          reason: '$seen',
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('a widget works, and keeps its state', (tester) async {
      final counter = Keeper(
        0,
        builder: (count, onChanged) => StyledButton(
          onPressed: () => onChanged(count + 1),
          child: Text('$count'),
        ),
      );
      await tester.pumpWidget(pressed(counter));
      await tester.tap(find.text('0'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(pressed(counter, end: ' for more '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 2);
    });

    testWidgets('a widget has its size in a box that is as wide as it', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const IntrinsicWidth(
            child: StyledArrivingText.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'One '),
                  WidgetSpan(child: SizedBox(width: 30, height: 10)),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: Text('two'),
                  ),
                  TextSpan(text: ' '),
                ],
              ),
              done: false,
            ),
          ),
        ),
      );
      expect(
        tester.getSize(component),
        const Size(30 + 8 * 14 + 7 + 7 / 4, 14),
      );
    });
  });

  group('A screen reader', () {
    testWidgets('says all of the text, and nothing for the cursor', (
      tester,
    ) async {
      List<String> heard() => [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ];
      await tester.pumpWidget(page('One two '));
      expect(heard(), ['One two ']);
      // Also while words are on their way.
      await tester.pumpWidget(page('One two three '));
      await tester.pump(_frame);
      expect(heard(), ['One two three ']);
      await tester.pumpAndSettle();
    });

    testWidgets('finds the links', (tester) async {
      final link = TapGestureRecognizer()..onTap = () {};
      addTearDown(link.dispose);
      await tester.pumpWidget(
        app(
          StyledArrivingText.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'See '),
                TextSpan(text: 'here', recognizer: link),
                const TextSpan(text: ' '),
              ],
            ),
            done: false,
          ),
        ),
      );
      expect(
        tester.heard('here'),
        isSemantics(label: 'here', isLink: true, hasTapAction: true),
      );
    });
  });

  group('With less motion', () {
    testWidgets('new words are there at once', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(page('One '));
      await tester.pumpWidget(page('One two '));
      await tester.pump();
      expect(await colorAt(tester, placeOf(tester, 'two').center), ink);
      expect(tester.getRect(cursor).left, 50 + 8 * 14);
      expect(tester.getSize(component).width, 8 * 14 + 7 + 7 / 4);
      await tester.pumpAndSettle();
    });

    testWidgets('the cursor only fades', (tester) async {
      tester.wantLessMotion();
      await show(tester, page('One '));
      final rect = tester.paintedRectOf(cursor);
      await tester.pumpWidget(page('One ', done: true));
      final seen = {tester.visibilityOf(cursor)};
      await tester.everyFrame(() {
        if (!tester.any(cursor)) return;
        seen.add(tester.visibilityOf(cursor));
        expect(tester.paintedRectOf(cursor), rect);
      });
      expect(cursor, findsNothing);
      expect(seen.length, greaterThan(4));
    });

    testWidgets('and with no animations, everything is there at once', (
      tester,
    ) async {
      await tester.pumpWidget(page('One ', disableAnimations: true));
      await tester.pumpWidget(
        page('One two', done: true, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump();
      expect(await colorAt(tester, placeOf(tester, 'two').center), ink);
      expect(cursor, findsNothing);
      expect(tester.getSize(component).width, 7 * 14);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('Nothing is built or laid out again while words come in', (
    tester,
  ) async {
    await tester.pumpWidget(page('One two three ', width: 140));
    await tester.pumpWidget(page('One two three four five ', width: 140));
    // The place grows first.
    await tester.pump(_frame * 7);
    final built = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => built.add(element.widget);
    final text = paragraph(tester);
    try {
      var frames = 0;
      await tester.everyFrame(() {
        expect(text.debugNeedsLayout, isFalse);
        frames++;
      });
      expect(frames, greaterThan(3));
      expect(built, isEmpty);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
  });

  testWidgets('It can go away while words come in', (tester) async {
    await tester.pumpWidget(page('One '));
    await tester.pumpWidget(page('One two three ', done: true));
    await tester.pump(_half);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
  });

  testWidgets('It gets another look while words come in', (tester) async {
    await tester.pumpWidget(page('One '));
    await tester.pumpWidget(page('One three '));
    await tester.pump(_half);
    await tester.pumpWidget(
      page('One three ', style: const Style(padding: EdgeInsets.all(20))),
    );
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'One').topLeft, const Offset(70, 70));
    expect(await colorAt(tester, placeOf(tester, 'three').center), ink);
    expect(tester.getRect(cursor).left, 70 + 10 * 14);
  });
}

/// A cursor that nobody can see.
const _none = Style(opacity: 0);
