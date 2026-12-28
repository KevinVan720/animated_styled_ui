import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const rooms = ['Hall', 'Studio', 'Attic', 'Cellar', 'Garden'];

  /// The rooms of a house, in 400 by 265 pixels: 225 for a page, and 40 for the
  /// dots.
  Widget show({
    Key? key,
    int itemCount = 3,
    bool loop = false,
    RawCarouselController? controller,
    TextDirection direction = TextDirection.ltr,
    StyledThemeData? theme,
    Style? buttonStyle,
    Style? dotStyle,
    FocusNode? focusNode,
    bool autofocus = false,
    double? width = 400,
    double? height,
  }) => app(
    key: key,
    direction: direction,
    theme: theme,
    SizedBox(
      width: width,
      height: height,
      child: StyledCarousel(
        semanticLabel: 'Rooms',
        controller: controller,
        loop: loop,
        buttonStyle: buttonStyle,
        dotStyle: dotStyle,
        focusNode: focusNode,
        autofocus: autofocus,
        itemCount: itemCount,
        itemBuilder: (context, index) => ColoredBox(
          key: ValueKey(rooms[index]),
          color: yellow,
          child: Text(rooms[index]),
        ),
      ),
    ),
  );

  final carousel = find.byType(StyledCarousel);
  final pages = find.byType(PageView);
  final previous = find.byType(StyledIconButton).first;
  final next = find.byType(StyledIconButton).last;

  /// Which room somebody sees.
  void expectRoom(String name) {
    for (final room in rooms) {
      expect(
        find.text(room).hitTestable(),
        room == name ? findsOne : findsNothing,
      );
    }
  }

  /// The dot that is wider than the others, from 0.
  int currentDot(WidgetTester tester) {
    final widths = [for (final look in tester.looksIn(carousel)) look.width];
    final dots = widths.where((width) => width == 8 || width == 20).toList();
    expect(dots.where((width) => width == 20), hasLength(1));
    return dots.indexOf(20);
  }

  testWidgets('A finger swipes through the pages', (tester) async {
    final controller = RawCarouselController();
    addTearDown(controller.dispose);
    final heard = <int>[];
    controller.addListener(() => heard.add(controller.page));
    await tester.pumpWidget(show(controller: controller));
    expectRoom('Hall');
    expect(currentDot(tester), 0);
    await tester.fling(pages, const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    expectRoom('Studio');
    expect(currentDot(tester), 1);
    await tester.fling(pages, const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    await tester.fling(pages, const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    expectRoom('Attic');
    await tester.fling(pages, const Offset(200, 0), 800);
    await tester.pumpAndSettle();
    expectRoom('Studio');
    expect(heard, [1, 2, 1]);
  });

  testWidgets('A tap beside the current dot goes to the next page there', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        show(key: ValueKey(direction), direction: direction),
      );
      final bottom = tester.getRect(carousel).bottomCenter;
      final forward = Offset(direction == TextDirection.ltr ? 20 : -20, -20);
      final back = Offset(-forward.dx, forward.dy);
      Future<void> tap(Offset place) async {
        await tester.tapAt(bottom + place);
        await tester.pumpAndSettle();
      }

      await tap(back);
      expectRoom('Hall');
      await tap(forward);
      expectRoom('Studio');
      await tap(forward);
      await tap(forward);
      expectRoom('Attic');
      expect(currentDot(tester), 2);
      await tap(back);
      expectRoom('Studio');
    }
  });

  testWidgets('The arrow keys go through the pages from the dots', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(show(focusNode: node));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(node.hasFocus, true);
    expect(
      tester.looksIn(carousel).where((look) => look.outline != null),
      hasLength(1),
    );
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expectRoom('Studio');
    await tester.pressKey(LogicalKeyboardKey.arrowLeft);
    await tester.pressKey(LogicalKeyboardKey.arrowLeft);
    expectRoom('Hall');
    await tester.pressKey(LogicalKeyboardKey.end);
    expectRoom('Attic');
    await tester.pressKey(LogicalKeyboardKey.home);
    expectRoom('Hall');
    await tester.pumpWidget(
      show(
        key: const ValueKey('rtl'),
        direction: TextDirection.rtl,
        autofocus: true,
      ),
    );
    await tester.pump();
    await tester.pressKey(LogicalKeyboardKey.arrowLeft);
    expectRoom('Studio');
  });

  group('Where there is a mouse,', () {
    testWidgets('there are buttons', (tester) async {
      await tester.pumpWidget(show());
      expect(find.byType(StyledIconButton), findsNothing);
      final dots = tester.getCenter(find.byType(FittedBox));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.byType(FittedBox)), dots);
      expect(tester.widget<StyledIconButton>(previous).onPressed, null);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expectRoom('Studio');
      await tester.tap(next);
      await tester.pumpAndSettle();
      expectRoom('Attic');
      expect(tester.widget<StyledIconButton>(next).onPressed, null);
      await tester.tap(previous);
      await tester.pumpAndSettle();
      expectRoom('Studio');
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(find.byType(StyledIconButton), findsNothing);
    });

    testWidgets('a computer has them from the start', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await tester.pumpWidget(show());
      expect(find.byType(StyledIconButton), findsNWidgets(2));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the other one gets the focus at the last page', (
      tester,
    ) async {
      await tester.pumpWidget(show(itemCount: 2));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.heard('Next page'), isSemantics(isFocused: true));
      await tester.pressKey(LogicalKeyboardKey.enter);
      expectRoom('Studio');
      expect(tester.heard('Previous page'), isSemantics(isFocused: true));
      await tester.pressKey(LogicalKeyboardKey.enter);
      expectRoom('Hall');
      expect(tester.heard('Next page'), isSemantics(isFocused: true));
    });
  });

  testWidgets('It can start again after the last page', (tester) async {
    await tester.pumpWidget(show(loop: true));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(previous);
    await tester.pumpAndSettle();
    expectRoom('Attic');
    expect(currentDot(tester), 2);
    await tester.fling(pages, const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    expectRoom('Hall');
  });

  testWidgets('The dots are in the space that it gets', (tester) async {
    await tester.pumpWidget(show());
    expect(tester.getSize(carousel), const Size(400, 265));
    expect(tester.getSize(pages), const Size(400, 225));
    await tester.pumpWidget(show(height: 300));
    expect(tester.getSize(carousel), const Size(400, 300));
    expect(tester.getSize(pages), const Size(400, 260));
    // A low box limits it.
    await tester.pumpWidget(
      app(
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 140),
          child: StyledCarousel(
            itemCount: 3,
            itemBuilder: (context, index) => Text('$index'),
          ),
        ),
      ),
    );
    expect(tester.getSize(carousel), const Size(400, 140));
    expect(tester.getSize(pages), const Size(400, 100));
    await tester.pumpWidget(
      app(
        UnconstrainedBox(
          child: StyledCarousel(
            itemCount: 3,
            itemBuilder: (context, index) => Text('$index'),
          ),
        ),
      ),
    );
    expect(tester.getSize(carousel), const Size(320, 220));
  });

  testWidgets('A single page needs no dots', (tester) async {
    await tester.pumpWidget(show(itemCount: 1));
    expect(tester.getSize(carousel), const Size(400, 225));
    expect(tester.looksIn(carousel), isEmpty);
    await tester.pumpWidget(show(itemCount: 2));
    var last = 225.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final height = tester.getSize(carousel).height;
      expect(height - last, inInclusiveRange(0, 12));
      last = height;
    }
    expect(last, 265);
    await tester.pumpWidget(show(itemCount: 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(carousel), const Size(400, 225));
    expect(tester.takeException(), null);
  });

  group('A controller', () {
    testWidgets('goes to a page', (tester) async {
      final controller = RawCarouselController(initialPage: 1);
      addTearDown(controller.dispose);
      await tester.pumpWidget(show(controller: controller));
      expectRoom('Studio');
      expect(currentDot(tester), 1);
      controller.nextPage().ignore();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(controller.position.value, inExclusiveRange(1, 2));
      expect(find.byType(Text), findsNWidgets(2));
      await tester.pumpAndSettle();
      expectRoom('Attic');
      final other = RawCarouselController();
      addTearDown(other.dispose);
      await tester.pumpWidget(show(controller: other));
      await tester.pumpAndSettle();
      expectRoom('Hall');
      expect(controller.hasClients, false);
    });

    testWidgets('goes to a page that somebody has just added', (tester) async {
      final controller = RawCarouselController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(show(controller: controller));
      final built = WidgetsBinding.instance.endOfFrame;
      await tester.pumpWidget(show(controller: controller, itemCount: 5));
      await built;
      controller.animateToPage(4).ignore();
      await tester.pumpAndSettle();
      expectRoom('Garden');
      expect((controller.page, currentDot(tester)), (4, 4));
    });

    testWidgets('lets a page appear smoothly', (tester) async {
      final controller = RawCarouselController();
      addTearDown(controller.dispose);
      double opacity() => tester
          .widget<FadeTransition>(
            find.ancestor(of: pages, matching: find.byType(FadeTransition)),
          )
          .opacity
          .value;
      await tester.pumpWidget(show(itemCount: 5, controller: controller));
      expect(opacity(), 1);
      controller.jumpToPage(3);
      await tester.pump();
      expectRoom('Cellar');
      expect(opacity(), 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), inExclusiveRange(0.2, 1));
      await tester.pumpAndSettle();
      expect(opacity(), 1);
      // The page that somebody looks at is gone.
      controller.jumpToPage(4);
      await tester.pumpAndSettle();
      await tester.pumpWidget(show(controller: controller));
      await tester.pump();
      expect(opacity(), 0);
      await tester.pumpAndSettle();
      expectRoom('Attic');
      expect(currentDot(tester), 2);
      expect(opacity(), 1);
      // A page that comes from the side doesn't have to.
      controller.previousPage().ignore();
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(opacity(), 1);
      }
      // Whoever wants less motion only sees that.
      tester.wantLessMotion();
      await tester.pump();
      controller.previousPage().ignore();
      await tester.pump();
      expectRoom('Hall');
      expect(opacity(), 0);
      await tester.pumpAndSettle();
      expect(opacity(), 1);
    });
  });

  for (final loop in [false, true]) {
    testWidgets('After a page that is gone, everybody hears about the last one'
        '${loop ? ', in a loop' : ''}', (tester) async {
      final controller = RawCarouselController(initialPage: 4);
      addTearDown(controller.dispose);
      final heard = <int>[];
      controller.addListener(() => heard.add(controller.page));
      Future<void> showOnly(int itemCount) async {
        await tester.pumpWidget(
          show(itemCount: itemCount, loop: loop, controller: controller),
        );
        await tester.pumpAndSettle();
      }

      await showOnly(5);
      expectRoom('Garden');
      await showOnly(2);
      expectRoom('Studio');
      expect(currentDot(tester), 1);
      expect(heard, [1]);
      Iterable<String> said() =>
          tester.takeAnnouncements().map((it) => it.message);
      expect(said(), ['Slide 2 of 2']);
      await showOnly(1);
      expectRoom('Hall');
      expect(heard, [1, 0]);
      expect(said(), ['Slide 1 of 1']);
      await showOnly(0);
      await showOnly(3);
      expectRoom('Hall');
      expect(heard, [1, 0]);
    });
  }

  testWidgets('In a loop, the page stays if others come or go', (tester) async {
    final controller = RawCarouselController(initialPage: 1);
    addTearDown(controller.dispose);
    for (final itemCount in [5, 3, 4, 2, 5]) {
      await tester.pumpWidget(
        show(itemCount: itemCount, loop: true, controller: controller),
      );
      // Also in the first frame, and in the one after that.
      for (var i = 0; i < 3; i++) {
        expectRoom('Studio');
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
    }
  });

  group('While a finger moves the pages,', () {
    late RawCarouselController controller;
    setUp(() => controller = RawCarouselController());
    tearDown(() => controller.dispose());

    Future<void> showOnly(WidgetTester tester, int itemCount) async {
      final place = controller.position.value;
      await tester.pumpWidget(
        show(itemCount: itemCount, controller: controller),
      );
      expect(controller.position.value, place);
      await tester.pump();
      expect(controller.position.value, place);
    }

    /// Puts a finger on the pages, and moves them by this part of one.
    Future<TestGesture> swipe(WidgetTester tester, double by) async {
      final finger = await tester.startGesture(tester.getCenter(pages));
      await finger.moveBy(const Offset(-20, 0));
      await finger.moveBy(Offset(20 - 400 * by, 0));
      await tester.pump();
      return finger;
    }

    testWidgets('there can be more of them', (tester) async {
      await showOnly(tester, 2);
      final finger = await swipe(tester, 0.3);
      expect(controller.position.value, closeTo(0.3, 0.01));
      await showOnly(tester, 3);
      await finger.moveBy(const Offset(-120, 0));
      await tester.pump();
      expect(controller.position.value, closeTo(0.6, 0.01));
      await finger.up();
      await tester.pumpAndSettle();
      expectRoom('Studio');
      expect(currentDot(tester), 1);
      await tester.fling(pages, const Offset(-200, 0), 800);
      // It holds them on their way.
      await tester.pump(const Duration(milliseconds: 100));
      final other = await tester.startGesture(tester.getCenter(pages));
      expect(controller.position.value, inExclusiveRange(1.1, 1.9));
      await showOnly(tester, 4);
      await other.up();
      await tester.pumpAndSettle();
      expectRoom('Attic');
      await tester.fling(pages, const Offset(-200, 0), 800);
      await tester.pumpAndSettle();
      expectRoom('Cellar');
    });

    testWidgets('all others can go', (tester) async {
      await showOnly(tester, 3);
      final finger = await swipe(tester, 0.3);
      await showOnly(tester, 1);
      await finger.moveBy(const Offset(-120, 0));
      await tester.pump();
      expect(controller.position.value, closeTo(0.6, 0.01));
      await finger.up();
      await tester.pumpAndSettle();
      expectRoom('Hall');
      expect(controller.page, 0);
      expect(find.byType(StyledPageDots), findsNothing);
      await tester.fling(pages, const Offset(-200, 0), 800);
      await tester.pumpAndSettle();
      expectRoom('Hall');
    });
  });

  testWidgets('A screen reader hears which page it is', (tester) async {
    await tester.pumpWidget(show());
    expect(find.semantics.byLabel('Rooms'), findsOne);
    expect(find.semantics.byLabel(RegExp('Slide 1 of 3')), findsOne);
    final dots = find.semantics.byValue('1 of 3');
    expect(
      dots.evaluate().single,
      isSemantics(
        value: '1 of 3',
        increasedValue: '2 of 3',
        hasIncreaseAction: true,
        hasDecreaseAction: false,
        isFocusable: true,
      ),
    );
    tester.semantics.increase(dots);
    await tester.pumpAndSettle();
    expectRoom('Studio');
    expect(find.semantics.byLabel(RegExp('Slide 2 of 3')), findsOne);
    expect(tester.takeAnnouncements().map((it) => it.message), [
      'Slide 2 of 3',
    ]);
    tester.semantics.decrease(find.semantics.byValue('2 of 3'));
    await tester.pumpAndSettle();
    expectRoom('Hall');
  });

  testWidgets('Its buttons and dots have the styles of a theme', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpWidget(
      show(
        theme: const StyledThemeData(
          pageDot: Style(
            color: red,
            selected: Style(color: green),
          ),
          iconButton: Style(color: red),
        ),
        buttonStyle: const Style(color: blue),
        dotStyle: const Style(width: 12, selected: Style(width: 30)),
      ),
    );
    final looks = tester.looksIn(carousel);
    expect(
      [for (final look in looks) look.color],
      [blue, green, red, red, blue],
    );
    expect([for (final look in looks.sublist(1, 4)) look.width], [30, 12, 12]);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Dots for many pages fit below a narrow one', (tester) async {
    final controller = RawCarouselController(initialPage: 20);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 60,
          child: StyledCarousel(
            controller: controller,
            itemCount: 40,
            itemBuilder: (context, index) => Text('$index'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), null);
    final carousel = tester.getRect(find.byType(StyledCarousel));
    expect(carousel.width, 60);
    final dots = tester.getRect(find.byType(StyledPageDots));
    expect(dots.left, greaterThanOrEqualTo(carousel.left));
    expect(dots.right, lessThanOrEqualTo(carousel.right));
  });

  testWidgets('A text field or a menu in a page needs the arrow keys itself', (
    tester,
  ) async {
    final controller = RawCarouselController(initialPage: 1);
    addTearDown(controller.dispose);
    final text = TextEditingController(text: 'Hall');
    addTearDown(text.dispose);
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 400,
          child: StyledCarousel(
            controller: controller,
            itemCount: 3,
            itemBuilder: (context, index) => Column(
              children: [
                StyledTextField(controller: text),
                StyledMenuButton(
                  items: [StyledMenuItem(label: 'Copy', onPressed: () {})],
                  child: const Text('More'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(StyledTextField));
    await tester.pump();
    text.selection = const TextSelection.collapsed(offset: 2);
    for (final (key, offset) in const [
      (LogicalKeyboardKey.arrowRight, 3),
      (LogicalKeyboardKey.arrowLeft, 2),
      // In a browser, Flutter takes these two in every text field.
      if (!kIsWeb) ...[
        (LogicalKeyboardKey.home, 0),
        (LogicalKeyboardKey.end, 4),
      ],
    ]) {
      if (await tester.pressKeyInField(key)) {
        expect(text.selection.baseOffset, offset);
      }
      expect(controller.page, 1);
    }
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    for (final key in const [
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowLeft,
    ]) {
      await tester.pressKey(key);
      expect(find.text('Copy'), findsOne);
      expect(controller.page, 1);
    }
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(find.text('Copy'), findsNothing);
    // From the button itself, they go to other pages.
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(controller.page, 2);
  });

  testWidgets('Buttons in a page still work', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    var taps = 0;
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 400,
          child: StyledCarousel(
            itemCount: 2,
            itemBuilder: (context, index) => Center(
              child: StyledButton(
                onPressed: () => taps++,
                child: Text('Open $index'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open 0'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.heard(RegExp('Open 0')), isSemantics(isFocused: true));
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(find.text('Open 1').hitTestable(), findsOne);
  });
  testWidgets('The dots get the focus of a page that goes away', (
    tester,
  ) async {
    final log = <String>[];
    final controller = RawCarouselController();
    addTearDown(controller.dispose);
    Widget button(String text) =>
        StyledButton(onPressed: () => log.add(text), child: Text(text));
    await tester.pumpWidget(
      app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            button('Delete all'),
            SizedBox(
              width: 400,
              child: StyledCarousel(
                controller: controller,
                itemCount: 3,
                itemBuilder: (context, index) =>
                    Center(child: button('Buy $index')),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['Buy 0']);
    // With a key, one after the other.
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(controller.page, 2);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['Buy 0', 'Buy 2']);
    // The app can also do it.
    controller.jumpToPage(0);
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['Buy 0', 'Buy 2']);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(controller.page, 1);
  });
}
