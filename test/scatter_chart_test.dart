import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_points.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

const _design = StyledScatterSeries(
  label: 'Design',
  points: [
    StyledChartPoint(8, 6, label: 'Website'),
    StyledChartPoint(1, 2, label: 'Logo'),
    StyledChartPoint(3, 3.5, label: 'Icons'),
  ],
);
const _code = StyledScatterSeries(
  label: 'Code',
  points: [
    StyledChartPoint(3, 5, label: 'Login'),
    StyledChartPoint(6, 1, label: 'Search'),
  ],
);

StyledScatterChart _chart(
  List<StyledScatterSeries> series, {
  String? xLabelText = 'Estimated',
  String? yLabelText = 'Real',
  RawChartValueFormat? xValueFormat,
  String? semanticSummary,
  String? emptyText,
  bool hasTable = true,
}) => StyledScatterChart(
  semanticLabel: 'Tasks',
  semanticSummary: semanticSummary,
  xLabelText: xLabelText,
  yLabelText: yLabelText,
  series: series,
  valueFormat: const RawChartValueFormat(suffix: ' h'),
  xValueFormat: xValueFormat,
  emptyText: emptyText,
  hasTable: hasTable,
);

void main() {
  final chart = find.byType(StyledScatterChart);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    double textScale = 1,
    double width = 400,
  }) => tester.pumpWidget(
    pictured(
      app(
        theme: colorful,
        direction: direction,
        disableAnimations: disableAnimations,
        textScale: textScale,
        SizedBox(width: width, child: child),
      ),
    ),
  );

  PointsPainter soon(WidgetTester tester) => tester.painter<PointsPainter>();
  PointsPainter now(WidgetTester tester) =>
      tester.painterNow<PointsPainter>() as PointsPainter;
  PointMark? markOf(PointsPainter painter, String series, String name) =>
      painter.series
          .where((one) => one.key == series)
          .expand((one) => one.marks)
          .where((point) => point.key == name)
          .firstOrNull;

  /// Where a point is on the screen.
  Offset placeOf(
    WidgetTester tester,
    String series,
    String name, {
    TextDirection direction = TextDirection.ltr,
  }) {
    final (:x, :y, key: _, there: _, picked: _) = markOf(
      soon(tester),
      series,
      name,
    )!;
    return tester.placeIn<PointsPainter>(
      direction == TextDirection.ltr ? x : 1 - x,
      1 - y,
    );
  }

  for (final direction in TextDirection.values) {
    testWidgets('Points are where their numbers say, ${direction.name}', (
      tester,
    ) async {
      await show(tester, _chart(const [_design, _code]), direction: direction);
      Offset place(String series, String name) =>
          placeOf(tester, series, name, direction: direction);
      final logo = place('Design', 'Logo');
      final icons = place('Design', 'Icons');
      final website = place('Design', 'Website');
      final login = place('Code', 'Login');
      expect(login.dx, icons.dx);
      expect(login.dy, lessThan(icons.dy));
      final sign = direction == TextDirection.ltr ? 1 : -1;
      // Two and seven hours further than the first one.
      expect((icons.dx - logo.dx) * sign, greaterThan(0));
      expect((website.dx - logo.dx) / (icons.dx - logo.dx), closeTo(3.5, 0.01));
      expect(
        (logo.dy - website.dy) / (logo.dy - icons.dy),
        closeTo(8 / 3, .01),
      );
      final pixels = await picture(tester);
      for (final one in [logo, icons, website]) {
        expect(pixels.at(one), blue);
      }
      expect(pixels.at(login), red);
      // None of them is cut off at an edge.
      final box = tester.getRect(chart);
      expect(box.deflate(5).contains(website), isTrue);

      // The names of both directions are at their ends.
      final real = tester.getRect(find.text('Real'));
      final estimated = tester.getRect(find.text('Estimated'));
      expect(real.top, lessThan(website.dy));
      expect(estimated.bottom, closeTo(box.bottom, 1));
      if (direction == TextDirection.ltr) {
        expect(real.left, box.left);
        expect(estimated.right, closeTo(box.right - 5, 1));
      } else {
        expect(real.right, box.right);
        expect(estimated.left, closeTo(box.left + 5, 1));
      }
    });
  }

  testWidgets('Each series has its own shape', (tester) async {
    await show(tester, _chart(const [_design, _code]));
    final series = soon(tester).series;
    expect(series.first.look.shape, isNot(series.last.look.shape));
    // It is also in the legend.
    final marks = [
      for (final look in tester.looksIn(chart))
        if (look.shape == series.first.look.shape ||
            look.shape == series.last.look.shape)
          (look.shape, look.color),
    ];
    expect(marks, [
      (series.first.look.shape, blue),
      (series.last.look.shape, red),
    ]);
    // One series doesn't need that.
    await show(tester, _chart(const [_design]));
    await tester.pumpAndSettle();
    expect(find.text('Design'), findsNothing);
  });

  testWidgets('A mouse finds the closest point', (tester) async {
    await show(tester, _chart(const [_design, _code]));
    final mouse = await tester.pointAt(
      placeOf(tester, 'Design', 'Icons') + const Offset(6, 5),
    );
    expect(tester.read, ['Icons', '3 h', 'Estimated', '3.5 h', 'Real']);
    // It is a little larger now.
    expect(markOf(now(tester), 'Design', 'Icons')!.picked, 1);
    expect(markOf(now(tester), 'Design', 'Logo')!.picked, 0);
    await mouse.moveTo(placeOf(tester, 'Code', 'Login'));
    await tester.pumpAndSettle();
    expect(tester.read, ['Login', '3 h', 'Estimated', '5 h', 'Real']);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(tester.read, isEmpty);

    // A finger, too.
    await tester.tapAt(placeOf(tester, 'Code', 'Search'));
    await tester.pumpAndSettle();
    expect(tester.read.first, 'Search');
  });

  testWidgets('A point can do without any names', (tester) async {
    await show(
      tester,
      _chart(
        const [
          StyledScatterSeries(
            label: 'Tasks',
            points: [StyledChartPoint(1, 2), StyledChartPoint(3, 4)],
          ),
        ],
        xLabelText: null,
        yLabelText: null,
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(tester.read, ['Tasks', '1 h', '2 h']);
  });

  for (final direction in TextDirection.values) {
    testWidgets('The arrow keys go from the start to the end, '
        '${direction.name}', (tester) async {
      await show(tester, _chart(const [_design, _code]), direction: direction);
      final (next, previous) = direction == TextDirection.ltr
          ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
          : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.tab);
      final names = <String>[];
      for (final key in [next, next, next, next, previous]) {
        await tester.pressKey(key);
        names.add(tester.read.first);
      }
      expect(names, ['Logo', 'Icons', 'Website', 'Website', 'Icons']);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.read.first, 'Login');
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(tester.read, isEmpty);
    });
  }

  testWidgets('A screen reader hears the names of the points', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, _chart(const [_design, _code]));
    expect(
      tester.heard('Tasks').value,
      '2 series, 5 points, 1 h to 8 h, lowest 1 h, highest 6 h',
    );
    final heard = <String>[];
    for (var i = 0; i < 5; i++) {
      final node = tester.heard('Tasks');
      expect(node.increasedValue, isNotEmpty);
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pumpAndSettle();
      heard.add(tester.heard('Tasks').value);
    }
    // Two of them have the same number.
    expect(heard, [
      'Logo, 1 h, Design: 2 h',
      'Icons, 3 h, Design: 3.5 h',
      'Website, 8 h, Design: 6 h',
      'Login, 3 h, Code: 5 h',
      'Search, 6 h, Code: 1 h',
    ]);
    await tester.pumpWidget(const SizedBox());
    await show(tester, _chart(const [_design], semanticSummary: 'All good'));
    expect(tester.heard('Tasks').value, 'All good');
    semantics.dispose();
  });

  testWidgets('Both directions can have their own numbers', (tester) async {
    await show(
      tester,
      _chart(const [
        _design,
      ], xValueFormat: const RawChartValueFormat(suffix: ' km')),
    );
    expect(find.textContaining(' km'), findsWidgets);
    expect(find.textContaining(' h'), findsWidgets);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(tester.read, ['Logo', '1 km', 'Estimated', '2 h', 'Real']);
    await tester.tap(find.byType(InnerButton));
    await tester.pumpAndSettle();
    expect(find.text('8 km'), findsOneWidget);
    expect(find.text('6 h'), findsOneWidget);
  });

  testWidgets('The table has the names that there are', (tester) async {
    List<String> texts() => [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: find.byType(Table), matching: find.byType(Text)),
      ))
        text.data!.trim(),
    ];

    await show(tester, _chart(const [_design, _code]));
    await tester.tap(find.byType(InnerButton));
    await tester.pumpAndSettle();
    expect(texts(), [
      ...['', '', 'Estimated', 'Real'],
      ...['Website', 'Design', '8 h', '6 h'],
      ...['Logo', 'Design', '1 h', '2 h'],
      ...['Icons', 'Design', '3 h', '3.5 h'],
      ...['Login', 'Code', '3 h', '5 h'],
      ...['Search', 'Code', '6 h', '1 h'],
    ]);
    await show(
      tester,
      _chart(
        const [
          StyledScatterSeries(label: 'Tasks', points: [StyledChartPoint(1, 2)]),
        ],
        xLabelText: null,
        yLabelText: null,
      ),
    );
    await tester.pumpAndSettle();
    expect(texts(), ['x', 'y', '1 h', '2 h']);
    await show(
      tester,
      _chart(const [
        StyledScatterSeries(
          label: 'Tasks',
          points: [
            StyledChartPoint(1, 0 / 0, label: 'Open'),
            StyledChartPoint(2, 3, label: 'Done'),
          ],
        ),
      ]),
    );
    await tester.pumpAndSettle();
    expect(texts(), [
      ...['', 'Estimated', 'Real'],
      ...['Open', '1 h', ''],
      ...['Done', '2 h', '3 h'],
    ]);
    await show(tester, _chart(const [_design], hasTable: false));
    await tester.pumpAndSettle();
    expect(find.byType(InnerButton), findsNothing);
    expect(find.byType(Table), findsNothing);
  });

  for (final title in ['Estimated', null]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('Its button is beside the numbers, $title, $textScale', (
        tester,
      ) async {
        await show(
          tester,
          _chart(
            const [_design],
            xLabelText: title,
            xValueFormat: const RawChartValueFormat(suffix: ' d'),
          ),
          textScale: textScale,
        );
        expect(
          tester.getCenter(find.byType(StyledGlyph)).dy,
          moreOrLessEquals(tester.getCenter(find.text('0 d')).dy, epsilon: 1),
        );
        final box = tester.getRect(chart).inflate(0.01);
        for (final part in [
          find.byType(StyledGlyph),
          if (title != null) find.text(title),
        ]) {
          expect(box.expandToInclude(tester.getRect(part)), box);
        }
        final button = tester.getRect(find.byType(StyledGlyph));
        await tester.tap(find.byType(InnerButton));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(StyledGlyph)), button);
        expect(
          tester
              .getRect(
                find
                    .ancestor(
                      of: find.byType(Table),
                      matching: find.byType(SingleChildScrollView),
                    )
                    .last,
              )
              .bottom,
          lessThan(button.top),
        );
      });
    }
  }

  testWidgets('It works with any numbers', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (points, isEmpty) in [
      (const <StyledChartPoint>[], true),
      (const [StyledChartPoint(5, 5)], false),
      (const [StyledChartPoint(0, 0)], false),
      (const [StyledChartPoint(2, 3), StyledChartPoint(2, 3)], false),
      (const [StyledChartPoint(-5, -8), StyledChartPoint(-2, 3)], false),
      (const [StyledChartPoint(1e9, 1e-9), StyledChartPoint(0, 0)], false),
      (const [StyledChartPoint(0 / 0, 1), StyledChartPoint(1, 1 / 0)], true),
      (
        const [
          StyledChartPoint(1 / 0, 1),
          StyledChartPoint(1 / 0, 2),
          StyledChartPoint(2, 3),
          StyledChartPoint(3, 0 / 0),
        ],
        false,
      ),
    ]) {
      final count = points
          .where((point) => point.x.isFinite && point.y.isFinite)
          .length;
      await show(
        tester,
        _chart([
          StyledScatterSeries(label: 'A', points: points),
        ], emptyText: 'No tasks yet'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No tasks yet'),
        isEmpty ? findsOneWidget : findsNothing,
      );
      expect(
        tester.heard('Tasks').value,
        isEmpty ? 'No tasks yet' : contains('$count point'),
      );
      expect(soon(tester).series.single.marks, hasLength(count));
      for (final point in soon(tester).series.single.marks) {
        expect(point.x, inInclusiveRange(0.04, 0.96));
        expect(point.y, inInclusiveRange(0.04, 0.96));
      }
      expect(tester.takeException(), isNull);
    }
    semantics.dispose();
  });

  testWidgets('It works in a narrow box and with large letters', (
    tester,
  ) async {
    for (final (width, textScale) in [
      (160.0, 1.0),
      (160.0, 2.0),
      (400.0, 2.0),
    ]) {
      await show(
        tester,
        _chart(const [_design, _code]),
        width: width,
        textScale: textScale,
      );
      await tester.pumpAndSettle();
      final box = tester.getRect(chart);
      final texts = [
        for (final text in find.byType(Text).evaluate())
          tester.getRect(find.byWidget(text.widget)),
      ];
      for (final (i, one) in texts.indexed) {
        expect(one.left, greaterThanOrEqualTo(box.left - 0.01));
        expect(one.right, lessThanOrEqualTo(box.right + 0.01));
        for (final other in texts.skip(i + 1)) {
          expect(one.overlaps(other), isFalse, reason: '$one $other');
        }
      }
    }
  });

  testWidgets('Points can look different', (tester) async {
    await show(
      tester,
      _chart(const [
        StyledScatterSeries(
          label: 'A',
          points: [StyledChartPoint(2, 3), StyledChartPoint(4, 1)],
          style: Style(
            color: yellow,
            width: 20,
            height: 12,
            shape: RoundedRectangleBorder(),
            side: BorderSide(color: green, width: 2),
            hovered: Style(color: red),
          ),
        ),
      ]),
    );
    Offset place() {
      final (:x, :y, key: _, there: _, picked: _) = soon(tester)
          .series
          .single
          .marks
          .first;
      return tester.placeIn<PointsPainter>(x, 1 - y);
    }

    final part = Rect.fromCenter(center: place(), width: 60, height: 40);
    final outside = colored(await picture(tester), green, part)!;
    expect(outside.width, closeTo(20, 1));
    expect(outside.height, closeTo(12, 1));
    expect(colored(await picture(tester), yellow, part), isNotNull);
    await tester.pointAt(place());
    expect(colored(await picture(tester), yellow, part), isNull);
    expect(colored(await picture(tester), red, part), isNotNull);
  });

  group('Points that change', () {
    testWidgets('are simply there at first, or appear', (tester) async {
      await show(
        tester,
        _chart(const [
          _design,
          StyledScatterSeries(
            label: 'Code',
            points: [StyledChartPoint(3, 5, label: 'Login')],
            style: Style(hidden: Style()),
          ),
        ]),
      );
      expect(markOf(now(tester), 'Design', 'Logo')!.there, 1);
      expect(markOf(now(tester), 'Code', 'Login')!.there, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        markOf(now(tester), 'Code', 'Login')!.there,
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('go to their new place, also in another order', (tester) async {
      await show(tester, _chart(const [_design]));
      final before = markOf(now(tester), 'Design', 'Logo')!;
      final icons = markOf(now(tester), 'Design', 'Icons')!;
      await show(
        tester,
        _chart(const [
          StyledScatterSeries(
            label: 'Design',
            points: [
              StyledChartPoint(3, 3.5, label: 'Icons'),
              StyledChartPoint(7, 4, label: 'Logo'),
              StyledChartPoint(8, 6, label: 'Website'),
              StyledChartPoint(1, 2, label: 'New'),
            ],
          ),
        ]),
      );
      final after = markOf(soon(tester), 'Design', 'Logo')!;
      await tester.pump(const Duration(milliseconds: 80));
      final middle = markOf(now(tester), 'Design', 'Logo')!;
      expect(middle.x, inExclusiveRange(before.x, after.x));
      expect(middle.y, inExclusiveRange(before.y, after.y));
      expect(markOf(now(tester), 'Design', 'Icons'), icons);
      expect(
        markOf(now(tester), 'Design', 'New')!.there,
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('come and go with their series', (tester) async {
      await show(tester, _chart(const [_design, _code]));
      await show(tester, _chart(const [_code]));
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        markOf(now(tester), 'Design', 'Logo')!.there,
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(now(tester).series, hasLength(1));
      // It is still red, and has the same shape.
      expect(soon(tester).series.single.look.color, red);
      expect(
        soon(tester).series.single.look.shape,
        isNot(const CircleBorder()),
      );
    });

    testWidgets('can go away while somebody points at them', (tester) async {
      await show(tester, _chart(const [_design]));
      await tester.pointAt(placeOf(tester, 'Design', 'Website'));
      expect(tester.read.first, 'Website');
      await show(
        tester,
        _chart(const [
          StyledScatterSeries(
            label: 'Design',
            points: [StyledChartPoint(1, 2, label: 'Logo')],
          ),
        ]),
      );
      await tester.pumpAndSettle();
      expect(tester.read, isNot(contains('Website')));
      await show(tester, _chart(const []));
      await tester.pumpAndSettle();
      expect(tester.read, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('only fade with less motion', (tester) async {
      await show(tester, _chart(const [_design]), disableAnimations: true);
      final start = now(tester);
      await show(tester, _chart(const [_code]), disableAnimations: true);
      final seen = <Object>{};
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (tester.painterNow<PointsPainter>() case final PointsPainter one) {
          seen.add(one);
        }
      }
      await tester.pumpAndSettle();
      expect(seen.difference({start, now(tester)}), isEmpty);
    });
  });
}
