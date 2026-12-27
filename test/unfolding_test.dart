import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/unfolding.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  /// Some rows with their colors, and how high they are.
  const colors = {
    'a': blue,
    'b': green,
    'c': red,
    'd': yellow,
    'e': Color(0xFF000000),
  };
  const heights = {'c': 100.0};

  /// The rows that somebody has tapped.
  final taps = <String>[];
  setUp(taps.clear);

  Widget list(
    String rows, {
    double margin = 0,
    double side = 0,
    StyleMotion motion = const StyleMotion.curve(
      Duration(milliseconds: 200),
      Curves.linear,
    ),
  }) => Unfolding(
    motion: motion,
    usualWidth: 80,
    rows: rows.split(''),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final id in rows.split(''))
          GestureDetector(
            key: ValueKey(id),
            behavior: HitTestBehavior.opaque,
            onTap: () => taps.add(id),
            child: Padding(
              padding: EdgeInsets.fromLTRB(side, 0, side, margin),
              child: UnfoldingRow(
                id: id,
                child: ColoredBox(
                  key: ValueKey('box $id'),
                  color: colors[id]!,
                  child: SizedBox(height: heights[id] ?? 40),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  /// Shows them at the top left of the window.
  Future<void> show(
    WidgetTester tester,
    Widget list, {
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    filmed(
      app(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 100, child: list),
        ),
        isCentered: false,
        disableAnimations: disableAnimations,
      ),
    ),
  );

  /// Lets some time go by. The first frame after a change starts the motion.
  Future<void> wait(WidgetTester tester, int milliseconds) =>
      tester.pump(Duration(milliseconds: milliseconds));

  Finder box(String id) => find.byKey(ValueKey('box $id'));
  double top(WidgetTester tester, String id) => tester.getTopLeft(box(id)).dy;
  double height(WidgetTester tester) =>
      tester.getSize(find.byType(Unfolding)).height;
  Future<Color> colorIn(WidgetTester tester, double y) =>
      colorAt(tester, Offset(50, y));

  testWidgets('New rows unfold below the one above them', (tester) async {
    await show(tester, list('ade'));
    expect([for (final id in 'ade'.split('')) top(tester, id)], [0, 40, 80]);
    await show(tester, list('abcde'));
    // Nothing has moved yet.
    expect(top(tester, 'd'), 40);
    expect(height(tester), 120);
    expect(await colorIn(tester, 45), yellow);
    await wait(tester, 100);
    expect(top(tester, 'b'), 40);
    expect(top(tester, 'c'), 80);
    expect(top(tester, 'd'), 110);
    expect(top(tester, 'e'), 150);
    expect(height(tester), 190);
    // They come slowly, and nothing of them is below the next row.
    final color = await colorIn(tester, 60);
    expect(color.g, greaterThan(color.r));
    expect(color.r, inExclusiveRange(green.r + 0.1, 0.95));
    expect(await colorIn(tester, 109), isNot(paper));
    expect(await colorIn(tester, 111), yellow);
    expect(await colorIn(tester, 189), colors['e']);
    expect(await colorIn(tester, 191), paper);
    await tester.pumpAndSettle();
    expect(top(tester, 'd'), 180);
    expect(height(tester), 260);
    expect(await colorIn(tester, 60), green);
    expect(await colorIn(tester, 179), red);
  });

  testWidgets('Rows that are gone fold away', (tester) async {
    await show(tester, list('abcd'));
    await show(tester, list('ad'));
    expect(top(tester, 'd'), 180);
    expect(height(tester), 220);
    await wait(tester, 100);
    expect(top(tester, 'b'), 40);
    expect(top(tester, 'c'), 80);
    expect(top(tester, 'd'), 110);
    expect(height(tester), 150);
    final color = await colorIn(tester, 109);
    expect(color.r, greaterThan(color.g));
    expect(color.g, inExclusiveRange(red.g + 0.1, 0.95));
    expect(await colorIn(tester, 111), yellow);
    expect(await colorIn(tester, 151), paper);
    await tester.pumpAndSettle();
    expect(box('b'), findsNothing);
    expect(box('c'), findsNothing);
    expect(top(tester, 'd'), 40);
    expect(height(tester), 80);
  });

  testWidgets('A row that is gone stays as wide as it was', (tester) async {
    await show(tester, list('abd', side: 10));
    await show(tester, list('ad', side: 10));
    await wait(tester, 100);
    expect(tester.getRect(box('b')), const Rect.fromLTWH(10, 40, 80, 40));
    await tester.pumpAndSettle();
  });

  testWidgets('It says so if there is not enough space', (tester) async {
    await show(tester, SizedBox(height: 100, child: list('ab')));
    expect(tester.takeException(), null);
    await show(tester, SizedBox(height: 100, child: list('abd')));
    expect('${tester.takeException()}', contains('overflowed by 20'));
    await tester.pumpAndSettle();
  });

  testWidgets('New rows go along with the one above them', (tester) async {
    await show(tester, list('abd'));
    await show(tester, list('bcd'));
    expect(top(tester, 'b'), 40);
    expect(top(tester, 'c'), 80);
    expect(top(tester, 'd'), 80);
    await wait(tester, 100);
    expect(top(tester, 'b'), 20);
    expect(top(tester, 'c'), 60);
    expect(top(tester, 'd'), 110);
    await tester.pumpAndSettle();
    expect(top(tester, 'c'), 40);
    expect(top(tester, 'd'), 140);
  });

  testWidgets('One that comes back goes on from where it is', (tester) async {
    await show(tester, list('acd'));
    final state = tester.element(box('c'));
    await show(tester, list('ad'));
    await wait(tester, 100);
    expect(top(tester, 'd'), 90);
    await show(tester, list('acd'));
    expect(top(tester, 'c'), 40);
    expect(top(tester, 'd'), 90);
    // It is still cut off.
    expect(await colorIn(tester, 131), paper);
    await wait(tester, 100);
    expect(top(tester, 'd'), 115);
    expect(await colorIn(tester, 135), yellow);
    await tester.pumpAndSettle();
    expect(top(tester, 'd'), 140);
    expect(await colorIn(tester, 100), red);
    expect(tester.element(box('c')), state);
  });

  testWidgets('A change in the middle of another one', (tester) async {
    await show(tester, list('abce'));
    await show(tester, list('abe'));
    await wait(tester, 100);
    // What the one that is gone was below is gone as well.
    expect(top(tester, 'e'), 130);
    await show(tester, list('ae'));
    expect(top(tester, 'c'), 80);
    expect(top(tester, 'e'), 130);
    await wait(tester, 100);
    expect(top(tester, 'b'), 40);
    expect(top(tester, 'c'), 80);
    expect(top(tester, 'e'), 85);
    await tester.pumpAndSettle();
    expect(box('b'), findsNothing);
    expect(box('c'), findsNothing);
    expect(height(tester), 80);
    // Something comes above another row that only just comes.
    await show(tester, list('ade'));
    await wait(tester, 100);
    expect(top(tester, 'd'), 40);
    expect(top(tester, 'e'), 60);
    await show(tester, list('abde'));
    expect(top(tester, 'd'), 40);
    expect(top(tester, 'e'), 60);
    await wait(tester, 100);
    expect(top(tester, 'b'), 40);
    expect(top(tester, 'd'), 60);
    expect(top(tester, 'e'), 90);
    await tester.pumpAndSettle();
    expect(top(tester, 'd'), 80);
    expect(height(tester), 160);
  });

  testWidgets('Everything can go away, and come back', (tester) async {
    await show(tester, list(''));
    expect(height(tester), 0);
    await show(tester, list('ab'));
    await wait(tester, 100);
    expect(height(tester), 40);
    expect(top(tester, 'b'), 40);
    expect(await colorIn(tester, 41), paper);
    await show(tester, list(''));
    await wait(tester, 100);
    expect(height(tester), 20);
    expect(top(tester, 'a'), 0);
    expect(await colorIn(tester, 21), paper);
    await tester.pumpAndSettle();
    expect(height(tester), 0);
    expect(box('a'), findsNothing);
  });

  testWidgets('Rows move to another place in the list', (tester) async {
    await show(tester, list('abd'));
    await show(tester, list('dab'));
    await wait(tester, 50);
    expect(top(tester, 'd'), 60);
    expect(top(tester, 'a'), 10);
    expect(top(tester, 'b'), 50);
    expect(height(tester), 120);
    await tester.pumpAndSettle();
    expect(top(tester, 'd'), 0);
    expect(top(tester, 'b'), 80);
  });

  testWidgets('A finger gets what somebody sees there', (tester) async {
    await show(tester, list('ade', margin: 10));
    Future<String?> at(double y) async {
      taps.clear();
      await tester.tapAt(Offset(50, y));
      return taps.firstOrNull;
    }

    // Nothing is between two of them.
    expect(await at(39), 'a');
    expect(await at(45), null);
    await show(tester, list('abcde', margin: 10));
    await wait(tester, 100);
    // The third one starts at 100, and is cut off at 130.
    expect(top(tester, 'd'), 130);
    expect(await at(60), 'b');
    expect(await at(95), null);
    expect(await at(129), 'c');
    expect(await at(131), 'd');
    expect(await at(169), 'd');
    expect(await at(175), null);
    expect(await at(181), 'e');
    await show(tester, list('ade', margin: 10));
    await wait(tester, 100);
    // Those that are gone can still be seen, but nobody can tap them.
    expect(top(tester, 'b'), 50);
    expect(await at(60), null);
    expect(await at(top(tester, 'd') + 1), 'd');
  });

  testWidgets('Whoever wants less motion only sees new rows appear', (
    tester,
  ) async {
    tester.wantLessMotion();
    await show(tester, list('ad'));
    await show(tester, list('abd'));
    expect(top(tester, 'd'), 80);
    expect(height(tester), 120);
    await wait(tester, 100);
    final color = await colorIn(tester, 60);
    expect(color.r, inExclusiveRange(green.r + 0.1, 0.95));
    await tester.pumpAndSettle();
    expect(await colorIn(tester, 60), green);
    await show(tester, list('ad'));
    expect(box('b'), findsNothing);
    expect(top(tester, 'd'), 40);
  });

  testWidgets('Without any motion, it is there at once', (tester) async {
    for (final isDevice in [true, false]) {
      await tester.pumpWidget(const SizedBox());
      final motion = isDevice ? const StyleMotion.spring() : StyleMotion.none;
      await show(tester, list('ad'), disableAnimations: isDevice);
      await show(
        tester,
        list('abd', motion: motion),
        disableAnimations: isDevice,
      );
      expect(top(tester, 'd'), 80);
      expect(await colorIn(tester, 60), green);
      expect(tester.hasRunningAnimations, false);
    }
  });

  testWidgets('It knows its size before it is there', (tester) async {
    // In a row, nothing says how wide it is.
    Future<RenderBox> showInRow(String rows) async {
      await tester.pumpWidget(
        app(Row(children: [list(rows)]), isCentered: false),
      );
      return tester.renderObject(find.byType(Unfolding));
    }

    final box = await showInRow('ad');
    expect(box.size, const Size(80, 80));
    for (final (rows, height) in [('abcd', 220.0), ('ad', 80.0)]) {
      final before = box.size.height;
      await showInRow(rows);
      for (final part in [0.0, 0.5, 1.0]) {
        if (part > 0) await wait(tester, 100);
        expect(box.size, Size(80, before + (height - before) * part));
        expect(box.getDryLayout(const BoxConstraints()), box.size);
        expect(box.getMinIntrinsicHeight(80), box.size.height);
        expect(box.getMaxIntrinsicHeight(80), box.size.height);
      }
      await tester.pumpAndSettle();
    }
  });
}
