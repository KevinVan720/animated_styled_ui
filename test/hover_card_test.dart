import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final card = find.byWidgetPredicate(
    (widget) => widget is StyledContainer && widget.style.color == blue,
  );
  final text = find.text('Designer in Toronto');

  Widget page({
    RawPopoverPlacement? placement,
    Style style = const Style(),
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    VoidCallback? onPressed,
    String? semanticLabel,
    WidgetBuilder? builder,
  }) {
    final child = StyledButton.plain(
      onPressed: onPressed ?? () {},
      child: const Text('Mara'),
    );
    final content = builder ?? (context) => const Text('Designer in Toronto');
    final look = const Style(color: blue).merge(style);
    return app(
      theme: theme,
      direction: direction,
      textScale: textScale,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (placement == null)
            StyledHoverCard(
              style: look,
              semanticLabel: semanticLabel,
              builder: content,
              child: child,
            )
          else
            StyledHoverCard(
              style: look,
              placement: placement,
              builder: content,
              child: child,
            ),
          const SizedBox(height: 200),
          StyledButton(onPressed: () {}, child: const Text('Next')),
        ],
      ),
    );
  }

  Future<TestGesture> mouse(WidgetTester tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    return mouse;
  }

  testWidgets('opens for a mouse that rests, and stays below it', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    final pointer = await mouse(tester);
    // On its way over it, nothing opens.
    await pointer.moveTo(tester.getCenter(find.text('Mara')));
    await tester.pump(const Duration(milliseconds: 300));
    await pointer.moveTo(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 2));
    expect(text, findsNothing);

    await pointer.moveTo(tester.getCenter(find.text('Mara')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(text, findsOne);
    final button = tester.getRect(find.widgetWithText(StyledButton, 'Mara'));
    final place = tester.getRect(card);
    expect((place.left, place.top), (button.left, button.bottom + 6));

    // The mouse can go into the card.
    await pointer.moveTo(Offset(button.left + 5, button.bottom + 3));
    await tester.pump(const Duration(milliseconds: 100));
    await pointer.moveTo(place.center);
    await tester.pump(const Duration(seconds: 2));
    expect(text, findsOne);
    await pointer.moveTo(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(text, findsNothing);
  });

  testWidgets('leaves a click to what is in it', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(page(onPressed: () => pressed++));
    await tester.tap(find.text('Mara'));
    await tester.pump(const Duration(seconds: 2));
    expect(pressed, 1);
    expect(text, findsNothing);
  });

  testWidgets('opens for a finger that stays, until it taps beside it', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(page(onPressed: () => pressed++));
    await tester.longPress(find.text('Mara'));
    await tester.pumpAndSettle();
    expect(text, findsOne);
    await tester.pump(const Duration(seconds: 3));
    expect(text, findsOne);
    // A tap on the card is not beside it.
    await tester.tap(text);
    await tester.pumpAndSettle();
    expect(text, findsOne);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(text, findsNothing);
    expect(pressed, 0);
  });

  testWidgets('opens for the focus of the keyboard', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(page(onPressed: () => pressed++));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(text, findsOne);
    // The keys still do what they do without a card.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 1);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(text, findsNothing);
    final button = find.widgetWithText(StyledButton, 'Mara');
    expect(tester.lookIn(button).outline, isNotNull);

    // It closes if the focus goes on.
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressTabAtTheEnd();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(text, findsOne);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(text, findsNothing);
  });

  testWidgets('closes with the escape key while a mouse is over it', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    final pointer = await mouse(tester);
    await pointer.moveTo(tester.getCenter(find.text('Mara')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(text, findsOne);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(text, findsNothing);
    // It can open again.
    await pointer.moveTo(const Offset(5, 5));
    await pointer.moveTo(tester.getCenter(find.text('Mara')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(text, findsOne);
  });

  testWidgets('leaves the escape key to a dialog if it is closed', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => StyledButton(
            onPressed: () => showStyledDialog<void>(
              context: context,
              builder: (context) => StyledHoverCard(
                builder: (context) => const Text('Designer in Toronto'),
                child: const Text('Mara'),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Mara'));
    await tester.pumpAndSettle();
    expect(text, findsOne);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(text, findsNothing);
    expect(find.text('Mara'), findsOne);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(find.text('Mara'), findsNothing);
  });

  testWidgets('can have a button that closes it', (tester) async {
    await tester.pumpWidget(
      page(
        builder: (context) => StyledButton(
          onPressed: () => MenuController.maybeOf(context)!.close(),
          child: const Text('Follow'),
        ),
      ),
    );
    await tester.longPress(find.text('Mara'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow'));
    await tester.pumpAndSettle();
    expect(find.text('Follow'), findsNothing);
  });

  group('stays while something in it has a popup', () {
    Widget more(BuildContext context) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Designer in Toronto'),
        StyledMenuButton(
          items: [
            for (final label in const ['Follow', 'Mute'])
              StyledMenuItem(label: label, onPressed: () {}),
          ],
          child: const Text('More'),
        ),
      ],
    );
    final button = find.text('More'), item = find.text('Mute');

    /// Goes there, and stays for a while.
    Future<void> go(WidgetTester tester, TestGesture mouse, Offset to) async {
      await mouse.moveTo(to);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    Future<void> press(
      WidgetTester tester,
      TestGesture mouse,
      Offset at,
    ) async {
      await mouse.down(at);
      await tester.pump(const Duration(milliseconds: 80));
      await mouse.up();
      await tester.pumpAndSettle();
    }

    /// Opens the card and the menu in it, and goes there.
    Future<TestGesture> open(WidgetTester tester) async {
      await tester.pumpWidget(page(builder: more));
      final pointer = await mouse(tester);
      await go(tester, pointer, tester.getCenter(find.text('Mara')));
      await go(tester, pointer, tester.getCenter(button));
      await press(tester, pointer, tester.getCenter(button));
      await go(tester, pointer, tester.getCenter(item));
      expect(text, findsOne);
      expect(item, findsOne);
      return pointer;
    }

    testWidgets('and goes after a choice', (tester) async {
      final pointer = await open(tester);
      await press(tester, pointer, tester.getCenter(item));
      expect(item, findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(text, findsNothing);
    });

    testWidgets('but not if the mouse is back', (tester) async {
      final pointer = await open(tester);
      await go(tester, pointer, tester.getCenter(text));
      // This is beside the menu, and still in the card.
      await press(tester, pointer, tester.getCenter(text));
      expect(item, findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(text, findsOne);
      await go(tester, pointer, const Offset(5, 5));
      expect(text, findsNothing);
    });

    testWidgets('and goes if the mouse only passes it', (tester) async {
      final pointer = await open(tester);
      await pointer.moveTo(tester.getCenter(text));
      await press(tester, pointer, tester.getCenter(text));
      expect(text, findsOne);
      await go(tester, pointer, const Offset(5, 5));
      expect(text, findsNothing);
    });

    testWidgets('and both go with the escape key', (tester) async {
      await open(tester);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(item, findsNothing);
      expect(text, findsNothing);
    });

    testWidgets('for a finger, until it taps beside it', (tester) async {
      await tester.pumpWidget(page(builder: more));
      await tester.longPress(find.text('Mara'));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(text, findsOne);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(text, findsNothing);
    });
  });

  testWidgets('can be somewhere else, and look different', (tester) async {
    await tester.pumpWidget(
      page(
        placement: const RawPopoverPlacement(
          side: RawPopoverSide.above,
          align: RawPopoverAlign.end,
          matchAnchorWidth: false,
          gap: 20,
        ),
        style: const Style(width: 400, maxWidth: 400),
        theme: const StyledThemeData(
          hoverCard: Style(padding: EdgeInsets.all(30)),
        ),
      ),
    );
    await tester.longPress(find.text('Mara'));
    await tester.pumpAndSettle();
    final button = tester.getRect(find.widgetWithText(StyledButton, 'Mara'));
    final place = tester.getRect(card);
    expect(place.width, 400);
    expect((place.right, place.bottom), (button.right, button.top - 20));
    expect(tester.getTopLeft(text) - place.topLeft, const Offset(30, 30));
  });

  for (final direction in TextDirection.values) {
    testWidgets('fits on a small phone with large letters, ${direction.name}', (
      tester,
    ) async {
      tester.resize(const Size(320, 480));
      await tester.pumpWidget(
        page(
          direction: direction,
          textScale: 2,
          builder: (context) =>
              Text('She has designed many things that you know. ' * 8),
        ),
      );
      await tester.longPress(find.text('Mara'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      const screen = Rect.fromLTWH(0, 0, 320, 480);
      expect(screen.expandToInclude(tester.getRect(card)), screen);
      // It has the direction of the page.
      final content = find.textContaining('She has');
      expect(Directionality.of(tester.element(content)), direction);
      await tester.dragFrom(tester.getCenter(card), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(content, findsOne);
    });
  }

  testWidgets('changes and goes away while it is open', (tester) async {
    await tester.pumpWidget(page());
    await tester.longPress(find.text('Mara'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      page(builder: (context) => const Text('Now in Berlin')),
    );
    expect(find.text('Now in Berlin'), findsOne);
    await tester.pumpWidget(app(const Text('Another page')));
    await tester.pumpAndSettle();
    expect(find.text('Now in Berlin'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaves the page to a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(page(semanticLabel: 'About Mara'));
    expect(
      tester.heard('Mara'),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.longPress(find.text('Mara'));
    await tester.pumpAndSettle();
    expect(tester.heard('Mara'), isSemantics(isButton: true));
    expect(tester.heard('Next'), isSemantics(isButton: true));
    expect(
      tester.heard('Designer in Toronto'),
      isSemantics(label: 'Designer in Toronto'),
    );
    expect(find.semantics.byLabel('About Mara'), findsOne);
    semantics.dispose();
  });
}
