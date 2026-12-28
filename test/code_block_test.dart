import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/code_lines.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/seen.dart';

/// Always as fast, so that a test knows where everything is.
const _motion = StyleMotion.curve(Duration(milliseconds: 160), Curves.linear);

/// The time after which everything with this motion is half there.
const _half = Duration(milliseconds: 80);

const _slow = Style(motion: _motion);

const _change = [
  RawCodeLine('one'),
  RawCodeLine('two', change: RawLineChange.removed),
  RawCodeLine('three', change: RawLineChange.added),
];

// Each letter is a block of 13 by 13 pixels in these tests, in a line of 20.
void main() {
  final block = find.byType(StyledCodeBlock);
  final button = find.byType(InnerButton);

  Finder glyph(RawGlyph role) => find.byWidgetPredicate(
    (widget) => widget is StyledGlyph && widget.role == role,
  );

  /// The boxes behind the lines.
  final boxes = find.byElementPredicate(
    (element) =>
        element.widget is Part &&
        element.findAncestorWidgetOfExactType<CodeLines>() != null &&
        element.findAncestorWidgetOfExactType<WithScrollbar>() == null,
  );

  /// What the box behind a line looks like now. It is the only one there.
  final box = find.descendant(
    of: boxes,
    matching: find.byType(StyledContainer),
  );

  /// How far the lines are scrolled to the side.
  ScrollPosition position(WidgetTester tester) => tester
      .stateList<ScrollableState>(
        find.descendant(of: block, matching: find.byType(Scrollable)),
      )
      .map((it) => it.position)
      .singleWhere((it) => it.axis == Axis.horizontal);

  /// A page with a code block at its top, 50 pixels from its edges, that can be
  /// 300 pixels wide.
  Widget page(
    Widget block, {
    double width = 300,
    double height = 500,
    bool isDark = false,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    bool disableAnimations = false,
    StyledThemeData? theme,
  }) => filmed(
    app(
      isDark: isDark,
      direction: direction,
      textScale: textScale,
      disableAnimations: disableAnimations,
      theme: theme,
      isCentered: false,
      fontFamily: 'Page',
      Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.all(50),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width, maxHeight: height),
            child: block,
          ),
        ),
      ),
    ),
  );

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(page);
    await tester.pumpAndSettle();
  }

  /// What somebody has copied. The tests have no clipboard of their own.
  late List<String> copies;
  setUp(() {
    copies = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copies.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
  });

  group('The box', () {
    testWidgets('is as high as its lines', (tester) async {
      await show(tester, page(const StyledCodeBlock('one\ntwo')));
      expect(tester.getRect(block), const Rect.fromLTWH(50, 50, 300, 64));
      expect(tester.getRect(find.text('one')).left, 62);
      expect(tester.getRect(find.text('one')).top, 62);
      expect(tester.getRect(find.text('two')).top, 82);
      await show(tester, page(const StyledCodeBlock('one\ntwo\nthree')));
      expect(tester.getSize(block).height, 84);
    });

    testWidgets('has a line for a code without any letters', (tester) async {
      await show(tester, page(const StyledCodeBlock('')));
      expect(tester.getSize(block).height, 44);
      await show(tester, page(const StyledCodeBlock.lines([])));
      expect(tester.takeException(), isNull);
      await show(tester, page(const StyledCodeBlock('one')));
      expect(tester.getSize(block).height, 44);
    });

    testWidgets('grows when there are more lines', (tester) async {
      await show(tester, page(const StyledCodeBlock('one', style: _slow)));
      await tester.pumpWidget(
        page(const StyledCodeBlock('one\ntwo', style: _slow)),
      );
      expect(tester.getSize(block).height, 44);
      await tester.pump();
      await tester.pump(_half);
      expect(tester.getSize(block).height, moreOrLessEquals(54));
      await tester.pumpAndSettle();
      expect(tester.getSize(block).height, 64);
    });

    testWidgets('has a usual width if there is no limit', (tester) async {
      await show(
        tester,
        page(const Row(children: [StyledCodeBlock('one two three four five')])),
      );
      expect(tester.getSize(block).width, 240);
      expect(position(tester).maxScrollExtent, greaterThan(0));
    });

    testWidgets('can be as wide as its lines', (tester) async {
      await show(
        tester,
        page(
          const IntrinsicWidth(
            child: StyledCodeBlock('one\nthree', lineNumbers: true),
          ),
        ),
      );
      // The padding, the numbers, the letters, and the button.
      expect(tester.getSize(block).width, 12 + 3 * 13 + 5 * 13 + 40.5);
      expect(position(tester).maxScrollExtent, 0);
    });

    testWidgets('has the font of a code, and that of a style', (tester) async {
      await show(tester, page(const StyledCodeBlock('one', label: 'a.dart')));
      final style = tester.textStyleOf('one');
      expect(style.fontFamily, 'Menlo');
      expect(style.fontFamilyFallback, contains('monospace'));
      // The label isn't code.
      expect(tester.textStyleOf('a.dart').fontFamily, 'Page');
      await show(
        tester,
        page(
          theme: const StyledThemeData(
            codeBlock: Style(textStyle: TextStyle(fontFamily: 'Mine')),
          ),
          const StyledCodeBlock(
            'one',
            lineNumbers: true,
            style: Style(
              padding: EdgeInsets.all(20),
              textStyle: TextStyle(fontSize: 20, height: 1.5, color: blue),
            ),
          ),
        ),
      );
      for (final text in ['one', '1']) {
        expect(tester.textStyleOf(text).fontFamily, 'Mine');
        expect(tester.textStyleOf(text).fontSize, 20);
      }
      expect(tester.textStyleOf('one').color, blue);
      expect(tester.getSize(block).height, 20 + 30 + 20);
      expect(tester.getRect(find.text('one')).left, 50 + 20 + 3 * 20);
    });

    testWidgets('begins its lines at the side, also if the page is centered', (
      tester,
    ) async {
      await show(
        tester,
        page(
          DefaultTextStyle.merge(
            textAlign: TextAlign.center,
            child: const StyledCodeBlock('one\nthree', wrap: true),
          ),
        ),
      );
      expect(await colorAt(tester, const Offset(62 + 6, 62 + 10)), ink);
    });
  });

  group('The label', () {
    const plain = StyledCodeBlock('one', style: _slow);
    const labeled = StyledCodeBlock('one', label: 'a.dart', style: _slow);

    testWidgets('is above the code, beside the button', (tester) async {
      await show(tester, page(labeled));
      expect(tester.getSize(block).height, 44 + 20 + 12);
      expect(tester.getRect(find.text('a.dart')).left, 62);
      expect(tester.getRect(find.text('a.dart')).center.dy, 50 + 22);
      expect(tester.getRect(button).center.dy, 50 + 22);
      expect(tester.getRect(find.text('one')).top, 50 + 44);
    });

    testWidgets('comes and goes', (tester) async {
      await show(tester, page(plain));
      for (final (child, first, last) in [(labeled, 44, 76), (plain, 76, 44)]) {
        await tester.pumpWidget(page(child));
        await tester.pump(_half);
        expect(
          tester.getSize(block).height,
          moreOrLessEquals((first + last) / 2, epsilon: 1),
        );
        expect(
          tester.visibilityOf(find.text('a.dart')),
          moreOrLessEquals(0.5, epsilon: 0.1),
        );
        // The code goes along with the box.
        expect(
          tester.getSize(block).height -
              (tester.getRect(find.text('one')).bottom - 50),
          moreOrLessEquals(12, epsilon: 0.1),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(block).height, last);
      }
      expect(find.text('a.dart'), findsNothing);
    });

    testWidgets('fades into another one', (tester) async {
      await show(tester, page(labeled));
      const other = StyledCodeBlock(
        'one',
        label: 'b.dart',
        style: _slow,
        labelStyle: _slow,
      );
      await tester.pumpWidget(page(other));
      await tester.pump(_half);
      for (final label in ['a.dart', 'b.dart']) {
        expect(
          tester.visibilityOf(find.text(label)),
          inExclusiveRange(0, 1),
          reason: label,
        );
      }
      await tester.pumpAndSettle();
      expect(find.text('a.dart'), findsNothing);
    });

    testWidgets('has its own style', (tester) async {
      await show(
        tester,
        page(
          theme: const StyledThemeData(
            codeLabel: Style(textStyle: TextStyle(fontSize: 16)),
          ),
          const StyledCodeBlock(
            'one',
            label: 'a.dart',
            labelStyle: Style(textStyle: TextStyle(color: blue)),
          ),
        ),
      );
      final TextStyle(:fontSize, :color) = tester.textStyleOf('a.dart');
      expect((fontSize, color), (16, blue));
    });

    testWidgets('is cut off before it is behind the button', (tester) async {
      await show(
        tester,
        page(
          const StyledCodeBlock(
            'one',
            label: 'a/very/long/name/of/a/file.dart',
          ),
        ),
      );
      expect(
        tester.getRect(find.textContaining('a/very')).right,
        lessThanOrEqualTo(tester.getRect(button).left),
      );
      expect(tester.getSize(block).height, 76);
    });
  });

  group('Line numbers', () {
    const plain = StyledCodeBlock('one\ntwo', style: _slow);
    const numbered = StyledCodeBlock(
      'one\ntwo',
      lineNumbers: true,
      style: _slow,
    );

    testWidgets('are in front of the lines', (tester) async {
      await show(tester, page(numbered));
      expect(tester.getRect(find.text('1')).right, 62 + 13);
      expect(tester.getRect(find.text('2')).top, 82);
      expect(tester.getRect(find.text('one')).left, 62 + 3 * 13);
      await show(
        tester,
        page(
          StyledCodeBlock('one${'\ntwo' * 9}', lineNumbers: true, style: _slow),
        ),
      );
      // Two of them have space now, and all end in the same place.
      expect(tester.getRect(find.text('one')).left, 62 + 4 * 13);
      expect(tester.getRect(find.text('1')).right, 62 + 2 * 13);
      expect(tester.getRect(find.text('10')).right, 62 + 2 * 13);
    });

    testWidgets('can start anywhere', (tester) async {
      await show(
        tester,
        page(
          const StyledCodeBlock.lines([
            RawCodeLine('one', number: 41),
            RawCodeLine('two'),
          ], lineNumbers: true),
        ),
      );
      expect(find.text('41'), findsOne);
      expect(find.text('42'), findsOne);
      expect(tester.getRect(find.text('one')).left, 62 + 4 * 13);
    });

    testWidgets('come and go, and the lines go along', (tester) async {
      await show(tester, page(plain));
      expect(find.text('1'), findsNothing);
      double left() => tester.paintedRectOf(find.text('one')).left;
      await tester.pumpWidget(page(numbered));
      expect(left(), 62);
      await tester.pump();
      await tester.pump(_half);
      expect(left(), moreOrLessEquals(62 + 1.5 * 13, epsilon: 0.1));
      await tester.pumpAndSettle();
      expect(left(), 62 + 3 * 13);
      await tester.pumpWidget(page(plain));
      await tester.pump(_half);
      expect(left(), moreOrLessEquals(62 + 1.5 * 13, epsilon: 0.1));
      // They only fade, and are still there.
      expect(
        tester.textStyleOf('1').color!.a,
        moreOrLessEquals(0.3, epsilon: 0.2),
      );
      await tester.pumpAndSettle();
      expect(left(), 62);
      expect(find.text('1'), findsNothing);
    });
  });

  group('A long line', () {
    // The first one is 18 letters long, and there is space for 19.
    const long = 'one two three four';
    const scrolled = StyledCodeBlock('$long five\nsix', style: _slow);
    const wrapped = StyledCodeBlock(
      '$long five\nsix',
      wrap: true,
      style: _slow,
    );

    testWidgets('goes on in the next one if it wraps', (tester) async {
      await show(
        tester,
        page(
          const StyledCodeBlock('$long\nfive', wrap: true, lineNumbers: true),
        ),
      );
      expect(tester.getRect(find.text(long)).height, 40);
      expect(
        tester.getRect(find.text(long)).right,
        lessThanOrEqualTo(tester.getRect(button).left),
      );
      // The second number is beside the second line of the code.
      expect(tester.getRect(find.text('2')).top, 62 + 40);
      expect(tester.getSize(block).height, 24 + 60);
    });

    testWidgets('can be scrolled with a finger', (tester) async {
      await show(tester, page(scrolled));
      expect(tester.getSize(block).height, 24 + 40);
      expect(position(tester).pixels, 0);
      await tester.drag(find.text('six'), const Offset(-35, 0));
      await tester.pumpAndSettle();
      expect(position(tester).pixels, 35);
      expect(tester.paintedRectOf(find.text('six')).left, 62 - 35);
    });

    testWidgets('can be scrolled with a trackpad', (tester) async {
      await show(tester, page(scrolled));
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(find.text('six')),
          scrollDelta: const Offset(12, 0),
        ),
      );
      await tester.pumpAndSettle();
      expect(position(tester).pixels, 12);
    });

    testWidgets('can be scrolled with the keyboard', (tester) async {
      Color? color() => tester
          .styleNow(
            find
                .descendant(of: block, matching: find.byType(StyledContainer))
                .first,
          )
          .color;
      const style = Style(
        color: paper,
        focused: Style(color: yellow),
      );
      await show(
        tester,
        page(
          const StyledCodeBlock(
            '$long five six\nseven',
            copyable: false,
            style: style,
          ),
        ),
      );
      expect(color(), paper);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(color(), yellow);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(position(tester).pixels, 50);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(position(tester).pixels, 0);
      await tester.pressKey(LogicalKeyboardKey.end);
      expect(position(tester).pixels, position(tester).maxScrollExtent);
      await tester.pressKey(LogicalKeyboardKey.home);
      expect(position(tester).pixels, 0);
      // With shorter lines, there is nothing to do for the keyboard.
      await show(
        tester,
        page(const StyledCodeBlock('one', copyable: false, style: style)),
      );
      expect(color(), paper);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(color(), paper);
    });

    testWidgets('fades where it goes on', (tester) async {
      // All of it is one long bar.
      await show(tester, page(StyledCodeBlock('x' * 40, copyable: false)));
      Future<Color> at(double x) => colorAt(tester, Offset(50 + x, 62 + 10));
      final behind = await colorAt(tester, const Offset(60, 55));
      // The first letter is completely there, and the last one almost gone.
      expect(await at(13), ink);
      expect(await at(270), ink);
      expect(await at(299), isSameColorAs(behind, threshold: 0.1));
      final half = await at(288);
      expect(half, isNot(isSameColorAs(ink, threshold: 0.3)));
      expect(half, isNot(isSameColorAs(behind, threshold: 0.3)));

      position(tester).jumpTo(100);
      await tester.pumpAndSettle();
      expect(await at(0), isSameColorAs(behind, threshold: 0.1));
      expect(await at(299), isSameColorAs(behind, threshold: 0.1));

      position(tester).jumpTo(position(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(await at(0), isSameColorAs(behind, threshold: 0.1));
      expect(await at(300 - 14), ink);

      // It also ends if there is less of it now.
      await show(tester, page(StyledCodeBlock('x' * 20, copyable: false)));
      expect(await at(13), ink);
      expect(await at(12 + 20 * 13 - 1), ink);
    });

    testWidgets('has a scrollbar while it moves', (tester) async {
      await show(tester, page(StyledCodeBlock('x' * 40)));
      final bar = find.descendant(
        of: find.byType(WithScrollbar),
        matching: find.byType(Part),
      );
      expect(tester.widgetList<Part>(bar).last.look.opacity, 0);
      await tester.drag(find.byType(CodeLines), const Offset(-60, 0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widgetList<Part>(bar).last.look.opacity, isNot(0));
      // It is below the letters, and between the round corners.
      final thumb = tester.getRect(bar.last);
      expect(thumb.top, greaterThanOrEqualTo(62 + 20));
      expect(thumb.bottom, lessThanOrEqualTo(50 + 44 - 2));
      expect(thumb.left, greaterThan(62));
      expect(thumb.right, lessThan(tester.getRect(button).left));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(tester.widgetList<Part>(bar).last.look.opacity, 0);
      // A short one has none.
      await show(tester, page(const StyledCodeBlock('one')));
      expect(bar, findsNothing);
    });

    testWidgets('stays where it is while there are more lines', (tester) async {
      await show(tester, page(StyledCodeBlock('x' * 40)));
      position(tester).jumpTo(60);
      await show(tester, page(StyledCodeBlock('${'x' * 40}\none')));
      expect(position(tester).pixels, 60);
      // There isn't as much to see of a shorter one.
      await show(tester, page(const StyledCodeBlock('one')));
      expect(position(tester).pixels, 0);
      expect(tester.paintedRectOf(find.text('one')).left, 62);
    });

    testWidgets('can wrap now, and then not again', (tester) async {
      await show(tester, page(scrolled));
      for (final (child, first, last) in [
        (wrapped, 64, 84),
        (scrolled, 84, 64),
      ]) {
        await tester.pumpWidget(page(child));
        await tester.pump();
        await tester.pump(_half);
        expect(
          tester.getSize(block).height,
          moreOrLessEquals((first + last) / 2, epsilon: 1),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(block).height, last);
      }
    });
  });

  group('From right to left', () {
    const rtl = TextDirection.rtl;

    testWidgets('code is still read from left to right', (tester) async {
      await show(
        tester,
        page(
          direction: rtl,
          const StyledCodeBlock('one', label: 'a.dart', lineNumbers: true),
        ),
      );
      expect(tester.getRect(find.text('1')).left, 62);
      expect(tester.getRect(find.text('one')).left, 62 + 3 * 13);
      // The label and the button are part of the page.
      expect(tester.getRect(find.text('a.dart')).right, 350 - 12);
      expect(tester.getRect(button).left, moreOrLessEquals(50.5));
      // Without a label, the button isn't where the lines begin.
      await show(
        tester,
        page(direction: rtl, const StyledCodeBlock('one', lineNumbers: true)),
      );
      expect(tester.getRect(find.text('1')).left, 62);
      expect(tester.getRect(button).right, moreOrLessEquals(349.5));
    });

    testWidgets('a text can be read like that', (tester) async {
      await show(
        tester,
        page(
          const StyledCodeBlock.lines(
            [
              RawCodeLine('واحد'),
              RawCodeLine('اثنان', change: RawLineChange.added),
            ],
            lineNumbers: true,
            textDirection: rtl,
          ),
        ),
      );
      expect(tester.getRect(find.text('1')).right, 350 - 12);
      // The numbers, and then the signs.
      expect(tester.getRect(find.text('+')).right, 350 - 12 - 3 * 13);
      expect(tester.getRect(find.text('واحد')).right, 350 - 12 - 5 * 13);
      expect(tester.getRect(button).left, moreOrLessEquals(50.5));
    });

    testWidgets('a long text goes on at the left', (tester) async {
      await show(
        tester,
        page(StyledCodeBlock('x' * 40, textDirection: rtl, copyable: false)),
      );
      Future<Color> at(double x) => colorAt(tester, Offset(50 + x, 62 + 10));
      expect(await at(300 - 14), ink);
      expect(await at(0), isNot(isSameColorAs(ink, threshold: 0.3)));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.end);
      expect(position(tester).pixels, position(tester).maxScrollExtent);
      expect(await at(14), ink);
      expect(await at(290), isNot(isSameColorAs(ink, threshold: 0.3)));
    });
  });

  group('The button', () {
    final copy = glyph(StyledGlyph.copy), check = glyph(RawGlyph.check);

    testWidgets('copies all of it, and shows a check mark for a while', (
      tester,
    ) async {
      final calls = <int>[];
      await show(
        tester,
        page(
          StyledCodeBlock(
            'one\n  two',
            lineNumbers: true,
            onCopy: () => calls.add(copies.length),
          ),
        ),
      );
      expect((tester.visibilityOf(copy), tester.visibilityOf(check)), (1, 0));
      await tester.tap(button);
      await tester.pump();
      expect(copies, ['one\n  two']);
      expect(calls, [1], reason: 'after it is in the clipboard');
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.visibilityOf(check), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect((tester.visibilityOf(copy), tester.visibilityOf(check)), (0, 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect((tester.visibilityOf(copy), tester.visibilityOf(check)), (1, 0));
    });

    testWidgets('copies what is there now, and not what is taken away', (
      tester,
    ) async {
      await show(tester, page(const StyledCodeBlock('one')));
      await tester.pumpWidget(page(const StyledCodeBlock.lines(_change)));
      await tester.tap(button);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(copies, ['one\nthree']);
    });

    testWidgets('works with the keyboard', (tester) async {
      await show(tester, page(const StyledCodeBlock('one')));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(copies, ['one']);
    });

    testWidgets('leaves its space to the lines if there is none', (
      tester,
    ) async {
      const plain = StyledCodeBlock('one', copyable: false, style: _slow);
      const copyable = StyledCodeBlock('one', style: _slow);
      double width() => tester.getSize(find.byType(WithScrollbar)).width;
      await show(tester, page(plain));
      expect(button, findsNothing);
      expect(width(), 300);
      await show(tester, page(copyable));
      expect(width(), 300 - 40.5);
      await tester.pumpWidget(page(plain));
      await tester.tap(button, warnIfMissed: false);
      expect(copies, isEmpty, reason: 'it is on its way out');
      await tester.pump(_half);
      expect(width(), moreOrLessEquals(300 - 20.25));
      expect(tester.visibilityOf(copy), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(width(), 300);
      expect(tester.visibilityOf(copy), 0);
    });

    testWidgets('has its own style', (tester) async {
      await show(
        tester,
        page(
          theme: const StyledThemeData(innerButton: Style(width: 30)),
          const StyledCodeBlock('one', buttonStyle: Style(color: yellow)),
        ),
      );
      final look = tester.lookIn(button);
      expect((look.color, look.width), (yellow, 30));
    });

    testWidgets('is large enough for a finger', (tester) async {
      Widget block({String? label}) => page(
        RawTapTargetScope(
          targets: RawTapTargets.material,
          child: StyledCodeBlock('one', label: label, copyable: true),
        ),
      );
      await show(tester, block());
      expect(tester.getSize(button), const Size.square(48));
      expect(tester.getSize(find.byType(StyledCodeBlock)).height, 48);
      await show(tester, block(label: 'a.dart'));
      expect(tester.getSize(button), const Size.square(48));
      expect(tester.getSize(find.byType(StyledCodeBlock)).height, 48 + 20 + 12);
    });
  });

  group('A change', () {
    /// The colors that everything on a white page has.
    Future<(Color, Color)> greenAndRed(WidgetTester tester) async => (
      await colorAt(
        tester,
        Offset(340, tester.getRect(find.text('three')).top),
      ),
      await colorAt(tester, Offset(340, tester.getRect(find.text('two')).top)),
    );

    testWidgets('has signs and colors for its lines', (tester) async {
      await show(
        tester,
        page(const StyledCodeBlock.lines(_change, lineNumbers: true)),
      );
      // Numbers, signs, and the code.
      expect(tester.getRect(find.text('−')).left, 62 + 3 * 13);
      expect(tester.getRect(find.text('+')).top, 62 + 40);
      expect(tester.getRect(find.text('three')).left, 62 + 5 * 13);
      // A line that is taken away has no number.
      expect(tester.getRect(find.text('2')).top, 62 + 40);
      expect(find.text('3'), findsNothing);
      // The boxes go from one side to the other.
      expect(boxes, findsNWidgets(2));
      expect(tester.getRect(boxes.first), const Rect.fromLTWH(50, 82, 300, 20));
      expect(tester.getRect(boxes.last), const Rect.fromLTWH(50, 102, 300, 20));
      final (green, red) = await greenAndRed(tester);
      expect(HSVColor.fromColor(green).hue, inInclusiveRange(90, 170));
      expect(
        HSVColor.fromColor(red).hue,
        anyOf(lessThan(20), greaterThan(340)),
      );
    });

    testWidgets('has boxes behind all rows of a line', (tester) async {
      await show(
        tester,
        page(
          const StyledCodeBlock.lines([
            RawCodeLine('one two three four', change: RawLineChange.added),
            RawCodeLine('five', change: RawLineChange.removed),
          ], wrap: true),
        ),
      );
      expect(tester.getRect(boxes.first), const Rect.fromLTWH(50, 62, 300, 40));
      expect(tester.getRect(boxes.last), const Rect.fromLTWH(50, 102, 300, 20));
    });

    testWidgets('has boxes that nobody can scroll', (tester) async {
      await show(
        tester,
        page(
          StyledCodeBlock.lines([
            const RawCodeLine('one', change: RawLineChange.added),
            RawCodeLine('x' * 40),
          ]),
        ),
      );
      position(tester).jumpTo(100);
      await tester.pumpAndSettle();
      expect(tester.paintedRectOf(find.text('one')).left, 62 + 26 - 100);
      expect(tester.getRect(boxes), const Rect.fromLTWH(50, 62, 300, 20));
    });

    testWidgets('has the style of a line', (tester) async {
      await show(
        tester,
        page(
          theme: const StyledThemeData(
            codeLine: Style(margin: EdgeInsets.symmetric(horizontal: 4)),
          ),
          const StyledCodeBlock.lines(
            [
              ..._change,
              RawCodeLine(
                'four five',
                change: RawLineChange.added,
                span: TextSpan(
                  children: [
                    TextSpan(
                      text: 'four',
                      style: TextStyle(color: red),
                    ),
                    TextSpan(text: ' five'),
                  ],
                ),
              ),
            ],
            lineStyle: Style(
              shape: StadiumBorder(),
              selected: Style(
                color: yellow,
                textStyle: TextStyle(color: blue, fontWeight: FontWeight.bold),
              ),
              error: Style(color: paper),
            ),
          ),
        ),
      );
      final looks = tester.widgetList<Part>(boxes).map((it) => it.look);
      expect(looks.map((it) => it.color), [paper, yellow, yellow]);
      expect(looks.map((it) => it.shape), everyElement(const StadiumBorder()));
      // With the margin, and round ends.
      expect(await colorAt(tester, const Offset(52, 112)), isNot(yellow));
      expect(await colorAt(tester, const Offset(55, 112)), yellow);
      expect(await colorAt(tester, const Offset(55, 103)), isNot(yellow));
      // The style is also that of the letters, but some have their own.
      expect(tester.textStyleOf('three').color, blue);
      expect(tester.textStyleOf('three').fontWeight, FontWeight.bold);
      expect(tester.textStyleOf('two').color, isNot(blue));
      expect(tester.textStyleOf('four five').color, red);
    });

    testWidgets('comes and goes', (tester) async {
      const before = StyledCodeBlock.lines(
        [RawCodeLine('one'), RawCodeLine('two')],
        style: _slow,
        lineStyle: _slow,
      );
      const after = StyledCodeBlock.lines(
        [RawCodeLine('one'), RawCodeLine('two', change: RawLineChange.added)],
        style: _slow,
        lineStyle: _slow,
      );
      await show(tester, page(before));
      expect(boxes, findsNothing);
      double left() => tester.paintedRectOf(find.text('one')).left;
      for (final (child, from, to) in [(after, 0.0, 1.0), (before, 1.0, 0.0)]) {
        await tester.pumpWidget(page(child));
        expect(left(), 62 + from * 26);
        await tester.pump();
        await tester.pump(_half);
        expect(left(), moreOrLessEquals(62 + 13, epsilon: 0.1));
        expect(
          tester.styleNow(box).color!.a * tester.visibilityOf(box),
          inExclusiveRange(0, 0.12),
        );
        await tester.pumpAndSettle();
        expect(left(), 62 + to * 26);
      }
      expect(find.text('+'), findsNothing);
    });

    testWidgets('can be read on any color', (tester) async {
      for (final color in [paper, ink, blue, green, red, yellow]) {
        for (final isDark in [false, true]) {
          await show(
            tester,
            page(
              isDark: isDark,
              StyledCodeBlock.lines(
                _change,
                lineNumbers: true,
                style: Style(color: color),
              ),
            ),
          );
          for (final text in ['1', '2', '−', '+', 'one', 'two', 'three']) {
            final place = tester.getRect(find.text(text));
            final behind = await colorAt(tester, Offset(52, place.top + 1));
            final style = tester.textStyleOf(text);
            expect(
              contrast(Color.alphaBlend(style.color!, behind), behind),
              greaterThanOrEqualTo(3),
              reason: '$text on $color, dark: $isDark, $behind',
            );
            if (int.tryParse(text) != null) continue;
            expect(
              isReadable(style.color!, behind) ||
                  // A browser rounds both parts of a mixed color, so it can be
                  // one step away from the right one.
                  kIsWeb && contrast(style.color!, behind) > 4.4,
              true,
              reason: '$text on $color, dark: $isDark, ${style.color} $behind',
            );
          }
        }
      }
    });
  });

  testWidgets('Usual lines have a box as soon as they have a style', (
    tester,
  ) async {
    const code = 'one\ntwo';
    await show(tester, page(const StyledCodeBlock(code)));
    expect(boxes, findsNothing);
    await show(
      tester,
      page(const StyledCodeBlock(code, lineStyle: Style(color: yellow))),
    );
    expect(boxes, findsNWidgets(2));
    expect(tester.widgetList<Part>(boxes).first.look.color, yellow);
    // Only the letters are different, so there is no need for one.
    await tester.pumpWidget(const SizedBox());
    await show(
      tester,
      page(
        const StyledCodeBlock(
          code,
          lineStyle: Style(textStyle: TextStyle(color: blue)),
        ),
      ),
    );
    expect(boxes, findsNothing);
    expect(tester.textStyleOf('two').color, blue);
  });

  testWidgets('A long code has no more boxes than a short one', (tester) async {
    int count() => tester.widgetList(find.byType(StyledContainer)).length;
    await show(tester, page(const StyledCodeBlock('one')));
    final before = count();
    await show(tester, page(StyledCodeBlock('one${'\ntwo' * 300}')));
    expect(count(), before);
  });

  testWidgets('The code is still there if its lines can not be found', (
    tester,
  ) async {
    // ui_core may lay them out in another way one day.
    Widget code(List<RawCodeLine> lines) => page(
      CodeLines(
        lines: lines,
        space: EdgeInsets.zero,
        motion: _motion,
        boxes: const {1: SizedBox.expand(key: Key('box'))},
        child: Text([for (final line in lines) line.text].join('\n')),
      ),
    );
    await tester.pumpWidget(code(RawCodeLine.of('one\ntwo')));
    expect(find.text('one\ntwo'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('box'))).height, 0);

    await tester.pumpWidget(code(RawCodeLine.of('one\nthree\ntwo')));
    await tester.pump(_half);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('one\nthree\ntwo'), findsOneWidget);
  });

  testWidgets('With less space, it scrolls below the button', (tester) async {
    await show(
      tester,
      page(
        height: 200,
        StyledCodeBlock('one${'\ntwo' * 30}\nthree', label: 'a.dart'),
      ),
    );
    expect(tester.getRect(block).height, 200);
    final first = tester.getRect(find.text('one')), at = tester.getRect(button);
    await tester.drag(find.text('one'), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('one')).top, first.top - 100);
    expect(tester.getRect(button), at);
    await tester.dragFrom(const Offset(200, 150), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('three')).bottom, 50 + 200 - 12);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Everything is larger with larger letters', (tester) async {
    await show(
      tester,
      page(
        textScale: 2,
        const StyledCodeBlock('one', label: 'a.dart', lineNumbers: true),
      ),
    );
    expect(tester.getSize(block).height, 24 + 40 + 40 + 12);
    expect(tester.getRect(find.text('one')).left, 62 + 3 * 26);
    expect(tester.getRect(find.text('a.dart')).height, 25);
    expect(tester.getRect(find.text('a.dart')).center.dy, 50 + 32);
    expect(tester.getRect(button).center.dy, 50 + 32);
  });

  testWidgets('A screen reader hears the label, the button, and each line', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(
      tester,
      page(
        const StyledCodeBlock.lines(
          _change,
          label: 'a.dart',
          lineNumbers: true,
        ),
      ),
    );
    Iterable<String> heard() => tester.semantics
        .simulatedAccessibilityTraversal()
        .map((it) => it.getSemanticsData().label);
    expect(heard(), ['a.dart', 'Copy', 'one', 'Removed\ntwo', 'Added\nthree']);
    expect(
      tester.heard('Copy'),
      isSemantics(isButton: true, hasTapAction: true, isEnabled: true),
    );
    tester.takeAnnouncements();
    await tester.tap(button);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements().map((it) => it.message), ['Copied']);
    // It has the same name all the time.
    expect(heard(), hasLength(5));
    await show(tester, page(const StyledCodeBlock('one', copyable: false)));
    expect(heard(), ['one']);
    semantics.dispose();
  });

  group('Another code', () {
    /// The color of a letter, by its number and that of its line.
    Future<Color> letter(WidgetTester tester, int line, int number) =>
        colorAt(tester, Offset(62 + 6 + number * 13, 62 + 10 + line * 20));

    final isInk = isSameColorAs(ink, threshold: 0.03);

    /// Something between the two.
    final isFading = isNot(
      anyOf(isSameColorAs(ink, threshold: 0.1), isLightAs(0.9)),
    );

    testWidgets('fades in, and the one from before fades out', (tester) async {
      await show(tester, page(const StyledCodeBlock('xxxx', style: _slow)));
      final behind = await letter(tester, 0, 8);
      await tester.pumpWidget(
        page(const StyledCodeBlock('xx\nxx', style: _slow)),
      );
      await tester.pump(_half);
      final middle = isSameColorAs(
        Color.lerp(ink, behind, 0.5)!,
        threshold: 0.03,
      );
      // The end of the first line goes away, and there is a second one.
      expect(await letter(tester, 0, 3), middle);
      expect(await letter(tester, 1, 0), middle);
      await tester.pumpAndSettle();
      expect(await letter(tester, 0, 3), behind);
      expect(await letter(tester, 1, 0), ink);
    });

    testWidgets('leaves the lines alone that are the same', (tester) async {
      await show(
        tester,
        page(const StyledCodeBlock('xx\nxxxx\nxx', style: _slow)),
      );
      await tester.pumpWidget(
        page(const StyledCodeBlock('xx\nxx\nxx', style: _slow)),
      );
      await tester.everyFrame(() async {
        expect(await letter(tester, 0, 0), isInk);
        expect(await letter(tester, 2, 0), isInk);
      });
      expect(await letter(tester, 1, 1), ink);
      // Not if they have another place now.
      await tester.pumpWidget(page(const StyledCodeBlock('xx\nxx')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(
        page(const StyledCodeBlock('xx\n\n\nxx', style: _slow)),
      );
      await tester.pump(_half);
      expect(await letter(tester, 0, 0), isInk);
      expect(await letter(tester, 1, 0), isFading);
      expect(await letter(tester, 3, 0), isFading);
      await tester.pumpAndSettle();
    });

    testWidgets('has all letters at once that somebody writes', (tester) async {
      await show(tester, page(const StyledCodeBlock('xx\nx', style: _slow)));
      await tester.pumpWidget(
        page(const StyledCodeBlock('xx\nxxxx\nxx', style: _slow)),
      );
      await tester.pump(_half);
      expect(await letter(tester, 1, 0), isInk);
      expect(await letter(tester, 1, 3), isInk);
      // Only the line that is new comes in.
      expect(await letter(tester, 2, 0), isFading);
      await tester.pumpAndSettle();
      expect(await letter(tester, 2, 0), ink);
    });

    testWidgets('can be read if it changes all the time', (tester) async {
      await show(tester, page(const StyledCodeBlock('xx')));
      for (var i = 0; i < 40; i++) {
        await tester.pumpWidget(
          page(StyledCodeBlock('${'x' * (2 + i % 2)}\nxx', wrap: i.isEven)),
        );
        await tester.pump(const Duration(milliseconds: 16));
        if (i > 25) {
          expect(await letter(tester, 0, 1), isInk, reason: 'in frame $i');
          expect(await letter(tester, 1, 1), isInk, reason: 'in frame $i');
        }
      }
      await tester.pumpAndSettle();
    });

    testWidgets('can go away on its way', (tester) async {
      await show(tester, page(StyledCodeBlock('x' * 40, label: 'a.dart')));
      await tester.tap(button);
      await tester.pumpWidget(
        page(
          const StyledCodeBlock.lines(
            _change,
            lineNumbers: true,
            copyable: false,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(page(const SizedBox()));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is just there if nobody has seen the last one', (
      tester,
    ) async {
      final navigator = GlobalKey<NavigatorState>();
      final code = ValueNotifier('xx\nxx');
      addTearDown(code.dispose);
      await show(
        tester,
        filmed(
          app(
            navigator: navigator,
            isCentered: false,
            Padding(
              padding: const EdgeInsets.all(50),
              child: Align(
                alignment: Alignment.topLeft,
                child: ValueListenableBuilder(
                  valueListenable: code,
                  builder: (context, code, _) =>
                      StyledCodeBlock(code, style: _slow),
                ),
              ),
            ),
          ),
        ),
      );
      final other = PageRouteBuilder<void>(
        pageBuilder: (context, _, _) =>
            const ColoredBox(color: paper, child: SizedBox.expand()),
      );
      navigator.currentState!.push(other);
      await tester.pumpAndSettle();
      const last = '\nx\nx\nx\nxxxx';
      for (final text in ['xxx$last', 'xxxx$last', 'xxxxx$last']) {
        code.value = text;
        await tester.pump(const Duration(milliseconds: 300));
      }
      navigator.currentState!.removeRoute(other);
      await tester.pump();
      expect(await letter(tester, 0, 4), ink);
      expect(await letter(tester, 1, 0), ink);
      await tester.pumpAndSettle();
      expect(tester.getSize(block).height, 24 + 5 * 20);
    });

    testWidgets('can come before the last one is there', (tester) async {
      await show(tester, page(const StyledCodeBlock('x', style: _slow)));
      for (final code in ['xxx', 'xx\nxx', 'xxxxx\nxx\nxx']) {
        await tester.pumpWidget(page(StyledCodeBlock(code, style: _slow)));
        await tester.pump(const Duration(milliseconds: 210));
      }
      await tester.pumpAndSettle();
      expect(await letter(tester, 0, 4), ink);
      expect(await letter(tester, 2, 1), ink);
      expect(tester.getSize(block).height, 84);
    });
  });

  group('With less motion', () {
    const before = StyledCodeBlock('xx');
    const after = StyledCodeBlock.lines(
      [RawCodeLine('xxxx'), RawCodeLine('xx', change: RawLineChange.added)],
      label: 'a.dart',
      lineNumbers: true,
    );

    testWidgets('everything has its place at once, and fades', (tester) async {
      tester.wantLessMotion();
      await show(tester, page(before));
      await tester.pumpWidget(page(after));
      await tester.pump();
      expect(tester.getSize(block).height, 44 + 40 + 12);
      expect(tester.paintedRectOf(find.text('xxxx')).left, 62 + 5 * 13);
      expect(tester.hasRunningAnimations, true);
      expect(tester.visibilityOf(find.text('a.dart')), lessThan(0.5));
      await tester.pumpAndSettle();
      expect(tester.visibilityOf(find.text('a.dart')), 1);
    });

    testWidgets('nothing moves if nothing should', (tester) async {
      await show(tester, page(before, disableAnimations: true));
      await tester.pumpWidget(page(after, disableAnimations: true));
      await tester.pump();
      expect(tester.getSize(block).height, 44 + 40 + 12);
      expect(tester.paintedRectOf(find.text('xxxx')).left, 62 + 5 * 13);
      expect(tester.visibilityOf(find.text('a.dart')), 1);
      expect(await colorAt(tester, const Offset(62 + 5 * 13 + 6, 104)), ink);
      expect(tester.hasRunningAnimations, false);
    });
  });
}

/// A color that is at least as light as this, from 0 to 1.
Matcher isLightAs(double light) => isA<Color>().having(
  (color) => color.computeLuminance(),
  'light',
  greaterThan(light),
);
