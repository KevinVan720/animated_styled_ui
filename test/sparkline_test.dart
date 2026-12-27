import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_lines.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

void main() {
  final line = find.byType(StyledSparkline);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    pictured(
      app(
        theme: colorful,
        direction: direction,
        disableAnimations: disableAnimations,
        child,
      ),
    ),
  );

  LinesPainter soon(WidgetTester tester) => tester.painter<LinesPainter>();
  LinesPainter now(WidgetTester tester) =>
      tester.painterNow<LinesPainter>() as LinesPainter;

  /// How high each number is, from 0 to 1.
  List<double> heights(LinesPainter painter) => [
    for (final point in painter.lines.single.marks) point.y,
  ];

  /// The color at a place in its box, as far from the left and from the bottom
  /// as this, from 0 to 1.
  Future<Color> colorAt(WidgetTester tester, double x, double y) async =>
      (await picture(tester)).at(tester.placeIn<LinesPainter>(x, 1 - y));

  testWidgets('A sparkline fills its width', (tester) async {
    const week = StyledSparkline(values: [1, 2, 3]);
    await show(tester, const SizedBox(width: 300, child: week));
    expect(tester.getSize(line), const Size(300, 32));
    // A row gives it no width, and a table asks for one.
    for (final around in const [
      Row(children: [Text('Visitors'), week]),
      IntrinsicWidth(child: week),
    ]) {
      await show(tester, around);
      expect(tester.getSize(line), const Size(96, 32));
    }
    await show(
      tester,
      const Align(
        child: StyledSparkline(
          values: [1, 2, 3],
          style: Style(width: 200, height: 50),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(line), const Size(200, 50));
  });

  testWidgets('It goes from the lowest to the highest number', (tester) async {
    await show(
      tester,
      const StyledSparkline(values: [1000, 1010, 1005, 1010, 1002.5]),
    );
    expect(heights(soon(tester)), [0, 1, 0.5, 1, 0.25]);
    // Something of a filled area is also below the lowest one.
    await show(
      tester,
      const StyledSparkline(values: [1000, 1010], isFilled: true),
    );
    expect(heights(soon(tester)).first, inExclusiveRange(0, 0.3));
    expect(heights(soon(tester)).last, 1);
  });

  testWidgets('It works with any numbers', (tester) async {
    for (final isFilled in [false, true]) {
      for (final (values, dot) in [
        (const <num?>[], null),
        (const <num?>[null, null], null),
        (const <num?>[5], (0.5, 0.5)),
        (const <num?>[5, 5, 5], (1.0, 0.5)),
        (const <num?>[-3, 3, 1.5], (1.0, 0.75)),
        // The last one that there is.
        (const <num?>[1, null, 3, null, null], (0.5, 1.0)),
        (const <num?>[1, 0 / 0, 3, 1 / 0, -1 / 0], (0.5, 1.0)),
      ]) {
        await show(tester, StyledSparkline(values: values, isFilled: isFilled));
        await tester.pumpAndSettle();
        final painter = soon(tester);
        expect(painter.picked, dot?.$1);
        if (dot case (final x, final y)) {
          final height = isFilled && y != 0.5 ? 0.16 + 0.84 * y : y;
          expect(await colorAt(tester, x, height), blue);
        }
        expect(tester.takeException(), isNull);
      }
      // Only nothing is at the bottom.
      await show(
        tester,
        StyledSparkline(values: const [0, 0, 0], isFilled: isFilled),
      );
      await tester.pumpAndSettle();
      expect(heights(soon(tester)).first, lessThan(0.2));
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets('It ends where people stop to read, ${direction.name}', (
      tester,
    ) async {
      await show(
        tester,
        const StyledSparkline(values: [1, 1, 1, 9, 9, 9]),
        direction: direction,
      );
      final (start, end) = direction == TextDirection.ltr
          ? (0.0, 1.0)
          : (1.0, 0.0);
      // There is a dot, which is higher than the line.
      final pixels = await picture(tester);
      final dot = tester.placeIn<LinesPainter>(end, 0);
      final other = tester.placeIn<LinesPainter>(start, 1);
      expect(pixels.at(dot + const Offset(0, 1.5)), blue);
      expect(pixels.at(other + const Offset(0, 1.5)), paper);
      expect(tester.getRect(line).contains(dot + const Offset(3, 3)), isTrue);
    });
  }

  testWidgets('A style changes its line, its dot and its area', (tester) async {
    const values = [5, 5, 5];
    await show(
      tester,
      const StyledSparkline(
        values: values,
        style: Style(color: green),
      ),
    );
    expect(await colorAt(tester, 0.4, 0.5), green);
    expect(await colorAt(tester, 1, 0.5), green);

    await show(
      tester,
      const StyledSparkline(
        values: values,
        style: Style(
          color: green,
          side: BorderSide(color: red, width: 8),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(await colorAt(tester, 0.4, 0.5), red);
    expect(await colorAt(tester, 0.4, 0.5 + 3 / 22), red);
    expect(await colorAt(tester, 1, 0.5), green);

    const gradient = LinearGradient(colors: [red, blue]);
    await show(
      tester,
      const StyledSparkline(
        values: values,
        style: Style(gradient: gradient),
      ),
    );
    await tester.pumpAndSettle();
    final start = await colorAt(tester, 0.05, 0.5);
    expect(start.r, greaterThan(start.b));
    expect(await colorAt(tester, 1, 0.5), blue);

    await show(tester, const StyledSparkline(values: values, isFilled: true));
    await tester.pumpAndSettle();
    final area = await colorAt(tester, 0.4, 0.2);
    expect(area, isNot(paper));
    expect(contrast(area, paper), lessThan(1.5));
    expect(await colorAt(tester, 0.4, 0.8), paper);
    await show(
      tester,
      const StyledSparkline(
        values: values,
        isFilled: true,
        style: Style(gradient: LinearGradient(colors: [yellow, yellow])),
      ),
    );
    await tester.pumpAndSettle();
    expect(await colorAt(tester, 0.4, 0.2), yellow);
  });

  testWidgets('A screen reader only hears its label', (tester) async {
    final semantics = tester.ensureSemantics();
    const more = 'More visitors in the last weeks';
    await show(
      tester,
      const StyledSparkline(values: [1, 2, 3], semanticLabel: more),
    );
    expect(tester.heard(more).flagsCollection.isImage, isTrue);
    await tester.pumpWidget(const SizedBox());
    await show(tester, const StyledSparkline(values: [1, 2, 3]));
    expect(find.semantics.byLabel(RegExp('.+')), findsNothing);
    semantics.dispose();
  });

  testWidgets('The keyboard goes past it', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await show(
      tester,
      Column(
        children: [
          const StyledSparkline(values: [1, 2, 3], semanticLabel: 'Visitors'),
          Focus(focusNode: node, child: const Text('after')),
        ],
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(node.hasPrimaryFocus, isTrue);
  });

  group('A sparkline that changes', () {
    testWidgets('is simply there at first, or grows', (tester) async {
      await show(tester, const StyledSparkline(values: [1, 2, 3]));
      expect(now(tester), soon(tester));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
      await show(
        tester,
        const StyledSparkline(
          values: [1, 2, 3],
          style: Style(hidden: Style()),
        ),
      );
      expect(heights(now(tester)), [0, 0, 0]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(heights(now(tester)).last, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('goes to its new numbers', (tester) async {
      await show(tester, const StyledSparkline(values: [1, 2, 3]));
      await show(tester, const StyledSparkline(values: [1, 2, 3, 0]));
      await tester.pump(const Duration(milliseconds: 80));
      final painter = now(tester);
      expect(painter.lines.single.marks, hasLength(4));
      expect(painter.places.at[2], inExclusiveRange(2 / 3, 1));
      // The new one comes from beside the box. The dot at the end is on the way
      // to it.
      expect(painter.places.at[3], inExclusiveRange(1, 1.5));
      expect(painter.picked, 1);
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('only fades with less motion', (tester) async {
      await show(
        tester,
        const StyledSparkline(values: [1, 2, 3]),
        disableAnimations: true,
      );
      final start = now(tester);
      await show(
        tester,
        const StyledSparkline(values: [3, 1, 2]),
        disableAnimations: true,
      );
      final seen = <Object>{};
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (tester.painterNow<LinesPainter>() case final LinesPainter one) {
          seen.add(one);
        }
      }
      await tester.pumpAndSettle();
      expect(seen.difference({start, now(tester)}), isEmpty);
    });
  });
}
