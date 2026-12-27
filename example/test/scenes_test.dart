import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/cover.dart';
import 'package:animated_styled_ui_example/main.dart';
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
    for (final page in ['Components', 'Sign up', 'Player', 'Theme']) {
      await tester.tap(find.bySemanticsLabel(RegExp('^$page\\nTab')));
      // This fails if something goes on for more than ten minutes.
      await tester.pumpAndSettle();
    }
    await tester.tap(find.bySemanticsLabel(RegExp('^Shapes\\nTab')));
    await wait(tester, 2500);
    expect(tester.binding.hasScheduledFrame, isTrue);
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

  testWidgets('A new note comes out of the menu', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('New'));
    await wait(tester, 1000);
    await tester.tap(find.text('Photo'));
    await wait(tester, 1000);
    expect(find.text('A new photo'), findsOne);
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

  testWidgets('Somebody answers in the chat', (tester) async {
    await open(tester);
    final dots = find.descendant(
      of: find.byWidgetPredicate(
        (it) => it is StyledMessageBubble && it.text == 'Ada is typing',
      ),
      matching: find.byWidgetPredicate(
        (it) => it is StyledContainer && it.animations.isNotEmpty,
      ),
    );
    final places = {
      for (final dot in dots.evaluate().take(3))
        tester.getTopLeft(find.byWidget(dot.widget)).dx,
    };
    expect(places, hasLength(3));
    await wait(tester, 1500);
    expect(find.text('Are you coming tonight?'), findsOne);
    await tester.tap(find.text('On my way!').last);
    await wait(tester, 1000);
    expect(find.text('Great, see you at the door.'), findsNothing);
    await wait(tester, 2000);
    expect(find.text('Great, see you at the door.'), findsOne);

    await tester.tap(find.text('Again'));
    await wait(tester, 500);
    expect(find.text('Are you coming tonight?'), findsNothing);
    await wait(tester, 2000);
    expect(find.text('Are you coming tonight?'), findsOne);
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
