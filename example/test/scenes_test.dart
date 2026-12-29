import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/cover.dart';
import 'package:animated_styled_ui_example/main.dart';
import 'package:animated_styled_ui_example/scenes/garden.dart';
import 'package:animated_styled_ui_example/scenes/island.dart';
import 'package:animated_styled_ui_example/scenes/letters.dart';
import 'package:animated_styled_ui_example/scenes/ticket.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, {bool isStill = false}) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1200, 2600);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: isStill);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const ExampleApp());
    await wait(tester, 1000);
  }

  testWidgets('The day goes by until somebody stops it', (tester) async {
    await open(tester);
    expect(find.textContaining('6:00, The sun'), findsOne);
    await wait(tester, 2500);
    expect(find.textContaining('10:00, Sunny'), findsOne);

    final slider = find.bySemanticsLabel('Time of the day');
    await tester.tapAt(tester.getCenter(slider));
    await wait(tester, 1000);
    expect(find.bySemanticsLabel('Play'), findsOne);
    final stopped = tester.widget<Text>(find.textContaining('°C')).data;
    await wait(tester, 4000);
    expect(find.text(stopped!), findsOne);

    await tester.tap(find.bySemanticsLabel('Play'));
    await wait(tester, 3500);
    expect(find.text(stopped), findsNothing);
  });

  testWidgets('The day stands still for somebody who wants that', (
    tester,
  ) async {
    await open(tester, isStill: true);
    await wait(tester, 4000);
    expect(find.textContaining('6:00, The sun'), findsOne);
    expect(find.bySemanticsLabel('Play'), findsOne);
  });

  testWidgets('Nothing moves while another page is open', (tester) async {
    await open(tester);
    for (final page in ['Chat', 'Components', 'Player', 'Theme']) {
      await tester.tap(find.bySemanticsLabel(RegExp('^$page\\nTab')));
      // This fails if something goes on for more than ten minutes.
      await tester.pumpAndSettle();
    }
    await tester.tap(find.bySemanticsLabel(RegExp('^Shapes\\nTab')));
    await wait(tester, 2500);
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('One box shows whatever goes on, with letters of any size', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await open(tester, isStill: true);
    final box = find.descendant(
      of: find.byType(IslandScene),
      matching: find.byType(GestureDetector),
    );
    for (final text in ['0:03', 'Morning Tide', '200 m', 'Ada', null]) {
      if (text != null) {
        expect(find.descendant(of: box, matching: find.text(text)), findsOne);
      }
      expect(tester.takeException(), isNull, reason: text);
      await tester.tap(box);
      await wait(tester, 1000);
    }
    expect(find.descendant(of: box, matching: find.text('0:03')), findsOne);
  });

  testWidgets('The mark goes to the mood that somebody chooses', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Cloudy'));
    await wait(tester, 1000);
    expect(find.textContaining('Cloudy. The mark'), findsOne);
    // It covers the shape there, but a screen reader still knows what is chosen.
    expect(find.bySemanticsLabel('Cloudy'), findsOne);
  });

  testWidgets('The flower that somebody taps opens up in the middle', (
    tester,
  ) async {
    await open(tester);
    Finder boxOf(String place) => find
        .ancestor(of: find.text(place), matching: find.byType(GestureDetector))
        .first;
    Size sizeOf(String place) {
      final Size(:width, :height) = tester.getSize(boxOf(place));
      return Size(width, height);
    }

    Matcher about(Size size) => within(distance: 0.5, from: size);
    final middle = tester.getCenter(boxOf('The castle'));
    expect(sizeOf('The castle'), about(const Size(148, 164)));
    expect(sizeOf('The woods'), about(const Size(76, 76)));

    await tester.tapAt(tester.getCenter(boxOf('The woods')));
    await wait(tester, 1000);
    expect(sizeOf('The woods'), about(const Size(148, 164)));
    expect(sizeOf('The castle'), about(const Size(76, 76)));
    expect(
      tester.getCenter(boxOf('The woods')),
      within(distance: 0.5, from: middle),
    );
  });

  for (final isStill in [false, true]) {
    testWidgets('The answer to a letter is on its envelope'
        '${isStill ? ', without motion' : ''}', (tester) async {
      await open(tester, isStill: isStill);
      final letter = find.bySemanticsLabel(RegExp('^A letter from Grandma'));
      // Once the letter is open, nobody can see its envelope.
      final envelope = find.ancestor(
        of: find.text('Grandma', skipOffstage: false),
        matching: find.byWidgetPredicate(
          (widget) => widget is StyledCard && widget.style?.painter is Envelope,
          skipOffstage: false,
        ),
      );
      double flap() =>
          (tester.widget<StyledCard>(envelope).style!.painter! as Envelope)
              .open;
      bool hasSticker() {
        final sticker = find.descendant(
          of: envelope,
          matching: find.byType(StickerImage),
        );
        final box = find.byType(StyledContainer);
        return !tester
            .widget<StyledContainer>(
              find.ancestor(of: sticker, matching: box).first,
            )
            .hidden;
      }

      expect((flap(), hasSticker()), (0, false));

      await tester.tap(letter);
      // First, it only opens. Whoever wants less motion gets the letter at once.
      await tester.pump(const Duration(milliseconds: 100));
      expect(flap(), 1);
      expect(find.byType(LetterPage), isStill ? findsOne : findsNothing);
      await wait(tester, 1200);
      expect(find.text('My dear,'), findsOne);

      await tester.tap(find.bySemanticsLabel('Answer'));
      await wait(tester, 1000);
      expect(find.text('Send Grandma a sticker'), findsOne);
      await tester.tap(find.bySemanticsLabel('A sun'));
      await wait(tester, 1000);
      expect(find.text('Send Grandma a sticker'), findsNothing);
      expect(find.bySemanticsLabel('Your answer: a sun'), findsOne);

      await tester.tap(find.bySemanticsLabel('Back'));
      await wait(tester, 1500);
      expect(find.byType(LetterPage), findsNothing);
      expect((flap(), hasSticker()), (0, true));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('A new note comes out of the menu', (tester) async {
    await open(tester);
    // The card below it.
    final next = find.text('One moment …'), place = tester.getTopLeft(next);
    await tester.tap(find.bySemanticsLabel('New'));
    await wait(tester, 1000);
    await tester.tap(find.text('Photo'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      expect(tester.getTopLeft(next), within(distance: 0.5, from: place));
    }
    expect(find.text('A new photo'), findsOne);
    expect(find.text('Books to give back'), findsNothing);
    expect(find.bySemanticsLabel('New'), findsOne);
    expect(
      tester.getTopLeft(find.text('A new photo')).dy,
      lessThan(tester.getTopLeft(find.text('Tomato seeds')).dy),
    );
    // A second one of the same kind is another note.
    await tester.tap(find.bySemanticsLabel('New'));
    await wait(tester, 1000);
    await tester.tap(find.text('Photo'));
    await wait(tester, 1000);
    expect(tester.takeException(), isNull);
    expect(find.text('A new photo'), findsExactly(2));
  });

  testWidgets('A new note is there at once for somebody who wants that', (
    tester,
  ) async {
    await open(tester, isStill: true);
    await tester.tap(find.bySemanticsLabel('New'));
    await tester.pump();
    await tester.tap(find.text('Photo'));
    await wait(tester, 100);
    expect(find.text('A new photo'), findsOne);
    expect(find.text('Books to give back'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  /// Somebody slides the thumb to the end of the track.
  Future<void> pay(WidgetTester tester) async {
    final track = tester.getRect(find.byType(StyledSlideToConfirm));
    await tester.timedDragFrom(
      track.centerLeft + const Offset(26, 0),
      Offset(track.width, 0),
      const Duration(milliseconds: 400),
    );
  }

  for (final isStill in [false, true]) {
    final how = isStill ? 'without motion' : 'with all motion';
    testWidgets('Somebody buys a ticket, tears it off, and buys another one, '
        '$how', (tester) async {
      await open(tester, isStill: isStill);
      final tear = find.bySemanticsLabel('Tear off the stub');
      final again = find.bySemanticsLabel('Buy another ticket');
      for (var i = 0; i < 2; i++) {
        expect(tear, findsNothing);
        await pay(tester);
        await wait(tester, 500);
        expect(tear, findsNothing);
        await wait(tester, 2500);
        expect(find.byType(StyledSlideToConfirm), findsNothing);
        expect(find.text('Vienna'), findsOne);

        // The paper is strong enough for a short pull.
        await tester.drag(tear, const Offset(50, 0));
        await wait(tester, 600);
        expect(again, findsNothing);
        if (i == 0) {
          await tester.drag(tear, const Offset(90, 0));
        } else {
          await tester.tap(tear);
        }
        await wait(tester, 1000);
        expect(tear, findsNothing);
        expect(find.textContaining('Have a good trip!'), findsOne);
        await tester.tap(again);
        await wait(tester, 1500);
      }
      expect(find.text('Vienna'), findsNothing);
      expect(find.byType(StyledSlideToConfirm), findsOne);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('A ticket fits its box with letters of any size', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await open(tester);
    final scene = find.byType(TicketScene), size = tester.getSize(scene);
    await pay(tester);
    await wait(tester, 3000);
    expect(find.text('Vienna'), findsOne);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(scene).width, size.width);
  });

  testWidgets('A seed grows as soon as it is among the flowers', (
    tester,
  ) async {
    await open(tester);
    Finder inGarden(Finder finder) =>
        find.descendant(of: find.byType(GardenScene), matching: finder);
    final seed = inGarden(find.text('Cosmos'));

    /// How large the largest box of the plant is. While its card moves, there
    /// are two of it.
    List<double> sizes() => [
      for (final name in seed.evaluate())
        [
          for (final box
              in find
                  .descendant(
                    of: find
                        .ancestor(
                          of: find.byElementPredicate((it) => it == name),
                          matching: find.byType(Column),
                        )
                        .first,
                    matching: find.byType(StyledContainer),
                  )
                  .evaluate())
            box.size!.shortestSide,
        ].reduce(max),
    ];

    expect(sizes(), [17]);
    final start = tester.getCenter(seed);
    final flower = tester.getCenter(inGarden(find.text('Poppy')));
    final finger = await tester.startGesture(start);
    await wait(tester, 700);
    for (var i = 0; i < 10; i++) {
      await finger.moveBy((flower - start) / 10);
      await wait(tester, 50);
    }
    expect(sizes(), [17, 17]);
    await finger.up();
    // It only grows once, and does that in both of them at the same time. At
    // the end, it bounces a little.
    var largest = 0.0;
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = sizes();
      expect(now.reduce(max) - now.reduce(min), lessThan(0.1), reason: '$i');
      expect(now.first, greaterThan(largest - 4), reason: '$i');
      largest = max(largest, now.first);
    }
    expect(sizes(), [52]);
    expect(tester.getCenter(seed).dx, closeTo(flower.dx, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('A postcard opens, and goes back to where the last one is', (
    tester,
  ) async {
    await open(tester);
    final cards = find.byType(StyledThumbnail);
    expect(cards, findsExactly(6));
    expect(find.text('Dunes'), findsNothing);
    await tester.tap(cards.first);
    await wait(tester, 1500);
    expect(find.text('Dunes'), findsOne);
    expect(find.text('1 of 6 · The sand is still warm.'), findsOne);
    await tester.flingFrom(
      const Offset(800, 1300),
      const Offset(-500, 0),
      2000,
    );
    await wait(tester, 1500);
    expect(find.text('The mountain'), findsOne);
    await tester.tap(find.bySemanticsLabel('Close'));
    await wait(tester, 1500);
    expect(find.text('The mountain'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Something can be liked, and not liked again', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('My favorite'));
    await wait(tester, 1000);
    expect(find.text('It likes you, too'), findsOne);
    await tester.tap(find.bySemanticsLabel('My favorite'));
    await wait(tester, 1000);
    expect(find.text('It likes you, too'), findsNothing);
  });

  testWidgets('A cover only dances while its song plays', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: _Player(isPlaying: false),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);
    for (final (index, _) in songs.indexed) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: _Player(index: index, isPlaying: true),
        ),
      );
      await wait(tester, 3000);
      expect(tester.binding.hasScheduledFrame, isTrue);
    }
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _Player(index: songs.length - 1, isPlaying: false),
      ),
    );
    await wait(tester, 3000);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

class _Player extends StatelessWidget {
  const _Player({this.index = 0, required this.isPlaying});

  final int index;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) => Center(
    child: Cover(song: songs[index], isPlaying: isPlaying),
  );
}
