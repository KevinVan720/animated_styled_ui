import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_bars.dart';
import 'package:animated_styled_ui/src/chart_cells.dart';
import 'package:animated_styled_ui/src/chart_frame.dart';
import 'package:animated_styled_ui/src/chart_lines.dart';
import 'package:animated_styled_ui/src/chart_points.dart';
import 'package:animated_styled_ui/src/chart_slices.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

const _border = BorderSide(color: ink, width: 3);

/// Around something small, so that it doesn't get smaller.
final _around = _border.copyWith(strokeAlign: BorderSide.strokeAlignOutside);

StyledBarChart _bars({Style? first, Style? second, bool isStacked = false}) =>
    StyledBarChart(
      semanticLabel: 'Bars',
      isStacked: isStacked,
      series: [
        StyledChartSeries(label: 'A', values: const [4, 8], style: first),
        StyledChartSeries(label: 'B', values: const [6, 2], style: second),
      ],
    );

StyledPieChart _pie({Style? first, Style? second}) => StyledPieChart(
  semanticLabel: 'Pie',
  slices: [
    StyledPieSlice(label: 'A', value: 1, style: first),
    StyledPieSlice(label: 'B', value: 1, style: second),
  ],
);

StyledScatterChart _scatter({Style? first, Style? second}) =>
    StyledScatterChart(
      semanticLabel: 'Points',
      series: [
        StyledScatterSeries(
          label: 'A',
          points: const [StyledChartPoint(1, 1), StyledChartPoint(9, 9)],
          style: first,
        ),
        StyledScatterSeries(
          label: 'B',
          points: const [StyledChartPoint(5, 5)],
          style: second,
        ),
      ],
    );

StyledLineChart _lines({Style? first, Style? second}) => StyledLineChart(
  semanticLabel: 'Lines',
  series: [
    // The last one has no neighbor, so it is a dot.
    StyledChartSeries(label: 'A', values: const [4, 8, null, 6], style: first),
    StyledChartSeries(label: 'B', values: const [6, 2, 3, 1], style: second),
  ],
);

/// How many pixels in a [part] of a picture have exactly this [color].
int _countOf(Pixels pixels, Color color, Rect part) {
  final argb = color.toARGB32();
  var count = 0;
  for (var y = part.top.ceil(); y < part.bottom.floor(); y++) {
    for (var x = part.left.ceil(); x < part.right.floor(); x++) {
      final place = Offset(x.toDouble(), y.toDouble());
      if (pixels.at(place).toARGB32() == argb) count++;
    }
  }
  return count;
}

/// Remembers each mark that it draws, but not those in a legend.
class _Watch extends StylePainter {
  const _Watch(this.log);

  final List<_Mark> log;

  @override
  void paint(Canvas canvas, StyledBox box) {
    if ('${box.runtimeType}' == '_MarkBox') {
      log.add((
        size: box.size,
        outline: box.path.getBounds(),
        hovered: box.hovered,
        color: box.style.color,
      ));
    }
    super.paint(canvas, box);
  }
}

typedef _Mark = ({Size size, Rect outline, double hovered, Color? color});

