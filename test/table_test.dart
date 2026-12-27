import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/cell_row.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/table.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const items = [
    [Text('Oats'), Text('2')],
    [Text('Milk'), Text('12')],
  ];

  Widget list({
    List<StyledTableColumn> columns = const [
      StyledTableColumn(label: 'Item', flex: 2),
      StyledTableColumn(label: 'Amount', isNumeric: true),
    ],
    List<List<Widget>> rows = items,
    double width = 400,
    double? height,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    Style? style,
    Style? headerStyle,
    Style? rowStyle,
    StyledThemeData? theme,
  }) => app(
    theme: theme,
    direction: direction,
    textScale: textScale,
    SizedBox(
      width: width,
      height: height,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        heightFactor: height == null ? 1 : null,
        child: StyledTable(
          semanticLabel: 'Shopping list',
          style: style,
          headerStyle: headerStyle,
          rowStyle: rowStyle,
          columns: columns,
          rows: rows,
        ),
      ),
    ),
  );

  final table = find.byType(StyledTable);

  /// Where a text is in the table.
  Rect place(WidgetTester tester, String text) =>
      tester.getRect(find.text(text)).shift(-tester.getTopLeft(table));

  testWidgets('Its columns share the space', (tester) async {
    await tester.pumpWidget(list());
    expect(tester.getSize(table).width, 400);
    // There are 12 at both sides, and 16 between two columns.
    expect(place(tester, 'Item').left, 12);
    expect(place(tester, 'Oats').left, 12);
    expect(place(tester, 'Amount').right, 388);
    expect(place(tester, '2').right, 388);
    expect(place(tester, '12').right, 388);
    await tester.pumpWidget(
      list(
        columns: const [
          StyledTableColumn(label: 'Item', width: 100),
          StyledTableColumn(label: 'Amount'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(place(tester, 'Amount').left, 12 + 100 + 16);
    expect(place(tester, '2').left, 12 + 100 + 16);
    await tester.pumpWidget(
      list(
        columns: const [
          StyledTableColumn(label: 'Item', width: 100),
          StyledTableColumn(label: 'Amount', alignment: Alignment.center),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(place(tester, 'Amount').center.dx, 128 + 260 / 2);
    expect(place(tester, '2').center.dx, 128 + 260 / 2);
  });

  testWidgets('A column with a fixed width grows with the letters', (
    tester,
  ) async {
    for (final (scale, width) in [(0.8, 100.0), (1.0, 100.0), (2.0, 200.0)]) {
      await tester.pumpWidget(
        list(
          width: 600,
          textScale: scale,
          columns: const [
            StyledTableColumn(label: 'Item', width: 100),
            StyledTableColumn(label: 'Amount'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(place(tester, 'Amount').left, 12 + width + 16, reason: '$scale');
    }
  });

  test('A column never gets less than it needs', () {
    const columns = ColumnSpaces([
      ColumnSpace(flex: 3, least: 60),
      ColumnSpace(least: 90),
      ColumnSpace(width: 50),
    ]);
    expect(columns.least, 60 + 90 + 50 + 32);
    expect(columns.widthsIn(482), [300, 100, 50]);
    expect(columns.widthsIn(282), [110, 90, 50]);
    expect(columns.widthsIn(100), [60, 90, 50]);
  });

  testWidgets('The names are above their columns, with any density', (
    tester,
  ) async {
    for (final density in const [
      RawDensity.standard,
      RawDensity.compact,
      RawDensity(horizontal: 3, vertical: 2),
    ]) {
      final least = 40 + density.heightDelta;
      final theme = StyledThemeData(density: density);
      await tester.pumpWidget(list(theme: theme));
      await tester.pumpAndSettle();
      expect(place(tester, 'Item').left, place(tester, 'Oats').left);
      expect(place(tester, 'Amount').right, place(tester, '12').right);
      expect(tester.getSize(find.byType(HeaderRow)).height, least);

      // The names are buttons here, and there are checkboxes.
      await tester.pumpWidget(
        app(
          theme: theme,
          SizedBox(
            width: 400,
            child: StyledDataTable<int>(
              rows: const [1, 12],
              selected: const {12},
              onSelectedChanged: (_) {},
              columns: [
                StyledDataColumn(
                  label: 'Day',
                  textOf: (row) => 'Day $row',
                  sortKey: (row) => row,
                ),
                StyledDataColumn(
                  label: 'Rain',
                  textOf: (row) => '10$row',
                  isNumeric: true,
                  sortKey: (row) => row,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Day')).dx,
        tester.getTopLeft(find.text('Day 1')).dx,
      );
      expect(
        tester.getTopRight(find.text('Rain')).dx,
        tester.getTopRight(find.text('1012')).dx,
      );
      await tester.pumpWidget(const SizedBox());
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  // A letter or a checkbox can be right in the corner of a row.
  testWidgets('A round box never cuts off what is in its corners', (
    tester,
  ) async {
    for (final density in [RawDensity.standard, RawDensity.compact]) {
      for (final radius in [0.0, 8.0, 22.0, 50.0, double.infinity]) {
        await tester.pumpWidget(
          app(
            key: UniqueKey(),
            theme: StyledThemeData(density: density, cornerRadius: radius),
            SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StyledDataTable<int>(
                    rows: const [1],
                    selected: const {},
                    onSelectedChanged: (_) {},
                    columns: [
                      StyledDataColumn(label: 'Day', textOf: (row) => '$row'),
                    ],
                  ),
                  const StyledListSection(
                    children: [
                      StyledListTile(
                        title: Text('Sound'),
                        subtitle: Text('Off'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        for (final (box, inside) in [
          (
            find.byType(StyledDataTable<int>),
            find.byType(StyledCheckbox).evaluate(),
          ),
          (
            find.byType(StyledListSection),
            [
              find.text('Sound'),
              find.text('Off'),
            ].map((text) => text.evaluate().single),
          ),
        ]) {
          final bounds = tester.getRect(box);
          final shape = tester
              .widgetList<Part>(
                find.descendant(of: box, matching: find.byType(Part)),
              )
              .map((part) => part.look)
              .firstWhere((look) => look.clipBehavior == Clip.antiAlias)
              .shape!;
          final outline = shape.getOuterPath(bounds);
          // It isn't less round than it can be.
          if (density == RawDensity.standard) {
            expect(
              shape,
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(min(24, radius * 1.5)),
              ),
            );
          }
          for (final element in inside) {
            final render = element.renderObject! as RenderBox;
            var place = render.localToGlobal(Offset.zero) & render.size;
            // Around the 20 pixels of a checkbox is space for a finger.
            if (element.widget is StyledCheckbox) {
              place = Rect.fromCenter(
                center: place.center,
                width: 20,
                height: 20,
              ).deflate(1);
            }
            final corner = Offset(
              place.left,
              place.center.dy < bounds.center.dy ? place.top : place.bottom,
            );
            expect(
              outline.contains(corner),
              isTrue,
              reason: '$density, $radius: ${element.widget}',
            );
          }
        }
      }
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets('In a narrow one, a column that gets more space still does', (
    tester,
  ) async {
    await tester.pumpWidget(
      list(
        width: 100,
        columns: const [
          StyledTableColumn(label: 'A', flex: 2),
          StyledTableColumn(label: 'B'),
        ],
        rows: const [
          [Text('1'), Text('2')],
        ],
      ),
    );
    // It is as wide as 10 letters, and the other one as 5. There are 16 pixels
    // between them.
    expect(place(tester, 'B').left - place(tester, 'A').left, 10 * 14 + 16);
    expect(
      tester.getSize(find.byType(CellRow).last).width,
      10 * 14 + 16 + 5 * 14,
    );
  });

  testWidgets('It can be as narrow as its columns', (tester) async {
    for (final (columns, width) in const [
      ([StyledTableColumn(label: 'A', width: 80)], 80 + 24),
      (
        [
          StyledTableColumn(label: 'A', width: 80),
          StyledTableColumn(label: 'B', width: 50),
        ],
        80 + 16 + 50 + 24,
      ),
    ]) {
      await tester.pumpWidget(
        app(
          IntrinsicWidth(
            child: StyledTable(
              columns: columns,
              rows: [
                [for (final column in columns) Text(column.label)],
              ],
            ),
          ),
        ),
      );
      expect(tester.getSize(table).width, width);
    }
  });

  testWidgets('It starts where people start to read', (tester) async {
    await tester.pumpWidget(list(direction: TextDirection.rtl));
    expect(place(tester, 'Item').right, 388);
    expect(place(tester, 'Oats').right, 388);
    expect(place(tester, '12').left, 12);
    expect(place(tester, 'Amount').left, 12);
  });

  testWidgets('A narrow one goes to the side as a whole', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        list(
          direction: direction,
          width: 250,
          columns: const [
            StyledTableColumn(label: 'Item', width: 200),
            StyledTableColumn(label: 'Amount', width: 100, isNumeric: true),
          ],
        ),
      );
      await tester.pumpAndSettle();
      // 90 of 340 are missing.
      final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
      final edge = tester.getRect(table);
      double end(String text) => switch (direction) {
        TextDirection.ltr => tester.getRect(find.text(text)).right - edge.right,
        TextDirection.rtl => edge.left - tester.getRect(find.text(text)).left,
      };
      expect(end('12'), 78);
      await tester.drag(table, Offset(-60 * sign, 0));
      await tester.pumpAndSettle();
      expect(end('12'), 18);
      expect(end('Amount'), 18);
      await tester.drag(table, Offset(-200 * sign, 0));
      await tester.pumpAndSettle();
      expect(end('12'), -12);
      // It stays at the end if it gets wider.
      await tester.pumpWidget(
        list(
          direction: direction,
          width: 300,
          columns: const [
            StyledTableColumn(label: 'Item', width: 200),
            StyledTableColumn(label: 'Amount', width: 100, isNumeric: true),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final wider = tester.getRect(table);
      final place = tester.getRect(find.text('12'));
      expect(
        direction == TextDirection.ltr
            ? wider.right - place.right
            : place.left - wider.left,
        12,
      );
    }
  });

  testWidgets('In a low box, the rows go up and down below the header', (
    tester,
  ) async {
    await tester.pumpWidget(
      list(
        height: 150,
        rows: [
          for (var i = 0; i < 20; i++) [Text('Item $i'), Text('$i')],
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(table).height, 150);
    final header = place(tester, 'Amount');
    expect(place(tester, 'Item 0').top, greaterThan(header.bottom));
    await tester.drag(table, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(place(tester, 'Amount'), header);
    expect(find.text('Item 0').hitTestable(), findsNothing);
    // The keyboard can do that, too.
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.end);
    expect(find.text('Item 19').hitTestable(), findsOne);
  });

  testWidgets('Around a table, a page still scrolls', (tester) async {
    await tester.pumpWidget(
      app(
        SingleChildScrollView(
          child: Column(
            children: [
              StyledTable(
                columns: const [StyledTableColumn(label: 'Item')],
                rows: [
                  for (var i = 0; i < 50; i++) [Text('Item $i')],
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.text('Item 3'), const Offset(0, -520));
    await tester.pumpAndSettle();
    expect(find.text('Item 3').hitTestable(), findsNothing);
    expect(find.text('Item 12').hitTestable(), findsOne);
  });

  testWidgets('A row opens and closes where it is', (tester) async {
    const oats = [Text('Oats', key: ValueKey('oats')), Text('2')];
    const milk = [Text('Milk', key: ValueKey('milk')), Text('12')];
    const salt = [Text('Salt', key: ValueKey('salt')), Text('1')];
    await tester.pumpWidget(list(rows: const [oats, salt]));
    final height = tester.getSize(table).height;
    final before = place(tester, 'Salt').top;
    await tester.pumpWidget(list(rows: const [oats, milk, salt]));
    await tester.pump();
    var last = before;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = place(tester, 'Salt').top;
      expect(now - last, inInclusiveRange(0, 12));
      last = now;
    }
    await tester.pumpAndSettle();
    expect(place(tester, 'Salt').top, before + 44);
    expect(tester.getSize(table).height, height + 44);
    await tester.pumpWidget(list(rows: const [milk, salt]));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Oats'), findsOne);
    await tester.pumpAndSettle();
    expect(find.text('Oats'), findsNothing);
    expect(tester.getSize(table).height, height);
  });

  testWidgets('A screen reader hears each row at once', (tester) async {
    await tester.pumpWidget(list());
    expect(tester.heard('Item'), isSemantics(isHeader: true));
    expect(tester.heard('Amount'), isSemantics(isHeader: true));
    expect(tester.heard('Oats\n2'), isSemantics(label: 'Oats\n2'));
    expect(find.semantics.byLabel('Shopping list'), findsOne);
  });

  testWidgets('A button in a cell still works', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      list(
        rows: [
          [
            const Text('Oats'),
            StyledButton(onPressed: () => taps++, child: const Text('Buy')),
          ],
        ],
      ),
    );
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.heard('Buy'), isSemantics(isButton: true));
    expect(tester.heard('Oats'), isSemantics(isButton: false));
  });

  testWidgets('Its styles are for the box, the header and the rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      list(
        theme: const StyledThemeData(
          table: Style(margin: EdgeInsets.all(10)),
          tableRow: Style(minHeight: 60),
        ),
        style: const Style(color: blue),
        headerStyle: const Style(textStyle: TextStyle(fontSize: 20)),
        rowStyle: const Style(color: red),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.lookIn(table).color, blue);
    expect(tester.textStyleOf('Item').fontSize, 20);
    // White texts are the ones that can be read on both.
    expect(
      tester.textStyleOf('Item').color!.computeLuminance(),
      greaterThan(0.5),
    );
    expect(tester.textStyleOf('Oats').color, paper);
    expect(
      tester.looksIn(table).where((look) => look.color == red),
      hasLength(2),
    );
    expect(tester.getSize(table).height, 20 + 40 + 2 * 60);
  });

  testWidgets('Only the last row has no line below it', (tester) async {
    Future<List<bool>> lines(List<List<Widget>> rows) async {
      await tester.pumpWidget(list(rows: rows));
      await tester.pumpAndSettle();
      return [
        for (final look in tester.looksIn(table))
          if (look.minHeight == 44) look.shape is Border,
      ];
    }

    expect(await lines(items), [true, false]);
    expect(
      await lines(const [
        ...items,
        [Text('Salt'), Text('1')],
      ]),
      [true, true, false],
    );
  });
}
