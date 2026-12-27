import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final list = find.byType(StyledDescriptionList);

  Widget page(
    Map<String, String> items, {
    Axis? axis,
    double width = 400,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    Style? termStyle,
    Style? descriptionStyle,
  }) => app(
    direction: direction,
    textScale: textScale,
    SizedBox(
      width: width,
      child: StyledDescriptionList(
        direction: axis,
        termStyle: termStyle,
        descriptionStyle: descriptionStyle,
        items: [
          for (final MapEntry(:key, :value) in items.entries)
            StyledDescription(term: key, description: Text(value)),
        ],
      ),
    ),
  );

  const event = {'Room': 'Hall', 'Day of the week': 'Monday'};

  testWidgets('All descriptions start at the same place', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(page(event, direction: direction));
      final all = tester.getRect(list);
      final isRight = direction == TextDirection.rtl;
      double start(String text) {
        final place = tester.getRect(find.text(text));
        return isRight ? all.right - place.right : place.left - all.left;
      }

      double top(String text) => tester.getTopLeft(find.text(text)).dy;

      expect([start('Room'), start('Day of the week')], [0, 0]);
      expect(start('Hall'), start('Monday'));
      expect(start('Hall'), greaterThan(100));
      expect(top('Room'), top('Hall'));
      expect(top('Room'), all.top);
      expect(top('Monday') - tester.getRect(find.text('Hall')).bottom, 12);
    }
  });

  testWidgets('They are below on a small screen or with large letters', (
    tester,
  ) async {
    Future<bool> isBelow({
      double width = 400,
      double textScale = 1,
      Axis? axis,
    }) async {
      await tester.pumpWidget(
        page(event, width: width, textScale: textScale, axis: axis),
      );
      await tester.pumpAndSettle();
      final term = tester.getRect(find.text('Room'));
      final description = tester.getRect(find.text('Hall'));
      final isBelow = description.top >= term.bottom;
      expect(description.left == term.left, isBelow);
      return isBelow;
    }

    expect(await isBelow(), isFalse);
    expect(await isBelow(width: 260), isTrue);
    expect(await isBelow(textScale: 2), isTrue);
    // Or if somebody wants it like that.
    expect(await isBelow(width: 260, axis: Axis.horizontal), isFalse);
    expect(await isBelow(axis: Axis.vertical), isTrue);
  });

  testWidgets('Large and small texts are on the same line', (tester) async {
    await tester.pumpWidget(
      page(
        event,
        termStyle: const Style(textStyle: TextStyle(fontSize: 12)),
        descriptionStyle: const Style(textStyle: TextStyle(fontSize: 24)),
      ),
    );
    // In the font of the tests, three quarters of a letter are above the line.
    double line(String text, double fontSize) =>
        tester.getTopLeft(find.text(text)).dy + fontSize * 0.75;
    expect(line('Room', 12), moreOrLessEquals(line('Hall', 24), epsilon: 0.6));
  });

  testWidgets('Long texts have several lines', (tester) async {
    final name = 'name ' * 12, text = 'text ' * 30;
    await tester.pumpWidget(page({name: text, 'Room': 'Hall'}));
    final all = tester.getRect(list);
    final term = tester.getRect(find.text(name));
    final description = tester.getRect(find.text(text));
    expect(description.left, greaterThanOrEqualTo(term.right));
    expect(description.right, lessThanOrEqualTo(all.right));
    expect(term.height, greaterThan(20));
    expect(
      tester.getTopLeft(find.text('Room')).dy,
      greaterThan(term.bottom.clamp(description.bottom, double.infinity)),
    );
  });

  testWidgets('A screen reader reads each pair together', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final width in [400.0, 200.0]) {
      await tester.pumpWidget(page(event, width: width));
      expect(
        tester.semantics.simulatedAccessibilityTraversal().map((n) => n.label),
        ['Room\nHall', 'Day of the week\nMonday'],
      );
    }
    semantics.dispose();
  });

  testWidgets('There can be a button in it', (tester) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 400,
          child: StyledDescriptionList(
            items: [
              StyledDescription(
                term: 'Phone',
                description: StyledButton.plain(
                  onPressed: () => calls++,
                  child: const Text('Call us'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Call us'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(tester.heard('Call us'), isSemantics(isButton: true));
    expect(tester.heard('Phone'), isSemantics(isButton: false));
    semantics.dispose();
  });

  testWidgets('Items come and go', (tester) async {
    const all = {'A': 'one', 'B': 'two', 'C': 'three'};
    double height() => tester.getSize(list).height;
    for (final names in [
      ['A', 'B'],
      ['B', 'C'],
      ['A', 'C'],
      ['B'],
    ]) {
      final some = {for (final name in names) name: all[name]!};
      await tester.pumpWidget(page(some));
      await tester.pumpAndSettle();
      final short = height();
      for (final (before, after) in [(some, all), (all, some)]) {
        final heights = [height()];
        await tester.pumpWidget(page(after));
        for (var i = 0; i < 40; i++) {
          heights.add(height());
          await tester.pump(const Duration(milliseconds: 16));
        }
        final change = heights.last - heights.first;
        expect(change, before.length < 3 ? greaterThan(10) : lessThan(-10));
        for (var i = 1; i < heights.length; i++) {
          final step = (heights[i] - heights[i - 1]) / change;
          expect(step, inInclusiveRange(0, 0.4), reason: '$heights');
        }
        await tester.pumpAndSettle();
      }
      expect(height(), short);
    }
  });

  testWidgets('Two items can have the same name', (tester) async {
    await tester.pumpWidget(
      app(
        const SizedBox(
          width: 400,
          child: StyledDescriptionList(
            items: [
              StyledDescription(term: 'Author', description: Text('Ana')),
              StyledDescription(term: 'Author', description: Text('Ben')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Author'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
