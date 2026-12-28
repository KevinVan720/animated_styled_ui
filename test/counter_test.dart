import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/seen.dart';

/// One frame.
const _frame = Duration(milliseconds: 16);

void main() {
  // Always as fast, so that a test knows where everything is.
  const slow = StyleMotion.curve(Duration(milliseconds: 160));
  const rolling = Style(
    motion: slow,
    hidden: Style(opacity: 1, offsetFraction: Offset(0, 1)),
  );
  final counter = find.byType(StyledCounter);
  final boxes = find.descendant(
    of: counter,
    matching: find.byType(StyledContainer),
  );

  /// The digits that are there, from left to right, and how far each one is
  /// above or below the line, in its own heights.
  List<(String, double)> digits(WidgetTester tester) {
    final line = tester.getCenter(counter).dy;
    final found = [
      for (final element
          in find
              .descendant(of: counter, matching: find.byType(Text))
              .evaluate())
        (
          (element.widget as Text).data!,
          tester.getRect(find.byElementPredicate((e) => e == element)),
        ),
    ]..sort((a, b) => a.$2.left.compareTo(b.$2.left));
    return [
      for (final (text, rect) in found)
        if (text.isNotEmpty) (text, (rect.center.dy - line) / rect.height),
    ];
  }

  testWidgets('It is written like in the language of the app', (tester) async {
    await tester.pumpWidget(app(const StyledCounter(1284)));
    expect(digits(tester).map((digit) => digit.$1), ['1', ',', '2', '8', '4']);
    expect(boxes, findsNothing, reason: 'Nothing has changed yet.');
  });

  testWidgets('Only the digits roll that change, up from below', (
    tester,
  ) async {
    Widget page(num value) =>
        app(StyledCounter(value, stagger: Duration.zero, style: rolling));
    await tester.pumpWidget(page(128));
    await tester.pumpWidget(page(139));
    await tester.pump(_frame);
    await tester.pump(_frame * 4);
    final now = digits(tester);
    expect(now.map((digit) => digit.$1).toSet(), {'1', '2', '3', '8', '9'});
    for (final (text, place) in now) {
      switch (text) {
        case '1':
          expect(place, 0);
        case '3' || '9':
          expect(place, inExclusiveRange(0, 1), reason: text);
        default:
          expect(place, inExclusiveRange(-1, 0), reason: text);
      }
    }
    // The new one is right below the old one.
    double placeOf(String text) =>
        now.firstWhere((digit) => digit.$1 == text).$2;
    expect(placeOf('3') - placeOf('2'), moreOrLessEquals(1, epsilon: 0.01));
    await tester.pumpAndSettle();
    expect(digits(tester), [('1', 0.0), ('3', 0.0), ('9', 0.0)]);
  });

  testWidgets('It goes down the other way round', (tester) async {
    Widget page(num value) => app(StyledCounter(value, style: rolling));
    await tester.pumpWidget(page(5));
    await tester.pumpWidget(page(4));
    await tester.pump(_frame);
    await tester.pump(_frame * 4);
    final places = Map.fromEntries([
      for (final (text, place) in digits(tester)) MapEntry(text, place),
    ]);
    expect(places['4'], inExclusiveRange(-1, 0));
    expect(places['5'], inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('A digit that turns around stays on its side', (tester) async {
    Widget page(num value) => app(StyledCounter(value, style: rolling));
    await tester.pumpWidget(page(5));
    await tester.pumpWidget(page(6));
    await tester.pump(_frame);
    await tester.pump(_frame * 5);
    double placeOf(String text) =>
        digits(tester).firstWhere((digit) => digit.$1 == text).$2;
    final (five, six) = (placeOf('5'), placeOf('6'));
    expect(five, lessThan(-0.3));
    await tester.pumpWidget(page(5));
    await tester.pump(_frame);
    expect(placeOf('5'), inInclusiveRange(five, 0));
    expect(placeOf('6'), inInclusiveRange(six, 1));
    await tester.pumpAndSettle();
    expect(digits(tester), [('5', 0.0)]);
  });

  testWidgets('Each digit waits a little for the one before it', (
    tester,
  ) async {
    Widget page(num value, {Duration stagger = _frame}) =>
        app(StyledCounter(value, stagger: stagger * 3, style: rolling));
    await tester.pumpWidget(page(11));
    await tester.pumpWidget(page(22));
    await tester.pump(_frame);
    await tester.pump(_frame);
    List<double> newOnes() => [
      for (final (text, place) in digits(tester))
        if (text == '2') place,
    ];
    expect(newOnes().first, lessThan(1));
    expect(newOnes().last, 1);
    for (var i = 0; i < 4; i++) {
      await tester.pump(_frame);
    }
    expect(newOnes().last, inExclusiveRange(newOnes().first, 1));
    await tester.pumpAndSettle();

    // Or not.
    await tester.pumpWidget(page(33, stagger: Duration.zero));
    await tester.pump(_frame);
    await tester.pump(_frame * 3);
    final places = [
      for (final (text, place) in digits(tester))
        if (text == '3') place,
    ];
    expect(places.first, places.last);
    await tester.pumpAndSettle();
  });

  testWidgets('A unit is one word', (tester) async {
    Widget page(num value) => app(
      StyledCounter(
        value,
        format: (value) => '$value ${value == 1 ? 'point' : 'points'}',
      ),
    );
    await tester.pumpWidget(page(1));
    expect(digits(tester).map((digit) => digit.$1), ['1', ' ', 'point']);
    await tester.pumpWidget(page(2));
    await tester.pump(_frame);
    expect(find.text('point'), findsOne);
    expect(find.text('points'), findsOne);
    await tester.pumpAndSettle();
    expect(digits(tester).map((digit) => digit.$1), ['2', ' ', 'points']);
  });

  testWidgets('Without a style, digits fade and move a little', (tester) async {
    await tester.pumpWidget(app(const StyledCounter(3)));
    final height = tester.getSize(find.text('3')).height;
    await tester.pumpWidget(app(const StyledCounter(4)));
    await tester.pump(_frame);
    for (var i = 0; i < 4; i++) {
      await tester.pump(_frame);
      expect(tester.visibilityOf(find.text('4')), inExclusiveRange(0, 1));
      final line = tester.getCenter(counter).dy;
      final place = tester.getCenter(find.text('4')).dy - line;
      expect(place, inExclusiveRange(0, height));
    }
    await tester.pumpAndSettle();
    expect(tester.visibilityOf(find.text('4')), 1);
    expect(boxes, findsNothing);
  });

  testWidgets('All digits are as wide as each other', (tester) async {
    await tester.pumpWidget(app(const StyledCounter(18)));
    expect(
      tester.textStyleOf('1').fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(
      tester.getSize(find.text('1')).width,
      tester.getSize(find.text('8')).width,
    );
  });

  group('With a new value in each frame', () {
    testWidgets('the digits are just there', (tester) async {
      await tester.pumpWidget(app(const StyledCounter(100, style: rolling)));
      for (var value = 101; value < 140; value++) {
        await tester.pumpWidget(
          app(StyledCounter(value, style: rolling)),
          duration: _frame,
        );
        if (value < 103) continue;
        final last = digits(tester).last;
        expect(last, ('${value % 10}', 0.0));
        expect(tester.visibilityOf(find.text(last.$1).last), 1);
      }
      // The tens change ten times as slowly, so they still roll.
      expect(boxes, findsAtLeast(1));
      await tester.pumpAndSettle();
      expect(digits(tester).map((digit) => digit.$1).join(), '139');
    });

    testWidgets('only a few things are built', (tester) async {
      await tester.pumpWidget(app(const StyledCounter(100)));
      for (var value = 101; value < 130; value++) {
        await tester.pumpWidget(app(StyledCounter(value)), duration: _frame);
      }
      // None of the old digits stay.
      expect(digits(tester).length, lessThan(6));
      await tester.pumpAndSettle();
    });

    testWidgets('one after a break rolls again', (tester) async {
      var value = 0;
      Future<void> next([Duration time = _frame]) => tester.pumpWidget(
        app(StyledCounter(++value % 10, style: rolling)),
        duration: time,
      );
      await next();
      for (var i = 0; i < 5; i++) {
        await next();
      }
      expect(boxes, findsNothing);
      await next(const Duration(milliseconds: 400));
      await tester.pump(_frame);
      expect(boxes, findsAtLeast(1));
      await tester.pumpAndSettle();
    });

    testWidgets('a slow motion needs more time between two of them', (
      tester,
    ) async {
      // Three in a second, which take a second each.
      for (final (motion, rolls) in const [
        (StyleMotion.curve(Duration(seconds: 2)), false),
        (StyleMotion.curve(Duration(milliseconds: 400)), true),
      ]) {
        await tester.pumpWidget(const SizedBox());
        for (var value = 1; value < 5; value++) {
          await tester.pumpWidget(
            app(StyledCounter(value, style: Style(motion: motion))),
            duration: const Duration(milliseconds: 330),
          );
        }
        await tester.pump(_frame);
        expect(boxes, rolls ? findsAtLeast(1) : findsNothing);
      }
      await tester.pumpAndSettle();
    });
  });

  testWidgets('A screen reader hears the number once', (tester) async {
    final semantics = tester.ensureSemantics();
    Widget page(num value) =>
        app(StyledCounter(value, format: (value) => '$value kg'));
    await tester.pumpWidget(page(72));
    expect(find.semantics.byLabel('72 kg'), findsOne);
    expect(find.semantics.byLabel(RegExp(r'^\d$')), findsNothing);
    await tester.pumpWidget(page(85));
    await tester.pump(_frame);
    await tester.pump(_frame);
    expect(find.semantics.byLabel('85 kg'), findsOne);
    expect(find.semantics.byLabel(RegExp('7|2|5\$')), findsNothing);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('In a badge, no digit can be seen outside of it', (tester) async {
    bool isCut() => tester.styleNow(boxes.first).clipBehavior == Clip.antiAlias;
    const badge = Style(
      color: red,
      shape: StadiumBorder(),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
    await tester.pumpWidget(app(const StyledCounter(9, style: badge)));
    expect(isCut(), isTrue);
    expect(
      tester.getSize(counter),
      tester.getSize(find.text('9')) + const Offset(12, 4),
    );
    expect(tester.textStyleOf('9').color, paper);
    await tester.pumpWidget(
      app(
        StyledCounter(9, style: badge.merge(const Style(clipBehavior: .none))),
      ),
    );
    await tester.pumpAndSettle();
    expect(isCut(), isFalse);
  });

  testWidgets('It stands on the line of a sentence', (tester) async {
    Widget sentence(num value) => app(
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          const Text('You have', style: TextStyle(fontSize: 14)),
          StyledCounter(
            value,
            style: const Style(textStyle: TextStyle(fontSize: 28)),
          ),
          const Text('points', style: TextStyle(fontSize: 14)),
        ],
      ),
    );
    double baselineOf(String text) => tester.baselineOf(find.text(text));
    await tester.pumpWidget(sentence(9));
    final line = baselineOf('points');
    expect(baselineOf('9'), moreOrLessEquals(line));
    final words = tester.getRect(find.text('You have'));
    await tester.pumpWidget(sentence(8));
    for (var i = 0; i < 6; i++) {
      await tester.pump(_frame);
      expect(baselineOf('points'), line);
      expect(tester.getRect(find.text('You have')), words);
    }
    await tester.pumpAndSettle();
    expect(baselineOf('8'), moreOrLessEquals(line));
  });

  testWidgets('In the middle of a text, it looks like the words around it', (
    tester,
  ) async {
    const red = Color(0xFF7C2D12);
    Widget page(num value, {double textScale = 1}) => app(
      textScale: textScale,
      Text.rich(
        TextSpan(
          text: 'You have ',
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: StyledCounter(value),
            ),
            const TextSpan(text: ' points'),
          ],
        ),
        style: const TextStyle(color: red, fontSize: 23, fontWeight: .w700),
      ),
    );
    final words = find.byType(RichText).first;
    double lineIn(Finder text) {
      final box = tester.renderObject<RenderBox>(text);
      final line = box.getDryBaseline(box.constraints, .alphabetic)!;
      return box.localToGlobal(Offset(0, line)).dy;
    }

    for (final scale in [1.0, 2.0]) {
      await tester.pumpWidget(page(8, textScale: scale));
      await tester.pumpAndSettle();
      final TextStyle(:color, :fontSize, :fontWeight) = tester.textStyleOf('8');
      expect((color, fontSize, fontWeight), (red, 23, FontWeight.w700));
      // The text has already made it as large as its words.
      final number = tester.getRect(find.text('8'));
      expect(number.height, tester.getRect(words).height);
      final line = lineIn(words);
      expect(lineIn(find.text('8')), moreOrLessEquals(line, epsilon: 0.5));

      await tester.pumpWidget(page(9, textScale: scale));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('9')), number);
      expect(lineIn(words), line);
    }
  });

  testWidgets('It gets smaller if there is too little space', (tester) async {
    Widget page(num value, double width) => app(
      SizedBox(
        width: width,
        child: StyledCounter(
          value,
          style: const Style(textStyle: TextStyle(fontSize: 20)),
        ),
      ),
    );
    await tester.pumpWidget(page(12, 100));
    final usual = tester.getRect(find.text('1'));
    expect(usual.left, tester.getRect(counter).left);
    await tester.pumpWidget(page(1234567, 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final all = tester.paintedRectOf(
      find.descendant(of: counter, matching: find.byType(Row)),
    );
    expect(all.width, moreOrLessEquals(100, epsilon: 0.1));
    expect(all.height, lessThan(usual.height));
    expect(all.left, moreOrLessEquals(tester.getRect(counter).left));
  });

  testWidgets('In a wide box, it is where a text would be', (tester) async {
    double left(WidgetTester tester) =>
        tester.getRect(find.text('7')).left - tester.getRect(counter).left;
    Future<double> placeOf(
      Style style, {
      TextDirection direction = TextDirection.ltr,
    }) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          direction: direction,
          SizedBox(width: 214, child: StyledCounter(7, style: style)),
        ),
      );
      return left(tester);
    }

    const small = Style(textStyle: TextStyle(fontSize: 14));
    expect(await placeOf(small), 0);
    expect(await placeOf(small, direction: TextDirection.rtl), 200);
    for (final (align, place) in const [
      (TextAlign.center, 100.0),
      (TextAlign.end, 200.0),
      (TextAlign.right, 200.0),
      (TextAlign.left, 0.0),
      (TextAlign.start, 0.0),
    ]) {
      expect(
        await placeOf(small.merge(Style(textAlign: align))),
        moreOrLessEquals(place),
        reason: '$align',
      );
    }
    // A badge that is wider than its number is around it.
    expect(
      await placeOf(small.merge(const Style(minWidth: 40))),
      moreOrLessEquals(100),
    );
  });

  testWidgets('With less motion, digits only fade', (tester) async {
    tester.wantLessMotion();
    await tester.pumpWidget(app(const StyledCounter(5, style: rolling)));
    await tester.pumpWidget(app(const StyledCounter(6, style: rolling)));
    for (var i = 0; i < 4; i++) {
      await tester.pump(_frame);
      for (final (_, place) in digits(tester)) {
        expect(place, 0);
      }
    }
    await tester.pumpAndSettle();
    expect(digits(tester), [('6', 0.0)]);
  });

  testWidgets('A theme says what all of them are like', (tester) async {
    const theme = StyledThemeData(
      counter: Style(
        padding: EdgeInsets.all(8),
        textStyle: TextStyle(color: red),
      ),
    );
    await tester.pumpWidget(app(theme: theme, const StyledCounter(4)));
    expect(tester.textStyleOf('4').color, red);
    expect(
      tester.getSize(counter),
      tester.getSize(find.text('4')) + const Offset(16, 16),
    );
  });

  testWidgets('It moves to a new look, also on the way', (tester) async {
    Widget page(num value, Color color) => app(
      StyledCounter(
        value,
        style: Style(color: color, motion: slow),
      ),
    );
    Color colorNow() => tester.styleNow(boxes.first).color!;
    await tester.pumpWidget(page(4, red));
    await tester.pumpWidget(page(5, red));
    await tester.pump(_frame);
    await tester.pumpWidget(page(5, blue));
    expect(colorNow(), red);
    await tester.pump(_frame);
    await tester.pump(_frame * 3);
    expect(colorNow().b, inExclusiveRange(red.b, blue.b));
    expect(find.text('4'), findsOne);
    await tester.pumpAndSettle();
    expect(colorNow(), blue);
  });

  testWidgets('It can go away on the way', (tester) async {
    await tester.pumpWidget(app(const StyledCounter(99)));
    await tester.pumpWidget(app(const StyledCounter(100)));
    await tester.pump(_frame);
    await tester.pumpWidget(app(const Text('Nothing')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
