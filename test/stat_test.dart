import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/chart_lines.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/film.dart';

void main() {
  final stat = find.byType(StyledStat);
  final arrow = find.byType(StyledGlyph);

  testWidgets('A stat has a small label and a large number', (tester) async {
    await tester.pumpWidget(
      app(const StyledStat(labelText: 'Sales', valueText: '1240')),
    );
    final label = tester.textStyleOf('Sales');
    final value = tester.textStyleOf('1240');
    expect((label.fontSize, value.fontSize), (13, 26));
    expect(contrast(label.color!, paper), greaterThan(4.5));
    expect(value.color, ink);
    final box = tester.getRect(stat);
    final [name, number] = [
      for (final text in ['Sales', '1240']) tester.getRect(find.text(text)),
    ];
    expect(name.topLeft, box.topLeft + const Offset(16, 16));
    expect(number.left, name.left);
    expect(number.top, greaterThanOrEqualTo(name.bottom));
    expect(number.bottom, closeTo(box.bottom - 16, 1));
    // It is as wide as its texts.
    expect(box.width, closeTo(number.width + 32, 1));
    expect(arrow, findsNothing);
  });

  testWidgets('It can get the focus', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        StyledStat(
          labelText: 'Sales',
          valueText: '1240',
          onPressed: () {},
          focusNode: node,
          autofocus: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
  });

  testWidgets('A theme and a style change all of its parts', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          stat: Style(color: yellow, padding: EdgeInsets.all(4)),
          statLabel: Style(textStyle: TextStyle(fontSize: 11)),
          statValue: Style(textStyle: TextStyle(fontSize: 40)),
        ),
        const StyledStat(
          labelText: 'Sales',
          valueText: '12',
          style: Style(padding: EdgeInsets.all(7)),
          labelStyle: Style(textStyle: TextStyle(color: blue)),
          valueStyle: Style(textStyle: TextStyle(color: red)),
        ),
      ),
    );
    expect(tester.lookIn(stat).color, yellow);
    expect(
      tester.getTopLeft(find.text('Sales')),
      tester.getTopLeft(stat) + const Offset(7, 7),
    );
    expect(tester.textStyleOf('Sales').fontSize, 11);
    expect(tester.textStyleOf('Sales').color, blue);
    expect(tester.textStyleOf('12').fontSize, 40);
    expect(tester.textStyleOf('12').color, red);
  });

  for (final direction in TextDirection.values) {
    testWidgets('A change has an arrow, ${direction.name}', (tester) async {
      Future<void> show(num? change, {bool? isGood}) async {
        await tester.pumpWidget(
          app(
            direction: direction,
            StyledStat(
              labelText: 'Sales',
              valueText: '1240',
              changeText: '12%',
              change: change,
              isGood: isGood,
              detailText: 'since May',
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      double turns() =>
          tester.looksIn(stat).map((look) => look.turns).nonNulls.single;

      await show(12);
      final [arrowBox, change, detail] = [
        for (final part in [arrow, find.text('12%'), find.text('since May')])
          tester.getCenter(part),
      ];
      if (direction == TextDirection.ltr) {
        expect(arrowBox.dx, lessThan(change.dx));
        expect(change.dx, lessThan(detail.dx));
      } else {
        expect(arrowBox.dx, greaterThan(change.dx));
        expect(change.dx, greaterThan(detail.dx));
      }
      // More is always up, in every language.
      expect(turns(), 0);
      await show(-3);
      expect(turns(), 0.5);
      // Not more and not less.
      for (final nothing in [0, null, 0 / 0]) {
        await show(nothing);
        expect(arrow, findsNothing);
        expect(find.text('12%'), findsOneWidget);
      }
    });
  }

  testWidgets('Colors only say whether a change is good', (tester) async {
    const theme = StyledThemeData(successColor: green, errorColor: red);
    Future<(Color?, Color?)> colors({
      required num change,
      required bool? isGood,
      bool isDark = false,
    }) async {
      await tester.pumpWidget(
        app(
          theme: isDark ? null : theme,
          isDark: isDark,
          StyledStat(
            labelText: 'Bugs',
            valueText: '7',
            changeText: '3',
            change: change,
            isGood: isGood,
            detailText: 'this week',
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (
        tester.textStyleOf('3').color,
        tester.textStyleOf('this week').color,
      );
    }

    // Fewer bugs are good.
    final (good, quiet) = await colors(change: -3, isGood: true);
    expect(good, green);
    expect((await colors(change: 3, isGood: false)).$1, red);
    expect(await colors(change: 3, isGood: null), (quiet, quiet));
    // Everybody can read them on a dark page, too.
    for (final isGood in [true, false, null]) {
      final (color, _) = await colors(change: 3, isGood: isGood, isDark: true);
      expect(
        contrast(color!, tester.lookIn(stat).color!),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets('A screen reader hears one sentence', (tester) async {
    final semantics = tester.ensureSemantics();
    Future<String> heard({
      num? change,
      String? changeText,
      String? detailText,
    }) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          StyledStat(
            labelText: 'Sales',
            valueText: '€1,240',
            changeText: changeText,
            change: change,
            isGood: true,
            detailText: detailText,
            icon: const StyledGlyph(RawGlyph.info),
            history: const [1, 2, 3],
          ),
        ),
      );
      // And nothing else.
      expect(find.semantics.byLabel(RegExp('.+')), findsOneWidget);
      return tester.heard('Sales').value;
    }

    expect(await heard(), '€1,240');
    expect(
      await heard(change: 1, changeText: '12%', detailText: 'since May'),
      '€1,240, up 12%, since May',
    );
    expect(await heard(change: -1, changeText: '12%'), '€1,240, down 12%');
    expect(
      await heard(changeText: '12% more', detailText: 'since May'),
      '€1,240, 12% more, since May',
    );
    expect(await heard(detailText: 'since May'), '€1,240, since May');
    semantics.dispose();
  });

  testWidgets('A stat can be a button', (tester) async {
    final semantics = tester.ensureSemantics();
    var count = 0;
    await tester.pumpWidget(
      app(
        StyledStat(
          labelText: 'Sales',
          valueText: '1240',
          style: const Style(pressed: Style(color: yellow)),
          onPressed: () => count++,
        ),
      ),
    );
    await tester.tapAt(tester.getTopLeft(stat) + const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(count, 1);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(stat).outline, isNotNull);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(count, 3);

    // A screen reader has one button, with everything that it says.
    final node = tester.heard('Sales');
    final data = node.getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.label, 'Sales');
    expect(data.value, '1240');
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(count, 4);

    final usual = tester.lookIn(stat).color;
    final finger = await tester.startGesture(tester.getCenter(stat));
    await tester.pumpAndSettle();
    expect(tester.lookIn(stat).color, yellow);
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.lookIn(stat).color, usual);
    semantics.dispose();
  });

  testWidgets('Without that, nobody can stop at it', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        Column(
          children: [
            const StyledStat(labelText: 'Sales', valueText: '1240'),
            Focus(focusNode: node, child: const Text('after')),
          ],
        ),
      ),
    );
    final usual = tester.lookIn(stat);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(node.hasPrimaryFocus, isTrue);
    await tester.pointAt(tester.getCenter(stat));
    expect(tester.lookIn(stat), usual);
  });

  testWidgets('It works in a narrow tile, also with large letters', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final (width, textScale) in [
        (300.0, 1.0),
        (110.0, 1.0),
        (110.0, 2.0),
        (90.0, 3.0),
      ]) {
        await tester.pumpWidget(
          app(
            direction: direction,
            textScale: textScale,
            SingleChildScrollView(
              child: SizedBox(
                width: width,
                child: const StyledStat(
                  labelText: 'Time for this project',
                  valueText: '1,284 h 45 min',
                  changeText: '12 h',
                  change: 1,
                  detailText: 'more than planned',
                  history: [1, 3, 2],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final box = tester.getRect(stat);
        expect(box.width, width);
        // The number is in one line, and nothing sticks out.
        for (final text in find.byType(Text).evaluate()) {
          final rect = tester.getRect(find.byWidget(text.widget));
          expect(rect.left, greaterThanOrEqualTo(box.left + 15.9));
          expect(rect.right, lessThanOrEqualTo(box.right - 15.9));
        }
        final number = tester.getRect(find.text('1,284 h 45 min'));
        // Its letters are squares in a test, so this is how large they are.
        expect(number.width / number.height, closeTo(14, 0.2));
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Several of them have their numbers at the same height', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: StyledStat(labelText: 'Sales', valueText: '1240'),
            ),
            Expanded(
              child: StyledStat(
                labelText: 'Sales of everything that somebody has sent back',
                valueText: '17',
                history: [1, 2],
              ),
            ),
          ],
        ),
      ),
    );
    final [one, other] = [
      for (final text in ['1240', '17']) tester.getRect(find.text(text)),
    ];
    expect(one.bottom, closeTo(other.bottom, 0.5));
    // The second label needs more space.
    expect(tester.getTopLeft(stat.first).dy, greaterThan(100));
  });

  testWidgets('An icon belongs to the label', (tester) async {
    await tester.pumpWidget(
      app(
        const StyledStat(
          labelText: 'Sales',
          valueText: '1240',
          icon: Icon(IconData(0x41, fontFamily: 'Roboto')),
        ),
      ),
    );
    final icon = tester.getRect(find.byType(Icon));
    final label = tester.getRect(find.text('Sales'));
    expect(icon.right, lessThan(label.left));
    expect(icon.center.dy, closeTo(label.center.dy, 1));
    final color = IconTheme.of(tester.element(find.byType(Icon))).color;
    expect(color, tester.textStyleOf('Sales').color);
  });

  testWidgets('The history is a quiet line with a dot', (tester) async {
    Future<(Color?, Color?)> colors(Style? style) async {
      await tester.pumpWidget(
        app(
          theme: colorful,
          StyledStat(
            labelText: 'Sales',
            valueText: '1240',
            history: const [5, 8, 9],
            historyStyle: style,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final painter = tester.painter<LinesPainter>();
      return (painter.lines.single.look.side!.color, painter.dots.color);
    }

    final (line, dot) = await colors(null);
    expect(dot, blue);
    expect(line, isNot(blue));
    final seen = Color.alphaBlend(line!, paper);
    expect(contrast(seen, paper), inInclusiveRange(2, 4.5));
    expect(
      tester.getRect(find.byType(StyledSparkline)).top,
      greaterThan(tester.getRect(find.text('1240')).bottom),
    );
    // A color is the one of all of it.
    expect(await colors(const Style(color: green)), (green, green));
    // Something else leaves the colors as they are.
    expect(await colors(const Style(height: 50)), (line, dot));
    expect(tester.getSize(find.byType(StyledSparkline)).height, 50);
  });

  group('A stat that changes', () {
    Widget sales(
      String value, {
      num? change,
      String? changeText,
      bool disableAnimations = false,
    }) => app(
      disableAnimations: disableAnimations,
      StyledStat(
        labelText: 'Sales',
        valueText: value,
        change: change,
        changeText: changeText,
      ),
    );

    testWidgets('fades to its new number', (tester) async {
      await tester.pumpWidget(sales('1240'));
      expect(tester.hasRunningAnimations, isFalse);
      final place = tester.getRect(find.text('1240')).center.dy;
      await tester.pumpWidget(sales('1315'));
      await tester.pump(const Duration(milliseconds: 60));
      // Both are there. More comes from below.
      expect(tester.getRect(find.text('1315')).center.dy, greaterThan(place));
      expect(tester.getRect(find.text('1240')).center.dy, lessThan(place));
      await tester.pumpAndSettle();
      expect(find.text('1240'), findsNothing);
      expect(tester.getRect(find.text('1315')).center.dy, closeTo(place, 0.1));
      // And less from above.
      await tester.pumpWidget(sales('980'));
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getRect(find.text('980')).center.dy, lessThan(place));
      await tester.pumpAndSettle();
    });

    testWidgets('knows which of two numbers is larger', (tester) async {
      Future<num?> order(String value) async {
        await tester.pumpWidget(sales(value));
        await tester.pumpAndSettle();
        final number = find.ancestor(
          of: find.text(value),
          matching: find.byType(Changing),
        );
        return tester.widget<Changing>(number).order;
      }

      for (final (less, more) in [
        ('9', '10'),
        ('€980', '€1,240'),
        ('980 €', '1.240 €'),
        ('9 h 45 min', '10 h'),
        ('9 h 15 min', '9 h 45 min'),
        ('1.5%', '1.6%'),
        ('-5 °C', '3 °C'),
        ('−7', '−5'),
        ('12,800', '1,284,500'),
      ]) {
        expect((await order(less))!, lessThan((await order(more))!));
      }
      // This isn't a number at all.
      expect(await order('Open'), isNull);
    });

    testWidgets('gets a change, and loses it again', (tester) async {
      await showFilmed(
        tester,
        Keeper<num?>(
          null,
          builder: (change, _) => StyledStat(
            labelText: 'Sales',
            valueText: '1240',
            change: change,
            changeText: change == null ? null : '12%',
            history: change == null ? null : const [1, 2, 3],
          ),
        ),
      );
      final low = tester.getSize(stat).height;
      Future<void> set(num? change) async => tester
          .state<KeeperState<num?>>(find.byType(Keeper<num?>))
          .set(change);
      final heights = <double>{};
      expectSmooth(
        await film(
          tester,
          () => set(1),
          onFrame: (_) => heights.add(tester.getSize(stat).height),
        ),
        'a new change',
      );
      expect(heights.length, greaterThan(6));
      expect(heights.last, greaterThan(low + 20));
      expectSmooth(await film(tester, () => set(null)), 'no change');
      await tester.pumpAndSettle();
      expect(tester.getSize(stat).height, low);
      expect(arrow, findsNothing);
    });

    testWidgets('turns its arrow around', (tester) async {
      await tester.pumpWidget(sales('1', change: 1, changeText: '1'));
      final box = find.ancestor(
        of: arrow,
        matching: find.byWidgetPredicate(
          (widget) => '${widget.runtimeType}' == '_StyledBox',
        ),
      );
      double turns() =>
          // Its type is private, but its style isn't.
          // ignore: avoid_dynamic_calls
          (tester.renderObject(box.first) as dynamic).style.turns as double;
      expect(turns(), 0);
      await tester.pumpWidget(sales('1', change: -1, changeText: '1'));
      await tester.pump(const Duration(milliseconds: 80));
      expect(turns(), inExclusiveRange(0, 0.5));
      await tester.pumpAndSettle();
      expect(turns(), 0.5);
    });

    testWidgets('only fades with less motion', (tester) async {
      await tester.pumpWidget(sales('1240', disableAnimations: true));
      final place = tester.getRect(find.text('1240')).center.dy;
      await tester.pumpWidget(sales('1315', disableAnimations: true));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getRect(find.text('1315')).center.dy, place);
        if (tester.any(find.text('1240'))) {
          expect(tester.getRect(find.text('1240')).center.dy, place);
        }
      }
      await tester.pumpAndSettle();
    });
  });
}
