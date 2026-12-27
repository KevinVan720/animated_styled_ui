import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_bars.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

StyledBarChart _chart(
  List<StyledChartSeries> series, {
  List<String> labels = _days,
  bool isStacked = false,
  ValueChanged<int>? onPressed,
}) => StyledBarChart(
  semanticLabel: 'This week',
  series: series,
  labels: labels,
  isStacked: isStacked,
  onPressed: onPressed,
);

void main() {
  /// A chart that is 340 wide.
  Future<void> show(
    WidgetTester tester,
    Widget chart, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    pictured(
      app(
        theme: colorful,
        direction: direction,
        disableAnimations: disableAnimations,
        SizedBox(width: 340, child: chart),
      ),
    ),
  );

  /// Where the bar with this color is at the place with this number.
  Future<Rect?> bar(
    WidgetTester tester,
    Color color,
    int place, {
    int count = 5,
  }) async {
    final from = tester.placeIn<BarsPainter>(place / count, 0);
    final to = tester.placeIn<BarsPainter>((place + 1) / count, 1);
    return colored(await picture(tester), color, Rect.fromPoints(from, to));
  }

  testWidgets('Bars are as high as their numbers', (tester) async {
    await show(
      tester,
      _chart(const [
        StyledChartSeries(label: 'A', values: [4, 8, 0, null, -4]),
      ]),
    );
    final four = (await bar(tester, blue, 0))!;
    final eight = (await bar(tester, blue, 1))!;
    final minusFour = (await bar(tester, blue, 4))!;
    expect(four.width, closeTo(24, 1));
    expect(eight.height, closeTo(2 * four.height, 2));
    expect(minusFour.height, closeTo(four.height, 2));
    // They stand on the line at zero, or they hang below it.
    expect(eight.bottom, closeTo(four.bottom, 1));
    expect(minusFour.top, closeTo(four.bottom, 1));
    for (final nothing in [2, 3]) {
      expect(await bar(tester, blue, nothing), isNull);
    }
    // Only the end is round.
    final pixels = await picture(tester);
    Color corner(Rect bar, double x, double y) => pixels.at(
      Offset(
        x == 0 ? bar.left : bar.right - 1,
        y == 0 ? bar.top : bar.bottom - 1,
      ),
    );
    for (final x in [0.0, 1.0]) {
      expect(corner(eight, x, 0), isNot(blue));
      expect(corner(eight, x, 1), blue);
      expect(corner(minusFour, x, 0), blue);
      expect(corner(minusFour, x, 1), isNot(blue));
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets('Several bars are beside each other, ${direction.name}', (
      tester,
    ) async {
      await show(
        tester,
        _chart(const [
          StyledChartSeries(label: 'A', values: [4, 8, 6, 3, 1]),
          StyledChartSeries(label: 'B', values: [2, 4, 5, 3, 9]),
        ]),
        direction: direction,
      );
      final first = direction == TextDirection.ltr ? 0 : 4;
      final a = (await bar(tester, blue, first))!;
      final b = (await bar(tester, red, first))!;
      expect(a.height, closeTo(2 * b.height, 2));
      expect(a.bottom, b.bottom);
      expect(a.width, closeTo(b.width, 1));
      // There is a little space between them.
      expect(
        direction == TextDirection.ltr ? b.left - a.right : a.left - b.right,
        closeTo(2, 1.1),
      );
      // Both together are in the middle above their name.
      expect(
        tester.getCenter(find.text('Tue')).dx,
        closeTo(
          (await bar(tester, blue, direction == TextDirection.ltr ? 1 : 3))!
              .expandToInclude(
                (await bar(
                  tester,
                  red,
                  direction == TextDirection.ltr ? 1 : 3,
                ))!,
              )
              .center
              .dx,
          1,
        ),
      );
    });
  }

  testWidgets('Parts of something are on top of each other', (tester) async {
    await show(
      tester,
      _chart(isStacked: true, const [
        StyledChartSeries(label: 'A', values: [4, 8, -4, 5, 0]),
        StyledChartSeries(label: 'B', values: [4, null, -4, -5, 5]),
      ]),
    );
    final a = (await bar(tester, blue, 0))!, b = (await bar(tester, red, 0))!;
    expect(a.width, closeTo(24, 1));
    expect((b.left, b.right), (a.left, a.right));
    expect(a.top - b.bottom, closeTo(2, 1.1));
    // Together, they are as high as one bar with the same sum.
    final eight = (await bar(tester, blue, 1))!;
    expect(b.top, closeTo(eight.top, 1));
    expect(a.bottom, closeTo(eight.bottom, 1));
    // What is less than nothing goes down.
    final down = (await bar(tester, blue, 2))!;
    final further = (await bar(tester, red, 2))!;
    expect(down.top, closeTo(a.bottom, 1));
    expect(further.top - down.bottom, closeTo(2, 1.1));
    expect((await bar(tester, blue, 3))!.bottom, closeTo(a.bottom, 1));
    expect((await bar(tester, red, 3))!.top, closeTo(a.bottom, 1));

    // Only the end of a stack is round.
    final pixels = await picture(tester);
    expect(pixels.at(a.topLeft), blue);
    expect(pixels.at(b.topLeft), isNot(red));
    expect(pixels.at(eight.topLeft), isNot(blue));
    // The numbers go as far as the sums.
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('Many bars are narrow', (tester) async {
    Future<Rect> first(int count) async {
      await show(
        tester,
        StyledBarChart(
          semanticLabel: 'Many',
          series: [
            StyledChartSeries(
              label: 'A',
              values: [for (var i = 0; i < count; i++) 5],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return (await bar(tester, blue, 0, count: count))!;
    }

    expect((await first(3)).width, closeTo(24, 1));
    expect((await first(20)).width, inInclusiveRange(8, 13));
    // There is still something to see.
    expect(tester.painter<BarsPainter>().series.single.marks, hasLength(20));
    await show(
      tester,
      StyledBarChart(
        semanticLabel: 'Many',
        series: [
          StyledChartSeries(
            label: 'A',
            values: [for (var i = 0; i < 300; i++) i.isEven ? 5 : 10],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.getRect(drawnBy<BarsPainter>());
    final pixels = await picture(tester);
    expect(pixels.at(Offset(box.center.dx, box.bottom - 10)), isNot(paper));
  });

  testWidgets('A series can look different', (tester) async {
    await show(
      tester,
      _chart(const [
        StyledChartSeries(
          label: 'A',
          values: [4, 8, 6, 3, 1],
          style: Style(
            color: yellow,
            width: 12,
            shape: RoundedRectangleBorder(),
            side: BorderSide(color: green, width: 2),
          ),
        ),
        StyledChartSeries(
          label: 'B',
          values: [4, 8, 6, 3, 1],
          style: Style(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [red, blue],
            ),
          ),
        ),
      ]),
    );
    final outside = (await bar(tester, green, 1))!;
    final inside = (await bar(tester, yellow, 1))!;
    expect(outside.width, closeTo(12, 1));
    expect(inside.width, closeTo(8, 1));
    final pixels = await picture(tester);
    expect(pixels.at(outside.topLeft), green);

    // From red at the top to blue at the bottom.
    final gradient = tester.placeIn<BarsPainter>(0.3, 0);
    final x = outside.right + 10;
    final top = pixels.at(Offset(x, outside.top + 6));
    final bottom = pixels.at(Offset(x, outside.bottom - 6));
    expect(gradient.dx, isNotNull);
    expect(top.r, greaterThan(top.b));
    expect(bottom.b, greaterThan(bottom.r));

    // In the legend, too.
    final marks = [
      for (final look in tester.looksIn(find.byType(StyledBarChart)))
        if (look.width != null && look.width == look.height) look,
    ];
    expect(marks.first.color, yellow);
    expect(marks.last.gradient, isNotNull);
  });

  testWidgets('Somebody can see which bar they point at', (tester) async {
    await show(
      tester,
      _chart(const [
        StyledChartSeries(label: 'A', values: [4, 8, 6, 3, 1]),
      ]),
    );
    final usual = await bar(tester, blue, 1);
    expect(usual, isNotNull);
    await tester.pointAt(tester.placeIn<BarsPainter>(0.3, 0.9));
    // This one is a little lighter now, but not the others.
    expect(await bar(tester, blue, 1), isNull);
    expect(await bar(tester, blue, 0), isNotNull);
    expect(tester.read, ['Tue', '8']);

    // A style can say something else.
    await show(
      tester,
      _chart(const [
        StyledChartSeries(
          label: 'A',
          values: [4, 8, 6, 3, 1],
          style: Style(hovered: Style(color: green)),
        ),
      ]),
    );
    await tester.pumpAndSettle();
    expect(await bar(tester, green, 1), isNotNull);
    expect(await bar(tester, blue, 0), isNotNull);
  });

  group('A bar that does something', () {
    const values = [4, 8, 6, null, 1];
    late List<int> log;
    setUp(() => log = []);

    Widget chart({List<num?> numbers = values, bool canPress = true}) =>
        _chart([
          StyledChartSeries(
            label: 'A',
            values: numbers,
            style: const Style(pressed: Style(color: green)),
          ),
        ], onPressed: canPress ? log.add : null);

    for (final direction in TextDirection.values) {
      testWidgets('can be tapped, ${direction.name}', (tester) async {
        await show(tester, chart(), direction: direction);
        Offset at(double place) => tester.placeIn<BarsPainter>(
          direction == TextDirection.ltr ? place : 1 - place,
          0.95,
        );
        await tester.tapAt(at(0.3));
        await tester.tapAt(at(0.9));
        await tester.pumpAndSettle();
        expect(log, [1, 4]);
        // Somebody doesn't have to hit a low bar.
        await tester.tapAt(at(0.9) - const Offset(0, 100));
        await tester.pumpAndSettle();
        expect(log, [1, 4, 4]);
        // There is nothing at this place, and nothing beside the chart.
        await tester.tapAt(at(0.7));
        await tester.tapAt(at(-0.05));
        await tester.pumpAndSettle();
        expect(log, hasLength(3));
      });
    }

    testWidgets('changes its color under a finger', (tester) async {
      await show(tester, chart());
      final finger = await tester.startGesture(
        tester.placeIn<BarsPainter>(0.3, 0.95),
      );
      await tester.pumpAndSettle();
      expect(await bar(tester, green, 1), isNotNull);
      expect(await bar(tester, green, 0), isNull);
      // If the finger goes on, it only wants to know the numbers.
      await finger.moveBy(const Offset(30, 0));
      await finger.moveBy(const Offset(50, 0));
      await tester.pumpAndSettle();
      expect(await bar(tester, green, 1), isNull);
      expect(tester.read.first, 'Wed');
      await finger.up();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(tester.read, isEmpty);
    });

    testWidgets('has a hand as the cursor', (tester) async {
      await show(tester, chart());
      final mouse = await tester.pointAt(
        tester.placeIn<BarsPainter>(0.3, 0.95),
      );
      MouseCursor? cursor() =>
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
      expect(cursor(), SystemMouseCursors.click);
      expect(tester.read, ['Tue', '8']);
      await mouse.down(tester.placeIn<BarsPainter>(0.3, 0.95));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(log, [1]);
      // There is no number.
      await mouse.moveTo(tester.placeIn<BarsPainter>(0.5, -0.5));
      await tester.pumpAndSettle();
      expect(cursor(), SystemMouseCursors.basic);
    });

    testWidgets('answers to the enter key', (tester) async {
      await show(tester, chart());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      // Nobody has gone to a bar yet.
      expect(log, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, [1]);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(log, [1, 0]);
    });

    testWidgets('answers to a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester, chart());
      bool canTap() => tester
          .heard('This week')
          .getSemanticsData()
          .hasAction(SemanticsAction.tap);
      void act(SemanticsAction action) {
        final node = tester.heard('This week');
        node.owner!.performAction(node.id, action);
      }

      expect(canTap(), isFalse);
      act(SemanticsAction.increase);
      await tester.pumpAndSettle();
      act(SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(
        tester.heard('This week').getSemanticsData().value,
        contains('Tue'),
      );
      expect(canTap(), isTrue);
      act(SemanticsAction.tap);
      expect(log, [1]);
      semantics.dispose();
    });

    testWidgets('is only a bar without that', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(
        tester,
        _chart(const [StyledChartSeries(label: 'A', values: values)]),
      );
      await tester.tapAt(tester.placeIn<BarsPainter>(0.3, 0.95));
      await tester.pumpAndSettle();
      // It shows its number.
      expect(tester.read, ['Tue', '8']);
      expect(
        tester
            .heard('This week')
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse,
      );
      semantics.dispose();
    });

    testWidgets('can be in a box that has no space for it', (tester) async {
      // The button for the table is as wide as this.
      for (final width in [1.0, InnerButton.size, InnerButton.size + 1]) {
        await tester.pumpWidget(app(SizedBox(width: width, child: chart())));
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getCenter(find.byType(StyledBarChart)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$width');
      }
    });

    testWidgets('can go away while a finger is on it', (tester) async {
      await show(tester, chart());
      final finger = await tester.startGesture(
        tester.placeIn<BarsPainter>(0.9, 0.95),
      );
      await tester.pumpAndSettle();
      await show(
        tester,
        StyledBarChart(
          semanticLabel: 'This week',
          series: const [
            StyledChartSeries(label: 'A', values: [4, 8]),
          ],
          onPressed: log.add,
        ),
      );
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('can stop doing that while a finger is on it', (tester) async {
      await show(tester, chart());
      final finger = await tester.startGesture(
        tester.placeIn<BarsPainter>(0.3, 0.95),
      );
      await tester.pumpAndSettle();
      expect(await bar(tester, green, 1), isNotNull);
      await show(tester, chart(canPress: false));
      expect(tester.takeException(), isNull);
      await finger.up();
      await show(tester, chart());
      await tester.pumpAndSettle();
      expect(await bar(tester, green, 1), isNull);
      expect(log, isEmpty);
    });

    testWidgets('leaves as smoothly as any other', (tester) async {
      final heights = <double>[];
      for (final canPress in [false, true]) {
        await show(tester, chart(canPress: canPress));
        await tester.pumpAndSettle();
        final finger = await tester.startGesture(
          tester.placeIn<BarsPainter>(0.3, 0.95),
        );
        await tester.pumpAndSettle();
        await show(tester, chart(numbers: const [], canPress: canPress));
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(milliseconds: 100));
        heights.add((await bar(tester, blue, 0))?.height ?? 0);
        await finger.up();
        await tester.pumpAndSettle();
      }
      expect(heights.first, greaterThan(0));
      expect(heights.last, heights.first);
    });
  });

  group('Bars that change', () {
    const before = [
      StyledChartSeries(label: 'A', values: [4, 8, 6, 3, 1]),
      StyledChartSeries(label: 'B', values: [2, 4, 5, 3, 9]),
    ];

    BarsPainter now(WidgetTester tester) =>
        tester.painterNow<BarsPainter>() as BarsPainter;
    double lengthOf(BarsPainter painter, String key, int place) => painter
        .series
        .singleWhere((one) => one.key == key)
        .marks
        .singleWhere((bar) => bar.place == _days[place])
        .length;

    testWidgets('are simply there at first', (tester) async {
      await show(tester, _chart(before));
      final first = now(tester);
      expect(first, tester.painter<BarsPainter>());
      await tester.pump(const Duration(milliseconds: 50));
      expect(now(tester), first);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('grow if a style says so', (tester) async {
      await show(
        tester,
        _chart([
          before.first,
          const StyledChartSeries(
            label: 'B',
            values: [2, 4, 5, 3, 9],
            style: Style(hidden: Style()),
          ),
        ]),
      );
      final end = tester.painter<BarsPainter>();
      expect(lengthOf(now(tester), 'B', 4), 0);
      expect(lengthOf(now(tester), 'A', 1), lengthOf(end, 'A', 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        lengthOf(now(tester), 'B', 4),
        inExclusiveRange(0, lengthOf(end, 'B', 4)),
      );
      expect(lengthOf(now(tester), 'A', 1), lengthOf(end, 'A', 1));
      await tester.pumpAndSettle();
      expect(now(tester), end);
    });

    testWidgets('go to their new height', (tester) async {
      await show(tester, _chart(before));
      final start = lengthOf(now(tester), 'A', 4);
      await show(
        tester,
        _chart([
          const StyledChartSeries(label: 'A', values: [4, 8, 6, 3, 9]),
          before.last,
        ]),
      );
      final end = lengthOf(tester.painter(), 'A', 4);
      expect(end, closeTo(9 * start, 0.01));
      await tester.pump(const Duration(milliseconds: 80));
      final middle = lengthOf(now(tester), 'A', 4);
      expect(middle, inExclusiveRange(start, end));
      // Somebody changes their mind on the way. Nothing jumps.
      await show(tester, _chart(before));
      expect(lengthOf(now(tester), 'A', 4), closeTo(middle, 0.02));
      await tester.pumpAndSettle();
      expect(lengthOf(now(tester), 'A', 4), start);
    });

    testWidgets('come and go with their series, and keep their color', (
      tester,
    ) async {
      Color? colorOf(String key) => tester
          .painter<BarsPainter>()
          .series
          .singleWhere((one) => one.key == key)
          .look
          .color;

      await show(tester, _chart(before));
      expect((colorOf('A'), colorOf('B')), (blue, red));
      final start = lengthOf(now(tester), 'A', 1);
      await show(tester, _chart(before.sublist(1)));
      await tester.pump(const Duration(milliseconds: 80));
      // It is still there, but lower.
      expect(lengthOf(now(tester), 'A', 1), inExclusiveRange(0, start));
      await tester.pumpAndSettle();
      expect(now(tester).series, hasLength(1));
      expect(colorOf('B'), red);
      expect(find.text('B'), findsNothing);
      final alone = (await bar(tester, red, 1))!;
      expect(alone.width, closeTo(24, 1));
      expect(
        alone.center.dx,
        closeTo(tester.placeIn<BarsPainter>(0.3, 0).dx, 1),
      );

      // Another one takes the free color.
      await show(
        tester,
        _chart([
          const StyledChartSeries(label: 'C', values: [1, 2, 3, 4, 5]),
          before.last,
        ]),
      );
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        lengthOf(now(tester), 'C', 4),
        inExclusiveRange(0, lengthOf(tester.painter(), 'C', 4)),
      );
      await tester.pumpAndSettle();
      expect((colorOf('C'), colorOf('B')), (blue, red));
      expect(find.text('B'), findsOneWidget);
    });

    for (final direction in TextDirection.values) {
      testWidgets('make space for more of them, ${direction.name}', (
        tester,
      ) async {
        final days = 'abcdefghij'.split('');
        Widget last(int count) => _chart([
          StyledChartSeries(
            label: 'A',
            values: [for (var i = 0; i < count; i++) 3 + i % 4],
          ),
        ], labels: days.sublist(days.length - count));

        await show(tester, last(5), direction: direction);
        await show(tester, last(10), direction: direction);
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final places = now(tester).places.at;
          // No bar goes through another one.
          expect(places.keys, days);
          expect(places.values, orderedEquals([...places.values]..sort()));
          // Their names go along with them, also from beside the chart.
          for (final MapEntry(key: day, value: x) in places.entries) {
            expect(
              tester.getCenter(find.text('$day')).dx,
              moreOrLessEquals(
                tester
                    .placeIn<BarsPainter>(
                      direction == TextDirection.ltr ? x : 1 - x,
                      0,
                    )
                    .dx,
                epsilon: 1,
              ),
              reason: '$day after ${i + 1} frames',
            );
          }
        }
        await tester.pumpAndSettle();
        expect(now(tester), tester.painter<BarsPainter>());
        // The first five go away again.
        await show(tester, last(5), direction: direction);
        await tester.pump(const Duration(milliseconds: 80));
        expect(now(tester).places.at['e'], inExclusiveRange(-1 / 10, 9 / 20));
        await tester.pumpAndSettle();
        expect(now(tester).places.at.keys, days.sublist(5));
      });
    }

    /// The second bar is as high as this. The first one stays the same.
    Widget most(double value) => _chart([
      StyledChartSeries(label: 'A', values: [5, value]),
    ]);

    testWidgets('are always as high as the numbers beside them say', (
      tester,
    ) async {
      double heightOf(String text) =>
          tester.placeIn<BarsPainter>(0, 1).dy -
          tester.getCenter(find.text(text)).dy;

      await show(tester, most(10));
      final all = tester.getSize(drawnBy<BarsPainter>()).height;
      final heights = [heightOf('10')];
      expect(heights.single, closeTo(all, 0.5));
      await show(tester, most(40));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        heights.add(heightOf('10'));
        final five = lengthOf(now(tester), 'A', 0) * all;
        expect(five, closeTo(heights.last / 2, 1));
        // A new number comes from where it would have been before.
        expect(heightOf('40'), closeTo(4 * heights.last, 2));
      }
      expect(heights, [...heights]..sort((a, b) => b.compareTo(a)));
      await tester.pumpAndSettle();
      expect(heightOf('40'), closeTo(all, 0.5));
      expect(find.text('6'), findsNothing);
    });

    for (final MapEntry(key: name, value: motion) in {
      'usual': null,
      'bouncing': const StyleMotion.spring(bounce: 0.5),
      'swinging': const StyleMotion.curve(
        Duration(milliseconds: 300),
        Curves.easeInOutBack,
      ),
    }.entries) {
      testWidgets('stay beside the right numbers if they change again, with a '
          '$name motion', (tester) async {
        Future<void> show(double value) => tester.pumpWidget(
          app(
            theme: StyledThemeData(motion: motion),
            SizedBox(width: 340, child: most(value)),
          ),
        );
        for (final values in const [
          [10.0, 40.0, 90.0],
          [10.0, 40.0, 10.0],
          [10.0, 40.0, 9.0],
          [40.0, 10.0, 90.0],
          [10.0, -10.0, 40.0, 10.0],
        ]) {
          await show(values.first);
          await tester.pumpAndSettle();
          var seen = 0;
          for (final value in values.skip(1)) {
            await show(value);
            for (var i = 0; i < (value == values.last ? 40 : 6); i++) {
              await tester.pump(const Duration(milliseconds: 16));
              final painter = now(tester);
              final box = tester.getRect(drawnBy<BarsPainter>());
              // The first bar says where every number is.
              final five = lengthOf(painter, 'A', 0) * box.height;
              for (final text in ['-10', '10', '20', '40', '80']) {
                final found = find.text(text);
                // An old one can still be on its way out.
                if (found.evaluate().length != 1) continue;
                final zero = box.bottom - painter.zero * box.height;
                final at = zero - tester.getCenter(found).dy;
                expect(
                  at,
                  closeTo(int.parse(text) * five / 5, 0.5),
                  reason: '$text in $values, ${i + 1} frames after $value',
                );
                seen++;
              }
            }
          }
          expect(seen, greaterThan(40));
          await tester.pumpAndSettle();
        }
      });
    }

    testWidgets('do not stop if they change again', (tester) async {
      double height() => lengthOf(now(tester), 'A', 1) * 100;
      // Only one of them changes, and not the numbers at the side.
      Widget one(double value) => _chart([
        StyledChartSeries(label: 'A', values: [90, value]),
      ]);
      await show(tester, one(10));
      await show(tester, one(50));
      final steps = <double>[];
      for (var i = 0; i < 30; i++) {
        final before = height();
        await tester.pump(const Duration(milliseconds: 16));
        steps.add(height() - before);
        if (i == 5) await show(tester, one(55));
      }
      // It would start again from nothing.
      expect(steps[6], greaterThan(steps[5] * 0.8));
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i], greaterThanOrEqualTo(0));
        expect(steps[i] - steps[i - 1], inInclusiveRange(-1.5, 3));
      }
      // If they turn around, they don't do that at once, either.
      await tester.pumpAndSettle();
      await show(tester, one(10));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 64));
      final last = height();
      await show(tester, one(90));
      await tester.pump(const Duration(milliseconds: 16));
      expect(height(), lessThan(last));
      await tester.pumpAndSettle();
      expect(now(tester), tester.painter<BarsPainter>());
    });

    testWidgets('follow something that changes all the time', (tester) async {
      Widget at(int step) => _chart([
        StyledChartSeries(label: 'A', values: [100, step.toDouble()]),
      ]);
      await show(tester, at(0));
      await tester.pumpAndSettle();
      final all = lengthOf(tester.painter(), 'A', 0);
      for (var step = 1; step <= 60; step++) {
        await show(tester, at(step));
        await tester.pump(const Duration(milliseconds: 16));
      }
      // They aren't far behind it.
      expect(lengthOf(now(tester), 'A', 1) / all, inExclusiveRange(0.5, 0.6));
      await tester.pumpAndSettle();
      expect(lengthOf(now(tester), 'A', 1) / all, closeTo(0.6, 1e-9));
    });

    testWidgets('move onto each other', (tester) async {
      await show(tester, _chart(before));
      final beside = (await bar(tester, red, 1))!;
      await show(tester, _chart(before, isStacked: true));
      await tester.pump(const Duration(milliseconds: 80));
      expect(now(tester).stacked, inExclusiveRange(0, 1));
      final onTheWay = await bar(tester, red, 1);
      expect(onTheWay!.left, lessThan(beside.left));
      await tester.pumpAndSettle();
      final blueOne = (await bar(tester, blue, 1))!;
      expect((await bar(tester, red, 1))!.center.dx, blueOne.center.dx);
    });

    testWidgets('only fade with less motion', (tester) async {
      await show(tester, _chart(before), disableAnimations: true);
      final start = (await bar(tester, blue, 1))!;
      await show(
        tester,
        _chart(const [
          StyledChartSeries(label: 'A', values: [4, 4, 6, 3, 9]),
          StyledChartSeries(label: 'B', values: [2, 4, 5, 3, 9]),
        ]),
        disableAnimations: true,
      );
      final seen = <Rect?>{};
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        // On the way, there are two sets of bars, and none in the middle.
        final painter = tester.painterNow<BarsPainter>();
        if (painter is BarsPainter) {
          final length = lengthOf(painter, 'A', 1);
          seen.add(Rect.fromLTWH(0, 0, 1, length));
        }
      }
      await tester.pumpAndSettle();
      final end = (await bar(tester, blue, 1))!;
      expect(end.height, closeTo(start.height / 2, 2));
      expect(seen.length, lessThanOrEqualTo(2));
    });
  });
}
