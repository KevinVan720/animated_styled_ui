import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final dots = find.byType(StyledPageDots);

  Widget view({
    int first = 0,
    int pageCount = 4,
    bool isEnabled = true,
    TextDirection direction = TextDirection.ltr,
    FocusNode? focusNode,
    bool autofocus = false,
    bool disableAnimations = false,
  }) => app(
    direction: direction,
    disableAnimations: disableAnimations,
    Keeper(
      first,
      builder: (value, onChanged) => StyledPageDots(
        page: value,
        pageCount: pageCount,
        onPageChanged: isEnabled ? onChanged : null,
        dotStyle: const Style(
          color: blue,
          selected: Style(color: green),
        ),
        semanticLabel: 'Pictures',
        focusNode: focusNode,
        autofocus: autofocus,
      ),
    ),
  );

  /// The dots that somebody can see, from left to right.
  List<Rect> placesOf(WidgetTester tester, [Color? color]) => [
    for (final element in find.byType(StyledContainer).evaluate())
      if (element.widget case StyledContainer(:final style)
          when color == null
              ? style.color == blue || style.color == green
              : style.color == color)
        tester.getRect(find.byElementPredicate((it) => it == element)),
  ]..sort((a, b) => a.left.compareTo(b.left));

  testWidgets('A dot for each page shows which one is there', (tester) async {
    await tester.pumpWidget(view(first: 1));
    await tester.pumpAndSettle();
    final places = placesOf(tester);
    expect(places, hasLength(4));
    expect(placesOf(tester, green), [places[1]]);
    expect(places[1].size, const Size(20, 8));
    expect(places[0].size, const Size(8, 8));
    // All of them are on one line, with the same space between them.
    for (var i = 1; i < places.length; i++) {
      expect(places[i].left - places[i - 1].right, 8);
      expect(places[i].center.dy, places[0].center.dy);
    }
  });

  testWidgets('A mouse goes to the dot that it clicks', (tester) async {
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    Future<void> click(Offset place) async {
      await tester.tapAt(place, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
    }

    await click(placesOf(tester)[3].center);
    expect(tester.kept<int>(), 3);
    // The dots are small, so a place beside them counts, too.
    await click(placesOf(tester)[1].center + const Offset(1, 15));
    expect(tester.kept<int>(), 1);
    await click(placesOf(tester)[1].center);
    expect(tester.kept<int>(), 1);
  });

  testWidgets('A finger goes to the page on that side', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view(direction: direction));
      await tester.pumpAndSettle();
      final isLtr = direction == TextDirection.ltr;
      final box = tester.getRect(dots);
      final (end, start) = isLtr
          ? (box.centerRight, box.centerLeft)
          : (box.centerLeft, box.centerRight);
      final inside = Offset(isLtr ? -5 : 5, 0);
      for (final page in [1, 2, 3, 3]) {
        await tester.tapAt(end + inside);
        await tester.pumpAndSettle();
        expect(tester.kept<int>(), page);
      }
      await tester.tapAt(start - inside);
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 2);
    }
  });

  testWidgets('The keyboard goes through the pages', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view(direction: direction));
      await tester.pressKey(LogicalKeyboardKey.tab);
      final (next, previous) = direction == TextDirection.ltr
          ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
          : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
      for (final (key, page) in [
        (previous, 0),
        (next, 1),
        (next, 2),
        (previous, 1),
        (LogicalKeyboardKey.end, 3),
        (next, 3),
        (LogicalKeyboardKey.home, 0),
      ]) {
        await tester.pressKey(key);
        expect(tester.kept<int>(), page, reason: '$key in $direction');
      }
      // The browser goes back with this.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.pressKey(next);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(tester.kept<int>(), 0);
    }
  });

  testWidgets('The current dot shows the focus', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(view(focusNode: node, autofocus: true));
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
    List<BorderSide?> rings() => [
      for (final look in tester.looksIn(dots)) look.outline,
    ];
    // Nobody has touched a key so far.
    expect(rings(), everyElement(isNull));
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(rings().map((ring) => ring != null), [false, true, false, false]);
    node.unfocus();
    await tester.pumpAndSettle();
    expect(rings(), everyElement(isNull));
  });

  testWidgets('A screen reader can go to the next page', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view());
    expect(
      tester.heard('Pictures'),
      isSemantics(
        value: '1 of 4',
        increasedValue: '2 of 4',
        hasIncreaseAction: true,
        hasDecreaseAction: false,
      ),
    );
    void act(SemanticsAction action) => tester.semantics.performAction(
      find.semantics.byLabel('Pictures'),
      action,
    );
    act(SemanticsAction.increase);
    act(SemanticsAction.increase);
    await tester.pumpAndSettle();
    act(SemanticsAction.increase);
    await tester.pumpAndSettle();
    act(SemanticsAction.decrease);
    await tester.pumpAndSettle();
    expect(tester.kept<int>(), 1);
    expect(
      tester.heard('Pictures'),
      isSemantics(
        value: '2 of 4',
        decreasedValue: '1 of 4',
        increasedValue: '3 of 4',
      ),
    );
    semantics.dispose();
  });

  testWidgets('Without a callback, the dots only show the page', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view(first: 2, isEnabled: false));
    await tester.pumpAndSettle();
    expect(
      tester.heard('Pictures'),
      isSemantics(
        value: '3 of 4',
        hasIncreaseAction: false,
        hasDecreaseAction: false,
        isFocusable: false,
      ),
    );
    await tester.tapAt(placesOf(tester).first.center);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.home);
    expect(tester.kept<int>(), 2);
    // They don't need the space for a finger.
    expect(tester.getSize(dots).height, 8);
    semantics.dispose();
  });

  testWidgets('Nobody uses the dots any more after that is gone', (
    tester,
  ) async {
    const style = Style(
      hovered: Style(height: 11),
      pressed: Style(height: 12),
      focused: Style(height: 13),
    );
    Widget page({required bool isEnabled}) => StyledTheme(
      data: const StyledThemeData(pageDot: style),
      child: view(isEnabled: isEnabled),
    );
    List<double?> heights() => [
      for (final look in tester.looksIn(dots)) look.height,
    ];
    Future<void> switchOffAndOn() async {
      for (final isEnabled in [false, true]) {
        await tester.pumpWidget(page(isEnabled: isEnabled));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
        expect(heights(), everyElement(8), reason: '$isEnabled');
      }
    }

    await tester.pumpWidget(page(isEnabled: true));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(heights(), [8, 13, 8, 8]);
    await switchOffAndOn();

    final finger = await tester.startGesture(placesOf(tester)[2].center);
    await tester.pumpAndSettle();
    expect(heights(), [8, 8, 12, 8]);
    await switchOffAndOn();
    await finger.up();
    expect(tester.kept<int>(), 1);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(placesOf(tester)[2].center);
    await tester.pumpAndSettle();
    expect(heights(), [8, 8, 11, 8]);
    await switchOffAndOn();
  });

  testWidgets('Only some of many pages have a dot', (tester) async {
    await tester.pumpWidget(view(pageCount: 100));
    await tester.pumpAndSettle();
    final state = tester.state<KeeperState<int>>(find.byType(Keeper<int>));

    final width = tester.getSize(dots).width;
    for (final (page, sizes, current) in const [
      (0, [8, 8, 8, 8, 8, 6, 4], 0),
      (3, [8, 8, 8, 8, 8, 6, 4], 3),
      (4, [4, 6, 8, 8, 8, 6, 4], 3),
      (50, [4, 6, 8, 8, 8, 6, 4], 3),
      (98, [4, 6, 8, 8, 8, 8, 8], 5),
      (99, [4, 6, 8, 8, 8, 8, 8], 6),
    ]) {
      state.set(page);
      await tester.pumpAndSettle();
      final places = placesOf(tester);
      expect([for (final place in places) place.height], sizes);
      expect(places.indexOf(placesOf(tester, green).single), current);
      expect(tester.getSize(dots).width, width);
    }
  });

  testWidgets('All dots move one further at the same time', (tester) async {
    await tester.pumpWidget(view(first: 50, pageCount: 100));
    await tester.pumpAndSettle();
    final before = placesOf(tester);
    tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(51);
    await tester.pump();
    var last = tester.getRect(dots);
    for (var time = 0; time < 400; time += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      // One goes and one comes, so everything around them stays where it is.
      final now = tester.getRect(dots);
      expect((now.width - last.width).abs(), lessThan(4));
      last = now;
    }
    await tester.pumpAndSettle();
    expect(placesOf(tester), before);
  });

  testWidgets('Without animations, everything is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(view(first: 50, pageCount: 100));
    await tester.pumpAndSettle();
    final before = placesOf(tester);
    await tester.pumpWidget(
      view(first: 50, pageCount: 100, disableAnimations: true),
    );
    await tester.pumpAndSettle();
    tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(51);
    await tester.pump();
    expect(placesOf(tester), before);
  });

  testWidgets('Pages can come and go', (tester) async {
    for (final (count, page) in [(4, 3), (2, 1), (1, 0), (0, 0), (5, 4)]) {
      await tester.pumpWidget(
        app(
          StyledPageDots(
            page: page,
            pageCount: count,
            onPageChanged: (_) {},
            dotStyle: const Style(
              color: blue,
              selected: Style(color: green),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(placesOf(tester), hasLength(count));
    }
  });

  testWidgets('The dots get smaller if there is too little space', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 60,
          child: StyledPageDots(page: 0, pageCount: 9, onPageChanged: (_) {}),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(dots).width, 60);
  });
}