void main() {
  Future<void> show(
    WidgetTester tester,
    Widget chart, {
    Style? mark,
    Style? cell,
    double? cornerRadius,
  }) async {
    await tester.pumpWidget(
      pictured(
        app(
          theme: colorful.merge(
            StyledThemeData(
              chartMark: mark,
              heatmapCell: cell,
              cornerRadius: cornerRadius,
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: chart),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// All small marks in a legend, or beside the numbers of one place.
  List<Style> small(WidgetTester tester, Finder part) => [
    for (final look in tester.looksIn(part))
      if (look.width case final width? when width < 20) look,
  ];

  group('The style of all marks', () {
    const all = Style(
      width: 12,
      shape: StadiumBorder(),
      // Each series has its own color.
      color: green,
      side: _border,
      opacity: 0.9,
      hovered: Style(color: yellow),
    );
    const own = Style(
      color: green,
      side: BorderSide(color: red),
    );

    testWidgets('is below that of a series, for bars', (tester) async {
      await show(tester, _bars(second: own), mark: all);
      final [a, b] = tester.painter<BarsPainter>().series;
      expect(a.look.color, blue);
      expect(a.look.side, _border);
      expect(a.look.shape, const StadiumBorder());
      expect(a.look.width, 12);
      expect(a.look.opacity, 0.9);
      expect(b.look.color, green);
      expect(b.look.side, const BorderSide(color: red));
      expect(b.look.width, 12);
    });

    testWidgets('is below that of a slice', (tester) async {
      await show(tester, _pie(second: own), mark: all);
      final [a, b] = tester.painter<SlicesPainter>().slices;
      expect(a.look.color, blue);
      expect(a.look.side, _border);
      expect(a.look.opacity, 0.9);
      expect(b.look.color, green);
      expect(b.look.side, const BorderSide(color: red));
    });

    testWidgets('is below that of a series, for points', (tester) async {
      await show(tester, _scatter(second: own), mark: all);
      final [a, b] = tester.painter<PointsPainter>().series;
      expect(a.look.color, blue);
      expect(a.look.side, _around);
      expect(a.look.opacity, 0.9);
      // Without colors, only its form says what it belongs to.
      expect(a.look.shape, const CircleBorder());
      expect(a.look.width, 10);
      expect(b.look.color, green);
      expect(b.look.side, const BorderSide(color: red));
    });

    testWidgets('is for the dots of a line, but not for the line', (
      tester,
    ) async {
      await show(tester, _lines(), mark: all);
      final painter = tester.painter<LinesPainter>();
      final line = painter.lines.first.look;
      expect(line.side!.width, 2);
      expect(line.side!.color, blue);
      expect(line.opacity, 0.9);
      expect(painter.dots.side, _around);
      expect(painter.dots.shape, const CircleBorder());
      expect(painter.dots.width, 8);
      // It is really there.
      await show(tester, _lines(), mark: const Style(side: _border));
      final dot = tester.placeIn<LinesPainter>(
        1,
        1 - painter.lines.first.marks.last.y,
      );
      expect(
        colored(
          await picture(tester),
          ink,
          Rect.fromCenter(center: dot, width: 30, height: 30),
        )!.size,
        // The pixels at the edge of a circle have a mixed color.
        within(distance: 3, from: const Size(14, 14)),
      );
    });

    testWidgets('is not for areas, and not for cells', (tester) async {
      await show(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StyledAreaChart(
              semanticLabel: 'Area',
              series: [
                StyledChartSeries(label: 'A', values: [4, 8]),
                StyledChartSeries(label: 'B', values: [6, 2]),
              ],
            ),
            StyledHeatmap(
              semanticLabel: 'Cells',
              values: const [
                [1, 2],
              ],
              labelStyle: Style(textStyle: TextStyle(color: ink.withAlpha(0))),
            ),
          ],
        ),
        mark: const Style(
          side: BorderSide(color: green, width: 3),
          painter: _Nothing(),
        ),
      );
      final pixels = await picture(tester);
      expect(colored(pixels, green), isNull);
      expect(colored(pixels, blue), isNotNull);
      final legend = small(tester, find.byType(ChartLegend));
      expect(legend, hasLength(2));
      for (final look in legend) {
        expect(look.side, isNull);
      }
    });

    testWidgets('says how marks appear', (tester) async {
      for (final (chart, painter) in [
        (_bars(), drawnBy<BarsPainter>()),
        (_pie(), drawnBy<SlicesPainter>()),
        (_scatter(), drawnBy<PointsPainter>()),
        (_lines(), drawnBy<LinesPainter>()),
      ]) {
        for (final hidden in [null, const Style()]) {
          await tester.pumpWidget(const SizedBox());
          final theme = StyledThemeData(chartMark: Style(hidden: hidden));
          await tester.pumpWidget(app(theme: theme, chart));
          StylePainter now() =>
              tester.widget<StyledContainer>(painter).style.painter!;
          final first = now();
          await tester.pumpAndSettle();
          expect(first == now(), hidden == null, reason: '$chart');
        }
      }
    });
  });

  group('Marks that somebody points at', () {
    const mark = Style(hovered: Style(color: yellow));

    /// Moves the [mouse] to a place in what this type of painter draws. Then
    /// there is something yellow.
    Future<void> expectYellow<T extends StylePainter>(
      WidgetTester tester,
      TestGesture mouse,
      Widget chart,
      double x,
      double y, {
      Matcher matcher = isNotNull,
    }) async {
      await mouse.moveTo(Offset.zero);
      await show(tester, chart, mark: mark);
      final place = tester.placeIn<T>(x, y);
      expect(colored(await picture(tester), yellow), isNull, reason: '$T');
      await mouse.moveTo(place);
      await tester.pumpAndSettle();
      final pixels = await picture(tester);
      final part = Rect.fromCenter(center: place, width: 40, height: 40);
      expect(colored(pixels, yellow, part), matcher, reason: '$T');
      if (matcher == isNotNull) {
        // But not everywhere.
        expect(colored(pixels, blue), isNotNull, reason: '$T');
      }
    }

    testWidgets('are hovered', (tester) async {
      final mouse = await tester.pointAt(Offset.zero);
      await expectYellow<BarsPainter>(tester, mouse, _bars(), 0.25, 0.9);
      await expectYellow<SlicesPainter>(tester, mouse, _pie(), 0.75, 0.5);
      await expectYellow<PointsPainter>(tester, mouse, _scatter(), 0.1, 0.9);
      await expectYellow<LinesPainter>(tester, mouse, _lines(), 0, 0.5);
    });

    testWidgets('keep a color of their own', (tester) async {
      const own = Style(color: green);
      await expectYellow<BarsPainter>(
        tester,
        await tester.pointAt(Offset.zero),
        _bars(first: own, second: own),
        0.25,
        0.9,
        matcher: isNull,
      );
    });
  });

  group('Small marks', () {
    testWidgets('look like the large ones', (tester) async {
      for (final (chart, marks) in [
        (_bars(), find.byType(ChartLegend)),
        (_pie(), find.byType(StyledPieChart)),
        (_scatter(), find.byType(ChartLegend)),
      ]) {
        await show(tester, chart, mark: const Style(side: _border));
        final thin = small(tester, marks);
        expect(thin.map((look) => look.color), [blue, red], reason: '$chart');
        for (final look in thin) {
          expect(look.side?.color, ink, reason: '$chart');
          expect(look.side?.width, 1.5, reason: '$chart');
        }
        // One that is thin already doesn't change.
        await show(
          tester,
          chart,
          mark: const Style(side: BorderSide(color: ink, width: 0.5)),
        );
        for (final look in small(tester, marks)) {
          expect(look.side?.width, 0.5, reason: '$chart');
        }
        // And without a border, there is none.
        await show(tester, chart);
        for (final look in small(tester, marks)) {
          expect((look.side ?? BorderSide.none).width, 0, reason: '$chart');
        }
      }
    });

    testWidgets('are as transparent as the large ones', (tester) async {
      final mouse = await tester.pointAt(Offset.zero);
      const half = Style(opacity: 0.5);
      for (final (chart, marks, place) in [
        (_bars(first: half), drawnBy<BarsPainter>(), const Offset(0.25, 0.9)),
        (
          _scatter(first: half),
          drawnBy<PointsPainter>(),
          const Offset(0.1, 0.9),
        ),
        (_lines(first: half), drawnBy<LinesPainter>(), const Offset(0, 0.5)),
      ]) {
        await mouse.moveTo(Offset.zero);
        await show(tester, chart);
        final legend = small(tester, find.byType(ChartLegend));
        expect(legend.first.opacity, 0.5, reason: '$chart');
        expect(legend.last.opacity, isNot(0.5), reason: '$chart');
        final box = tester.getRect(marks);
        await mouse.moveTo(box.topLeft + place.scale(box.width, box.height));
        await tester.pumpAndSettle();
        expect(small(tester, readout).first.opacity, 0.5, reason: '$chart');
      }
      await show(tester, _pie(first: half));
      expect(small(tester, find.byType(StyledPieChart)).first.opacity, 0.5);
    });

    testWidgets('are also beside the numbers of one place', (tester) async {
      await show(tester, _bars());
      final mouse = await tester.pointAt(
        tester.placeIn<BarsPainter>(0.25, 0.9),
      );
      // A short line is enough for a color.
      final lines = small(tester, readout);
      expect(lines, hasLength(2));
      for (final look in lines) {
        expect(look.height, lessThan(look.width!));
        expect(look.side, isNull);
      }
      // But not for a border.
      await show(tester, _bars(), mark: const Style(side: _border));
      final marks = small(tester, readout);
      expect(marks, hasLength(2));
      for (final look in marks) {
        expect(look.height, look.width);
        expect(look.side!.width, 1.5);
      }
      await mouse.moveTo(Offset.zero);
      await show(tester, _scatter(), mark: const Style(side: _border));
      await mouse.moveTo(tester.placeIn<PointsPainter>(0.1, 0.9));
      await tester.pumpAndSettle();
      expect(small(tester, readout).single.side!.width, 1.5);
      expect(small(tester, readout).single.shape, const CircleBorder());
    });
  });

  group('Another style for all marks moves smoothly, in a', () {
    setUpAll(loadFonts);

    for (final MapEntry(key: name, value: chart) in {
      'bar chart': _bars(),
      'pie chart': _pie(),
      'scatter chart': _scatter(),
      'line chart': _lines(),
    }.entries) {
      testWidgets(name, (tester) async {
        await showFilmed(
          tester,
          Keeper(
            false,
            builder: (isOther, _) => StyledTheme(
              data: StyledThemeData(
                chartMark: isOther
                    ? const Style(
                        width: 12,
                        shape: StadiumBorder(),
                        side: BorderSide(color: ink, width: 4),
                        shadows: [
                          BoxShadow(color: green, offset: Offset(4, 4)),
                        ],
                      )
                    : const Style(opacity: 0.5, side: BorderSide(color: red)),
              ),
              child: chart,
            ),
          ),
        );
        final keeper = tester.state<KeeperState<bool>>(
          find.byType(Keeper<bool>),
        );
        for (final isOther in [true, false]) {
          expectSmooth(
            await film(tester, () async => keeper.set(isOther)),
            isOther ? 'there' : 'back',
          );
          await tester.pumpAndSettle();
        }
        // Another painter fades in.
        final watch = _Watch([]);
        await tester.pumpWidget(const SizedBox());
        await showFilmed(
          tester,
          Keeper(
            false,
            builder: (isOther, _) => StyledTheme(
              data: StyledThemeData(
                chartMark: Style(painter: isOther ? const _Nothing() : watch),
              ),
              child: chart,
            ),
          ),
        );
        expect(watch.log, isNotEmpty);
        final other = tester.state<KeeperState<bool>>(
          find.byType(Keeper<bool>),
        );
        expectSmooth(
          await film(tester, () async => other.set(true)),
          'the painter',
        );
      });
    }
  });

  group('A painter draws', () {
    /// The marks that are drawn in one frame, by this type of painter.
    Future<List<_Mark>> drawn<T extends StylePainter>(
      WidgetTester tester,
      _Watch watch,
    ) async {
      watch.log.clear();
      tester
          .renderObject(
            find
                .descendant(
                  of: drawnBy<T>(),
                  matching: find.byWidgetPredicate(
                    (widget) => '${widget.runtimeType}' == '_StyledBox',
                  ),
                )
                .first,
          )
          .markNeedsPaint();
      await tester.pump();
      return [...watch.log];
    }

    /// The same while somebody points at this place in a [chart].
    Future<List<_Mark>> marks<T extends StylePainter>(
      WidgetTester tester,
      Widget chart,
      double x,
      double y,
    ) async {
      final watch = _Watch([]);
      await show(tester, chart, mark: Style(painter: watch));
      await tester.pointAt(tester.placeIn<T>(x, y));
      return drawn<T>(tester, watch);
    }

    testWidgets('each bar', (tester) async {
      final boxes = await marks<BarsPainter>(tester, _bars(), 0.25, 0.9);
      expect(boxes.map((box) => box.color), [blue, blue, red, red]);
      expect(boxes.map((box) => box.hovered), [1, 0, 1, 0]);
      final [four, eight, six, two] = [for (final box in boxes) box.size];
      expect(four.width, 24);
      expect(eight.height, closeTo(2 * four.height, 0.1));
      expect(six.height, closeTo(3 * two.height, 0.1));
      for (final box in boxes) {
        expect(box.outline, Offset.zero & box.size);
      }
    });

    testWidgets('each slice', (tester) async {
      final [a, b] = await marks<SlicesPainter>(tester, _pie(), 0.75, 0.5);
      expect([a.color, b.color], [blue, red]);
      expect([a.hovered, b.hovered], [1, 0]);
      // Each of them is a half of the same circle.
      final width = b.size.width;
      expect(b.outline.left, closeTo(0, 2));
      expect(b.outline.right, closeTo(width / 2, 2));
      expect(b.outline.height, closeTo(width, 3));
      expect(a.outline.left, closeTo(a.size.width / 2, 2));
      expect(a.outline.right, closeTo(a.size.width, 2));
    });

    testWidgets('each point', (tester) async {
      final boxes = await marks<PointsPainter>(tester, _scatter(), 0.1, 0.875);
      // The one that somebody points at is in front of the others.
      expect(boxes.map((box) => box.color), [blue, red, blue]);
      expect(boxes.map((box) => box.hovered), [0, 0, 1]);
      expect(boxes.first.size, const Size(10, 10));
      expect(boxes.last.size, const Size(14, 14));
    });

    testWidgets('each dot', (tester) async {
      final boxes = await marks<LinesPainter>(tester, _lines(), 0, 0.5);
      expect(boxes.map((box) => box.hovered), [0, 1, 1]);
      expect(boxes.map((box) => box.size).toSet(), {const Size(8, 8)});
    });

    testWidgets('each cell of a heatmap', (tester) async {
      final watch = _Watch([]);
      await show(
        tester,
        const StyledHeatmap(
          semanticLabel: 'Cells',
          values: [
            [1, null, 3],
            [2, 5, 4],
          ],
        ),
        cell: Style(painter: watch),
      );
      final cells = await drawn<CellsPainter>(tester, watch);
      expect(cells, hasLength(5));
      // Each one has its own shade.
      expect(cells.map((box) => box.color).toSet(), hasLength(5));
      expect(cells[3].color, blue);
    });

    testWidgets('what is hardly there, too', (tester) async {
      // A painter has its own colors, which don't know that they should fade.
      await show(
        tester,
        _bars(first: const Style(opacity: 0.5)),
        mark: const Style(painter: _Green()),
      );
      final pixels = await picture(tester);
      final half = Color.lerp(paper, green, 0.5)!;
      expect(
        pixels.at(tester.placeIn<BarsPainter>(0.25, 0.95).translate(-14, 0)),
        isSameColorAs(half, threshold: 0.01),
      );
      expect(
        pixels.at(tester.placeIn<BarsPainter>(0.25, 0.95).translate(14, 0)),
        green,
      );
    });
  });

  testWidgets('A border leaves something of a small bar', (tester) async {
    await show(
      tester,
      const StyledBarChart(
        semanticLabel: 'Small',
        series: [
          StyledChartSeries(label: 'A', values: [100, 3]),
        ],
      ),
      mark: const Style(side: _border),
    );
    final small = Rect.fromPoints(
      tester.placeIn<BarsPainter>(0.5, 0.5),
      tester.placeIn<BarsPainter>(1, 1),
    );
    final pixels = await picture(tester);
    expect(colored(pixels, ink, small), isNotNull);
    expect(colored(pixels, blue, small), isNotNull);
    // A large one has all of it.
    final large = Rect.fromPoints(
      tester.placeIn<BarsPainter>(0, 0),
      tester.placeIn<BarsPainter>(0.5, 1),
    );
    final outside = colored(pixels, ink, large)!;
    final inside = colored(pixels, blue, large)!;
    expect(outside.width - inside.width, closeTo(6, 1));
  });

  testWidgets('A shadow is always at the same side', (tester) async {
    const mark = Style(
      shadows: [BoxShadow(color: green, offset: Offset(6, 6))],
    );
    // Also below zero, where the round corners are at the bottom.
    await show(
      tester,
      const StyledBarChart(
        semanticLabel: 'Below zero',
        series: [
          StyledChartSeries(label: 'A', values: [-4, 4]),
        ],
      ),
      mark: mark,
    );
    for (final place in [0, 1]) {
      final part = Rect.fromPoints(
        tester.placeIn<BarsPainter>(place / 2, 0),
        tester.placeIn<BarsPainter>((place + 1) / 2, 1),
      );
      final pixels = await picture(tester);
      final bar = colored(pixels, blue, part)!;
      final shadow = colored(pixels, green, part.inflate(10))!;
      expect(shadow.right, closeTo(bar.right + 6, 1), reason: '$place');
      expect(shadow.bottom, closeTo(bar.bottom + 6, 1), reason: '$place');
      expect(shadow.top, greaterThan(bar.top), reason: '$place');
    }

    // And from right to left, where slices go around the other way.
    for (final direction in TextDirection.values) {
      await show(
        tester,
        Directionality(textDirection: direction, child: _pie()),
        mark: mark,
      );
      final pixels = await picture(tester);
      final circle = tester.getRect(drawnBy<SlicesPainter>());
      final (left, right) = direction == TextDirection.ltr
          ? (red, blue)
          : (blue, red);
      final shadow = colored(pixels, green, circle.inflate(10))!;
      final outer = colored(pixels, right, circle)!;
      expect(shadow.right, closeTo(outer.right + 6, 1), reason: '$direction');
      expect(
        colored(pixels, left, circle)!.left,
        lessThan(shadow.left),
        reason: '$direction',
      );
    }
  });

  testWidgets('A shadow never falls on another mark', (tester) async {
    // It is larger than the space between them.
    const shadows = [BoxShadow(color: green, spreadRadius: 6)];
    for (final (chart, painter) in [
      (_bars(isStacked: true), drawnBy<BarsPainter>()),
      (_pie(), drawnBy<SlicesPainter>()),
      (
        const StyledHeatmap(
          semanticLabel: 'Cells',
          values: [
            [9, 1, 9],
            [1, 9, 1],
          ],
        ),
        drawnBy<CellsPainter>(),
      ),
    ]) {
      Future<int> seen(List<BoxShadow>? shadows) async {
        final style = Style(shadows: shadows);
        await show(tester, chart, mark: style, cell: style);
        final pixels = await picture(tester);
        return _countOf(pixels, blue, tester.getRect(painter));
      }

      final before = await seen(null);
      expect(before, greaterThan(500), reason: '$chart');
      expect(await seen(shadows), before, reason: '$chart');
      expect(
        colored(await picture(tester), green),
        isNotNull,
        reason: '$chart',
      );
    }
  });

  testWidgets('A shadow can be larger or smaller than a slice', (tester) async {
    for (final share in [0.02, 0.3, 0.5, 0.97, 1.0]) {
      for (final hole in [0.0, 0.6]) {
        Future<Pixels> show(double spread) async {
          await tester.pumpWidget(
            pictured(
              app(
                theme: colorful,
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: StyledPieChart(
                    semanticLabel: 'One with a shadow',
                    holeFraction: hole,
                    slices: [
                      StyledPieSlice(
                        label: 'A',
                        value: share,
                        style: Style(
                          color: red,
                          shadows: [
                            BoxShadow(color: green, spreadRadius: spread),
                          ],
                        ),
                      ),
                      StyledPieSlice(
                        label: 'B',
                        value: 1 - share,
                        style: const Style(color: Color(0x00000000)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          return picture(tester);
        }

        final reason = '$share with a hole of $hole';
        var pixels = await show(5);
        final around = tester.getRect(drawnBy<SlicesPainter>()).inflate(20);
        final slice = colored(pixels, red, around)!;
        final shadow = colored(pixels, green, around)!;
        // It is around all of it.
        for (final (a, b) in [
          (slice.left, shadow.left),
          (slice.top, shadow.top),
          (shadow.right, slice.right),
          (shadow.bottom, slice.bottom),
        ]) {
          // The tip of a thin one can hardly be seen.
          final most = share < 0.1 ? 14 : 7;
          expect(a - b, inInclusiveRange(3, most), reason: reason);
        }
        // This one is behind the slice.
        pixels = await show(-5);
        expect(colored(pixels, green, around), isNull, reason: reason);
        expect(colored(pixels, red, around), slice, reason: reason);
      }
    }
  });

  testWidgets('A small line has a small dot', (tester) async {
    Future<BorderSide?> around(Style? mark) async {
      await show(tester, const StyledSparkline(values: [1, 3, 2]), mark: mark);
      return tester.painter<LinesPainter>().dots.side;
    }

    // The space around it is the same as in a large chart.
    expect((await around(null))!.width, 2);
    expect((await around(const Style(side: _border)))!.width, 1.5);
    expect(tester.painter<LinesPainter>().dots.width, 6);
  });

  testWidgets('A gradient can start where texts do', (tester) async {
    for (final direction in TextDirection.values) {
      await show(
        tester,
        Directionality(
          textDirection: direction,
          child: const StyledPieChart(
            semanticLabel: 'One slice',
            slices: [
              StyledPieSlice(
                label: 'A',
                value: 1,
                style: Style(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [red, blue],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      final pixels = await picture(tester);
      final left = pixels.at(tester.placeIn<SlicesPainter>(0.08, 0.5));
      final right = pixels.at(tester.placeIn<SlicesPainter>(0.92, 0.5));
      final (start, end) = direction == TextDirection.ltr
          ? (left, right)
          : (right, left);
      expect(start.r, greaterThan(start.b), reason: '$direction');
      expect(end.b, greaterThan(end.r), reason: '$direction');
    }
  });

  testWidgets('Corners are as round as everywhere else', (tester) async {
    Future<(Style bar, Style legend)> looks(double radius) async {
      await show(tester, _bars(), cornerRadius: radius);
      return (
        tester.painter<BarsPainter>().series.first.look,
        small(tester, find.byType(ChartLegend)).first,
      );
    }

    double roundOf(Style look) => switch (look.shape) {
      RoundedRectangleBorder(:final BorderRadius borderRadius) =>
        borderRadius.topLeft.x,
      _ => throw StateError('$look'),
    };
    final (sharp, sharpLegend) = await looks(0);
    expect([roundOf(sharp), roundOf(sharpLegend)], [0, 0]);
    final (usual, usualLegend) = await looks(8);
    expect(roundOf(usual), 4);
    expect(roundOf(usualLegend), inInclusiveRange(1, 3));
    // A small box isn't a circle.
    final (round, roundLegend) = await looks(double.infinity);
    expect(roundOf(round), 8);
    expect(roundOf(roundLegend), lessThan(roundLegend.width! / 2.5));
  });

  testWidgets('A point gets higher with its width', (tester) async {
    final watch = _Watch([]);
    await show(
      tester,
      StyledScatterChart(
        semanticLabel: 'Points',
        series: [
          for (var i = 0; i < 4; i++)
            StyledScatterSeries(
              label: '$i',
              points: [StyledChartPoint(i, i)],
              style: Style(width: 20, painter: watch),
            ),
        ],
      ),
    );
    expect(watch.log, isNotEmpty);
    for (final box in watch.log) {
      expect(box.size.width, closeTo(20, 0.001));
      expect(box.size.height, closeTo(20, 0.001));
    }
  });
}

/// Draws nothing at all.
class _Nothing extends StylePainter {
  const _Nothing();

  @override
  void paint(Canvas canvas, StyledBox box) {}

  @override
  void paintOver(Canvas canvas, StyledBox box) {}
}

/// Everything is green, whatever its style says.
class _Green extends StylePainter {
  const _Green();

  @override
  void paint(Canvas canvas, StyledBox box) =>
      canvas.drawPath(box.path, Paint()..color = green);
}
