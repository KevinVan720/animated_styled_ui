import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/chart_ticks.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart'
    show DefaultRawWidgetsLocalizations, RawLinearScale;

import 'support/app.dart';

/// The places of a chart, one for each letter.
AxisPlaces _bands(String keys) => AxisPlaces.bands(keys.split(''));

/// The same along a line.
AxisPlaces _points(String keys) => AxisPlaces.points(keys.split(''));

/// Where these places are at this time of a change, counted as they were
/// before.
Map<Object, double> _on(AxisPlaces before, AxisPlaces after, double t) => {
  for (final MapEntry(:key, :value) in before.moveTo(after, t).at.entries)
    key: double.parse((value / before.unit).toStringAsFixed(3)),
};

void main() {
  test('Places are beside each other', () {
    final bands = _bands('abcd');
    expect(bands.unit, 0.25);
    expect(bands.at, {'a': 0.125, 'b': 0.375, 'c': 0.625, 'd': 0.875});
    expect(bands, _bands('abcd'));
    expect(bands, isNot(_bands('abdc')));
    // The ends of a line are at the edges.
    expect(_points('abc').at, {'a': 0, 'b': 0.5, 'c': 1});
    expect(_points('abc').unit, 0.5);
    expect(_points('a').at, {'a': 0.5});
    for (final nothing in [
      AxisPlaces.bands(const []),
      AxisPlaces.points(const []),
    ]) {
      expect(nothing.at, isEmpty);
      expect(nothing.unit, 1);
    }
  });

  test('New places come from where they belong', () {
    // From both sides.
    expect(_on(_bands('bc'), _bands('abcd'), 0), {
      ...{'a': -0.5, 'b': 0.5, 'c': 1.5, 'd': 2.5},
    });
    expect(_on(_points('bc'), _points('abcd'), 0), {
      ...{'a': -1, 'b': 0, 'c': 1, 'd': 2},
    });
    // From between two others.
    expect(_on(_bands('ac'), _bands('abc'), 0), {'a': 0.5, 'b': 1, 'c': 1.5});
    expect(_on(_bands('ad'), _bands('abcd'), 0), {
      ...{'a': 0.5, 'b': 0.833, 'c': 1.167, 'd': 1.5},
    });
    // At the end, everything is where it should be.
    final end = _bands('bc').moveTo(_bands('abcd'), 1);
    expect(end.at, _bands('abcd').at);
    expect(end.unit, 0.25);
  });

  test('Places that are gone go to where they belong', () {
    expect(_on(_bands('abcd'), _bands('bc'), 1), {
      ...{'a': -1, 'b': 1, 'c': 3, 'd': 5},
    });
    expect(_on(_bands('abc'), _bands('ac'), 1), {
      ...{'a': 0.75, 'b': 1.5, 'c': 2.25},
    });
    // If there are none, they stay.
    final nothing = AxisPlaces.bands(const []);
    expect(_on(_bands('ab'), nothing, 1), {'a': 0.5, 'b': 1.5});
    expect(_on(nothing, _bands('ab'), 0), {'a': 0.25, 'b': 0.75});
  });

  test('Places with other names belong together from the start', () {
    expect(_on(_bands('ab'), _bands('xyz'), 0), {'x': 0.5, 'y': 1.5, 'z': 2.5});
    expect(_on(_bands('xyz'), _bands('ab'), 0), {'a': 0.5, 'b': 1.5, 'z': 2.5});
  });

  test('Places can change their order, but not along a line', () {
    expect(_on(_bands('abc'), _bands('ca'), 0), {'a': 0.5, 'b': 1.5, 'c': 2.5});
    expect(_on(_bands('abc'), _bands('ca'), 1).keys, ['c', 'b', 'a']);
    // Here, only their names change. The last one is in the way of its new
    // name, but both are there.
    expect(_on(_points('abc'), _points('ca'), 0), {
      ...{'c': 0, 'a': 1, (gone: 'c'): 2},
    });
  });

  test('Places can change again on their way', () {
    for (final make in [_bands, _points]) {
      final before = make('bc').moveTo(make('abc'), 0.5);
      expect(before.areMoving, isTrue);
      final now = before.moveTo(make('b'), 0);
      expect(now.unit, before.unit);
      expect(now.at.keys, ['a', 'b', 'c']);
      for (final MapEntry(:key, :value) in now.at.entries) {
        expect(value, closeTo(before.at[key]!, 1e-9));
      }
    }
    // Nothing moves if they stay the same.
    expect(_bands('abc').moveTo(_bands('abc'), 0.5), _bands('abc'));
  });

  group('The numbers at the side of a chart', () {
    AxisTexts numbers(
      double min,
      double max, {
      RawChartValueFormat format = const RawChartValueFormat(),
    }) => AxisTexts.numbers(
      RawLinearScale(min: min, max: max, start: 0, end: 1),
      const DefaultRawWidgetsLocalizations(),
      format: format,
      count: 5,
    );

    test('come from where they would have been', () {
      final low = numbers(0, 10), high = numbers(0, 40);
      expect(low.texts.values, ['0', '2', '4', '6', '8', '10']);
      expect(high.texts.values, ['0', '10', '20', '30', '40']);
      final before = low.places.moveTo(high.places, 0).at;
      expect(before['40'], closeTo(4, 1e-9));
      expect(before['2'], 0.2);
      final after = low.places.moveTo(high.places, 1).at;
      expect(after['40'], 1);
      expect(after['2'], closeTo(0.05, 1e-9));
    });

    test('have different keys, and zero always has the same one', () {
      final rounded = numbers(
        -1,
        1,
        format: RawChartValueFormat.custom((value, _, _) => '${value.round()}'),
      );
      expect(rounded.places.at, hasLength(rounded.texts.length));
      expect(rounded.places.at[AxisTexts.zero], 0.5);
      expect(numbers(0, 4).places.at[AxisTexts.zero], 0);
    });

    test('can be of any size', () {
      for (final (min, max) in [
        (0.0, 1e300),
        (-double.maxFinite, double.maxFinite),
        (1e17, 1.1e17),
        (3.0, 3.0),
        (0.0, 1e-300),
      ]) {
        final texts = numbers(min, max);
        final next = numbers(0, 10);
        for (final places in [
          texts.places.moveTo(next.places, 0.5),
          next.places.moveTo(texts.places, 0.5),
        ]) {
          expect(places.at.values, everyElement(isNot(isNaN)));
        }
      }
    });
  });

  group('What is at some places', () {
    Future<void> show(
      WidgetTester tester,
      AxisPlaces places, {
      Axis axis = Axis.horizontal,
      TextDirection direction = TextDirection.ltr,
      int step = 1,
    }) => tester.pumpWidget(
      app(
        direction: direction,
        SizedBox(
          width: 400,
          height: 200,
          child: Builder(
            builder: (context) => Morphing(
              value: places,
              between: (from, to, t) =>
                  canSlide(context) ? from.moveTo(to, t) : to,
              motion: const StyleMotion.spring(),
              builder: (context, now) => ChartTicks(
                clock: now,
                places: () => now.value,
                axis: axis,
                motion: const StyleMotion.spring(),
                children: {
                  for (final (i, key) in places.at.keys.indexed)
                    if (i % step == 0) key: Text('$key'),
                },
              ),
            ),
          ),
        ),
      ),
    );

    /// How far its middle is from the start or from the bottom.
    double placeOf(
      WidgetTester tester,
      String text, {
      Axis axis = Axis.horizontal,
      TextDirection direction = TextDirection.ltr,
    }) {
      final box = tester.getRect(find.byType(ChartTicks));
      final Offset(:dx, :dy) = tester.getCenter(find.text(text)) - box.topLeft;
      if (axis == Axis.vertical) return 1 - dy / 200;
      return direction == TextDirection.ltr ? dx / 400 : 1 - dx / 400;
    }

    for (final axis in Axis.values) {
      for (final direction in TextDirection.values) {
        testWidgets(
          'goes along with them, ${axis.name} and ${direction.name}',
          (tester) async {
            final before = _bands('cde'), after = _bands('abcde');
            double at(String text) =>
                placeOf(tester, text, axis: axis, direction: direction);
            await show(tester, before, axis: axis, direction: direction);
            expect(at('c'), closeTo(1 / 6, 0.01));
            expect(tester.hasRunningAnimations, isFalse);
            await show(tester, after, axis: axis, direction: direction);
            await tester.pump();
            for (var i = 0; i < 6; i++) {
              // All of them are always as far from each other.
              final [a, b, c, d, e] = [
                for (final key in after.at.keys) at('$key'),
              ];
              expect(b - a, closeTo(c - b, 0.01));
              expect(d - c, closeTo(c - b, 0.01));
              expect(e - d, closeTo(c - b, 0.01));
              await tester.pump(const Duration(milliseconds: 40));
            }
            await tester.pumpAndSettle();
            expect(at('a'), closeTo(0.1, 0.01));
            // And away again.
            await show(tester, before, axis: axis, direction: direction);
            await tester.pump(const Duration(milliseconds: 80));
            expect(at('a'), lessThan(0.05));
            await tester.pumpAndSettle();
            expect(find.text('a'), findsNothing);
            expect(at('c'), closeTo(1 / 6, 0.01));
          },
        );
      }
    }

    testWidgets('comes from where its name belongs in another order', (
      tester,
    ) async {
      // Along a line, only the names change.
      await show(tester, _points('abc'));
      await show(tester, _points('ca'));
      await tester.pump(const Duration(milliseconds: 16));
      final names = [
        for (final MapEntry(key: name, value: count) in {
          'a': 2,
          'b': 1,
          'c': 2,
        }.entries)
          (name, find.text(name).evaluate().length == count),
      ];
      expect(names, [('a', true), ('b', true), ('c', true)]);
      double at(int index, String text) {
        final box = tester.getRect(find.byType(ChartTicks));
        final place = tester.getCenter(find.text(text).at(index)).dx;
        return (place - box.left) / box.width;
      }

      // The old ones go along with what they were about.
      expect(at(0, 'a'), closeTo(0, 0.05));
      expect(at(1, 'a'), inInclusiveRange(0.5, 0.6));
      expect(at(0, 'c'), greaterThan(1));
      expect(at(1, 'c'), closeTo(0, 0.05));
      await tester.pumpAndSettle();
      expect(find.byType(Text), findsNWidgets(2));
      expect(placeOf(tester, 'c'), closeTo(0, 0.01));
      expect(placeOf(tester, 'a'), closeTo(1, 0.01));
    });

    testWidgets('is a little beside its place at the edges', (tester) async {
      Future<void> showNumbers(int count) => tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: StyledLineChart(
              semanticLabel: 'Numbers',
              labels: [for (var i = 0; i < count; i++) 'N$i'],
              series: [
                StyledChartSeries(
                  label: 'A',
                  values: [for (var i = 0; i < count; i++) i],
                ),
              ],
            ),
          ),
        ),
      );
      Rect chart() => tester.getRect(find.byType(StyledLineChart));
      await showNumbers(2);
      final first = tester.getRect(find.text('N1'));
      expect(first.right, lessThanOrEqualTo(chart().right));
      expect(first.right, greaterThan(chart().right - 10));
      await showNumbers(4);
      final seen = [first.center.dx];
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final text = tester.getRect(find.text('N1'));
        expect(text.right, lessThanOrEqualTo(chart().right));
        seen.add(text.center.dx);
      }
      // It goes straight to where it belongs.
      expect(seen, [...seen]..sort((a, b) => b.compareTo(a)));
      await tester.pumpAndSettle();
      final last = tester.getRect(find.text('N3'));
      expect(last.right, closeTo(first.right, 0.01));
    });

    testWidgets('is there at once if only the width changes', (tester) async {
      Future<void> showIn(double width) => tester.pumpWidget(
        app(
          SizedBox(
            width: width,
            child: const StyledBarChart(
              semanticLabel: 'Hours',
              labels: ['Monday', 'Tuesday', 'Wednesday'],
              series: [
                StyledChartSeries(label: 'A', values: [1, 2, 3]),
              ],
            ),
          ),
        ),
      );
      await showIn(400);
      for (final width in [220.0, 160.0, 230.0]) {
        await showIn(width);
        final names = [
          for (final text in find.byType(Text).evaluate())
            tester.getRect(find.byWidget(text.widget)),
        ];
        final chart = tester.getRect(find.byType(StyledBarChart));
        for (final name in names) {
          expect(name.left, greaterThanOrEqualTo(chart.left));
          expect(name.right, lessThanOrEqualTo(chart.right + 1e-6));
        }
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        await showIn(width);
        final there = {
          for (final text in find.byType(Text).evaluate())
            tester.getRect(find.byWidget(text.widget)),
        };
        // Some may have to go away, but all others are at their place.
        expect(names, containsAll(there), reason: '$width');
      }
    });

    testWidgets('is not seen outside of the chart', (tester) async {
      await show(tester, _bands('c'));
      await show(tester, _bands('abc'));
      final clip = tester.widget<ClipRect>(
        find.descendant(
          of: find.byType(ChartTicks),
          matching: find.byType(ClipRect),
        ),
      );
      expect(
        clip.clipper!.getClip(const Size(400, 200)),
        const Rect.fromLTRB(-1, -1, 401, 201),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('can be left out and come back on its way', (tester) async {
      final places = _bands('abcd');
      await show(tester, places);
      final place = placeOf(tester, 'b');
      await show(tester, places, step: 2);
      await tester.pump(const Duration(milliseconds: 60));
      final box = find.ancestor(
        of: find.text('b'),
        matching: find.byType(StyledContainer),
      );
      final state = tester.state(box.first);
      expect(placeOf(tester, 'b'), place);
      await show(tester, places);
      // It is still the same one.
      expect(tester.state(box.first), state);
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'b'), place);
      await show(tester, places, step: 2);
      await tester.pumpAndSettle();
      expect(find.text('b'), findsNothing);
      expect(find.text('c'), findsOneWidget);
    });

    testWidgets('only fades for somebody who wants less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      final before = _bands('bc');
      await show(tester, before);
      final old = tester.getCenter(find.text('b'));
      await show(tester, _bands('abc'));
      await tester.pump(const Duration(milliseconds: 80));
      final all = [
        for (final text in find.text('b').evaluate())
          tester.getCenter(find.byWidget(text.widget)),
      ];
      expect(all, hasLength(2));
      expect(all.first, old);
      expect(all.last.dx - all.first.dx, greaterThan(50));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('b')), all.last);
    });
  });
}
