import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_slices.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/charts.dart';
import 'support/pixels.dart';

const _rent = StyledPieSlice(label: 'Rent', value: 1000);
const _food = StyledPieSlice(label: 'Food', value: 600);
const _trips = StyledPieSlice(label: 'Trips', value: 400);

StyledPieChart _chart(
  List<StyledPieSlice> slices, {
  String? centerText,
  String? centerLabelText,
  double? holeFraction,
  String? semanticSummary,
  double? height,
  String? emptyText,
  Style? style,
  Style? centerStyle,
}) => StyledPieChart(
  semanticLabel: 'Costs',
  semanticSummary: semanticSummary,
  slices: slices,
  centerText: centerText,
  centerLabelText: centerLabelText,
  holeFraction: holeFraction,
  height: height,
  valueFormat: const RawChartValueFormat(suffix: ' €'),
  emptyText: emptyText,
  style: style,
  centerStyle: centerStyle,
);

void main() {
  final chart = find.byType(StyledPieChart);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    double textScale = 1,
    double width = 420,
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

  SlicesPainter soon(WidgetTester tester) => tester.painter<SlicesPainter>();
  SlicesPainter now(WidgetTester tester) =>
      tester.painterNow<SlicesPainter>() as SlicesPainter;
  Rect circle(WidgetTester tester) => tester.getRect(drawnBy<SlicesPainter>());

  /// A place in the circle: how far around it is, clockwise from the top, and
  /// how far from the middle.
  Offset at(WidgetTester tester, double turn, [double distance = 0.7]) {
    final all = circle(tester), angle = 2 * pi * turn;
    return all.center +
        Offset(sin(angle), -cos(angle)) * (distance * all.width / 2);
  }

  Future<List<Color>> colors(
    WidgetTester tester,
    Iterable<Offset> places,
  ) async {
    final pixels = await picture(tester);
    return [for (final place in places) pixels.at(place)];
  }

  for (final direction in TextDirection.values) {
    testWidgets('Slices are as large as their share, ${direction.name}', (
      tester,
    ) async {
      await show(
        tester,
        _chart(const [_rent, _food, _trips]),
        direction: direction,
      );
      // 50 %, 30 % and 20 %, from the top.
      final places = [
        for (final turn in [0.02, 0.25, 0.48, 0.52, 0.65, 0.78, 0.82, 0.98])
          at(tester, direction == TextDirection.ltr ? turn : 1 - turn),
      ];
      expect(await colors(tester, places), [
        ...[blue, blue, blue],
        ...[red, red, red],
        ...[green, green],
      ]);
      // They go to the middle, and there is a little space between them.
      expect(
        await colors(tester, [
          at(tester, direction == TextDirection.ltr ? 0.25 : 0.75, 0.1),
          at(tester, 0),
          at(tester, 0.5),
        ]),
        [blue, paper, paper],
      );
      // The names are where people read next.
      final names = tester.getCenter(find.text('Rent')).dx;
      expect(
        names,
        direction == TextDirection.ltr
            ? greaterThan(circle(tester).right)
            : lessThan(circle(tester).left),
      );
    });
  }

  testWidgets('Everybody can read the names and numbers', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, _chart(const [_rent, _food, _trips]));
    for (final (name, value, share) in [
      ('Rent', '1,000 €', '50%'),
      ('Food', '600 €', '30%'),
      ('Trips', '400 €', '20%'),
    ]) {
      // All of them are in one line.
      final [a, b, c] = [
        for (final text in [name, value, share])
          tester.getRect(find.text(text)),
      ];
      expect(a.center.dy, closeTo(b.center.dy, 1));
      expect(b.center.dy, closeTo(c.center.dy, 1));
      expect(a.right, lessThan(b.left));
      expect(b.right, lessThan(c.left));
      expect(
        find.semantics.byLabel(RegExp('$name.*$value.*$share', dotAll: true)),
        findsOneWidget,
      );
    }
    // The last digits are below each other.
    expect(
      tester.getRect(find.text('1,000 €')).right,
      closeTo(tester.getRect(find.text('400 €')).right, 0.1),
    );
    semantics.dispose();
  });

  testWidgets('A screen reader goes from slice to slice', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, _chart(const [_rent, _food, _trips]));
    final all = tester.heard('Costs').value;
    expect(all, isNotEmpty);
    final heard = <String>[];
    for (var i = 0; i < 3; i++) {
      final node = tester.heard('Costs');
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pumpAndSettle();
      heard.add(tester.heard('Costs').value);
    }
    for (final (i, text) in ['Rent', 'Food', 'Trips'].indexed) {
      expect(heard[i], contains(text));
      expect(heard[i], contains('€'));
      expect(heard[i], contains('%'));
    }
    await tester.pumpWidget(const SizedBox());
    await show(tester, _chart(const [_rent], semanticSummary: 'Only rent'));
    expect(tester.heard('Costs').value, 'Only rent');
    semantics.dispose();
  });

  testWidgets('The names go below the circle in a narrow box', (tester) async {
    for (final (width, textScale, isBeside) in [
      (420.0, 1.0, true),
      (320.0, 1.0, true),
      (200.0, 1.0, false),
      (160.0, 1.0, false),
      (160.0, 2.0, false),
      (320.0, 2.0, false),
    ]) {
      await show(
        tester,
        _chart(
          const [_rent, _food, _trips],
          centerText: '2,000 €',
          centerLabelText: 'each month',
        ),
        width: width,
        textScale: textScale,
      );
      await tester.pumpAndSettle();
      final pie = circle(tester), box = tester.getRect(chart);
      final names = [
        for (final text in ['Rent', 'Food', 'Trips', '1,000 €', '600 €'])
          tester.getRect(find.text(text)),
      ];
      expect(pie.width, pie.height);
      expect(pie.width, greaterThanOrEqualTo(100));
      for (final name in names) {
        if (isBeside) {
          expect(name.left, greaterThan(pie.right));
        } else {
          expect(name.top, greaterThan(pie.bottom));
        }
        expect(name.left, greaterThanOrEqualTo(box.left - 0.01));
        expect(name.right, lessThanOrEqualTo(box.right + 0.01));
      }
      // The texts in the middle stay there.
      for (final text in ['2,000 €', 'each month']) {
        final rect = tester.getRect(find.text(text));
        for (final corner in [rect.topLeft, rect.bottomRight]) {
          expect(
            (corner - pie.center).distance,
            lessThan(pie.width / 2 * 0.64),
            reason: '$text in a box that is $width wide, x$textScale',
          );
        }
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('It is as large as it should be', (tester) async {
    await show(tester, _chart(const [_rent]));
    expect(circle(tester).width, 180);
    await show(tester, _chart(const [_rent], height: 90));
    await tester.pumpAndSettle();
    expect(circle(tester).width, 90);
    // It goes to another size.
    await show(tester, _chart(const [_rent], height: 150));
    expect(circle(tester).width, 90);
    await tester.pump(const Duration(milliseconds: 80));
    expect(circle(tester).width, inExclusiveRange(90, 150));
    await tester.pumpAndSettle();
    expect(circle(tester).width, 150);
    await show(
      tester,
      _chart(const [_rent], height: 110),
      disableAnimations: true,
    );
    expect(circle(tester).width, 110);
    await show(
      tester,
      SizedBox(
        height: 130,
        child: _chart(const [_rent], height: double.infinity),
      ),
    );
    await tester.pumpAndSettle();
    expect(circle(tester).width, 130);
    // There is more space for it above its names.
    await show(
      tester,
      SizedBox(
        height: 420,
        child: _chart(const [_rent], height: double.infinity),
      ),
    );
    await tester.pumpAndSettle();
    expect(circle(tester).width, greaterThan(350));
    expect(
      tester.getRect(find.text('Rent')).top,
      greaterThan(circle(tester).bottom),
    );
    // Without a limit, it is as usual.
    await show(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _chart(const [_rent], height: double.infinity),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(circle(tester).width, 180);
    await show(tester, _chart(const [_rent], style: const Style(height: 150)));
    await tester.pumpAndSettle();
    expect(circle(tester).width, 150);
    expect(tester.getSize(chart).height, 150);
  });

  testWidgets('It goes to any other size without a jump', (tester) async {
    /// Where the circle, the names and the numbers are.
    List<Offset> places() => [
      circle(tester).topLeft,
      circle(tester).bottomRight,
      tester.getTopLeft(find.text('Rent')),
      tester.getTopRight(find.text('1,000 €')),
      tester.getBottomRight(chart),
    ];
    for (final sizes in const <List<double?>>[
      // The names are always beside it.
      [null, 90, null],
      [90, 140, null],
      // They go below it.
      [90, 260, 90],
      [null, 320, null],
      [260, 90, null, 260],
      // It fills all of its box.
      [90, double.infinity, null],
    ]) {
      Widget sized(double? height) => SizedBox(
        height: 420,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 400,
            child: _chart(const [_rent, _food], height: height),
          ),
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await show(tester, sized(sizes.first));
      for (final (i, size) in sizes.skip(1).indexed) {
        var last = places();
        await show(tester, sized(size));
        // Somebody changes their mind on the way, but not the last time.
        final frames = i == sizes.length - 2 ? 60 : 7;
        for (var i = 0; i < frames; i++) {
          final now = places();
          for (final (k, place) in now.indexed) {
            expect(
              (place - last[k]).distance,
              lessThan(60),
              reason: '$k after $i frames on the way to $size in $sizes',
            );
          }
          last = now;
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      await tester.pumpAndSettle();
      final end = places();
      await tester.pumpWidget(const SizedBox());
      await show(tester, sized(sizes.last));
      expect(places(), end, reason: '$sizes');
    }
  });

  testWidgets('A text in the middle makes a hole', (tester) async {
    await show(tester, _chart(const [_rent, _food]));
    expect(soon(tester).hole, 0);
    await show(
      tester,
      _chart(
        const [_rent, _food],
        centerText: '1,600 €',
        centerLabelText: 'each month',
        centerStyle: const Style(textStyle: TextStyle(color: green)),
      ),
      theme: colorful.merge(
        const StyledThemeData(
          statValue: Style(textStyle: TextStyle(fontSize: 17)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final hole = soon(tester).hole;
    expect(hole, inExclusiveRange(0.5, 0.8));
    expect(
      await colors(tester, [at(tester, 0.25, 0.55), at(tester, 0.2, 0.8)]),
      [paper, blue],
    );
    expect(tester.textStyleOf('1,600 €').fontSize, 17);
    expect(tester.textStyleOf('1,600 €').color, green);
    expect(
      tester.getRect(find.text('1,600 €')).bottom,
      lessThanOrEqualTo(tester.getRect(find.text('each month')).top),
    );
    // An app can say how large it is.
    await show(tester, _chart(const [_rent], holeFraction: 0.9));
    await tester.pumpAndSettle();
    expect(soon(tester).hole, 0.9);
    expect(await colors(tester, [at(tester, 0.2, 0.8)]), [paper]);
    expect(() => _chart(const [_rent], holeFraction: 1), throwsAssertionError);
  });

  testWidgets('Somebody can point at a slice or at its name', (tester) async {
    await show(tester, _chart(const [_rent, _food, _trips]));
    double pickedOf(String name) =>
        now(tester).slices
            .singleWhere((slice) => slice.key == name)
            .marks
            .single
            .picked;

    /// How well somebody can see each name.
    List<double?> looks() => [
      for (final look in tester.looksIn(chart))
        if (look.padding == const EdgeInsets.symmetric(vertical: 4))
          look.opacity,
    ];
    expect(looks(), [1, 1, 1]);
    final mouse = await tester.pointAt(at(tester, 0.65));
    expect(pickedOf('Food'), 1);
    expect(pickedOf('Rent'), 0);
    expect(looks(), [0.4, 1, 0.4]);
    // It is a little larger than the others.
    final outside = at(tester, 0.65, 0.985);
    expect((await colors(tester, [outside])).single, isNot(paper));
    await mouse.moveTo(tester.getCenter(find.text('Trips')));
    await tester.pumpAndSettle();
    expect(pickedOf('Trips'), 1);
    expect(pickedOf('Food'), 0);
    expect(looks(), [0.4, 0.4, 1]);
    expect(await colors(tester, [outside]), [paper]);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(looks(), [1, 1, 1]);

    // A finger, too.
    await tester.tapAt(at(tester, 0.2));
    await tester.pumpAndSettle();
    expect(pickedOf('Rent'), 1);
  });

  for (final direction in TextDirection.values) {
    testWidgets('The arrow keys go around, ${direction.name}', (tester) async {
      await show(
        tester,
        _chart(const [_rent, _food, _trips]),
        direction: direction,
      );
      String? picked() =>
          now(tester).slices
              .where((slice) => slice.marks.single.picked == 1)
              .map((slice) => '${slice.key}')
              .firstOrNull;
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(picked(), isNull);
      await tester.pressKey(LogicalKeyboardKey.home);
      expect(picked(), 'Rent');
      await tester.pressKey(
        direction == TextDirection.ltr
            ? LogicalKeyboardKey.arrowRight
            : LogicalKeyboardKey.arrowLeft,
      );
      expect(picked(), 'Food');
      await tester.pressKey(LogicalKeyboardKey.end);
      expect(picked(), 'Trips');
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(picked(), isNull);
    });
  }

  testWidgets('It works with any numbers', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (values, shares) in [
      (const <num>[], const <double>[]),
      (const [0, 0], const [0.0, 0.0]),
      (const [-5, -1], const [0.0, 0.0]),
      (const [7], const [1.0]),
      (const [5, 0, 5], const [0.5, 0.0, 0.5]),
      (const [5, -5], const [1.0, 0.0]),
      (const [1000000, 1], const [1.0, 0.0]),
      (const [5, 0 / 0, 5, 1 / 0], const [0.5, 0.0, 0.5, 0.0]),
      (const [0 / 0, 1 / 0, -1 / 0], const [0.0, 0.0, 0.0]),
    ]) {
      await show(
        tester,
        _chart([
          for (final (i, value) in values.indexed)
            StyledPieSlice(label: 'Slice $i', value: value),
        ], emptyText: 'No costs yet'),
      );
      await tester.pumpAndSettle();
      final isEmpty = shares.every((share) => share == 0);
      final slices = soon(tester).slices;
      expect(slices, hasLength(shares.length));
      for (final (i, slice) in slices.indexed) {
        expect(slice.marks.single.share, closeTo(shares[i], 0.001));
      }
      expect(
        find.text('No costs yet'),
        isEmpty ? findsOneWidget : findsNothing,
      );
      expect(
        tester.heard('Costs').value,
        isEmpty ? 'No costs yet' : isNot('No costs yet'),
      );
      // There is always a circle to see.
      final [color] = await colors(tester, [at(tester, 0.3)]);
      expect(color, isEmpty ? isNot(anyOf(paper, blue)) : blue);
      expect(tester.takeException(), isNull);
    }
    // One slice has no gap.
    await show(tester, _chart(const [_rent]));
    await tester.pumpAndSettle();
    expect(await colors(tester, [at(tester, 0)]), [blue]);
    semantics.dispose();
  });

  testWidgets('Something without a number has only a name', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final nothing in const [0 / 0, 1 / 0, -1 / 0]) {
      await show(
        tester,
        _chart([_rent, StyledPieSlice(label: 'Food', value: nothing), _trips]),
      );
      await tester.pumpAndSettle();
      expect(
        [
          for (final text in tester.widgetList<Text>(find.byType(Text)))
            if (text.data!.isNotEmpty) text.data,
        ],
        ['Rent', '1,000 €', '71%', 'Food', 'Trips', '400 €', '29%'],
      );
      expect(
        tester.heard('Costs').value,
        '2 slices, lowest 400 €, highest 1,000 €',
      );
      expect(tester.heard('Food'), isSemantics(label: 'Food'));
    }
    // There can also be no number at all.
    await show(
      tester,
      _chart(const [StyledPieSlice(label: 'Food', value: 0 / 0)]),
    );
    expect(tester.takeException(), isNull);
    expect(tester.heard('Costs').value, isNot(contains('€')));
    semantics.dispose();
  });

  testWidgets('A slice can look different', (tester) async {
    await show(
      tester,
      _chart(const [
        StyledPieSlice(
          label: 'Rent',
          value: 1,
          style: Style(
            color: yellow,
            side: BorderSide(color: green, width: 3),
            hovered: Style(color: red),
          ),
        ),
        StyledPieSlice(
          label: 'Food',
          value: 1,
          style: Style(gradient: LinearGradient(colors: [red, red])),
        ),
      ]),
    );
    expect(
      await colors(tester, [
        at(tester, 0.25),
        // The circle has a little space around it for a slice that is larger.
        at(tester, 0.25, 0.935),
        at(tester, 0.75),
      ]),
      [yellow, green, red],
    );
    await tester.pointAt(at(tester, 0.25));
    expect(await colors(tester, [at(tester, 0.25)]), [red]);
  });

  group('Slices that change', () {
    double shareOf(SlicesPainter painter, String name) => painter.slices
        .singleWhere((slice) => slice.key == name)
        .marks
        .single
        .share;

    testWidgets('are simply there at first, or grow', (tester) async {
      await show(tester, _chart(const [_rent, _food]));
      expect(now(tester), soon(tester));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
      await show(
        tester,
        _chart(const [
          _rent,
          StyledPieSlice(
            label: 'Food',
            value: 600,
            style: Style(hidden: Style()),
          ),
        ]),
      );
      expect(shareOf(now(tester), 'Food'), 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(shareOf(now(tester), 'Food'), inExclusiveRange(0, 0.375));
      await tester.pumpAndSettle();
      expect(now(tester), soon(tester));
    });

    testWidgets('go to their new size, and keep their color', (tester) async {
      Color? colorOf(String name) =>
          soon(tester).slices
              .singleWhere((slice) => slice.key == name)
              .look
              .color;

      await show(
        tester,
        _chart(const [_rent, _food, _trips], centerText: '2,000 €'),
      );
      await show(tester, _chart(const [_food, _trips], centerText: '1,000 €'));
      await tester.pump(const Duration(milliseconds: 80));
      // The old slice gets smaller, and the others get what it leaves.
      expect(shareOf(now(tester), 'Rent'), inExclusiveRange(0, 0.5));
      expect(shareOf(now(tester), 'Food'), inExclusiveRange(0.3, 0.6));
      final sum = now(tester).slices
          .fold(0.0, (sum, slice) => sum + slice.marks.single.share);
      expect(sum, closeTo(1, 0.001));
      // Its name and the old sum are still there, too.
      expect(find.text('Rent'), findsOneWidget);
      expect(find.text('2,000 €'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(now(tester).slices, hasLength(2));
      expect(find.text('Rent'), findsNothing);
      expect(find.text('2,000 €'), findsNothing);
      expect((colorOf('Food'), colorOf('Trips')), (red, green));
    });

    testWidgets('can go away while somebody points at them', (tester) async {
      await show(tester, _chart(const [_rent, _food, _trips]));
      final mouse = await tester.pointAt(tester.getCenter(find.text('Trips')));
      await show(tester, _chart(const [_rent]));
      await tester.pumpAndSettle();
      await mouse.moveTo(at(tester, 0.9));
      await tester.pumpAndSettle();
      await show(tester, _chart(const []));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('only fade with less motion', (tester) async {
      await show(tester, _chart(const [_rent, _food]), disableAnimations: true);
      final start = now(tester);
      await show(
        tester,
        _chart(const [_rent, _trips]),
        disableAnimations: true,
      );
      final seen = <Object>{};
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (tester.painterNow<SlicesPainter>() case final SlicesPainter one) {
          seen.add(one);
        }
      }
      await tester.pumpAndSettle();
      expect(seen.difference({start, now(tester)}), isEmpty);
    });
  });
}
