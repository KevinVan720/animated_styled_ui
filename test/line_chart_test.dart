import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_lines.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May'];
const _first = StyledChartSeries(label: 'A', values: [4, 8, 2, 6, 6]);
const _second = StyledChartSeries(label: 'B', values: [1, 2, 3, 4, 5]);

StyledLineChart _lines(
  List<StyledChartSeries> series, {
  List<String> labels = _months,
  bool startsAtZero = true,
  Style? gridStyle,
}) => StyledLineChart(
  semanticLabel: 'Visitors',
  series: series,
  labels: labels,
  startsAtZero: startsAtZero,
  gridStyle: gridStyle,
);

StyledAreaChart _areas(List<StyledChartSeries> series) =>
    StyledAreaChart(semanticLabel: 'Hours', series: series, labels: _months);

void main() {
  Future<void> show(
    WidgetTester tester,
    Widget chart, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
  }) async {
    await tester.pumpWidget(
      pictured(
        app(
          theme: colorful,
          direction: direction,
          disableAnimations: disableAnimations,
          SizedBox(width: 340, child: chart),
        ),
      ),
    );
  }

  LinesPainter soon(WidgetTester tester) => tester.painter<LinesPainter>();
  LinesPainter now(WidgetTester tester) =>
      tester.painterNow<LinesPainter>() as LinesPainter;

  /// The points of a line, as far from the left and from the top as they are.
  List<Offset> points(LinesPainter painter, String key) => [
    for (final point
        in painter.lines.singleWhere((line) => line.key == key).marks)
      Offset(painter.places.at[point.place]!, 1 - point.y),
  ];

  /// The colors just at these places of the chart.
  Future<List<Color>> colors(
    WidgetTester tester,
    Iterable<Offset> places,
  ) async {
    final pixels = await picture(tester);
    return [
      for (final Offset(:dx, :dy) in places)
        pixels.at(tester.placeIn<LinesPainter>(dx, dy)),
    ];
  }

  for (final direction in TextDirection.values) {
    testWidgets('A line goes from point to point, ${direction.name}', (
      tester,
    ) async {
      await show(tester, _lines([_first]), direction: direction);
      final places = [
        for (final Offset(:dx, :dy) in points(soon(tester), 'A'))
          Offset(direction == TextDirection.ltr ? dx : 1 - dx, dy),
      ];
      // The highest number is at the top, and four is in the middle of it.
      expect(places[1].dy, lessThan(0.2));
      expect(1 - places[0].dy, closeTo((1 - places[1].dy) / 2, 0.001));
      expect(await colors(tester, places.sublist(1, 4)), everyElement(blue));
      final [start, next, ...] = places;
      expect(await colors(tester, [(start + next) / 2]), [blue]);
      // And nothing is below it.
      expect(
        await colors(tester, [(start + next) / 2 + const Offset(0, 0.13)]),
        [paper],
      );
    });
  }

  testWidgets('There is a gap where no number is', (tester) async {
    await show(
      tester,
      _lines([
        const StyledChartSeries(label: 'A', values: [5, 5, null, 5, null]),
      ], gridStyle: const Style(color: paper)),
    );
    final y = points(soon(tester), 'A').first.dy;
    expect(
      await colors(tester, [
        for (final x in [0.12, 0.35, 0.5, 0.65, 0.88]) Offset(x, y),
      ]),
      // A point without any neighbors is a dot.
      [blue, paper, paper, paper, paper],
    );
    expect(await colors(tester, [Offset(0.75, y)]), [blue]);
    // Nobody can point at nothing.
    await tester.pointAt(tester.placeIn<LinesPainter>(0.48, 0.5));
    expect(tester.read.first, isNot('Mar'));
  });

  testWidgets('One number is a dot in the middle', (tester) async {
    for (final chart in [
      _lines(
        [
          const StyledChartSeries(label: 'A', values: [5]),
        ],
        labels: const ['Jan'],
      ),
      const StyledAreaChart(
        semanticLabel: 'Hours',
        labels: ['Jan'],
        series: [
          StyledChartSeries(label: 'A', values: [5]),
        ],
      ),
    ]) {
      await show(tester, chart);
      await tester.pumpAndSettle();
      final [place] = points(soon(tester), 'A');
      expect(place.dx, 0.5);
      expect(await colors(tester, [place]), [blue]);
      expect(
        tester.getCenter(find.text('Jan')).dx,
        closeTo(tester.placeIn<LinesPainter>(0.5, 0).dx, 1),
      );
    }
  });

  testWidgets('Zeros are a line at the bottom', (tester) async {
    await show(
      tester,
      _lines([
        const StyledChartSeries(label: 'A', values: [0, 0, 0, 0, 0]),
      ]),
    );
    expect(points(soon(tester), 'A').map((point) => point.dy), everyElement(1));
    expect(find.text('0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zero is in the middle if there is more and less', (
    tester,
  ) async {
    await show(
      tester,
      _lines([
        const StyledChartSeries(label: 'A', values: [-10, 10]),
      ], labels: const []),
    );
    expect(soon(tester).zero, closeTo(0.5, 0.001));
    final [low, high] = points(soon(tester), 'A');
    expect((low.dy + high.dy) / 2, closeTo(0.5, 0.001));
    final zero = tester.getCenter(find.text('0')).dy;
    expect(zero, closeTo(tester.placeIn<LinesPainter>(0, 0.5).dy, 1));
  });

  testWidgets('A chart can start at another number', (tester) async {
    const series = [
      StyledChartSeries(label: 'A', values: [1010, 1020, 1015, 1040, 1030]),
    ];
    await show(tester, _lines(series));
    expect(find.text('0'), findsOneWidget);
    expect(points(soon(tester), 'A').first.dy, lessThan(0.5));
    await show(tester, _lines(series, startsAtZero: false));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNothing);
    expect(points(soon(tester), 'A').first.dy, greaterThan(0.7));
  });

  testWidgets('A line can look different', (tester) async {
    await show(
      tester,
      _lines([
        const StyledChartSeries(
          label: 'A',
          values: [5, 5, 5, 5, 5],
          style: Style(color: yellow, side: BorderSide(width: 10)),
        ),
        const StyledChartSeries(
          label: 'B',
          values: [2, 2, 2, 2, 2],
          style: Style(
            gradient: LinearGradient(colors: [red, green]),
            side: BorderSide(width: 6),
          ),
        ),
      ]),
    );
    final height = tester.getSize(drawnBy<LinesPainter>()).height;
    final a = points(soon(tester), 'A').first.dy;
    final b = points(soon(tester), 'B').first.dy;
    expect(
      await colors(tester, [
        Offset(0.4, a - 4 / height),
        Offset(0.4, a + 3.5 / height),
        Offset(0.4, a + 7 / height),
      ]),
      [yellow, yellow, paper],
    );
    final [start, end] = await colors(tester, [
      Offset(0.05, b),
      Offset(0.95, b),
    ]);
    expect(start.r, greaterThan(start.g));
    expect(end.g, greaterThan(end.r));
    // The same line is in the legend.
    final marks = [
      for (final look in tester.looksIn(find.byType(StyledLineChart)))
        if (look.shape is StadiumBorder) look,
    ];
    expect(marks.first.color, yellow);
    expect(marks.last.gradient, isNotNull);
  });

  testWidgets('Areas are a little of the same color', (tester) async {
    await show(
      tester,
      _areas([
        const StyledChartSeries(label: 'A', values: [8, 8, 8, 8, 8]),
        const StyledChartSeries(
          label: 'B',
          values: [4, 4, 4, 4, 4],
          style: Style(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [red, Color(0x00B91C1C)],
            ),
          ),
        ),
      ]),
    );
    final a = points(soon(tester), 'A').first.dy;
    final b = points(soon(tester), 'B').first.dy;
    final [line, below, above, other, bottom] = await colors(tester, [
      Offset(0.4, a),
      Offset(0.4, a + 0.05),
      Offset(0.4, a - 0.05),
      Offset(0.4, b),
      const Offset(0.4, 0.97),
    ]);
    expect(line, blue);
    expect(above, paper);
    expect(below, isNot(paper));
    // There is still enough contrast to the page for the texts and lines.
    expect(contrast(below, paper), lessThan(1.5));
    expect(below.b, greaterThan(below.r));
    expect(other, red);
    expect(contrast(bottom, paper), lessThan(contrast(red, paper) / 2));
  });

  testWidgets('An area below zero hangs down from it', (tester) async {
    await show(
      tester,
      _areas([
        const StyledChartSeries(label: 'A', values: [-8, -8, -8, -8, -8]),
      ]),
    );
    final y = points(soon(tester), 'A').first.dy;
    final [above, below] = await colors(tester, [
      Offset(0.4, y - 0.05),
      Offset(0.4, y + 0.05),
    ]);
    expect(above, isNot(paper));
    expect(below, paper);
  });

  testWidgets('A line and dots show where somebody is', (tester) async {
    await show(
      tester,
      _lines([
        _first,
        _second,
      ], gridStyle: const Style(hovered: Style(color: green))),
    );
    final places = [
      for (final key in ['A', 'B']) points(soon(tester), key)[2],
    ];
    expect(await colors(tester, [const Offset(0.5, 0.53)]), [paper]);
    await tester.pressKey(LogicalKeyboardKey.tab);
    for (var i = 0; i < 3; i++) {
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
    }
    expect(tester.read, ['Mar', '2', 'A', '3', 'B']);
    expect(await colors(tester, [const Offset(0.5, 0.53)]), [green]);
    // The dots are in front of that line, with a small gap around them.
    final size = tester.getSize(drawnBy<LinesPainter>());
    for (final (place, color) in [(places[0], blue), (places[1], red)]) {
      expect(
        await colors(tester, [
          place + Offset(0, 2.3 / size.height),
          place + Offset(0, 5 / size.height),
        ]),
        [color, paper],
      );
    }
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(await colors(tester, [const Offset(0.5, 0.53)]), [paper]);
  });

  group('Lines that change', () {
    testWidgets('are simply there at first', (tester) async {
      await show(tester, _areas([_first, _second]));
      expect(now(tester), soon(tester));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('grow if a style says so', (tester) async {
      await show(
        tester,
        _areas([
          const StyledChartSeries(
            label: 'A',
            values: [4, 8, 2, 6, 6],
            style: Style(hidden: Style()),
          ),
          _second,
        ]),
      );
      expect(points(now(tester), 'A').map((it) => it.dy), everyElement(1));
      expect(points(now(tester), 'B'), points(soon(tester), 'B'));
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('go to their new places', (tester) async {
      await show(tester, _lines([_first, _second]));
      final start = points(now(tester), 'A');
      await show(
        tester,
        _lines([
          const StyledChartSeries(label: 'A', values: [4, 1, 2, 6, 6]),
          _second,
        ]),
      );
      final end = points(soon(tester), 'A');
      await tester.pump(const Duration(milliseconds: 80));
      final middle = points(now(tester), 'A');
      expect(middle[1].dy, inExclusiveRange(start[1].dy, end[1].dy));
      expect(middle[1].dx, 0.25);
      await show(tester, _lines([_first, _second]));
      expect(points(now(tester), 'A')[1].dy, closeTo(middle[1].dy, 0.02));
      await tester.pumpAndSettle();
      expect(points(now(tester), 'A'), start);
    });

    testWidgets('make room for a new number', (tester) async {
      await show(tester, _lines([_first]));
      const labels = [..._months, 'Jun'];
      await show(
        tester,
        _lines([
          const StyledChartSeries(label: 'A', values: [4, 8, 2, 6, 6, 7]),
        ], labels: labels),
      );
      await tester.pump(const Duration(milliseconds: 80));
      final middle = points(now(tester), 'A');
      // May was at the end, and June comes from beside it.
      expect(middle, hasLength(6));
      expect(middle[4].dx, inExclusiveRange(0.8, 1));
      expect(middle[5].dx, inExclusiveRange(1, 1.25));
      await tester.pumpAndSettle();
      expect(points(now(tester), 'A')[4].dx, closeTo(0.8, 0.001));

      // The oldest one goes away at the start, and all others move there.
      await show(
        tester,
        _lines([
          const StyledChartSeries(label: 'A', values: [8, 2, 6, 6, 7]),
        ], labels: labels.sublist(1)),
      );
      await tester.pump(const Duration(milliseconds: 80));
      final marks = now(tester).lines.single.marks;
      expect(marks.map((point) => point.place), labels);
      final places = [for (final Offset(:dx) in points(now(tester), 'A')) dx];
      expect(places.first, inExclusiveRange(-0.25, 0));
      expect(places, [...places]..sort());
      await tester.pumpAndSettle();
      expect(points(now(tester), 'A'), hasLength(5));
    });

    testWidgets('can have a gap that opens and closes', (tester) async {
      await show(tester, _lines([_first]));
      await show(
        tester,
        _lines([
          const StyledChartSeries(label: 'A', values: [4, 8, null, 6, 6]),
        ]),
      );
      await tester.pump(const Duration(milliseconds: 80));
      final point = now(tester).lines.single.marks[2];
      expect(point.there, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(now(tester).lines.single.marks[2].there, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('come and go with their series, and keep their color', (
      tester,
    ) async {
      Color? colorOf(String key) =>
          soon(tester).lines
              .singleWhere((line) => line.key == key)
              .look
              .side
              ?.color;

      await show(tester, _lines([_first, _second]));
      expect((colorOf('A'), colorOf('B')), (blue, red));
      await show(tester, _lines([_second]));
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        now(tester).lines.singleWhere((line) => line.key == 'A').there,
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(now(tester).lines, hasLength(1));
      expect(colorOf('B'), red);
      await show(tester, _lines([_first, _second]));
      await tester.pumpAndSettle();
      expect((colorOf('A'), colorOf('B')), (blue, red));
    });

    testWidgets('go to a new color', (tester) async {
      await show(tester, _lines([_first]));
      await show(
        tester,
        _lines([
          const StyledChartSeries(
            label: 'A',
            values: [4, 8, 2, 6, 6],
            style: Style(color: yellow, side: BorderSide(width: 8)),
          ),
        ]),
      );
      await tester.pump(const Duration(milliseconds: 80));
      final side = now(tester).lines.single.look.side!;
      expect(side.width, inExclusiveRange(2, 8));
      expect(side.color, isNot(anyOf(blue, yellow)));
      await tester.pumpAndSettle();
      expect(now(tester).lines.single.look.side!.color, yellow);
    });

    testWidgets('only fade with less motion', (tester) async {
      await show(tester, _lines([_first]), disableAnimations: true);
      final start = now(tester);
      await show(
        tester,
        _lines([
          const StyledChartSeries(label: 'A', values: [4, 1, 2, 6, 6]),
        ]),
        disableAnimations: true,
      );
      final seen = <Object>{};
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (tester.painterNow<LinesPainter>() case final LinesPainter painter) {
          seen.add(painter);
        }
      }
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
      // There is nothing in the middle.
      expect(seen.difference({start, now(tester)}), isEmpty);
    });
  });
}
