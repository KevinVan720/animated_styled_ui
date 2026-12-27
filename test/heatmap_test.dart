import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_cells.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

const _rows = ['Mon', 'Tue', 'Wed'];
const _columns = ['9 AM', '12 PM', '3 PM', '6 PM'];
const _values = <List<num?>>[
  [4, 6, 3, 0],
  [2, 5, 10, 1],
  [3, null, null, 2],
];

StyledHeatmap _chart({
  List<List<num?>> values = _values,
  List<String> rowLabels = _rows,
  List<String> columnLabels = _columns,
  num? min,
  num? max,
  double? height,
  String? semanticSummary,
  String? emptyText,
  bool hasTable = true,
  Style? cellStyle,
}) => StyledHeatmap(
  semanticLabel: 'Tasks',
  semanticSummary: semanticSummary,
  values: values,
  rowLabels: rowLabels,
  columnLabels: columnLabels,
  min: min,
  max: max,
  height: height,
  valueFormat: const RawChartValueFormat(suffix: ' h'),
  emptyText: emptyText,
  hasTable: hasTable,
  cellStyle: cellStyle,
);

void main() {
  final chart = find.byType(StyledHeatmap);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    double textScale = 1,
    double width = 400,
    StyledThemeData theme = colorful,
  }) => tester.pumpWidget(
    pictured(
      app(
        theme: theme,
        direction: direction,
        disableAnimations: disableAnimations,
        textScale: textScale,
        SizedBox(width: width, child: child),
      ),
    ),
  );

  CellsPainter soon(WidgetTester tester) => tester.painter<CellsPainter>();
  CellsPainter now(WidgetTester tester) =>
      tester.painterNow<CellsPainter>() as CellsPainter;
  CellMark? cellOf(CellsPainter painter, String row, String column) => painter
      .cells
      .where((cell) => cell.row == row && cell.column == column)
      .firstOrNull;

  /// The middle of a cell. The first column is the one from the left.
  Offset middle(
    WidgetTester tester,
    int row,
    int column, {
    int rows = 3,
    int columns = 4,
  }) => tester.placeIn<CellsPainter>(
    (column + 0.5) / columns,
    (row + 0.5) / rows,
  );

  for (final direction in TextDirection.values) {
    testWidgets('Cells have the color of their numbers, ${direction.name}', (
      tester,
    ) async {
      await show(tester, _chart(), direction: direction);
      final pixels = await picture(tester);
      Color at(int row, int column) => pixels.at(
        middle(
          tester,
          row,
          direction == TextDirection.ltr ? column : 3 - column,
        ),
      );
      // The highest one is blue, and lower ones are closer to the page.
      expect(at(1, 2), blue);
      final shades = [
        for (final (row, column) in [(1, 2), (0, 1), (1, 1), (0, 0), (0, 3)])
          contrast(at(row, column), paper),
      ];
      for (var i = 1; i < shades.length; i++) {
        expect(shades[i], lessThan(shades[i - 1]));
      }
      // Nothing is not the same as no number.
      expect(at(0, 3), isNot(paper));
      expect(at(2, 1), paper);
      expect(at(2, 2), paper);
      // Their names are beside them.
      final monday = tester.getRect(find.text('Mon'));
      expect(monday.center.dy, closeTo(middle(tester, 0, 0).dy, 1));
      final box = tester.getRect(drawnBy<CellsPainter>());
      expect(
        direction == TextDirection.ltr
            ? box.left - monday.right
            : monday.left - box.right,
        greaterThan(4),
      );
      expect(
        tester.getCenter(find.text('12 PM')).dx,
        closeTo(
          middle(tester, 0, direction == TextDirection.ltr ? 1 : 2).dx,
          1,
        ),
      );
    });
  }

  testWidgets('There is a little space around each cell', (tester) async {
    Future<Rect> highest() async {
      await tester.pumpAndSettle();
      return colored(await picture(tester), blue)!;
    }

    await show(tester, _chart(max: 10));
    final box = tester.getRect(drawnBy<CellsPainter>());
    final cell = await highest();
    // It has a margin of 1 without any style.
    expect(cell.width, closeTo(box.width / 4 - 2, 1));
    expect(cell.height, closeTo(box.height / 3 - 2, 1));
    // A theme can say something else.
    await show(
      tester,
      _chart(),
      theme: colorful.merge(
        const StyledThemeData(heatmapCell: Style(margin: EdgeInsets.all(5))),
      ),
    );
    final small = await highest();
    expect(small.width, closeTo(cell.width - 8, 1));
    expect(small.center.dx, closeTo(cell.center.dx, 1));
  });

  testWidgets('Its height fits its width', (tester) async {
    double cellHeight(int rows) =>
        tester.getSize(drawnBy<CellsPainter>()).height / rows;

    await show(tester, _chart());
    expect(cellHeight(3), closeTo(32, 0.1));
    await show(tester, _chart(cellStyle: const Style(height: 20)));
    await tester.pumpAndSettle();
    expect(cellHeight(3), closeTo(20, 0.1));
    // Many columns are squares.
    await show(
      tester,
      _chart(
        values: [
          for (var row = 0; row < 7; row++)
            [for (var column = 0; column < 24; column++) row * column],
        ],
        rowLabels: const [],
        columnLabels: const [],
      ),
    );
    await tester.pumpAndSettle();
    expect(
      cellHeight(7),
      closeTo(tester.getSize(drawnBy<CellsPainter>()).width / 24, 0.1),
    );
    await show(tester, _chart(height: 100));
    await tester.pumpAndSettle();
    expect(cellHeight(3), lessThan(30));
  });

  testWidgets('A scale says what the colors are', (tester) async {
    await show(tester, _chart());
    final scale = [
      for (final look in tester.looksIn(chart))
        if (look.gradient case final gradient?) gradient.colors,
    ].single;
    expect(scale.last, blue);
    expect(contrast(scale.first, paper), lessThan(1.3));
    double rightOf(String text) => tester.getRect(find.text(text)).right;
    expect(rightOf('0 h'), lessThan(rightOf('10 h')));

    // It doesn't have to start and end with the numbers that there are.
    await show(tester, _chart(min: 2, max: 20));
    await tester.pumpAndSettle();
    expect(find.text('2 h'), findsOneWidget);
    expect(find.text('20 h'), findsOneWidget);
    expect(cellOf(soon(tester), 'Tue', '3 PM')!.value, closeTo(8 / 18, 0.001));
    // What is outside has the same color as the end.
    expect(cellOf(soon(tester), 'Mon', '6 PM')!.value, 0);
    await show(tester, _chart(max: 5));
    await tester.pumpAndSettle();
    expect(cellOf(soon(tester), 'Tue', '3 PM')!.value, 1);
  });

  testWidgets('A mouse finds the number of a cell', (tester) async {
    await show(tester, _chart());
    final mouse = await tester.pointAt(middle(tester, 1, 3));
    expect(tester.read, ['Tue, 6 PM', '1 h']);
    // The cell has a border now.
    final cell = Rect.fromCenter(
      center: middle(tester, 1, 3),
      width: 200,
      height: 32,
    );
    expect(colored(await picture(tester), ink, cell), isNotNull);
    // There is no number.
    await mouse.moveTo(middle(tester, 2, 1));
    await tester.pumpAndSettle();
    expect(tester.read, isEmpty);
    expect(colored(await picture(tester), ink, cell), isNull);
    // A finger, too.
    await tester.tapAt(middle(tester, 0, 0));
    await tester.pumpAndSettle();
    expect(tester.read, ['Mon, 9 AM', '4 h']);
  });

  for (final direction in TextDirection.values) {
    testWidgets('The arrow keys go to the cells, ${direction.name}', (
      tester,
    ) async {
      await show(tester, _chart(), direction: direction);
      final (next, previous) = direction == TextDirection.ltr
          ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
          : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
      Future<String> press(LogicalKeyboardKey key) async {
        await tester.pressKey(key);
        return tester.read.firstOrNull ?? '';
      }

      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.read, isEmpty);
      expect(await press(next), 'Mon, 9 AM');
      expect(await press(next), 'Mon, 12 PM');
      expect(await press(LogicalKeyboardKey.arrowDown), 'Tue, 12 PM');
      expect(await press(previous), 'Tue, 9 AM');
      expect(await press(LogicalKeyboardKey.arrowDown), 'Wed, 9 AM');
      // It goes past the ones without a number.
      expect(await press(next), 'Wed, 6 PM');
      expect(await press(LogicalKeyboardKey.home), 'Wed, 9 AM');
      expect(await press(LogicalKeyboardKey.end), 'Wed, 6 PM');
      expect(await press(LogicalKeyboardKey.arrowUp), 'Tue, 6 PM');
      expect(await press(LogicalKeyboardKey.escape), '');
    });
  }

  testWidgets('A screen reader hears where the numbers are', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, _chart());
    expect(tester.heard('Tasks').value, contains('10 h'));
    final node = tester.heard('Tasks');
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(tester.heard('Tasks').value, 'Mon, 9 AM: 4 h');
    await tester.pumpWidget(const SizedBox());
    await show(tester, _chart(semanticSummary: 'Most of it is on Tuesday'));
    expect(tester.heard('Tasks').value, 'Most of it is on Tuesday');
    semantics.dispose();
  });

  testWidgets('It has the same numbers as a table', (tester) async {
    await show(tester, _chart());
    await tester.tap(find.byType(InnerButton));
    await tester.pumpAndSettle();
    expect(
      [
        for (final text in tester.widgetList<Text>(
          find.descendant(of: find.byType(Table), matching: find.byType(Text)),
        ))
          text.data!.trim(),
      ],
      [
        ...['', '9 AM', '12 PM', '3 PM', '6 PM'],
        ...['Mon', '4 h', '6 h', '3 h', '0 h'],
        ...['Tue', '2 h', '5 h', '10 h', '1 h'],
        ...['Wed', '3 h', '', '', '2 h'],
      ],
    );
    await show(tester, _chart(hasTable: false));
    await tester.pumpAndSettle();
    expect(find.byType(InnerButton), findsNothing);
    expect(find.byType(Table), findsNothing);
  });

  testWidgets('It works with any numbers', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (values, fractions) in [
      (const <List<num?>>[], const <double>[]),
      (const <List<num?>>[[], []], const <double>[]),
      (
        const <List<num?>>[
          [null, null],
        ],
        const <double>[],
      ),
      (
        const <List<num?>>[
          [5],
        ],
        const [1.0],
      ),
      (
        const <List<num?>>[
          [0, 0],
          [0],
        ],
        const [0.0, 0.0, 0.0],
      ),
      (
        const <List<num?>>[
          [-4, 0, 4],
        ],
        const [0.0, 0.5, 1.0],
      ),
    ]) {
      await show(
        tester,
        _chart(
          values: values,
          rowLabels: const [],
          columnLabels: const [],
          emptyText: 'No tasks yet',
        ),
      );
      await tester.pumpAndSettle();
      final isEmpty = fractions.isEmpty;
      expect(
        find.text('No tasks yet'),
        isEmpty ? findsOneWidget : findsNothing,
      );
      expect(
        tester.heard('Tasks').value,
        isEmpty ? 'No tasks yet' : isNot('No tasks yet'),
      );
      expect(find.byType(InnerButton), isEmpty ? findsNothing : findsOneWidget);
      expect([
        for (final cell in soon(tester).cells)
          if (cell.there == 1) cell.value,
      ], fractions);
      expect(tester.takeException(), isNull);
    }
    semantics.dispose();
  });

  testWidgets('It works in a narrow box and with large letters', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final (width, textScale) in [
        (160.0, 1.0),
        (160.0, 2.0),
        (400.0, 2.0),
      ]) {
        await show(
          tester,
          _chart(
            rowLabels: const ['Monday', 'Tuesday', 'Wednesday'],
            values: [
              for (var row = 0; row < 3; row++)
                [for (var column = 0; column < 12; column++) row * column],
            ],
            columnLabels: [for (var hour = 8; hour < 20; hour++) '$hour:00'],
          ),
          direction: direction,
          width: width,
          textScale: textScale,
        );
        await tester.pumpAndSettle();
        final box = tester.getRect(chart);
        final texts = [
          for (final text in find.byType(Text).evaluate())
            tester.getRect(find.byWidget(text.widget)),
        ];
        expect(find.text('8:00'), findsOneWidget);
        for (final (i, one) in texts.indexed) {
          expect(one.left, greaterThanOrEqualTo(box.left - 0.01));
          expect(one.right, lessThanOrEqualTo(box.right + 0.01));
          for (final other in texts.skip(i + 1)) {
            expect(one.overlaps(other), isFalse, reason: '$one $other');
          }
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Cells can look different', (tester) async {
    const mark = Style(
      gradient: LinearGradient(colors: [yellow, red]),
      shape: CircleBorder(),
      side: BorderSide(color: green, width: 2),
      hovered: Style(side: BorderSide(color: blue, width: 6)),
    );
    await show(tester, _chart(cellStyle: mark));
    final pixels = await picture(tester);
    // The lowest and the highest one have the ends of the gradient.
    expect(pixels.at(middle(tester, 0, 3)), yellow);
    expect(pixels.at(middle(tester, 1, 2)), red);
    expect(colored(pixels, green), isNotNull);
    expect(colored(pixels, blue), isNull);
    // It is a circle.
    final cell = Rect.fromCenter(
      center: middle(tester, 1, 2),
      width: 90,
      height: 32,
    );
    expect(colored(pixels, red, cell)!.width, lessThan(32));
    await tester.pointAt(middle(tester, 1, 2));
    expect(colored(await picture(tester), blue), isNotNull);
  });

  group('Cells that change', () {
    testWidgets('are simply there at first, or appear', (tester) async {
      await show(tester, _chart());
      expect(now(tester), soon(tester));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
      await show(tester, _chart(cellStyle: const Style(hidden: Style())));
      expect(cellOf(now(tester), 'Mon', '9 AM')!.there, 0);
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
      expect(cellOf(now(tester), 'Mon', '9 AM')!.there, 1);
    });

    testWidgets('go to their new color', (tester) async {
      await show(tester, _chart(max: 10));
      await show(
        tester,
        _chart(
          values: const [
            [9, 6, 3, 0],
            [2, 5, 10, 1],
            [3, 4, null, 2],
          ],
          max: 10,
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        cellOf(now(tester), 'Mon', '9 AM')!.value,
        inExclusiveRange(0.4, 0.9),
      );
      // A new number appears.
      expect(
        cellOf(now(tester), 'Wed', '12 PM')!.there,
        inExclusiveRange(0, 1),
      );
      expect(cellOf(now(tester), 'Tue', '9 AM')!.value, closeTo(0.2, 0.001));
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('go to their new place', (tester) async {
      await show(tester, _chart(height: 160));
      await show(
        tester,
        _chart(
          values: [
            [1, 1, 1, 1],
            ..._values,
          ],
          rowLabels: ['Sun', ..._rows],
          height: 160,
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      final rows = now(tester).rows;
      expect(rows.at['Mon'], inExclusiveRange(5 / 8, 5 / 6));
      expect(rows.at['Sun'], inExclusiveRange(7 / 8, 7 / 6));
      expect(rows.unit, inExclusiveRange(1 / 4, 1 / 3));
      expect(cellOf(now(tester), 'Sun', '9 AM')!.there, inExclusiveRange(0, 1));
      // The names of the rows go along with them.
      expect(
        tester.getCenter(find.text('Mon')).dy,
        moreOrLessEquals(
          tester.placeIn<CellsPainter>(0, 1 - rows.at['Mon']!).dy,
          epsilon: 1,
        ),
      );
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
      expect(find.text('Sun'), findsOneWidget);
    });

    testWidgets('stay beside their names', (tester) async {
      Widget weeks(int count) => _chart(
        rowLabels: [for (var i = 1; i <= count; i++) 'Week $i'],
        values: [for (var i = 0; i < count; i++) _values[i % 3]],
      );
      for (final (from, to) in [(3, 7), (7, 3)]) {
        await show(tester, weeks(from));
        await tester.pumpAndSettle();
        await show(tester, weeks(to));
        final seen = <Object>{};
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final rows = now(tester).rows.at;
          for (final MapEntry(key: name, value: y) in rows.entries) {
            final text = find.text('$name');
            if (text.evaluate().isEmpty) continue;
            seen.add(name);
            expect(
              tester.getCenter(text).dy,
              closeTo(tester.placeIn<CellsPainter>(0, 1 - y).dy, 0.5),
              reason: '$name after ${i + 1} frames, from $from to $to',
            );
          }
        }
        // That is also so for new ones, and for those that go away.
        expect(seen, hasLength(7));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('make space for more of them without a jump', (tester) async {
      Widget weeks(int count) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _chart(
                rowLabels: [for (var i = 1; i <= count; i++) 'Week $i'],
                values: [for (var i = 0; i < count; i++) _values[i % 3]],
              ),
            ),
            const SizedBox(key: ValueKey('beside'), width: 20),
          ],
        ),
      );
      double height() => tester.getSize(chart).height;
      double second() =>
          tester.getCenter(find.text('Week 2')).dy -
          tester.getTopLeft(chart).dy;

      await show(tester, weeks(3));
      final low = height(), place = second();
      await show(tester, weeks(9));
      final heights = [height()];
      expect(heights.single, closeTo(low, 0.01));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        heights.add(height());
        // What is there already stays where it is.
        expect(second(), closeTo(place, 0.1));
        expect(
          tester.getSize(find.byKey(const ValueKey('beside'))).height,
          height(),
        );
      }
      await tester.pumpAndSettle();
      expect(second(), closeTo(place, 0.01));
      expect(height(), closeTo(low + 6 * 32, 0.01));
      for (var i = 1; i < heights.length; i++) {
        expect(heights[i] - heights[i - 1], inInclusiveRange(0, 24));
      }

      // If there is less space beside each other, it follows at once.
      await show(tester, weeks(9), width: 200);
      final narrow = height();
      expect(narrow, lessThan(heights.last - 20));
      await tester.pumpAndSettle();
      expect(height(), narrow);
    });

    testWidgets('can go away while somebody points at them', (tester) async {
      await show(tester, _chart());
      await tester.pointAt(middle(tester, 2, 3));
      expect(tester.read.first, 'Wed, 6 PM');
      await show(
        tester,
        _chart(
          values: const [
            [4, 6],
          ],
          rowLabels: const ['Mon'],
          columnLabels: const ['9 AM', '12 PM'],
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.read, isNot(contains('Wed, 6 PM')));
      await show(tester, _chart(values: const [], rowLabels: const []));
      await tester.pumpAndSettle();
      expect(tester.read, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('only fade with less motion', (tester) async {
      await show(tester, _chart(), disableAnimations: true);
      final start = now(tester);
      await show(
        tester,
        _chart(
          values: const [
            [1, 2, 3, 4],
            [2, 5, 10, 1],
            [3, 4, 6, 2],
          ],
        ),
        disableAnimations: true,
      );
      final seen = <Object>{};
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (tester.painterNow<CellsPainter>() case final CellsPainter one) {
          seen.add(one);
        }
      }
      await tester.pumpAndSettle();
      expect(seen.difference({start, now(tester)}), isEmpty);
    });
  });
}
