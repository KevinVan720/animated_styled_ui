import 'dart:math' show min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  /// Where the box that shows the choice is.
  Rect indicator(WidgetTester tester, Finder bar, Color color) {
    final box = find.descendant(
      of: bar,
      matching: find.byWidgetPredicate(
        (widget) => widget is StyledContainer && widget.style.color == color,
      ),
    );
    return tester.getRect(box);
  }

  group('StyledSegmentedButton', () {
    Widget view({
      String? first = 'day',
      TextDirection direction = TextDirection.ltr,
      Axis axis = Axis.horizontal,
      bool Function(String option)? isOptionEnabled,
      bool disableAnimations = false,
      Size? size,
    }) => app(
      direction: direction,
      disableAnimations: disableAnimations,
      SizedBox(
        width: size?.width,
        height: size?.height,
        child: Keeper<String?>(
          first,
          builder: (value, onChanged) => StyledSegmentedButton<String>(
            options: const {
              'day': Text('Day'),
              'week': Text('Week'),
              'month': Text('A whole month'),
            },
            value: value,
            onChanged: onChanged,
            isOptionEnabled: isOptionEnabled,
            direction: axis,
            indicatorStyle: const Style(color: green),
            semanticLabel: 'View',
          ),
        ),
      ),
    );
    final bar = find.byType(StyledSegmentedButton<String>);

    for (final direction in TextDirection.values) {
      testWidgets('never breaks a word, ${direction.name}', (tester) async {
        Widget weeks({required double width, double textScale = 1}) => app(
          direction: direction,
          textScale: textScale,
          SizedBox(
            width: width,
            child: Keeper<int?>(
              2,
              builder: (value, onChanged) => StyledSegmentedButton<int>(
                options: {
                  for (final count in [2, 3, 4]) count: Text('$count weeks'),
                },
                value: value,
                onChanged: onChanged,
                indicatorStyle: const Style(color: green),
              ),
            ),
          ),
        );
        final bar = find.byType(StyledSegmentedButton<int>);
        List<Rect> places() => [
          for (final count in [2, 3, 4])
            tester.getRect(find.text('$count weeks')),
        ];
        void expectWholeWords() {
          for (final count in [2, 3, 4]) {
            final text = tester.renderObject<RenderParagraph>(
              find.text('$count weeks'),
            );
            // Each letter of a word is on the same line.
            final tops = {
              for (final box in text.getBoxesForSelection(
                const TextSelection(baseOffset: 2, extentOffset: 7),
              ))
                box.top,
            };
            expect(tops, hasLength(1));
          }
        }

        // All in one line, then with two lines each.
        for (final width in [400.0, 310.0]) {
          await tester.pumpWidget(weeks(width: width));
          await tester.pumpAndSettle();
          expect({for (final place in places()) place.top}, hasLength(1));
          expect(tester.getSize(bar).width, width);
          expectWholeWords();
        }

        // Nothing fits any more.
        for (final (width, textScale) in [(290.0, 1.0), (400.0, 2.0)]) {
          await tester.pumpWidget(weeks(width: width, textScale: textScale));
          await tester.pumpAndSettle();
          expectWholeWords();
          final [one, two, three] = places();
          expect(one.bottom, lessThan(two.top));
          expect(two.bottom, lessThan(three.top));
          expect(two.center.dx, one.center.dx);
          expect(tester.getSize(bar).width, width);
          expect(
            indicator(
              tester,
              bar,
              green,
            ).contains(tester.kept<int?>() == 2 ? one.center : three.center),
            isTrue,
          );
          // Somebody can tap beside the words.
          await tester.tapAt(
            Offset(tester.getRect(bar).left + 8, three.center.dy),
          );
          await tester.pumpAndSettle();
          expect(tester.kept<int?>(), 4);
          expect(indicator(tester, bar, green).contains(three.center), isTrue);
        }

        // The arrow keys still go through all of them.
        await tester.pressKey(LogicalKeyboardKey.tab);
        final back = direction == TextDirection.ltr
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight;
        await tester.pressKey(back);
        expect(tester.kept<int?>(), 3);
        await tester.pressKey(LogicalKeyboardKey.arrowUp);
        expect(tester.kept<int?>(), 2);
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        expect(tester.kept<int?>(), 3);
      });
    }

    testWidgets('has segments of the same size, and a box that moves', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(view());
      await tester.pumpAndSettle();
      final first = indicator(tester, bar, green);
      expect(first.contains(tester.getCenter(find.text('Day'))), isTrue);

      await tester.tap(find.text('A whole month'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final between = indicator(tester, bar, green);
      expect(between.left, greaterThan(first.left));
      expect(between.size, first.size);
      await tester.pumpAndSettle();
      final last = indicator(tester, bar, green);
      expect(last.left, greaterThan(between.left));
      expect(last.size, first.size);
      expect(tester.kept<String?>(), 'month');
      expect(
        tester.heard('A whole month'),
        isSemantics(isInMutuallyExclusiveGroup: true, isChecked: true),
      );
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(indicator(tester, bar, green), first);
      semantics.dispose();
    });

    testWidgets('starts on the right if texts do', (tester) async {
      await tester.pumpWidget(view(direction: TextDirection.rtl));
      await tester.pumpAndSettle();
      final box = tester.getRect(bar);
      final names = ['Day', 'Week', 'A whole month'];
      final first = indicator(tester, bar, green);
      // One beside the other, from the right edge to the left one.
      for (final (index, name) in names.indexed) {
        final segment = first.shift(Offset(-index * first.width, 0));
        expect(
          tester.getCenter(find.text(name)),
          within<Offset>(distance: 0.5, from: segment.center),
        );
        expect(box.contains(segment.centerLeft), isTrue, reason: name);
      }
      expect(box.right - first.right, lessThan(10));
      await tester.tapAt(box.centerLeft + const Offset(8, 0));
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'month');
      expect(
        indicator(tester, bar, green).right,
        first.right - 2 * first.width,
      );
    });

    testWidgets('has its box there at once without animations', (tester) async {
      await tester.pumpWidget(view(disableAnimations: true));
      await tester.tap(find.text('A whole month'));
      await tester.pump();
      expect(
        indicator(tester, bar, green).center,
        tester.getCenter(find.text('A whole month')),
      );
    });

    testWidgets('gives a long word the space that it needs', (tester) async {
      for (final direction in TextDirection.values) {
        Future<void> show(double width) async {
          await tester.pumpWidget(
            app(
              direction: direction,
              textScale: 2,
              SizedBox(
                width: width,
                child: Keeper<int>(
                  0,
                  key: ValueKey(direction),
                  builder: (value, onChanged) => StyledSegmentedButton<int>(
                    options: const {
                      0: Text('All'),
                      1: Text('Waiting'),
                      2: Text('Today'),
                    },
                    value: value,
                    onChanged: onChanged,
                    indicatorStyle: const Style(color: green),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        final bar = find.byType(StyledSegmentedButton<int>);
        List<double> widths() => [
          for (final text in ['All', 'Waiting', 'Today'])
            tester
                .getSize(
                  find
                      .ancestor(
                        of: find.text(text),
                        matching: find.byType(Part),
                      )
                      .first,
                )
                .width,
        ];
        // There is enough for all: 7 letters of 28 pixels, and 28 around them.
        await show(6 + 3 * 230);
        expect(widths(), [230, 230, 230]);
        // Only the long word needs more than a third.
        await show(6 + 224 + 2 * 180);
        expect(widths(), [180, 224, 180]);
        // Two of them do.
        await show(6 + 224 + 168 + 120);
        expect(widths(), [120, 224, 168]);
        final box = tester.getRect(bar);
        final first = indicator(tester, bar, green);
        expect(first.width, 120);
        await tester.tap(find.text('Waiting'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(
          indicator(tester, bar, green).width,
          allOf(greaterThan(120), lessThan(224)),
        );
        await tester.pumpAndSettle();
        final second = indicator(tester, bar, green);
        expect(second.width, 224);
        expect(second.center, tester.getCenter(find.text('Waiting')));
        expect(second.height, first.height);
        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();
        final last = indicator(tester, bar, green);
        final isRight = direction == TextDirection.rtl;
        expect(isRight ? last.left - box.left : box.right - last.right, 3);
        // Then each of them gets a line, even if a word is too long for that.
        await show(200);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(bar).width, 200);
        expect(widths(), [194, 194, 194]);
      }
    });

    testWidgets('shares what there is if its texts need more', (tester) async {
      await tester.pumpWidget(
        Center(
          child: SizedBox(width: 306, child: view(first: 'month')),
        ),
      );
      await tester.pumpAndSettle();
      final box = tester.getRect(bar), last = indicator(tester, bar, green);
      expect(box.width, 306);
      // The bar has 3 pixels around its segments.
      expect(last.width, 100);
      expect(last.right, box.right - 3);
      for (final text in ['Day', 'Week', 'A whole month']) {
        expect(tester.getSize(find.text(text)).width, lessThanOrEqualTo(100));
      }
    });

    testWidgets('fills the size that it gets', (tester) async {
      const size = Size(606, 306);
      for (final (axis, segment) in const [
        (Axis.horizontal, Size(200, 300)),
        (Axis.vertical, Size(600, 100)),
      ]) {
        await tester.pumpWidget(view(first: 'month', axis: axis, size: size));
        await tester.pumpAndSettle();
        final box = tester.getRect(bar), last = indicator(tester, bar, green);
        expect(box.size, size);
        expect(last.size, segment);
        expect(last.bottomRight, box.bottomRight - const Offset(3, 3));
      }
    });

    testWidgets('can turn from a row into a column', (tester) async {
      await tester.pumpWidget(view(first: 'week'));
      await tester.pumpWidget(view(axis: Axis.vertical));
      await tester.pumpAndSettle();
      final [day, week] = [
        for (final text in ['Day', 'Week']) tester.getCenter(find.text(text)),
      ];
      expect(day.dx, week.dx);
      expect(day.dy, lessThan(week.dy));
      expect(indicator(tester, bar, green).contains(week), isTrue);
    });

    testWidgets('says how wide it has to be for the longest text', (
      tester,
    ) async {
      // A letter is as wide as it is high here.
      const text = 13 * 14.0, around = 2 * 14.0, box = 2 * 3.0;
      for (final (axis, count, letters) in [
        // The longest word of each one, or of all of them.
        (
          Axis.horizontal,
          3,
          'Day'
              'Week'
              'whole',
        ),
        (Axis.vertical, 1, 'whole'),
      ]) {
        await tester.pumpWidget(view(axis: axis));
        final size = tester.renderObject<RenderBox>(bar);
        expect(
          size.getMinIntrinsicWidth(double.infinity),
          letters.length * 14 + count * around + box,
        );
        expect(
          size.getMaxIntrinsicWidth(double.infinity),
          count * (text + around) + box,
        );
      }
    });

    for (final direction in TextDirection.values) {
      testWidgets('works with the keyboard, ${direction.name}', (tester) async {
        await tester.pumpWidget(view(direction: direction));
        await tester.pumpAndSettle();
        await tester.pressKey(LogicalKeyboardKey.tab);
        final (next, previous) = direction == TextDirection.ltr
            ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
            : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
        await tester.pressKey(next);
        expect(tester.kept<String?>(), 'week');
        await tester.pressKey(previous);
        expect(tester.kept<String?>(), 'day');
      });
    }

    testWidgets('can start without a choice', (tester) async {
      await tester.pumpWidget(view(first: null));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week'));
      await tester.pump();
      // It appears where it belongs, and doesn't come from the side.
      final box = indicator(tester, bar, green);
      expect(box.contains(tester.getCenter(find.text('Week'))), isTrue);
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'week');
    });

    testWidgets('leaves out disabled options', (tester) async {
      await tester.pumpWidget(view(isOptionEnabled: (o) => o != 'week'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'day');
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(tester.kept<String?>(), 'month');
    });

    testWidgets('is disabled without a callback', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const StyledSegmentedButton<String>(
            options: {'day': Text('Day'), 'week': Text('Week')},
            value: 'day',
            onChanged: null,
          ),
        ),
      );
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(
        tester.heard('Week'),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      // All of it is paler, but the segments aren't once more.
      final looks = tester.looksIn(bar);
      expect(looks.where((look) => look.opacity == 0.4), hasLength(1));
      semantics.dispose();
    });

    testWidgets('can be vertical', (tester) async {
      await tester.pumpWidget(view(axis: Axis.vertical));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text('Day')).dx,
        tester.getCenter(find.text('A whole month')).dx,
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(tester.kept<String?>(), 'week');
    });

    for (final value in ['A', null]) {
      testWidgets('keeps its box inside if there are fewer options and '
          '$value is chosen', (tester) async {
        Widget view(List<String> names, String? value) => app(
          SizedBox(
            width: 300,
            child: StyledSegmentedButton<String>(
              options: {for (final name in names) name: Text(name)},
              value: value,
              onChanged: (_) {},
              indicatorStyle: const Style(color: green),
            ),
          ),
        );
        await tester.pumpWidget(view(['A', 'B', 'C', 'D'], 'D'));
        await tester.pumpAndSettle();
        await tester.pumpWidget(view(['A', 'B'], value));
        final all = tester.getRect(bar);
        for (var time = 0; time < 300; time += 20) {
          final box = indicator(tester, bar, green);
          expect(all.expandToInclude(box), all, reason: 'after $time ms');
          await tester.pump(const Duration(milliseconds: 20));
        }
      });
    }

    testWidgets('has an outline if somebody wants strong contrasts', (
      tester,
    ) async {
      BorderSide? line() => tester
          .widgetList<StyledContainer>(find.byType(StyledContainer))
          .singleWhere((box) => box.style.color == green)
          .style
          .side;
      await tester.pumpWidget(view());
      expect(line() ?? BorderSide.none, BorderSide.none);
      tester.wantContrast();
      await tester.pumpAndSettle();
      expect(line()!.width, 1.5);
      expect(contrast(line()!.color, green), greaterThan(3));
    });

    testWidgets('can have several chosen options', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Keeper(
            const {'b'},
            builder: (values, onChanged) => StyledToggleGroup(
              options: const {'b': Text('Bold'), 'i': Text('Italic')},
              values: values,
              onChanged: onChanged,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Italic'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<String>>(), {'b', 'i'});
      await tester.tap(find.text('Bold'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<String>>(), {'i'});
      expect(
        tester.heard('Italic'),
        isSemantics(hasSelectedState: true, isSelected: true),
      );
      semantics.dispose();
    });
  });

  group('StyledTabBar', () {
    Widget music({
      int count = 3,
      bool isScrollable = false,
      TextDirection direction = TextDirection.ltr,
      ValueChanged<int>? onChanged,
    }) => app(
      direction: direction,
      SizedBox(
        width: 300,
        child: Keeper(
          0,
          builder: (value, set) => StyledTabBar(
            tabs: [
              for (var i = 0; i < count; i++)
                StyledTab(label: 'Tab $i', enabled: i != 1),
            ],
            selectedIndex: value,
            onChanged: onChanged ?? set,
            isScrollable: isScrollable,
            indicatorStyle: const Style(color: green),
          ),
        ),
      ),
    );
    final bar = find.byType(StyledTabBar);

    testWidgets('has a line that moves to the chosen tab', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(music());
      await tester.pumpAndSettle();
      expect(indicator(tester, bar, green).width, 100);
      await tester.tap(find.text('Tab 2'));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 2);
      expect(
        indicator(tester, bar, green).center.dx,
        closeTo(tester.getCenter(find.text('Tab 2')).dx, 0.5),
      );
      expect(
        tester.heard(RegExp('^Tab 2')),
        isSemantics(hasSelectedState: true, isSelected: true),
      );
      await tester.tap(find.text('Tab 1'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 2);
      semantics.dispose();
    });

    testWidgets('works with the keyboard', (tester) async {
      await tester.pumpWidget(music());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(tester.kept<int>(), 2);
    });

    testWidgets('scrolls to the chosen tab', (tester) async {
      await tester.pumpWidget(music(count: 20, isScrollable: true));
      await tester.pumpAndSettle();
      final all = tester.getRect(bar);
      expect(all.contains(tester.getCenter(find.text('Tab 15'))), isFalse);
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(15);
      await tester.pumpAndSettle();
      expect(all.contains(tester.getCenter(find.text('Tab 15'))), isTrue);
    });

    testWidgets('goes back if nobody has changed the index', (tester) async {
      final asked = <int>[];
      await tester.pumpWidget(music(onChanged: asked.add));
      await tester.pumpAndSettle();
      final first = indicator(tester, bar, green);
      await tester.tap(find.text('Tab 2'));
      await tester.pumpAndSettle();
      expect(asked, [2]);
      expect(indicator(tester, bar, green), first);
    });

    testWidgets(
      'says which index is wrong',
      // Flutter leaves behind what could not be built.
      experimentalLeakTesting: LeakTesting.settings.withIgnoredAll(),
      (tester) async {
        final messages = <String>[];
        for (final (count, index) in [(2, 2), (2, -1), (1, 5)]) {
          await tester.pumpWidget(
            app(
              key: UniqueKey(),
              StyledTabBar(
                tabs: [
                  for (var i = 0; i < count; i++) StyledTab(label: 'Tab $i'),
                ],
                selectedIndex: index,
                onChanged: (_) {},
              ),
            ),
          );
          messages.add(
            (tester.takeException() as AssertionError).message! as String,
          );
        }
        expect(messages, [
          'There is no tab with the index 2. The first one has the index 0, and '
              'the last one 1.',
          'There is no tab with the index -1. The first one has the index 0, and '
              'the last one 1.',
          'There is no tab with the index 5. The first one has the index 0, and '
              'the last one 0.',
        ]);
      },
    );

    testWidgets('can have something after a label', (tester) async {
      final semantics = tester.ensureSemantics();
      const badge = Key('badge');
      await tester.pumpWidget(
        StyledApp(
          home: Center(
            child: StyledTabBar(
              selectedIndex: 0,
              onChanged: (_) {},
              tabs: const [
                StyledTab(label: 'Details'),
                StyledTab(
                  label: 'Comments',
                  semanticLabel: 'Comments, 2 unread',
                  badge: SizedBox.square(key: badge, dimension: 12),
                ),
              ],
            ),
          ),
        ),
      );
      final label = tester.getRect(find.text('Comments'));
      final after = tester.getRect(find.byKey(badge));
      expect(after.left - label.right, 8);
      expect(after.center.dy, label.center.dy);
      final names = [
        for (final node in find.semantics.byLabel(RegExp('Tab')).evaluate())
          node.label.split('\n').first,
      ];
      expect(names, ['Details', 'Comments, 2 unread']);
      semantics.dispose();
    });

    testWidgets('get and lose that smoothly', (tester) async {
      Widget view(Widget? badge) => filmed(
        app(
          fontFamily: 'Roboto',
          StyledTabBar(
            selectedIndex: 0,
            onChanged: (_) {},
            tabs: [
              const StyledTab(label: 'Details'),
              StyledTab(label: 'Comments', badge: badge),
            ],
          ),
        ),
      );
      tester.resize(const Size(420, 200));
      await tester.pumpWidget(view(null));
      final label = find.text('Comments');
      final alone = tester.getRect(label);
      for (final badge in [const StyledBadge(count: 2), null]) {
        final left = [tester.getRect(label).left];
        final change = await film(
          tester,
          () => tester.pumpWidget(view(badge)),
          onFrame: (_) => left.add(tester.getRect(label).left),
        );
        expectSmooth(change, '$badge');
        final way = (left.last - left.first).abs();
        expect(way, greaterThan(10));
        for (var i = 1; i < left.length; i++) {
          expect((left[i] - left[i - 1]).abs(), lessThan(way * 0.3));
        }
        await tester.pumpAndSettle();
      }
      expect(tester.getRect(label), alone);
      expect(find.byType(StyledBadge), findsNothing);
    });

    testWidgets('can get other tabs', (tester) async {
      await tester.pumpWidget(music());
      await tester.pumpWidget(music(count: 5));
      await tester.pumpAndSettle();
      expect(indicator(tester, bar, green).width, 60);
      await tester.tap(find.text('Tab 4'));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 4);
    });
  });

  group('StyledNavigationBar', () {
    const destinations = [
      StyledDestination(label: 'Home', icon: Icon(IconData(0x2302))),
      StyledDestination(label: 'Search', icon: Icon(IconData(0x2315))),
    ];
    Widget home({Axis direction = Axis.horizontal, Style? style}) => app(
      isCentered: false,
      Keeper(
        0,
        builder: (value, onChanged) => Align(
          alignment: direction == Axis.horizontal
              ? Alignment.bottomCenter
              : Alignment.centerLeft,
          child: direction == Axis.horizontal
              ? StyledNavigationBar(
                  destinations: destinations,
                  selectedIndex: value,
                  onDestinationSelected: onChanged,
                  style: style,
                )
              : StyledNavigationRail(
                  destinations: destinations,
                  selectedIndex: value,
                  onDestinationSelected: onChanged,
                  style: style,
                ),
        ),
      ),
    );
    final bar = find.byType(StyledNavigationBar);
    final rail = find.byType(StyledNavigationRail);

    testWidgets('has labels that fit, with any size of the letters', (
      tester,
    ) async {
      for (final scale in [1.0, 2.0, 3.0]) {
        await tester.pumpWidget(
          app(
            textScale: scale,
            isCentered: false,
            Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 400,
                child: StyledNavigationBar(
                  destinations: const [
                    StyledDestination(
                      label: 'Home',
                      icon: Icon(IconData(0x2302)),
                    ),
                    StyledDestination(
                      label: 'Search',
                      icon: Icon(IconData(0x2315)),
                    ),
                    StyledDestination(
                      label: 'You',
                      icon: Icon(IconData(0x2315)),
                    ),
                  ],
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final text = tester.renderObject<RenderParagraph>(find.text('Search'));
        expect(text.didExceedMaxLines, isFalse, reason: 'at $scale');
        expect(text.size.height, closeTo(12 * min(scale, 1.3), 1));
      }
    });

    testWidgets('has space for longer labels on a small phone', (tester) async {
      tester.resize(const Size(328, 600));
      await tester.pumpWidget(
        app(
          isCentered: false,
          Align(
            alignment: Alignment.bottomCenter,
            child: StyledNavigationBar(
              destinations: const [
                StyledDestination(
                  label: 'Browse',
                  icon: Icon(IconData(0x2302)),
                ),
                StyledDestination(
                  label: 'Search',
                  icon: Icon(IconData(0x2315)),
                ),
                StyledDestination(
                  label: 'Videos',
                  icon: Icon(IconData(0x2315)),
                ),
                StyledDestination(
                  label: 'People',
                  icon: Icon(IconData(0x2315)),
                ),
              ],
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Each label has 72 pixels, and each item 79.
      for (final label in ['Browse', 'Search', 'Videos', 'People']) {
        final text = tester.renderObject<RenderParagraph>(find.text(label));
        expect(text.didExceedMaxLines, isFalse, reason: label);
        expect(text.size.width, 72);
      }
    });

    testWidgets('can say more than its labels', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        StyledApp(
          home: StyledNavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: const [
              StyledDestination(icon: SizedBox.square(), label: 'Home'),
              StyledDestination(
                icon: SizedBox.square(),
                label: 'Mail',
                semanticLabel: 'Mail, 3 new messages',
              ),
            ],
          ),
        ),
      );
      expect(find.text('Mail'), findsOneWidget);
      final names = [
        for (final node in find.semantics.byLabel(RegExp('Tab')).evaluate())
          node.label.split('\n').first,
      ];
      expect(names, ['Home', 'Mail, 3 new messages']);
      semantics.dispose();
    });

    testWidgets('changes the page', (tester) async {
      await tester.pumpWidget(home());
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 1);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 0);
    });

    testWidgets('has its color behind the edge of the screen', (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 102, left: 60);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(home());
      await tester.pumpAndSettle();
      // 102 real pixels are 34 on a screen that has three for each.
      expect(tester.getRect(bar).bottom, 600);
      expect(tester.getRect(find.text('Search')).bottom, lessThan(600 - 34));
    });

    testWidgets('floats above the edge if it has a margin', (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 102);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        home(
          style: const Style(color: green, margin: EdgeInsets.all(12)),
        ),
      );
      await tester.pumpAndSettle();
      final box = find.descendant(
        of: bar,
        matching: find.byWidgetPredicate(
          (w) => w is StyledContainer && w.style.color == green,
        ),
      );
      expect(tester.getRect(box).bottom, 600 - 34 - 12);
    });

    testWidgets('can be a rail at the side', (tester) async {
      await tester.pumpWidget(home(direction: Axis.vertical));
      await tester.pumpAndSettle();
      // The six letters of "Search" have 12 pixels each, and there are twice
      // 6 pixels beside them in the item, and in the rail.
      expect(tester.getSize(rail), const Size(72 + 12 + 12, 600));
      expect(tester.getTopLeft(find.text('Home')).dy, lessThan(60));
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 1);
    });

    testWidgets('can turn into a rail when the window gets wider', (
      tester,
    ) async {
      await tester.pumpWidget(home());
      await tester.pumpAndSettle();
      Offset place(String text) => tester.getCenter(find.text(text));
      expect(place('Search').dx, greaterThan(place('Home').dx + 50));
      expect(place('Search').dy, place('Home').dy);
      await tester.pumpWidget(home(direction: Axis.vertical));
      await tester.pumpAndSettle();
      expect(place('Search').dy, greaterThan(place('Home').dy + 30));
      expect(tester.getSize(rail).height, 600);
      await tester.pumpWidget(home());
      await tester.pumpAndSettle();
      expect(place('Search').dy, place('Home').dy);
    });

    testWidgets('has items as wide as a wide rail, in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(
        home(
          direction: Axis.vertical,
          style: const Style(
            width: 200,
            padding: EdgeInsets.zero,
            childAlignment: Alignment.center,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(rail), const Size(200, 600));
      final home_ = tester.getRect(find.text('Home'));
      final search = tester.getRect(find.text('Search'));
      expect(home_.center.dx, closeTo(99.5, 0.6));
      expect((home_.top + search.bottom) / 2, closeTo(300, 20));
      // Also beside a text, an item can be tapped.
      await tester.tapAt(Offset(190, search.center.dy));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 1);
    });

    testWidgets('scrolls in a low window', (tester) async {
      tester.resize(const Size(800, 80));
      await tester.pumpWidget(home(direction: Axis.vertical));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('Search')).top, greaterThan(80));
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(1);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Search')).bottom, lessThan(80));
    });
  });

  group('Somebody taps quickly:', () {
    const names = ['One', 'Two', 'Three', 'Four'];
    final bars = <String, Widget Function(int, ValueChanged<int>)>{
      'StyledTabBar': (index, onChanged) => StyledTabBar(
        tabs: [for (final name in names) StyledTab(label: name)],
        selectedIndex: index,
        onChanged: onChanged,
      ),
      'StyledNavigationBar': (index, onChanged) => StyledNavigationBar(
        destinations: [
          for (final name in names)
            StyledDestination(label: name, icon: const Text('•')),
        ],
        selectedIndex: index,
        onDestinationSelected: onChanged,
      ),
      'StyledSegmentedButton': (index, onChanged) => StyledSegmentedButton<int>(
        options: {for (final (i, name) in names.indexed) i: Text(name)},
        value: index,
        onChanged: onChanged,
      ),
    };
    for (final MapEntry(key: name, value: bar) in bars.entries) {
      testWidgets('$name says each choice once', (tester) async {
        final choices = <int>[];
        await tester.pumpWidget(
          app(
            Keeper(
              0,
              builder: (index, set) => bar(index, (index) {
                choices.add(index);
                set(index);
              }),
            ),
          ),
        );
        // While something still moves there.
        await tester.tap(find.text('Two'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(find.text('Three'));
        await tester.pumpAndSettle();
        expect(choices, [1, 2]);
        await tester.tap(find.text('Three'));
        await tester.pumpAndSettle();
        // A page can scroll back to its top then.
        final isPage = name != 'StyledSegmentedButton';
        expect(choices, [1, 2, if (isPage) 2]);
      });

      // A choice that is made already is none.
      if (name == 'StyledSegmentedButton') continue;
      testWidgets('$name goes to the last one, together with its pages', (
        tester,
      ) async {
        final pages = PageController();
        addTearDown(pages.dispose);
        await tester.pumpWidget(
          app(
            isCentered: false,
            Keeper(
              0,
              builder: (index, set) => Column(
                children: [
                  bar(index, (index) {
                    set(index);
                    pages
                        .animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.linear,
                        )
                        .ignore();
                  }),
                  Expanded(
                    child: PageView(
                      controller: pages,
                      onPageChanged: set,
                      children: [for (final name in names) Text('Page $name')],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.text('Four'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 50));
        // A page is passing by, so it is the chosen one for a moment.
        final passing = tester.kept<int>();
        expect(passing, inExclusiveRange(0, 3));
        await tester.tap(find.text(names[passing]));
        await tester.pumpAndSettle();
        expect(pages.page, passing);
        expect(tester.kept<int>(), passing);
      });
    }
  });

  testWidgets('The line below a tab can be seen on any bar', (tester) async {
    for (final direction in Axis.values) {
      for (final (accent, bar) in [
        (blue, null),
        (yellow, null),
        (blue, blue),
        (blue, ink),
        (yellow, ink),
      ]) {
        await tester.pumpWidget(
          app(
            theme: StyledThemeData(accentColor: accent),
            SizedBox(
              width: 300,
              child: StyledTabBar(
                key: ValueKey((direction, accent, bar)),
                direction: direction,
                selectedIndex: 0,
                onChanged: (_) {},
                style: Style(color: bar),
                tabs: const [
                  StyledTab(label: 'One'),
                  StyledTab(label: 'Two'),
                ],
              ),
            ),
          ),
        );
        final line = tester
            .widgetList<StyledContainer>(
              find.descendant(
                of: find.byType(StyledTabBar),
                matching: find.byType(StyledContainer),
              ),
            )
            .map((box) => box.style)
            .singleWhere((style) => style.width == 2.5 || style.height == 2.5);
        final behind = bar ?? paper;
        expect(contrast(line.color!, behind), greaterThanOrEqualTo(3));
        if (contrast(accent, behind) >= 3) expect(line.color, accent);
      }
    }
  });
}
