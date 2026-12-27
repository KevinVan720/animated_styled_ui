import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

void main() {
  final timeline = find.byType(StyledTimeline);

  Widget page(
    List<StyledTimelineEntry> entries, {
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    Style? markStyle,
    Style? lineStyle,
    Style? timeStyle,
  }) => app(
    direction: direction,
    textScale: textScale,
    SizedBox(
      width: 300,
      child: StyledTimeline(
        entries: entries,
        markStyle: markStyle,
        lineStyle: lineStyle,
        timeStyle: timeStyle,
      ),
    ),
  );

  /// All boxes with this color.
  List<Rect> boxes(WidgetTester tester, Color color) => [
    for (final box
        in find
            .descendant(
              of: timeline,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is StyledContainer && widget.style.color == color,
              ),
            )
            .evaluate())
      tester.getRect(find.byWidget(box.widget)),
  ];

  const marks = Style(color: blue), lines = Style(color: green);

  testWidgets('A mark is beside each title, with a line to the next one', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final textScale in [1.0, 2.0]) {
        for (final icon in [null, const Icon(homeIcon)]) {
          await tester.pumpWidget(
            page(
              direction: direction,
              textScale: textScale,
              markStyle: marks,
              lineStyle: lines,
              [
                const StyledTimelineEntry(title: Text('A'), timeText: '1'),
                StyledTimelineEntry(
                  title: const Text('B'),
                  icon: icon,
                  child: const Text('More about it'),
                ),
                const StyledTimelineEntry(title: Text('C')),
              ],
            ),
          );
          await tester.pumpAndSettle();
          final all = tester.getRect(timeline);
          final places = boxes(tester, blue), between = boxes(tester, green);
          final titles = [
            for (final title in ['A', 'B', 'C'])
              tester.getRect(find.text(title)),
          ];
          final isRight = direction == TextDirection.rtl;
          double start(Rect rect) =>
              isRight ? all.right - rect.right : rect.left - all.left;
          expect(places, hasLength(3));
          for (final (index, place) in places.indexed) {
            expect(
              place.size,
              Size.square(index == 1 && icon != null ? 28 : 10),
            );
            expect(place.center.dx, places.first.center.dx);
            // In the middle of the first letters.
            expect(
              place.center.dy,
              moreOrLessEquals(titles[index].center.dy, epsilon: 2 * textScale),
            );
            expect(start(titles[index]), start(titles.first));
            expect(start(titles[index]), greaterThan(start(place)));
          }
          expect(start(titles.first), icon == null ? 10 + 12 : 28 + 12);
          for (final index in [0, 1]) {
            final line = between[index];
            expect(line.width, 2);
            expect(line.center.dx, places.first.center.dx);
            expect(line.top - places[index].bottom, 4);
            expect(places[index + 1].top - line.bottom, 4);
          }
          // There is nothing below the last one.
          expect(tester.getRect(find.text('C')).bottom, all.bottom);
        }
      }
    }
  });

  testWidgets('A screen reader reads one entry after the other', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        page(direction: direction, [
          const StyledTimelineEntry(title: Text('Packed'), timeText: '10:00'),
          StyledTimelineEntry(
            title: const Text('Sent'),
            timeText: '14:20',
            icon: const Icon(homeIcon, semanticLabel: 'an icon'),
            child: StyledButton.plain(
              onPressed: () {},
              child: const Text('Follow it'),
            ),
          ),
        ]),
      );
      final read = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ];
      expect(read.take(2), ['Packed\n10:00', 'Sent\n14:20']);
      expect(tester.heard('Follow it'), isSemantics(isButton: true));
      expect(find.semantics.byLabel(RegExp('icon')), findsNothing);
    }
    semantics.dispose();
  });

  testWidgets('An entry can get an icon and another time', (tester) async {
    tester.resize(const Size(420, 420));
    Widget show({required bool isDone}) => filmed(
      app(
        fontFamily: 'Roboto',
        isCentered: false,
        StyledTimeline(
          entries: [
            StyledTimelineEntry(
              title: const Text('Packed'),
              timeText: isDone ? 'At 10:00' : 'Soon',
              tone: isDone ? StyledTone.success : StyledTone.neutral,
              icon: isDone ? const StyledGlyph(RawGlyph.check) : null,
            ),
            const StyledTimelineEntry(title: Text('Sent')),
          ],
        ),
      ),
    );
    final icon = find.byType(StyledGlyph);
    await tester.pumpWidget(show(isDone: false));
    for (final isDone in [true, false]) {
      final change = await film(
        tester,
        () => tester.pumpWidget(show(isDone: isDone)),
        onFrame: (frame) => expect(icon, frame < 3 ? findsOne : anything),
      );
      expectSmooth(change, 'done: $isDone');
      await tester.pumpAndSettle();
      expect(icon, isDone ? findsOne : findsNothing);
      expect(find.text(isDone ? 'Soon' : 'At 10:00'), findsNothing);
    }
  });

  testWidgets('An entry can come and go', (tester) async {
    tester.resize(const Size(420, 420));
    StyledTimelineEntry entry(String name) => StyledTimelineEntry(
      key: ValueKey(name),
      title: Text(name),
      timeText: 'At noon',
    );
    Widget show(List<String> names) => filmed(
      app(
        fontFamily: 'Roboto',
        isCentered: false,
        Column(
          children: [
            StyledTimeline(entries: [for (final name in names) entry(name)]),
            const Text('below'),
          ],
        ),
      ),
    );
    double place() => tester.getTopLeft(find.text('below')).dy;
    const all = ['One', 'Two', 'Three'];
    for (final names in [
      ['One', 'Two'],
      ['Two', 'Three'],
      ['One', 'Three'],
    ]) {
      await tester.pumpWidget(show(names));
      await tester.pumpAndSettle();
      final short = place();
      for (final (before, after) in [(names, all), (all, names)]) {
        final start = place();
        final places = [start];
        final change = await film(
          tester,
          () => tester.pumpWidget(show(after)),
          onFrame: (_) => places.add(place()),
        );
        expectSmooth(change, '$before to $after');
        final end = places.last;
        expect(end - start, before == names ? greaterThan(20) : lessThan(-20));
        for (var i = 1; i < places.length; i++) {
          final step = (places[i] - places[i - 1]) / (end - start);
          expect(step, inInclusiveRange(0, 0.4), reason: '$places');
        }
        await tester.pumpAndSettle();
      }
      expect(place(), short);
    }
  });

  testWidgets('A mark has the color of its tone', (tester) async {
    Set<Color?> colors() => {
      for (final look in tester.looksIn(timeline))
        if (look.width == look.height) look.color,
    };
    final seen = <Color?>{}, icons = <Color>{};
    for (final tone in StyledTone.values) {
      await tester.pumpWidget(
        page([StyledTimelineEntry(title: const Text('A'), tone: tone)]),
      );
      await tester.pumpAndSettle();
      seen.addAll(colors());
      // An icon can be seen well in it.
      await tester.pumpWidget(
        page([
          StyledTimelineEntry(
            title: const Text('A'),
            icon: const Icon(homeIcon),
            tone: tone,
          ),
        ]),
      );
      await tester.pumpAndSettle();
      final icon = IconTheme.of(tester.element(find.byType(Icon))).color!;
      final mark = Color.alphaBlend(colors().single!, paper);
      expect(contrast(icon, mark), greaterThan(4.5), reason: '$tone');
      icons.add(icon);
    }
    expect(seen, hasLength(StyledTone.values.length));
    // The accent of this page is the color of its texts.
    expect(icons, hasLength(StyledTone.values.length - 1));
  });

  testWidgets('Every part has a style', (tester) async {
    await tester.pumpWidget(
      page(
        markStyle: const Style(width: 14, height: 14, color: blue),
        lineStyle: const Style(width: 4, color: green),
        timeStyle: const Style(textStyle: TextStyle(color: blue)),
        const [
          StyledTimelineEntry(title: Text('A'), timeText: '10:00'),
          StyledTimelineEntry(
            title: Text('B'),
            markStyle: Style(color: red),
          ),
        ],
      ),
    );
    expect(boxes(tester, blue).single.size, const Size(14, 14));
    // It still has the size that all of them have.
    expect(boxes(tester, red).single.size, const Size(14, 14));
    expect(boxes(tester, green).first.width, 4);
    expect(tester.textStyleOf('10:00').color, blue);
    expect(tester.textStyleOf('10:00').fontSize, 12.5);
  });
}
