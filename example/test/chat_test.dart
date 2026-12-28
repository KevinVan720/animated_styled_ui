import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/chat/drawing.dart';
import 'package:animated_styled_ui_example/chat/messages.dart';
import 'package:animated_styled_ui_example/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Chat\nTab')));
    await wait(tester, 4000);
  }

  final field = find.byType(EditableText);

  /// What Daisy says. It arrives in pieces, so it isn't a plain [Text].
  Finder says(String words) => find.textContaining(words, findRichText: true);
  Finder drawing(String name) => find.bySemanticsLabel(name);
  Finder saysWith(RawWorkState state) =>
      find.byWidgetPredicate((it) => it is StyledWorkMark && it.state == state);

  /// A shape in the list that a slash opens, and which color it has there.
  Finder listed(String shape) => find.text(shape).hitTestable();
  String colorOf(WidgetTester tester, String shape) => tester
      .widget<SmallDrawing>(
        find.descendant(
          of: find
              .ancestor(of: listed(shape), matching: find.byType(Row))
              .first,
          matching: find.byType(SmallDrawing),
        ),
      )
      .drawing
      .color;

  testWidgets('Daisy cuts out what somebody asks for', (tester) async {
    await open(tester);
    expect(says('Hi, I am Daisy!'), findsOne);
    expect(find.text('Ready'), findsOne);

    await tester.tap(find.text('A yellow star'));
    await wait(tester, 600);
    expect(find.text('Folding the paper'), findsOne);
    expect(find.text('Cutting'), findsOne);
    expect(saysWith(RawWorkState.working), findsOne);
    // There is nothing to choose from until she is ready again.
    expect(find.text('A pink heart').hitTestable(), findsNothing);
    await wait(tester, 5000);
    expect(saysWith(RawWorkState.done), findsExactly(2));
    expect(says('Here is your yellow star.'), findsOne);
    expect(drawing('A yellow star'), findsWidgets);
    expect(find.text('Ready'), findsOne);

    await tester.tap(find.text('Rounder'));
    await wait(tester, 5000);
    expect(find.text('Rounding 5 corners'), findsOne);
    expect(says('Now nobody can hurt themselves.'), findsOne);
    expect(find.text('Sharper'), findsOne);
  });

  testWidgets('Somebody can write what they want', (tester) async {
    await open(tester);
    expect(find.bySemanticsLabel('Send'), findsNothing);
    await tester.enterText(field, 'Three green drops, please');
    await wait(tester, 500);
    await tester.tap(find.bySemanticsLabel('Send'));
    await wait(tester, 5000);
    expect(find.text('Three green drops, please'), findsOne);
    expect(says('Here is your green drop.'), findsOne);
    expect(tester.widget<EditableText>(field).controller.text, isEmpty);

    // The key for that works, too.
    await tester.enterText(field, 'Hello?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await wait(tester, 4000);
    expect(says('I only know a few words.'), findsOne);
  });

  for (final (keyboard, goesOn) in const [(0.0, true), (336.0, false)]) {
    testWidgets('Somebody can go on writing: $goesOn, with a keyboard on the '
        'screen that is $keyboard high', (tester) async {
      await open(tester);
      await tester.showKeyboard(field);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.enterText(field, 'A star');
      await wait(tester, 500);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await wait(tester, 6000);
      expect(says('Here is your yellow star.'), findsOne);
      expect(tester.widget<EditableText>(field).focusNode.hasFocus, goesOn);
    });
  }

  testWidgets('A new question is there at once, wherever the list was', (
    tester,
  ) async {
    await open(tester);
    for (final idea in ['A yellow star', 'Rounder']) {
      await tester.tap(find.text(idea));
      await wait(tester, 6000);
    }
    final list = tester.getRect(find.byType(StyledFollowEnd));
    final toTheEnd = find.bySemanticsLabel('Go to the newest');
    final ScrollableState(:position) = Scrollable.of(
      tester.element(find.byType(MessageView).first),
    );
    // Somebody reads the first messages again.
    await tester.dragFrom(list.center, const Offset(0, 900));
    await wait(tester, 1500);
    expect(position.extentBefore, 0);

    await tester.enterText(field, 'A red heart, please');
    await wait(tester, 500);
    await tester.tap(find.bySemanticsLabel('Send'));
    await wait(tester, 6000);
    // The answer is longer than the screen. So it goes on below, and nobody
    // has to scroll back to read it.
    expect(
      tester.getRect(find.text('A red heart, please')).top,
      inInclusiveRange(list.top, list.top + 24),
    );
    expect(position.extentAfter, greaterThan(20));

    await tester.tap(toTheEnd);
    await wait(tester, 1000);
    expect(position.extentAfter, 0);
    expect(toTheEnd.hitTestable(), findsNothing);
  });

  testWidgets('Somebody can stop her', (tester) async {
    await open(tester);
    await tester.tap(find.text('A pink heart'));
    await wait(tester, 1000);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await wait(tester, 1000);
    expect(find.text('Ready'), findsOne);
    expect(saysWith(RawWorkState.failed), findsOne);
    expect(says('Here is your pink heart.'), findsNothing);
    // She has nothing yet that she could change.
    expect(find.text('A pink heart'), findsWidgets);
  });

  testWidgets('Somebody can say something', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Speak'));
    await wait(tester, 2000);
    expect(find.text('Listening'), findsOne);
    // As long as somebody speaks, nobody can write.
    expect(find.bySemanticsLabel('Pick a shape').hitTestable(), findsNothing);
    await tester.tap(find.bySemanticsLabel('Cancel'));
    await wait(tester, 1000);
    expect(find.text('Ready'), findsOne);
    expect(find.bySemanticsLabel('Play'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Speak'));
    await wait(tester, 2500);
    await tester.tap(find.bySemanticsLabel('Send'));
    await wait(tester, 6000);
    expect(says('I have no ears'), findsOne);
    expect(find.bySemanticsLabel('Play'), findsOne);
  });

  testWidgets('The escape key ends a recording', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Speak'));
    await wait(tester, 1000);
    expect(find.text('Listening'), findsOne);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await wait(tester, 1000);
    expect(find.text('Ready'), findsOne);
    expect(find.bySemanticsLabel('Speak'), findsOne);
  });

  testWidgets('A shape can come out of the menu', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Pick a shape'));
    await wait(tester, 1000);
    await tester.tap(find.text('Moon'));
    await wait(tester, 5000);
    expect(find.text('A purple moon, please'), findsOne);
    expect(says('Here is your purple moon.'), findsOne);
  });

  testWidgets('A slash shows her shapes, and the color is already on them', (
    tester,
  ) async {
    await open(tester);
    expect(listed('Heart'), findsNothing);
    await tester.enterText(field, 'A /');
    await wait(tester, 600);
    expect(colorOf(tester, 'Heart'), 'red');
    await tester.enterText(field, 'A green /');
    await wait(tester, 600);
    expect(colorOf(tester, 'Heart'), 'green');

    await tester.tap(listed('Heart'));
    await wait(tester, 600);
    expect(
      tester.widget<EditableText>(field).controller.text,
      'A green heart ',
    );
    await tester.tap(find.bySemanticsLabel('Send'));
    await wait(tester, 6000);
    expect(says('Here is your green heart.'), findsOne);
  });

  testWidgets('What she cuts out looks like it did in the list', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(field, 'A /');
    await wait(tester, 600);
    expect(colorOf(tester, 'Flower'), 'pink');
    await tester.tap(listed('Flower'));
    await wait(tester, 600);
    await tester.tap(find.bySemanticsLabel('Send'));
    await wait(tester, 6000);
    expect(says('Here is your pink flower.'), findsOne);

    // Now there is something that turns into the next one.
    await tester.enterText(field, 'Now a /');
    await wait(tester, 600);
    expect(colorOf(tester, 'Heart'), 'pink');
    await tester.tap(listed('Heart'));
    await wait(tester, 600);
    await tester.tap(find.bySemanticsLabel('Send'));
    await wait(tester, 6000);
    expect(says('Here is your pink heart.'), findsOne);
  });

  testWidgets('She knows how a text could go on', (tester) async {
    await open(tester);
    await tester.showKeyboard(field);
    await tester.enterText(field, 'a pin');
    await wait(tester, 300);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await wait(tester, 300);
    expect(tester.widget<EditableText>(field).controller.text, 'a pink heart');
  });

  for (final (size, keyboard, textScale) in const [
    (Size(390, 844), 336.0, 1.0),
    (Size(320, 640), 280.0, 1.6),
    (Size(844, 390), 210.0, 1.0),
  ]) {
    testWidgets('All of it fits above the keyboard, $size', (tester) async {
      await open(tester, size: size, textScale: textScale);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.enterText(field, 'A blue cloud');
      await wait(tester, 500);
      expect(tester.getRect(field).bottom, lessThan(size.height - keyboard));
      await tester.tap(find.bySemanticsLabel('Send'));
      await wait(tester, 6000);
      expect(tester.takeException(), isNull);
      expect(find.text('A blue cloud'), findsOne);
    });
  }

  group('Daisy understands', () {
    Drawing? after(List<String> all) {
      Drawing? now;
      for (final words in all) {
        now = orderFrom(words, now: now)?.drawing;
      }
      return now;
    }

    test('a shape, a color and a number', () {
      final star = after(['Please cut a RED star with 8 corners!'])!;
      expect((star.kind, star.color, star.points), (Kind.star, 'red', 8));
      expect(after(['some hearts'])!.kind, Kind.heart);
      expect(after(['a star with 99 corners'])!.points, 16);
    });

    test('what somebody wants to change', () {
      final star = after(['a red star', 'rounder', 'more corners'])!;
      expect(star.isRound, isTrue);
      expect((star.kind, star.color, star.points), (Kind.star, 'red', 7));
      expect(after(['a star', 'rounder', 'sharper'])!.isRound, isFalse);
      expect(after(['a star', 'fewer'])!.points, 3);
      expect(after(['a star', 'tilt it', 'tilt it'])!.turns, 0.12);
      expect(after(['a red star', 'now a moon'])!.color, 'red');
    });

    test('that somebody wants the same once more', () {
      expect(after(['a star', 'rounder', 'a star'])!.isRound, isFalse);
    });

    test('that there is nothing to change yet', () {
      expect(after(['rounder']), isNull);
      expect(after(['hello']), isNull);
      expect(after(['a blue star', 'in blue']), isNull);
    });

    test('all of her own ideas', () {
      for (final kind in [null, ...Kind.values]) {
        final now = kind == null
            ? null
            : Drawing(kind, color: 'yellow', points: kind.points);
        for (final idea in ideasFor(now)) {
          expect(orderFrom(idea, now: now), isNotNull, reason: idea);
        }
      }
    });
  });

  test('Only the lines of the code that are new are marked', () {
    const before = Drawing(Kind.star, color: 'yellow', points: 5);
    const after = Drawing(Kind.star, color: 'blue', points: 5);
    final lines = after.changesFrom(before);
    expect(
      [
        for (final line in lines)
          if (line.change != null) (line.change, line.text.trim()),
      ],
      [
        (RawLineChange.removed, 'color: Color(0xFFFBBF24),'),
        (RawLineChange.added, 'color: Color(0xFF3B82F6),'),
      ],
    );
    expect(before.changesFrom(null).map((line) => line.change).toSet(), {null});
  });
}
