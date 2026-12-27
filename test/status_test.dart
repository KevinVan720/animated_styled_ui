import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

void main() {
  final empty = find.byType(StyledEmptyState);
  final status = find.byType(StyledStatusView);

  Widget books(List<String> log, {bool hasMore = true}) => StyledEmptyState(
    icon: hasMore ? const Icon(homeIcon) : null,
    title: 'No books yet',
    message: hasMore ? 'Those that you save appear here.' : null,
    actions: [
      if (hasMore) ...[
        StyledButton(onPressed: () => log.add('add'), child: const Text('Add')),
        StyledButton.secondary(
          onPressed: () => log.add('search'),
          child: const Text('Search'),
        ),
      ],
    ],
  );

  group('A StyledEmptyState', () {
    testWidgets('is in the middle of its space', (tester) async {
      await tester.pumpWidget(app(isCentered: false, books([])));
      final middle = tester.getCenter(empty);
      final places = [
        tester.getRect(find.byType(Icon)),
        tester.getRect(find.text('No books yet')),
        tester.getRect(find.text('Those that you save appear here.')),
        tester.getRect(find.byType(StyledButton).first),
      ];
      for (final [above, below] in [
        for (var i = 1; i < places.length; i++) [places[i - 1], places[i]],
      ]) {
        expect(above.bottom, lessThanOrEqualTo(below.top));
      }
      for (final place in places.take(3)) {
        expect(place.center.dx, moreOrLessEquals(middle.dx, epsilon: 1));
      }
      final all = places.reduce((a, b) => a.expandToInclude(b));
      expect(all.center.dy, moreOrLessEquals(middle.dy, epsilon: 1));
    });

    testWidgets('has buttons in the reading direction', (tester) async {
      for (final direction in TextDirection.values) {
        final log = <String>[];
        await tester.pumpWidget(app(direction: direction, books(log)));
        final add = tester.getCenter(find.text('Add')).dx;
        final search = tester.getCenter(find.text('Search')).dx;
        expect(add < search, direction == TextDirection.ltr);
        await tester.tap(find.text('Add'));
        await tester.pumpAndSettle();
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.enter);
        expect(log, ['add', 'search']);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('is read in order, with its title as a heading', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(books([])));
      expect(tester.semantics.simulatedAccessibilityTraversal().take(2), [
        isSemantics(label: 'No books yet', isHeader: true, isLiveRegion: false),
        isSemantics(label: 'Those that you save appear here.', isHeader: false),
      ]);
      expect(tester.heard('Add'), isSemantics(isButton: true));
      semantics.dispose();
    });

    testWidgets('has parts that come and go', (tester) async {
      Widget page({required bool hasMore}) =>
          app(books([], hasMore: hasMore), isCentered: false);
      double top() => tester.getTopLeft(find.text('No books yet')).dy;
      await tester.pumpWidget(page(hasMore: false));
      final start = top();
      await tester.pumpWidget(page(hasMore: true));
      await tester.pump();
      expect(top(), start);
      await tester.pumpAndSettle();
      final end = top();
      expect(end, isNot(start));
      expect(find.byType(StyledButton), findsNWidgets(2));
      await tester.pumpWidget(page(hasMore: false));
      await tester.pump();
      expect(top(), end);
      await tester.pumpAndSettle();
      expect(top(), start);
      expect(find.byType(StyledButton), findsNothing);
    });

    testWidgets('turns into another one', (tester) async {
      tester.resize(const Size(420, 420));
      Widget page({required bool isSearching}) => filmed(
        app(
          fontFamily: 'Roboto',
          isCentered: false,
          StyledEmptyState(
            icon: StyledGlyph(isSearching ? RawGlyph.search : RawGlyph.more),
            title: isSearching ? 'Nothing found' : 'No books yet',
            message: isSearching
                ? 'Are you sure that this is the right name? You can also '
                      'look for the person who has written it.'
                : 'Those that you save appear here.',
          ),
        ),
      );
      await tester.pumpWidget(page(isSearching: false));
      for (final isSearching in [true, false]) {
        final change = await film(
          tester,
          () => tester.pumpWidget(page(isSearching: isSearching)),
          onFrame: (frame) {
            // Both can be seen at first.
            if (frame > 3) return;
            for (final text in ['Nothing found', 'No books yet']) {
              expect(find.text(text), findsOne);
            }
            expect(find.byType(StyledGlyph), findsNWidgets(2));
          },
        );
        expectSmooth(change, 'searching: $isSearching');
        await tester.pumpAndSettle();
        expect(
          find.text(isSearching ? 'No books yet' : 'Nothing found'),
          findsNothing,
        );
        expect(find.byType(StyledGlyph), findsOne);
      }
    });

    testWidgets('scrolls if there is too little space', (tester) async {
      final log = <String>[];
      Widget page(double height) => app(
        isCentered: false,
        textScale: 2,
        Column(
          children: [
            Expanded(child: books(log)),
            SizedBox(height: height),
          ],
        ),
      );
      tester.resize(const Size(360, 640));
      await tester.pumpWidget(page(0));
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      expect(position.maxScrollExtent, 0);
      // A keyboard opens.
      await tester.pumpWidget(page(400));
      await tester.pumpAndSettle();
      expect(position.maxScrollExtent, greaterThan(0));
      await tester.ensureVisible(find.text('Search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      expect(log, ['search']);
      // There is the same space below the buttons as above the icon.
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(
        tester.getRect(empty).bottom -
            tester.getRect(find.byType(StyledButton).last).bottom,
        24,
      );
      await tester.pumpWidget(page(0));
      await tester.pumpAndSettle();
      expect(position.pixels, 0);
    });

    testWidgets('can be somewhere else, and wider', (tester) async {
      await tester.pumpWidget(
        app(
          isCentered: false,
          const StyledEmptyState(
            title: 'No books yet',
            style: Style(
              color: blue,
              width: 300,
              padding: EdgeInsets.all(10),
              selfAlignment: Alignment.topCenter,
            ),
            titleStyle: Style(textStyle: TextStyle(fontSize: 30)),
          ),
        ),
      );
      final title = find.text('No books yet');
      expect(tester.getTopLeft(title).dy, 10);
      expect(tester.textStyleOf('No books yet').fontSize, 30);
      expect(
        contrast(tester.textStyleOf('No books yet').color!, blue),
        greaterThan(4.5),
      );
      expect(tester.lookIn(empty).width, 300);
    });
  });

  group('A StyledStatusView', () {
    testWidgets('has a button to try again', (tester) async {
      var tries = 0;
      Widget page({required bool canRetry}) => app(
        StyledStatusView.error(
          title: 'No photos',
          message: 'Are you online?',
          onRetry: canRetry ? () => tries++ : null,
          actions: [
            StyledButton.secondary(
              onPressed: () {},
              child: const Text('Go back'),
            ),
          ],
        ),
      );
      await tester.pumpWidget(page(canRetry: true));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tries, 2);
      expect(
        tester.getCenter(find.text('Try again')).dx,
        lessThan(tester.getCenter(find.text('Go back')).dx),
      );
      await tester.pumpWidget(page(canRetry: false));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Go back'), findsOne);
    });

    testWidgets('tells a screen reader what has happened', (tester) async {
      final semantics = tester.ensureSemantics();
      Future<void> show(StyledStatusView view) async {
        await tester.pumpWidget(app(view));
        await tester.pump(const Duration(seconds: 1));
      }

      List<Matcher> texts(String label, {bool isHeader = true}) => [
        isSemantics(label: label, isLiveRegion: true, isHeader: isHeader),
      ];
      await show(const StyledStatusView.loading());
      expect(
        tester.semantics.simulatedAccessibilityTraversal(),
        texts('Loading', isHeader: false),
      );
      await show(const StyledStatusView.loading(title: 'Looking for photos'));
      expect(
        tester.semantics.simulatedAccessibilityTraversal(),
        texts('Looking for photos'),
      );
      await show(
        const StyledStatusView.error(
          title: 'No photos',
          message: 'Are you online?',
        ),
      );
      expect(
        tester.semantics.simulatedAccessibilityTraversal(),
        texts('No photos\nAre you online?'),
      );
      await show(const StyledStatusView(title: 'Nothing found'));
      expect(
        tester.semantics.simulatedAccessibilityTraversal(),
        texts('Nothing found'),
      );
      await show(const StyledStatusView.content(child: Text('A photo')));
      expect(tester.semantics.simulatedAccessibilityTraversal(), [
        isSemantics(label: 'A photo', isLiveRegion: false),
      ]);
      semantics.dispose();
    });

    testWidgets('has a ring while something loads', (tester) async {
      await tester.pumpWidget(app(const StyledStatusView.loading()));
      expect(find.byType(StyledProgressRing), findsOne);
      await tester.pumpWidget(
        app(const StyledStatusView.error(title: 'No photos')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      // Both can be seen for a moment.
      expect(find.byType(StyledProgressRing), findsOne);
      expect(find.text('No photos'), findsOne);
      await tester.pumpAndSettle();
      expect(find.byType(StyledProgressRing), findsNothing);
    });

    testWidgets('moves from one to the next', (tester) async {
      StyledStatusView view(int step) => switch (step) {
        0 => const StyledStatusView.loading(),
        1 => const StyledStatusView.error(
          title: 'No photos',
          message: 'Are you online?',
        ),
        2 => const StyledStatusView.loading(title: 'One more time'),
        _ => const StyledStatusView.content(
          child: ColoredBox(
            color: blue,
            child: SizedBox(width: 200, height: 160),
          ),
        ),
      };
      tester.resize(const Size(420, 420));
      Future<void> show(int step) => tester.pumpWidget(
        filmed(
          app(
            fontFamily: 'Roboto',
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The ring would never stop to move.
                TickerMode(enabled: step.isOdd, child: view(step)),
                const Text('below'),
              ],
            ),
          ),
        ),
      );
      double place() => tester.getTopLeft(find.text('below')).dy;
      await show(1);
      await tester.pumpAndSettle();
      final start = place();
      final places = [start];
      final change = await film(
        tester,
        () => show(3),
        onFrame: (_) => places.add(place()),
      );
      expectSmooth(change, 'content');
      expect(places.last, isNot(start));
      for (var i = 1; i < places.length; i++) {
        expect(
          (places[i] - places[i - 1]).abs(),
          lessThan((places.last - start).abs() * 0.4),
          reason: '$places',
        );
      }
      await tester.pumpAndSettle();
      expect(find.text('No photos'), findsNothing);
    });

    testWidgets('has a look of its own for an error', (tester) async {
      const style = Style(
        color: green,
        error: Style(color: red),
      );
      await tester.pumpWidget(
        app(const StyledStatusView(title: 'Nothing', style: style)),
      );
      expect(tester.lookIn(status).color, green);
      await tester.pumpWidget(
        app(const StyledStatusView.error(title: 'Nothing', style: style)),
      );
      await tester.pumpAndSettle();
      expect(tester.lookIn(status).color, red);
    });

    testWidgets('can go away while somebody taps its button', (tester) async {
      var tries = 0;
      Widget page({required bool hasFailed}) => app(
        hasFailed
            ? StyledStatusView.error(title: 'No photos', onRetry: () => tries++)
            : const StyledStatusView.content(child: Text('A photo')),
      );
      await tester.pumpWidget(page(hasFailed: true));
      final button = tester.getCenter(find.text('Try again'));
      final finger = await tester.startGesture(button);
      await tester.pumpWidget(page(hasFailed: false));
      await tester.pump(const Duration(milliseconds: 50));
      await finger.up();
      final before = tries;
      // It can still be seen, but it doesn't do anything any more.
      expect(find.text('Try again'), findsOne);
      await tester.tapAt(button);
      await tester.pumpAndSettle();
      expect(tries, before);
      expect(find.text('No photos'), findsNothing);
      expect(find.text('A photo'), findsOne);
    });
  });
}
