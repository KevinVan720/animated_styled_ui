import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// Some boxes in as many lines as they need.
void main() {
  /// Boxes with a name and a width, each of them 20 high.
  Widget lines(
    Map<String, double> boxes, {
    double width = 250,
    Axis direction = Axis.horizontal,
    double spacing = 10,
    TextDirection textDirection = TextDirection.ltr,
    bool disableAnimations = false,
    bool comeAndGo = false,
  }) {
    final children = [
      for (final MapEntry(key: name, value: width) in boxes.entries)
        SizedBox(
          key: ValueKey(name),
          width: width,
          height: 20,
          child: Focus(child: Text(name)),
        ),
    ];
    Widget flowing(List<Widget> children) => Flowing(
      direction: direction,
      spacing: spacing,
      motion: const .spring(),
      children: children,
    );
    return app(
      direction: textDirection,
      disableAnimations: disableAnimations,
      isCentered: false,
      Align(
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (comeAndGo)
                ComeAndGo(
                  direction: direction,
                  builder: (context, children) => flowing(children),
                  children: children,
                )
              else
                flowing(children),
              const Text('Below'),
            ],
          ),
        ),
      ),
    );
  }

  Rect box(WidgetTester tester, String name) =>
      tester.getRect(find.byKey(ValueKey(name)).first);
  double below(WidgetTester tester) => tester.getTopLeft(find.text('Below')).dy;

  /// How far each of the [places] moves in the largest step, until they stay
  /// where they are.
  Future<double> largestStep(
    WidgetTester tester,
    Map<String, Offset> Function() places,
  ) async {
    var before = places(), largest = 0.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = places();
      for (final MapEntry(key: name, value: place) in now.entries) {
        final step = (place - (before[name] ?? place)).distance;
        if (step > largest) largest = step;
      }
      before = now;
    }
    return largest;
  }

  testWidgets('What does not fit goes to the next line', (tester) async {
    const boxes = {'a': 100.0, 'b': 80.0, 'c': 120.0, 'd': 120.0};
    await tester.pumpWidget(lines(boxes));
    expect(box(tester, 'a').topLeft, Offset.zero);
    expect(box(tester, 'b').topLeft, const Offset(110, 0));
    expect(box(tester, 'c').topLeft, const Offset(0, 20));
    // These two and their space are just as wide as the line.
    expect(box(tester, 'd').topLeft, const Offset(130, 20));
    expect(tester.getSize(find.byType(Flowing)), const Size(250, 40));

    await tester.pumpWidget(lines(boxes, textDirection: TextDirection.rtl));
    expect(box(tester, 'a').topRight, const Offset(800, 0));
    expect(box(tester, 'b').topRight, const Offset(690, 0));
    expect(box(tester, 'c').topRight, const Offset(800, 20));
  });

  testWidgets('In a column, each one has its own line', (tester) async {
    await tester.pumpWidget(
      lines({'a': 100, 'b': 80}, direction: Axis.vertical),
    );
    expect(box(tester, 'b').topLeft, const Offset(0, 20));
    expect(tester.getSize(find.byType(Flowing)), const Size(100, 40));
  });

  testWidgets('Smaller ones are in the middle of their line', (tester) async {
    await tester.pumpWidget(
      app(
        const Flowing(
          children: [
            SizedBox(key: ValueKey('a'), width: 20, height: 50),
            SizedBox(key: ValueKey('b'), width: 20, height: 20),
          ],
        ),
      ),
    );
    expect(box(tester, 'b').center.dy, box(tester, 'a').center.dy);
  });

  testWidgets('One that has to go to another line moves there', (tester) async {
    const boxes = {'a': 100.0, 'b': 80.0, 'c': 50.0};
    await tester.pumpWidget(lines(boxes, width: 260));
    expect(box(tester, 'c').topLeft, const Offset(200, 0));
    await tester.pumpWidget(lines(boxes, width: 240));
    // At first, it is still where it was, and so is what is below it.
    expect(box(tester, 'c').topLeft, const Offset(200, 0));
    expect(below(tester), 20);
    final step = await largestStep(
      tester,
      () => {
        'c': box(tester, 'c').topLeft,
        'below': tester.getTopLeft(find.text('Below')),
      },
    );
    expect(step, inExclusiveRange(1, 30));
    expect(box(tester, 'c').topLeft, const Offset(0, 20));
    expect(below(tester), 40);

    // It can turn around on its way.
    await tester.pumpWidget(lines(boxes, width: 260));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final there = box(tester, 'c').topLeft;
    expect(there.dx, inExclusiveRange(0, 200));
    await tester.pumpWidget(lines(boxes, width: 240));
    expect(box(tester, 'c').topLeft, within(distance: 1e-6, from: there));
    await tester.pumpAndSettle();
    expect(box(tester, 'c').topLeft, const Offset(0, 20));
  });

  testWidgets('A new order and a new direction move them, too', (tester) async {
    await tester.pumpWidget(lines({'a': 40, 'b': 40, 'c': 40}));
    await tester.pumpWidget(lines({'c': 40, 'a': 40, 'b': 40}));
    expect(box(tester, 'c').left, 100);
    expect(
      await largestStep(tester, () => {'c': box(tester, 'c').topLeft}),
      inExclusiveRange(1, 30),
    );
    expect(box(tester, 'c').left, 0);
    expect(box(tester, 'a').left, 50);

    // The one with the focus keeps it.
    final node = Focus.of(tester.element(find.text('b')))..requestFocus();
    await tester.pump();
    await tester.pumpWidget(
      lines({'c': 40, 'a': 40, 'b': 40}, direction: Axis.vertical),
    );
    expect(box(tester, 'b').topLeft, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(box(tester, 'b').topLeft, const Offset(0, 40));
    expect(node.hasFocus, isTrue);
  });

  testWidgets('With less motion, everything is there at once', (tester) async {
    const boxes = {'a': 100.0, 'b': 80.0, 'c': 50.0};
    await tester.pumpWidget(lines(boxes, width: 260, disableAnimations: true));
    await tester.pumpWidget(lines(boxes, width: 240, disableAnimations: true));
    expect(box(tester, 'c').topLeft, const Offset(0, 20));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  for (final textDirection in TextDirection.values) {
    testWidgets(
      'Nothing jumps when one comes or goes (${textDirection.name})',
      (tester) async {
        const all = {'a': 60.0, 'b': 60.0, 'c': 60.0, 'd': 100.0};
        Widget without(String? name) => lines(
          {...all}..remove(name),
          textDirection: textDirection,
          comeAndGo: true,
        );
        Map<String, Offset> places() => {
          for (final name in all.keys)
            if (find.byKey(ValueKey(name)).evaluate().isNotEmpty)
              name: box(tester, name).center,
          'below': tester.getTopLeft(find.text('Below')),
        };
        await tester.pumpWidget(without(null));
        expect(below(tester), 40);
        // In the middle of a line, at its end, and alone in it.
        for (final name in ['b', 'c', 'd', 'a']) {
          await tester.pumpWidget(without(name));
          expect(await largestStep(tester, places), lessThan(30), reason: name);
          await tester.pumpWidget(without(null));
          expect(await largestStep(tester, places), lessThan(30), reason: name);
        }
        expect(below(tester), 40);
      },
    );
  }

  testWidgets('It knows its size and its line of text before', (tester) async {
    await tester.pumpWidget(lines({'a': 100, 'b': 80, 'c': 90}));
    final flowing = tester.renderObject<RenderBox>(
      find.byWidgetPredicate((widget) => '${widget.runtimeType}' == '_Lines'),
    );
    const width = BoxConstraints(maxWidth: 250);
    expect(flowing.getDryLayout(width), const Size(190, 40));
    expect(flowing.getDryLayout(width), flowing.size);
    expect(flowing.getMaxIntrinsicWidth(double.infinity), 290);
    expect(flowing.getMinIntrinsicWidth(double.infinity), 100);
    expect(flowing.getMaxIntrinsicHeight(250), 40);
    expect(flowing.getMinIntrinsicHeight(110), 60);
    expect(flowing.getDryBaseline(width, TextBaseline.alphabetic), isNotNull);

    // The first line is on the same line as something beside all of it.
    await tester.pumpWidget(
      app(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('Beside', style: TextStyle(fontSize: 40)),
            Flowing(
              direction: Axis.vertical,
              children: [SizedBox(height: 20), Text('First'), Text('Second')],
            ),
          ],
        ),
      ),
    );
    double lineOf(String text) =>
        tester.getTopLeft(find.text(text)).dy +
        tester
            .renderObject<RenderBox>(find.text(text))
            .getDryBaseline(const BoxConstraints(), TextBaseline.alphabetic)!;
    expect(lineOf('First'), closeTo(lineOf('Beside'), 0.01));
  });

  testWidgets('It can be empty', (tester) async {
    await tester.pumpWidget(lines({}));
    expect(tester.getSize(find.byType(Flowing)), Size.zero);
    await tester.pumpWidget(lines({'a': 100}));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Flowing)), const Size(100, 20));
  });
}
