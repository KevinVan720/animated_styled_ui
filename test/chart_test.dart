import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_series.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawChart;

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
const _hours = StyledChartSeries(label: 'Hours', values: [7, 8, 6, 9, 4]);
const _plan = StyledChartSeries(label: 'Plan', values: [8, 8, 8, 8, 8]);

/// Every kind of chart that shows some series.
final _kinds = {
  'A bar chart': StyledBarChart.new,
  'A line chart': StyledLineChart.new,
  'An area chart': StyledAreaChart.new,
};

void main() {
  final tableButton = find.byType(InnerButton);

  const money = RawChartValueFormat(prefix: r'$', fractionDigits: 2);
  const sales = StyledChartSeries(
    label: 'Sales in all of the countries',
    values: [1234567.89, 1],
  );
  for (final (name, chart) in <(String, Widget)>[
    for (final MapEntry(key: name, value: create) in _kinds.entries)
      (
        name,
        create(
          semanticLabel: 'Sales',
          labels: const ['Mon', 'Tue'],
          valueFormat: money,
          series: const [
            sales,
            StyledChartSeries(label: 'Plan', values: [1200000, 1]),
          ],
        ),
      ),
    (
      'A scatter chart',
      const StyledScatterChart(
        semanticLabel: 'Sales',
        valueFormat: money,
        series: [
          StyledScatterSeries(
            label: 'Sales in all of the countries',
            points: [StyledChartPoint(1, 1234567.89), StyledChartPoint(5, 8)],
          ),
          StyledScatterSeries(label: 'Plan', points: [StyledChartPoint(3, 9)]),
        ],
      ),
    ),
    (
      'A heatmap',
      const StyledHeatmap(
        semanticLabel: 'Sales',
        rowLabels: ['Mon'],
        columnLabels: ['May', 'June'],
        values: [
          [1234567.89, 1],
        ],
        valueFormat: money,
      ),
    ),
  ]) {
    testWidgets('$name has numbers that fit into their box', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(
            key: ValueKey(direction),
            direction: direction,
            textScale: 2,
            SizedBox(width: 160, child: chart),
          ),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final box = tester.getRect(readout);
        final number = find.descendant(
          of: readout,
          matching: find.text(r'$1,234,567.89'),
        );
        final place = tester.getRect(number);
        expect(place.left, greaterThanOrEqualTo(box.left));
        expect(place.right, lessThanOrEqualTo(box.right));
      }
    });
  }

  group('The styles of all other charts:', () {
    const format = RawChartValueFormat(suffix: ' h');
    const style = Style(color: green, padding: EdgeInsets.all(20));
    const labels = Style(textStyle: TextStyle(color: blue));

    /// Shows the numbers of the first place, too.
    Future<List<Style>> looksOf(WidgetTester tester, Widget chart) async {
      await tester.pumpWidget(app(chart));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      final looks = tester.looksIn(find.byWidget(chart));
      expect(looks.first.color, green);
      return looks;
    }

    Color? readoutColor(WidgetTester tester) => tester
        .widget<StyledContainer>(
          find.descendant(of: readout, matching: find.byType(StyledContainer)),
        )
        .style
        .color;

    testWidgets('a scatter chart', (tester) async {
      final looks = await looksOf(
        tester,
        const StyledScatterChart(
          semanticLabel: 'Tasks',
          xLabelText: 'Estimated',
          series: [
            StyledScatterSeries(
              label: 'Tasks',
              points: [StyledChartPoint(1, 2), StyledChartPoint(5, 8)],
            ),
          ],
          valueFormat: format,
          style: style,
          gridStyle: Style(color: red, height: 3),
          labelStyle: labels,
          readoutStyle: Style(color: yellow),
        ),
      );
      final lines = [
        for (final look in looks)
          if (look.color == red) look,
      ];
      // They go up, too.
      expect(lines.where((line) => line.height == 3), isNotEmpty);
      expect(lines.where((line) => line.width == 3), isNotEmpty);
      expect(tester.textStyleOf('8 h').color, blue);
      // This one is also in the readout.
      final title = find.text('Estimated').evaluate().first;
      expect(DefaultTextStyle.of(title).style.color, blue);
      expect(readoutColor(tester), yellow);
    });

    testWidgets('a heatmap', (tester) async {
      await looksOf(
        tester,
        const StyledHeatmap(
          semanticLabel: 'Tasks',
          rowLabels: ['Mon', 'Tue'],
          columnLabels: ['Morning', 'Evening'],
          values: [
            [1, 2],
            [3, 4],
          ],
          valueFormat: format,
          style: style,
          labelStyle: labels,
          readoutStyle: Style(color: yellow),
        ),
      );
      expect(tester.textStyleOf('Tue').color, blue);
      expect(tester.textStyleOf('Evening').color, blue);
      // This one is beside the scale.
      expect(tester.textStyleOf('4 h').color, blue);
      expect(readoutColor(tester), yellow);
    });

    testWidgets('a pie chart', (tester) async {
      await looksOf(
        tester,
        const StyledPieChart(
          semanticLabel: 'Tasks',
          slices: [
            StyledPieSlice(label: 'Open', value: 3),
            StyledPieSlice(label: 'Done', value: 1),
          ],
          centerText: '4',
          centerLabelText: 'tasks',
          valueFormat: format,
          style: style,
          labelStyle: labels,
        ),
      );
      expect(tester.textStyleOf('Open').color, blue);
      expect(tester.textStyleOf('tasks').color, blue);
      // The number in the middle is more important.
      expect(tester.textStyleOf('4').color, isNot(blue));
    });
  });

  for (final MapEntry(key: name, value: create) in _kinds.entries) {
    Widget make({
      List<StyledChartSeries> series = const [_hours],
      List<String> labels = _days,
      double? height,
      String? semanticSummary,
      String? emptyText,
      bool hasTable = true,
      Style? style,
    }) => create(
      semanticLabel: 'This week',
      series: series,
      labels: labels,
      height: height,
      semanticSummary: semanticSummary,
      emptyText: emptyText,
      valueFormat: const RawChartValueFormat(suffix: ' h'),
      hasTable: hasTable,
      style: style,
    );
    final chart = find.byWidgetPredicate((widget) => widget is SeriesChart);

    group(name, () {
      testWidgets('has texts at its sides, and no legend for one series', (
        tester,
      ) async {
        await tester.pumpWidget(app(SizedBox(width: 400, child: make())));
        for (final day in _days) {
          expect(find.text(day), findsOneWidget);
        }
        expect(find.text('0 h'), findsOneWidget);
        expect(find.text('10 h'), findsOneWidget);
        expect(find.text('Hours'), findsNothing);
        // They are in the right order, and below each other.
        final [mon, tue] = [
          for (final day in ['Mon', 'Tue']) tester.getCenter(find.text(day)),
        ];
        expect(mon.dx, lessThan(tue.dx));
        expect(mon.dy, tue.dy);
        expect(
          tester.getCenter(find.text('10 h')).dy,
          lessThan(tester.getCenter(find.text('0 h')).dy),
        );
      });

      testWidgets('has a legend for several series, which nobody hears', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          app(make(series: const [_hours, _plan], height: 150)),
        );
        for (final text in ['Hours', 'Plan']) {
          expect(find.text(text), findsOneWidget);
          expect(find.semantics.byLabel(text), findsNothing);
          expect(
            tester.getRect(find.text(text)).bottom,
            lessThan(tester.getRect(find.text('10 h')).top),
          );
        }
        // It isn't a part of the height.
        expect(tester.getSize(chart).height, greaterThan(160));
        semantics.dispose();
      });

      testWidgets('is as high as it should be', (tester) async {
        Future<Size> size(Widget child) async {
          await tester.pumpWidget(app(child));
          await tester.pumpAndSettle();
          return tester.getSize(chart);
        }

        // Where nothing says how wide it is, it takes all that there is.
        expect(await size(make()), const Size(800, 200));
        expect(await size(make(height: 120)), const Size(800, 120));
        expect(
          await size(
            SizedBox(
              width: 300,
              height: 260,
              child: make(height: double.infinity),
            ),
          ),
          const Size(300, 260),
        );
        // A style says how high all of it is.
        await size(make(style: const Style(width: 250, height: 170)));
        final box = tester.getRect(find.text('0 h'));
        expect(tester.getRect(chart).bottom - box.top, lessThan(60));
        expect(tester.getSize(find.byType(RawChart)), const Size(250, 170));
        // A row gives it no width at all.
        await size(Row(children: [make()]));
        expect(tester.getSize(find.byType(RawChart)).width, 300);
      });

      testWidgets('goes to another height without a jump', (tester) async {
        Future<double> show(double height, {bool hasMotion = true}) async {
          await tester.pumpWidget(
            app(
              disableAnimations: !hasMotion,
              SizedBox(width: 400, child: make(height: height)),
            ),
          );
          return tester.getSize(chart).height;
        }

        expect(await show(120), 120);
        expect(await show(240), closeTo(120, 0.01));
        await tester.pump(const Duration(milliseconds: 80));
        final onTheWay = tester.getSize(chart).height;
        expect(onTheWay, inExclusiveRange(120, 240));
        // Somebody changes their mind.
        expect(await show(120), closeTo(onTheWay, 0.01));
        await tester.pumpAndSettle();
        expect(tester.getSize(chart).height, 120);
        // Whoever wants less motion doesn't see it move.
        expect(await show(240, hasMotion: false), 240);
      });

      testWidgets('says so if there is nothing to see', (tester) async {
        final semantics = tester.ensureSemantics();
        final node = FocusNode();
        addTearDown(node.dispose);
        Future<void> show(List<StyledChartSeries> series) async {
          await tester.pumpWidget(
            app(
              Column(
                children: [
                  Focus(focusNode: node, child: const Text('before')),
                  make(series: series, emptyText: 'No hours yet'),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        for (final series in [
          const <StyledChartSeries>[],
          const [StyledChartSeries(label: 'Hours', values: [])],
          const [
            StyledChartSeries(label: 'Hours', values: [null, null]),
          ],
        ]) {
          await show(series);
          expect(find.text('No hours yet'), findsOneWidget);
          expect(tester.heard('This week').value, 'No hours yet');
          expect(tableButton, findsNothing);
          // There is nothing to find out with the keyboard, either.
          node.requestFocus();
          await tester.pressKey(LogicalKeyboardKey.tab);
          await tester.pressKey(LogicalKeyboardKey.arrowRight);
          expect(readout, isNot(paints..path()));
          expect(tester.read, isEmpty);
        }
        await show([_hours]);
        expect(find.text('No hours yet'), findsNothing);
        expect(tableButton, findsOneWidget);
        semantics.dispose();
      });

      testWidgets('tells a screen reader what it shows', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(app(make()));
        final node = tester.heard('This week');
        expect(node.value, contains('5 points'));
        expect(node.value, contains('9 h'));
        // It goes from one to the next.
        node.owner!.performAction(node.id, SemanticsAction.increase);
        await tester.pumpAndSettle();
        expect(tester.heard('This week').value, contains('7 h'));
        expect(tester.heard('This week').value, contains('Mon'));
        await tester.pumpWidget(app(make(semanticSummary: 'Not much')));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(make(semanticSummary: 'Not much')));
        expect(tester.heard('This week').value, 'Not much');
        semantics.dispose();
      });

      for (final direction in TextDirection.values) {
        testWidgets('answers to the keyboard, ${direction.name}', (
          tester,
        ) async {
          await tester.pumpWidget(
            app(direction: direction, make(series: const [_hours, _plan])),
          );
          final (next, previous) = direction == TextDirection.ltr
              ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
              : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
          expect(tester.read, isEmpty);
          await tester.pressKey(LogicalKeyboardKey.tab);
          await tester.pressKey(next);
          // The numbers of all series, with their names behind them.
          expect(tester.read, ['Mon', '7 h', 'Hours', '8 h', 'Plan']);
          await tester.pressKey(next);
          expect(tester.read, ['Tue', '8 h', 'Hours', '8 h', 'Plan']);
          await tester.pressKey(previous);
          expect(tester.read.first, 'Mon');
          await tester.pressKey(LogicalKeyboardKey.end);
          expect(tester.read.first, 'Fri');
          // The first place is where people start to read.
          final box = tester.getRect(chart);
          expect(
            tester.getCenter(inReadout('Fri')).dx,
            direction == TextDirection.ltr
                ? greaterThan(box.center.dx)
                : lessThan(box.center.dx),
          );
          await tester.pressKey(LogicalKeyboardKey.escape);
          expect(tester.read, isEmpty);
        });

        testWidgets('answers to a mouse, ${direction.name}', (tester) async {
          await tester.pumpWidget(
            app(
              direction: direction,
              SizedBox(width: 400, child: make(series: const [_hours, _plan])),
            ),
          );
          final box = tester.getRect(chart);
          final end = direction == TextDirection.ltr
              ? box.centerRight - _px(4)
              : box.centerLeft + _px(4);
          final mouse = await tester.pointAt(end);
          expect(tester.read, ['Fri', '4 h', 'Hours', '8 h', 'Plan']);
          for (final place in [end, box.center]) {
            await mouse.moveTo(place);
            await tester.pumpAndSettle();
            // The box is always inside of the chart.
            final text = find.descendant(
              of: readout,
              matching: find.byType(Text),
            );
            for (final part in text.evaluate()) {
              final rect = tester.getRect(find.byWidget(part.widget));
              expect(box.contains(rect.topLeft), isTrue);
              expect(box.contains(rect.bottomRight), isTrue);
            }
          }
          expect(tester.read.first, 'Wed');
          await mouse.moveTo(box.topLeft - const Offset(0, 40));
          await tester.pumpAndSettle();
          expect(tester.read, isEmpty);
        });
      }

      testWidgets('answers to a finger', (tester) async {
        await tester.pumpWidget(app(SizedBox(width: 400, child: make())));
        final box = tester.getRect(chart);
        await tester.tapAt(box.centerRight - _px(4));
        await tester.pumpAndSettle();
        // With one series, everybody knows what the number is.
        expect(tester.read, ['Fri', '4 h']);
        await tester.tapAt(box.topLeft - const Offset(0, 50));
        await tester.pumpAndSettle();
        expect(tester.read, isEmpty);

        // While it moves, the numbers move along.
        final finger = await tester.startGesture(box.center);
        await finger.moveBy(const Offset(30, 0));
        await finger.moveTo(box.centerRight - _px(4));
        await tester.pumpAndSettle();
        expect(tester.read.first, 'Fri');
        await finger.moveTo(box.center);
        await tester.pumpAndSettle();
        expect(tester.read.first, 'Wed');
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.read, isEmpty);
      });

      testWidgets('has the same numbers as a table', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          app(
            make(
              series: const [
                _hours,
                StyledChartSeries(label: 'Plan', values: [8, null, 8]),
              ],
            ),
          ),
        );
        final size = tester.getSize(chart);
        final button = tester.heard('Show data table');
        expect(button.getSemanticsData().flagsCollection.isButton, isTrue);
        await tester.tap(tableButton);
        await tester.pumpAndSettle();
        expect(find.byType(RawChart), findsNothing);
        expect(tester.getSize(chart), size);
        List<String> texts() => [
          for (final text in tester.widgetList<Text>(
            find.descendant(
              of: find.byType(Table),
              matching: find.byType(Text),
            ),
          ))
            text.data!.trim(),
        ];
        expect(texts(), [
          ...['', 'Hours', 'Plan'],
          ...['Mon', '7 h', '8 h'],
          ...['Tue', '8 h', ''],
          ...['Wed', '6 h', '8 h'],
          ...['Thu', '9 h', ''],
          ...['Fri', '4 h', ''],
        ]);
        // A screen reader knows that it is a table, and where nothing is.
        expect(tester.heard('This week').childrenCount, 1);
        expect(
          tester.semantics.find(find.byType(Table)).role,
          SemanticsRole.table,
        );
        SemanticsRole roleOf(String text) =>
            find.semantics.byLabel(text).evaluate().last.role;
        expect(roleOf('Plan'), SemanticsRole.columnHeader);
        expect(roleOf('9 h'), SemanticsRole.cell);
        expect(find.semantics.byLabel('Empty'), findsNWidgets(3));
        await tester.tap(tableButton);
        await tester.pumpAndSettle();
        expect(find.byType(RawChart), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('scrolls a table with many columns to the side', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(
            SizedBox(
              width: 260,
              child: make(
                series: [
                  for (var i = 0; i < 6; i++)
                    StyledChartSeries(
                      label: 'Person $i',
                      values: const [7, 8, 6, 9, 4],
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.tap(tableButton);
        await tester.pumpAndSettle();
        final bars = tester.widgetList<WithScrollbar>(
          find.byType(WithScrollbar),
        );
        expect(bars.last.isAlwaysVisible, isTrue);
        expect(bars.first.isInFront, isFalse);
        final last = find.descendant(
          of: find.byType(Table),
          matching: find.text('Person 5'),
        );
        final right = tester.getRect(chart).right;
        expect(tester.getRect(last).left, greaterThan(right));
        await tester.pressKey(LogicalKeyboardKey.tab);
        for (var i = 0; i < 20; i++) {
          await tester.pressKey(LogicalKeyboardKey.arrowRight);
        }
        expect(tester.getRect(last).right, lessThan(right));
      });

      testWidgets('says what its button does, below it', (tester) async {
        await tester.pumpWidget(app(make()));
        final mouse = await tester.hover(tableButton);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        final tip = find.text('Show data table');
        expect(
          tester.getRect(tip).top,
          greaterThan(tester.getRect(tableButton).bottom),
        );
        await mouse.down(tester.getCenter(tableButton));
        await mouse.up();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.byType(Table), findsOne);
        expect(tip, findsNothing);
        await mouse.removePointer();
      });

      testWidgets('can do without a table', (tester) async {
        await tester.pumpWidget(app(make(hasTable: false)));
        expect(tableButton, findsNothing);
      });

      testWidgets('leaves out names that do not fit', (tester) async {
        final names = [
          for (var month = 1; month <= 12; month++) 'Month number $month',
        ];
        final series = [
          StyledChartSeries(
            label: 'Hours',
            values: [for (var month = 1; month <= 12; month++) month * 1000],
          ),
        ];
        for (final direction in TextDirection.values) {
          for (final (width, textScale, space) in [
            (700.0, 1.0, null),
            (700.0, 1.0, 8.0),
            (320.0, 1.0, null),
            (320.0, 2.0, null),
            (160.0, 1.0, null),
            (160.0, 2.0, null),
          ]) {
            await tester.pumpWidget(
              app(
                direction: direction,
                textScale: textScale,
                Builder(
                  builder: (context) => MediaQuery(
                    // Somebody can want more space between the letters.
                    data: MediaQuery.of(context).applyTextStyleOverrides(
                      letterSpacingOverride: space,
                      wordSpacingOverride: null,
                      lineHeightScaleFactorOverride: null,
                      paragraphSpacingOverride: null,
                    ),
                    child: SizedBox(
                      width: width,
                      child: make(series: series, labels: names),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final box = tester.getRect(chart);
            final texts = [
              for (final text in find.byType(Text).evaluate())
                tester.getRect(find.byWidget(text.widget)),
            ];
            expect(texts, isNotEmpty);
            for (final (i, one) in texts.indexed) {
              expect(one.left, greaterThanOrEqualTo(box.left - 0.01));
              expect(one.right, lessThanOrEqualTo(box.right + 0.01));
              for (final other in texts.skip(i + 1)) {
                expect(one.overlaps(other), isFalse, reason: '$one $other');
              }
            }
          }
        }
        // The first one is always there.
        expect(find.text('Month number 1'), findsOneWidget);
      });

      testWidgets('can have a very small box', (tester) async {
        final values = [for (var i = 0; i < 400; i++) i % 50 - 20];
        for (final size in const [
          Size(160, 100),
          Size(60, 40),
          Size(10, 200),
          Size(200, 10),
          Size.zero,
        ]) {
          await tester.pumpWidget(
            app(
              textScale: 2,
              SizedBox.fromSize(
                size: size,
                child: make(
                  series: [StyledChartSeries(label: 'Many', values: values)],
                  height: double.infinity,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('can look different', (tester) async {
        const theme = StyledThemeData(
          chart: Style(color: yellow, padding: EdgeInsets.all(20)),
          chartGrid: Style(
            height: 3,
            color: red,
            selected: Style(color: green),
          ),
          chartLabel: Style(textStyle: TextStyle(fontSize: 9, color: red)),
          chartReadout: Style(color: blue),
        );
        await tester.pumpWidget(app(theme: theme, make()));
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.home);
        final looks = tester.looksIn(chart);
        expect(looks.first.color, yellow);
        expect(
          tester.getRect(find.byType(RawChart)).topLeft,
          tester.getRect(chart).topLeft + const Offset(20, 20),
        );
        final lines = [
          for (final look in looks)
            if (look.height == 3) look.color,
        ];
        // One of them is at zero.
        expect(lines.where((color) => color == green), hasLength(1));
        expect(lines.where((color) => color == red).length, greaterThan(1));
        expect(tester.textStyleOf('0 h').fontSize, 9);
        expect(tester.textStyleOf('Tue').color, red);
        final box = tester.widget<StyledContainer>(
          find.descendant(of: readout, matching: find.byType(StyledContainer)),
        );
        expect(box.style.color, blue);
        // Its text can be read there.
        expect(
          contrast(tester.textStyleOf('7 h').color!, blue),
          greaterThan(4.5),
        );

        // And each chart can look different from all others.
        await tester.pumpWidget(
          app(
            theme: theme,
            create(
              semanticLabel: 'This week',
              series: const [_hours],
              labels: _days,
              valueFormat: const RawChartValueFormat(suffix: ' h'),
              style: const Style(color: green),
              gridStyle: const Style(color: blue),
              labelStyle: const Style(textStyle: TextStyle(color: paper)),
              readoutStyle: const Style(color: yellow),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final own = tester.looksIn(chart);
        expect(own.first.color, green);
        expect(own.where((look) => look.color == blue), isNotEmpty);
        expect(tester.textStyleOf('Tue').color, paper);
        expect(tester.textStyleOf('Tue').fontSize, 9);
        expect(
          tester
              .widget<StyledContainer>(
                find.descendant(
                  of: readout,
                  matching: find.byType(StyledContainer),
                ),
              )
              .style
              .color,
          yellow,
        );
      });

      testWidgets('can have a format that rounds its numbers', (tester) async {
        await tester.pumpWidget(
          app(
            create(
              semanticLabel: 'This week',
              series: const [
                StyledChartSeries(label: 'Hours', values: [0.5, 1, 1.4]),
              ],
              valueFormat: RawChartValueFormat.custom(
                (value, _, _) => '${value.round()} h',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('0 h'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('has a name for each place without labels', (tester) async {
        await tester.pumpWidget(app(make(labels: const [])));
        expect(find.text('Mon'), findsNothing);
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        expect(tester.read, ['1', '7 h']);
      });

      testWidgets('shows its numbers beside each place with less motion', (
        tester,
      ) async {
        // Both days have the same letter here.
        await tester.pumpWidget(
          app(
            disableAnimations: true,
            create(
              semanticLabel: 'The weekend',
              series: const [
                StyledChartSeries(label: 'Hours', values: [5, 5]),
              ],
              labels: const ['S', 'S'],
            ),
          ),
        );
        final box = find.descendant(
          of: readout,
          matching: find.byType(StyledContainer),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        final before = tester.getRect(box);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(tester.read, ['S', '5']);
        expect(tester.getRect(box).left, isNot(before.left));
      });

      testWidgets('lets go of a place that goes away', (tester) async {
        await tester.pumpWidget(app(make()));
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.end);
        expect(tester.read, ['Fri', '4 h']);
        // Its number changes.
        await tester.pumpWidget(
          app(
            make(
              series: const [
                StyledChartSeries(label: 'Hours', values: [7, 8, 6, 9, 5]),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.read, ['Fri', '5 h']);
        await tester.pumpWidget(
          app(
            make(
              series: const [
                StyledChartSeries(label: 'Hours', values: [7, 8]),
              ],
              labels: _days.sublist(0, 2),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.read, isEmpty);
        await tester.pressKey(LogicalKeyboardKey.end);
        expect(tester.read, ['Tue', '8 h']);
        // And everything at once.
        await tester.pumpWidget(app(make(series: const [])));
        await tester.pumpAndSettle();
        expect(tester.read, isEmpty);
        expect(tester.takeException(), isNull);
      });

      testWidgets('can have a table that is larger than itself', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(
            SizedBox(
              width: 200,
              child: make(
                series: [
                  StyledChartSeries(
                    label: 'Hours',
                    values: [for (var i = 0; i < 30; i++) i],
                  ),
                ],
                labels: [for (var i = 0; i < 30; i++) 'Day $i'],
              ),
            ),
          ),
        );
        await tester.tap(tableButton);
        await tester.pumpAndSettle();
        final box = tester.getRect(chart);
        double topOf(String text) => tester.getRect(find.text(text)).top;
        expect(topOf('Day 0'), lessThan(box.top + 40));
        // Somebody can see that there is more, and the numbers beside that.
        final bars = tester.widgetList<WithScrollbar>(
          find.byType(WithScrollbar),
        );
        expect([for (final bar in bars) bar.isAlwaysVisible], [true, false]);
        for (final text in ['Hours', '5 h', '10 h']) {
          expect(
            tester.getRect(find.text(text).last).right,
            moreOrLessEquals(box.right - 12, epsilon: 0.1),
          );
        }
        final before = topOf('Day 0');
        // With the keyboard, too.
        await tester.pressKey(LogicalKeyboardKey.tab);
        for (var i = 0; i < 3; i++) {
          await tester.pressKey(LogicalKeyboardKey.arrowDown);
        }
        expect(topOf('Day 0'), lessThan(before - 100));
        await tester.dragFrom(
          box.topLeft + const Offset(60, 90),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(topOf('Day 29'), lessThan(box.bottom - 40));
        // The button is always there.
        await tester.tap(tableButton);
        await tester.pumpAndSettle();
        expect(find.byType(Table), findsNothing);
      });
    });
  }

  group('A number that is not finite is missing:', () {
    const label = 'This week';
    Widget bars(num? number, {bool isStacked = false}) => StyledBarChart(
      semanticLabel: label,
      labels: _days,
      isStacked: isStacked,
      series: [
        StyledChartSeries(label: 'Hours', values: [7, number, 6, 9, number]),
        _plan,
      ],
    );
    for (final MapEntry(key: name, value: build)
        in <String, Widget Function(num? number)>{
          'bars': bars,
          'bars on top of each other': (number) =>
              bars(number, isStacked: true),
          'a line': (number) => StyledLineChart(
            semanticLabel: label,
            startsAtZero: false,
            series: [
              StyledChartSeries(
                label: 'Hours',
                values: [7, number, 6, 9, number],
              ),
            ],
          ),
          'an area': (number) => StyledAreaChart(
            semanticLabel: label,
            series: [
              StyledChartSeries(
                label: 'Hours',
                values: [7, 8, number, 9, number],
              ),
            ],
          ),
          'nothing but such numbers': (number) => StyledLineChart(
            semanticLabel: label,
            emptyText: 'No hours yet',
            series: [
              StyledChartSeries(label: 'Hours', values: [number, number]),
            ],
          ),
          'cells': (number) => StyledHeatmap(
            semanticLabel: label,
            rowLabels: const ['Hours'],
            columnLabels: _days,
            min: number,
            max: number,
            values: [
              [7, number, 6, 9, number],
            ],
          ),
          'a small line': (number) =>
              StyledSparkline(values: [7, number, 6, 9, number]),
          'a history': (number) => StyledStat(
            labelText: 'Hours',
            valueText: '9',
            history: [number, 7, number, 6, 9, number],
          ),
        }.entries) {
      testWidgets(name, (tester) async {
        final semantics = tester.ensureSemantics();

        /// What somebody sees, and everything that they can read or hear.
        Future<(Pixels, List<String>)> all(num? number) async {
          await tester.pumpWidget(
            pictured(
              app(
                theme: colorful,
                key: UniqueKey(),
                SizedBox(width: 340, child: build(number)),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final pixels = await picture(tester), texts = <String>[];
          if (!tester.any(find.byWidgetPredicate((it) => it is BaseChart))) {
            return (pixels, texts);
          }
          texts.add(tester.heard(label).value);
          await tester.pressKey(LogicalKeyboardKey.tab);
          for (var i = 0; i < 5; i++) {
            await tester.pressKey(LogicalKeyboardKey.arrowRight);
            texts.addAll([tester.heard(label).value, ...tester.read]);
          }
          if (tester.any(tableButton)) {
            await tester.tap(tableButton);
            await tester.pumpAndSettle();
            texts.addAll([
              for (final text in tester.widgetList<Text>(
                find.descendant(
                  of: find.byType(Table),
                  matching: find.byType(Text),
                ),
              ))
                text.data!,
            ]);
          }
          return (pixels, texts);
        }

        final (pixels, texts) = await all(null);
        for (final number in const [0 / 0, 1 / 0, -1 / 0]) {
          final (own, read) = await all(number);
          expect(tester.takeException(), isNull);
          expect(listEquals(own.data, pixels.data), isTrue, reason: '$number');
          expect(read, texts);
        }
        semantics.dispose();
      });
    }
  });

  testWidgets('An empty chart says its text after its summary', (tester) async {
    final semantics = tester.ensureSemantics();
    const label = 'Hours', summary = '0 of 5 days', text = 'No hours yet';
    for (final chart in const <Widget>[
      StyledBarChart(
        semanticLabel: label,
        semanticSummary: summary,
        emptyText: text,
        labels: [],
        series: [],
      ),
      StyledLineChart(
        semanticLabel: label,
        semanticSummary: summary,
        emptyText: text,
        labels: [],
        series: [],
      ),
      StyledAreaChart(
        semanticLabel: label,
        semanticSummary: summary,
        emptyText: text,
        labels: [],
        series: [],
      ),
      StyledScatterChart(
        semanticLabel: label,
        semanticSummary: summary,
        emptyText: text,
        series: [],
      ),
      StyledPieChart(
        semanticLabel: label,
        semanticSummary: summary,
        emptyText: text,
        slices: [],
      ),
      StyledHeatmap(
        semanticLabel: label,
        semanticSummary: summary,
        emptyText: text,
        values: [],
        rowLabels: [],
        columnLabels: [],
      ),
    ]) {
      await tester.pumpWidget(app(chart));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(
        tester.heard(label).value,
        '$summary\n$text',
        reason: '${chart.runtimeType}',
      );
    }
    semantics.dispose();
  });
}

Offset _px(double x) => Offset(x, 0);
