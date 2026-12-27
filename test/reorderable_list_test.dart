import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/outer_button.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawButton;

import 'support/app.dart';

/// Something to do. It has no `==`, like most things in an app.
class _Task {
  const _Task(this.name, {this.isDone = false});

  final String name;
  final bool isDone;
}

void main() {
  final moves = <(int, int)>[];
  setUp(moves.clear);

  const names = ['Ada', 'Ben', 'Cleo', 'Dan'];

  /// The four names in 300 pixels, each 50 high, with a grip at the end.
  Widget show({
    Key? key,
    List<String> items = names,
    double Function(String name) heightOf = _fifty,
    bool hasGrips = true,
    bool canMove = true,
    bool isFixed = false,
    Style? itemStyle,
    StyledThemeData? theme,
    Widget Function(Widget list)? around,
    Widget Function(String name, Widget row)? wrap,
  }) => app(
    key: key,
    theme: theme,
    isCentered: around == null,
    (around ?? (list) => list)(
      SizedBox(
        width: 300,
        child: Keeper(
          items,
          builder: (names, onChanged) => StyledReorderableList<String>(
            itemStyle: itemStyle,
            items: names,
            labelOf: (name) => name,
            onReorder: canMove
                ? (from, to) {
                    moves.add((from, to));
                    if (isFixed) return;
                    final name = names[from];
                    onChanged(
                      [...names]
                        ..removeAt(from)
                        ..insert(to, name),
                    );
                  }
                : null,
            itemBuilder: (context, name, grip) {
              final row = SizedBox(
                height: heightOf(name),
                child: Row(
                  children: [
                    Expanded(child: Text(name)),
                    if (hasGrips) grip,
                  ],
                ),
              );
              return wrap?.call(name, row) ?? row;
            },
          ),
        ),
      ),
    ),
  );

  final list = find.byType(StyledReorderableList<String>);
  Finder gripOf(String name) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(Row)),
    matching: find.byType(StyledGlyph),
  );

  /// Where the middle of an item is in the list.
  double placeOf(WidgetTester tester, String name) =>
      tester.getCenter(find.text(name)).dy - tester.getTopLeft(list).dy;

  /// All items from the top to the bottom.
  List<String> order(WidgetTester tester, [List<String> items = names]) =>
      [...items]
        ..sort((a, b) => placeOf(tester, a).compareTo(placeOf(tester, b)));

  /// What the box of an item looks like, or will look like soon.
  Style lookOf(WidgetTester tester, String name) =>
      tester.looksIn(list).elementAt(order(tester).indexOf(name));

  testWidgets('A finger moves an item by its grip', (tester) async {
    await tester.pumpWidget(show());
    expect(placeOf(tester, 'Ada'), 25);
    expect(lookOf(tester, 'Ada').scale, null);
    final finger = await tester.startGesture(tester.getCenter(gripOf('Ada')));
    await tester.pumpAndSettle();
    // It is there at once, and in front of the others.
    expect(tester.looksIn(list).first.scale, greaterThan(1));
    expect(tester.looksIn(list).first.shadows, isNotEmpty);
    await finger.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(placeOf(tester, 'Ada'), 45);
    expect(placeOf(tester, 'Ben'), 75);
    // Half of the way is enough. Then the other one makes room, but slowly.
    await finger.moveBy(const Offset(0, 10));
    await tester.pump();
    expect(placeOf(tester, 'Ada'), 55);
    var last = placeOf(tester, 'Ben');
    expect(last, 75);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final place = placeOf(tester, 'Ben');
      expect(last - place, inInclusiveRange(-0.01, 12));
      expect(placeOf(tester, 'Ada'), 55);
      last = place;
    }
    expect(last, moreOrLessEquals(25, epsilon: 0.1));
    expect(moves, isEmpty);
    // It is still on its way when the finger lets it go.
    await finger.up();
    expect(moves, [(0, 1)]);
    await tester.pump();
    expect(placeOf(tester, 'Ada'), moreOrLessEquals(55, epsilon: 0.1));
    await tester.pump(const Duration(milliseconds: 40));
    expect(placeOf(tester, 'Ada'), inExclusiveRange(55, 75));
    await tester.pumpAndSettle();
    expect(order(tester), ['Ben', 'Ada', 'Cleo', 'Dan']);
    expect(placeOf(tester, 'Ada'), 75);
    expect(lookOf(tester, 'Ada').scale, null);
    expect(tester.kept<List<String>>(), ['Ben', 'Ada', 'Cleo', 'Dan']);
  });

  testWidgets('It can go to each end, and only a little further', (
    tester,
  ) async {
    await tester.pumpWidget(show());
    final finger = await tester.startGesture(tester.getCenter(gripOf('Cleo')));
    await finger.moveBy(const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'Cleo'), inExclusiveRange(25 - 16, 25));
    await finger.moveBy(const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'Cleo'), inExclusiveRange(175, 175 + 16));
    expect(placeOf(tester, 'Dan'), 125);
    await finger.up();
    await tester.pumpAndSettle();
    expect(moves, [(2, 3)]);
    // Somebody can also change their mind.
    final again = await tester.startGesture(tester.getCenter(gripOf('Ben')));
    await again.moveBy(const Offset(0, 80));
    await tester.pumpAndSettle();
    await again.moveBy(const Offset(0, -70));
    await tester.pumpAndSettle();
    await again.up();
    await tester.pumpAndSettle();
    expect(moves, hasLength(1));
    expect(placeOf(tester, 'Ben'), 75);
  });

  testWidgets('Items can have different heights', (tester) async {
    await tester.pumpWidget(show(heightOf: (name) => name == 'Ben' ? 150 : 50));
    expect(placeOf(tester, 'Cleo'), 225);
    // Its place is above the high one as soon as it is closer to that.
    final finger = await tester.startGesture(tester.getCenter(gripOf('Cleo')));
    await finger.moveBy(const Offset(0, -74));
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'Ben'), 125);
    await finger.moveBy(const Offset(0, -2));
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'Ben'), 175);
    await finger.up();
    await tester.pumpAndSettle();
    expect(moves, [(2, 1)]);
    // And the high one is below the low one after half of that.
    final other = await tester.startGesture(tester.getCenter(gripOf('Ben')));
    await other.moveBy(const Offset(0, 26));
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'Dan'), 125);
    await other.up();
    await tester.pumpAndSettle();
    expect(moves.last, (2, 3));
  });

  testWidgets('A long press picks up an item anywhere', (tester) async {
    final buzzes = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') buzzes.add(call);
        return null;
      },
    );
    for (final hasGrips in [true, false]) {
      await tester.pumpWidget(show(key: UniqueKey(), hasGrips: hasGrips));
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Dan')),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.looksIn(list).last.scale, null);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.looksIn(list).last.scale, greaterThan(1));
      expect(buzzes, hasLength(1));
      await finger.moveBy(const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Dan'), 115);
      await finger.up();
      await tester.pumpAndSettle();
      expect(moves, [(3, 2)]);
      moves.clear();
      buzzes.clear();
    }
  });

  testWidgets('Without a long press, a finger scrolls', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      show(
        around: (list) => ListView(
          controller: controller,
          children: [list, const SizedBox(height: 2000)],
        ),
      ),
    );
    await tester.drag(find.text('Cleo'), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(controller.offset, 80);
    expect(moves, isEmpty);
    // The grip never does.
    await tester.drag(gripOf('Cleo'), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(controller.offset, 80);
    expect(moves, [(2, 3)]);
  });

  group('A mouse', () {
    MouseCursor cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1)!;

    testWidgets('moves an item anywhere if it has no grip', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        show(
          hasGrips: false,
          wrap: (name, row) => GestureDetector(onTap: () => taps++, child: row),
        ),
      );
      final mouse = await tester.hover(find.text('Ada'));
      expect(cursor(), SystemMouseCursors.grab);
      // A hand is never still.
      await mouse.down(tester.getCenter(find.text('Ada')));
      await mouse.moveBy(const Offset(1, 3));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      await mouse.down(tester.getCenter(find.text('Ada')));
      await mouse.moveBy(const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Ada'), 65);
      expect(cursor(), SystemMouseCursors.grabbing);
      // It can be far away from the item.
      await mouse.moveBy(const Offset(-300, 0));
      await tester.pump();
      expect(cursor(), SystemMouseCursors.grabbing);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(cursor(), isNot(SystemMouseCursors.grabbing));
      expect(moves, [(0, 1)]);
      expect(taps, 1);
    });

    testWidgets('only takes the grip if there is one', (tester) async {
      await tester.pumpWidget(show());
      final mouse = await tester.hover(find.text('Ada'));
      expect(cursor(), SystemMouseCursors.basic);
      await mouse.down(tester.getCenter(find.text('Ada')));
      await mouse.moveBy(const Offset(0, 80));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(moves, isEmpty);
      await mouse.moveTo(tester.getCenter(gripOf('Ada')));
      await tester.pumpAndSettle();
      expect(cursor(), SystemMouseCursors.grab);
      await mouse.down(tester.getCenter(gripOf('Ada')));
      await mouse.moveBy(const Offset(0, 80));
      await tester.pumpAndSettle();
      expect(cursor(), SystemMouseCursors.grabbing);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(moves, [(0, 2)]);
    });

    testWidgets('shows where it is', (tester) async {
      await tester.pumpWidget(
        show(
          itemStyle: const Style(hovered: Style(color: yellow)),
        ),
      );
      await tester.hover(find.text('Ben'));
      expect(
        [for (final look in tester.looksIn(list)) look.color == yellow],
        [false, true, false, false],
      );
    });
  });

  testWidgets('A row that can be tapped only notices its own taps', (
    tester,
  ) async {
    final taps = <String>[];
    final states = <String, Set<WidgetState>>{};
    await tester.pumpWidget(
      show(
        wrap: (name, row) => OuterButton(
          onPressed: () => taps.add(name),
          builder: (context, now) {
            states[name] = now;
            return row;
          },
        ),
      ),
    );
    await tester.tap(find.text('Ben'));
    await tester.pumpAndSettle();
    expect(taps, ['Ben']);
    final finger = await tester.startGesture(tester.getCenter(gripOf('Ben')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(states['Ben'], isNot(contains(WidgetState.pressed)));
    await finger.moveBy(const Offset(0, 60));
    await finger.up();
    await tester.pumpAndSettle();
    await tester.tap(gripOf('Ben'));
    await tester.pumpAndSettle();
    expect(taps, ['Ben']);
    expect(moves, [(1, 2)]);
  });

  group('The keyboard', () {
    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    }

    testWidgets('moves an item that has the focus', (tester) async {
      await tester.pumpWidget(show());
      expect(lookOf(tester, 'Ada').side, null);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(lookOf(tester, 'Ada').side, isNotNull);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(placeOf(tester, 'Ada'), 25);
      // For this moment, it looks like something that a finger moves.
      expect(tester.looksIn(list)[1].shadows, isNotEmpty);
      await tester.pump(const Duration(milliseconds: 60));
      expect(placeOf(tester, 'Ada'), inExclusiveRange(25, 75));
      expect(placeOf(tester, 'Ben'), inExclusiveRange(25, 75));
      await tester.pumpAndSettle();
      expect(lookOf(tester, 'Ada').shadows, null);
      expect(lookOf(tester, 'Ada').side, isNotNull);
      expect(order(tester), ['Ben', 'Ada', 'Cleo', 'Dan']);
      // Two before the app has an answer for the first one.
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(order(tester), ['Ben', 'Cleo', 'Dan', 'Ada']);
      expect(moves, [(0, 1), (1, 2), (2, 3)]);
      // Nothing happens at the end.
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(moves, hasLength(3));
      await press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(moves.last, (3, 2));
      // The arrows alone go to the next item. In a browser, they scroll.
      if (kIsWeb) return;
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(moves, hasLength(4));
      expect(lookOf(tester, 'Cleo').side, isNotNull);
    });

    testWidgets('stops at the things in an item', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        show(
          wrap: (name, row) => name == 'Ben'
              ? row
              : OuterButton(
                  focusNode: name == 'Ada' ? node : null,
                  onPressed: () {},
                  builder: (context, states) => row,
                ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(node.hasPrimaryFocus, true);
      expect(tester.looksIn(list).first.side, null);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.heard('Ben'), isSemantics(isFocused: true));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.heard('Cleo'), isSemantics(isFocused: true));
      node.requestFocus();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(moves, [(0, 1)]);
      expect(node.hasPrimaryFocus, true);
    });

    testWidgets('moves the cursor in a text', (tester) async {
      await tester.pumpWidget(
        show(
          wrap: (name, row) => name == 'Ada' ? const StyledTextField() : row,
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(moves, isEmpty);
    });

    testWidgets('stays in a menu that opens from an item', (tester) async {
      await tester.pumpWidget(
        show(
          wrap: (name, row) => name != 'Ada'
              ? row
              : StyledMenuButton(
                  items: [StyledMenuItem(label: 'Copy', onPressed: () {})],
                  child: row,
                ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Copy'), findsOne);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(moves, isEmpty);
    });

    testWidgets('scrolls along', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        show(
          items: [for (var i = 10; i < 30; i++) 'Task $i'],
          around: (list) => Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              height: 200,
              child: SingleChildScrollView(controller: controller, child: list),
            ),
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      for (var i = 0; i < 6; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
      }
      expect(moves, hasLength(6));
      expect(controller.offset, inInclusiveRange(150, 160));
      expect(find.text('Task 10').hitTestable(), findsOne);
    });
  });

  group('A screen reader', () {
    void move(WidgetTester tester, String name, String action) =>
        tester.semantics.customAction(
          find.semantics.byLabel(name),
          CustomSemanticsAction(label: action),
        );

    /// What it finds, except for the buttons that only a browser has.
    List<String> heard(WidgetTester tester) => [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (node.getSemanticsData().label case final label
            when !label.startsWith('Move '))
          label,
    ];

    testWidgets('can move an item', (tester) async {
      await tester.pumpWidget(show());
      final semantics = tester.heard('Ada');
      expect(
        semantics,
        isSemantics(
          label: 'Ada',
          isFocusable: true,
          customActions: const [
            CustomSemanticsAction(label: 'Move down'),
            CustomSemanticsAction(label: 'Move to the end'),
          ],
        ),
      );
      move(tester, 'Ada', 'Move down');
      await tester.pumpAndSettle();
      expect(tester.takeAnnouncements().map((it) => it.message), [
        contains('Ada'),
      ]);
      move(tester, 'Ada', 'Move to the end');
      await tester.pumpAndSettle();
      move(tester, 'Ada', 'Move up');
      await tester.pumpAndSettle();
      move(tester, 'Ada', 'Move to the start');
      await tester.pumpAndSettle();
      expect(moves, [(0, 1), (1, 3), (3, 2), (2, 0)]);
      // It is still the same thing, and it is where somebody sees it.
      expect(tester.heard('Ada').id, semantics.id);
      expect(heard(tester), names);
    });

    testWidgets('has buttons to move an item in a browser', (tester) async {
      await tester.pumpWidget(show(items: ['Ada', 'Ben', 'Cleo']));
      List<String> all() => [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ];
      const up = 'Move up', down = 'Move down';
      expect(all(), ['Ada', down, 'Ben', up, down, 'Cleo', up]);
      tester.semantics.tap(find.semantics.byLabel(down).first);
      await tester.pumpAndSettle();
      expect(moves, [(0, 1)]);
      expect(all(), ['Ben', down, 'Ada', up, down, 'Cleo', up]);
    }, skip: !kIsWeb);

    testWidgets('knows where the items are', (tester) async {
      await tester.pumpWidget(show());
      final finger = await tester.startGesture(tester.getCenter(gripOf('Ada')));
      await finger.moveBy(const Offset(0, 110));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      for (final name in names) {
        final SemanticsNode(:transform, :rect) = tester.heard(name);
        final place = transform == null
            ? rect
            : MatrixUtils.transformRect(transform, rect);
        expect(
          place.top,
          placeOf(tester, name) - 25,
          reason: '$name is somewhere else',
        );
      }
    });

    testWidgets('finds one thing in a row that is a button', (tester) async {
      await tester.pumpWidget(
        show(
          wrap: (name, row) =>
              OuterButton(onPressed: () {}, builder: (context, states) => row),
        ),
      );
      expect(heard(tester), names);
      expect(
        tester.heard('Ben'),
        isSemantics(
          label: 'Ben',
          isButton: true,
          hasTapAction: true,
          customActions: const [
            CustomSemanticsAction(label: 'Move up'),
            CustomSemanticsAction(label: 'Move to the start'),
            CustomSemanticsAction(label: 'Move down'),
            CustomSemanticsAction(label: 'Move to the end'),
          ],
        ),
      );
    });

    testWidgets('finds each of several buttons', (tester) async {
      await tester.pumpWidget(
        show(
          items: ['Ada', 'Ben'],
          wrap: (name, row) => Row(
            children: [
              for (final what in ['Call', 'Write'])
                StyledButton(onPressed: () {}, child: Text(what)),
            ],
          ),
        ),
      );
      expect(heard(tester), ['Ada', 'Call', 'Write', 'Ben', 'Call', 'Write']);
      move(tester, 'Ada', 'Move down');
      await tester.pumpAndSettle();
      expect(moves, [(0, 1)]);
    });
  });

  testWidgets('Without an answer of the app, everything goes back', (
    tester,
  ) async {
    await tester.pumpWidget(show(isFixed: true));
    await tester.drag(gripOf('Ada'), const Offset(0, 60));
    expect(moves, [(0, 1)]);
    await tester.pumpAndSettle();
    expect(order(tester), names);
  });

  testWidgets('Nobody can move anything without onReorder', (tester) async {
    await tester.pumpWidget(show());
    expect(find.byType(StyledGlyph), findsNWidgets(4));
    await tester.pumpWidget(show(canMove: false));
    await tester.pump(const Duration(milliseconds: 60));
    // The grips go away slowly.
    expect(find.byType(StyledGlyph), findsNWidgets(4));
    await tester.pumpAndSettle();
    expect(find.byType(StyledGlyph), findsNothing);
    await tester.longPress(find.text('Ada'));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(lookOf(tester, 'Ada').side, null);
    expect(
      tester.heard('Ada').getSemanticsData().customSemanticsActionIds,
      anyOf(isNull, isEmpty),
    );
    expect(moves, isEmpty);
    // While somebody moves one, that ends.
    await tester.pumpWidget(show());
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(tester.getCenter(gripOf('Ada')));
    await finger.moveBy(const Offset(0, 60));
    await tester.pump();
    await tester.pumpWidget(show(canMove: false));
    await finger.moveBy(const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(order(tester), names);
    expect(placeOf(tester, 'Ada'), 25);
    await finger.up();
    expect(moves, isEmpty);
  });

  testWidgets('A device can stop somebody who moves an item', (tester) async {
    await tester.pumpWidget(show());
    for (final isLong in [false, true]) {
      final finger = await tester.startGesture(
        tester.getCenter(isLong ? find.text('Ada') : gripOf('Ada')),
      );
      if (isLong) await tester.pump(const Duration(milliseconds: 600));
      await finger.moveBy(const Offset(0, 80));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Ben'), 25);
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(order(tester), names);
      expect(moves, isEmpty);
    }
  });

  testWidgets('An item can look different while somebody moves it', (
    tester,
  ) async {
    Widget page(PointerDeviceKind kind, {required bool isOther}) => show(
      key: ValueKey(kind),
      hasGrips: !isOther || kind == PointerDeviceKind.touch,
      wrap: (_, row) => isOther ? Center(heightFactor: 1, child: row) : row,
    );
    for (final kind in const [
      PointerDeviceKind.touch,
      // This one loses its grip as well.
      PointerDeviceKind.mouse,
    ]) {
      moves.clear();
      await tester.pumpWidget(page(kind, isOther: false));
      final finger = await tester.startGesture(
        tester.getCenter(gripOf('Ada')),
        kind: kind,
      );
      await finger.moveBy(const Offset(0, 30));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Ada'), 55);
      await tester.pumpWidget(page(kind, isOther: true));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Ada'), 55);
      await finger.moveBy(const Offset(0, 30));
      await tester.pump();
      expect(placeOf(tester, 'Ada'), 85);
      await finger.up();
      await tester.pumpAndSettle();
      expect(moves, [(0, 1)]);
      expect(lookOf(tester, 'Ada').scale, null);
      if (kind == PointerDeviceKind.mouse) await finger.removePointer();
    }
  });

  testWidgets('A second finger can only move something afterwards', (
    tester,
  ) async {
    await tester.pumpWidget(show());
    final one = await tester.startGesture(tester.getCenter(gripOf('Ada')));
    final two = await tester.startGesture(tester.getCenter(gripOf('Dan')));
    await two.moveBy(const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(order(tester), names);
    await two.up();
    await one.moveBy(const Offset(0, 60));
    await tester.pumpAndSettle();
    await one.up();
    await tester.pumpAndSettle();
    expect(moves, [(0, 1)]);
  });

  group('If the app has other items,', () {
    Widget tasks(List<_Task> tasks) => app(
      SizedBox(
        width: 300,
        child: StyledReorderableList<_Task>(
          items: tasks,
          labelOf: (task) => task.name,
          onReorder: (from, to) => moves.add((from, to)),
          itemBuilder: (context, task, grip) => SizedBox(
            height: 50,
            child: Row(
              children: [
                StyledCheckbox(
                  key: ValueKey(task.name),
                  value: task.isDone,
                  onChanged: (_) {},
                  semanticLabel: 'Done',
                ),
                Expanded(child: Text(task.name)),
                grip,
              ],
            ),
          ),
        ),
      ),
    );
    final list = find.byType(StyledReorderableList<_Task>);
    double placeOf(WidgetTester tester, String name) =>
        tester.getCenter(find.text(name)).dy - tester.getTopLeft(list).dy;
    State boxOf(WidgetTester tester, String name) => tester.state(
      find.descendant(
        of: find.byKey(ValueKey(name)),
        matching: find.byType(RawButton),
      ),
    );

    testWidgets('something that has changed is still the same', (tester) async {
      await tester.pumpWidget(
        tasks([const _Task('Ada'), const _Task('Ben'), const _Task('Cleo')]),
      );
      final box = boxOf(tester, 'Ada');
      // All of them are new objects, and one has another place, too.
      await tester.pumpWidget(
        tasks([
          _Task(names[1]),
          _Task(names[2]),
          _Task(names[0], isDone: true),
        ]),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(boxOf(tester, 'Ada'), box);
      expect(placeOf(tester, 'Ada'), inExclusiveRange(25, 125));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Ada'), 125);
    });

    testWidgets('something can also get another name', (tester) async {
      await tester.pumpWidget(
        tasks([const _Task('Ada'), const _Task('Ben'), const _Task('Cleo')]),
      );
      final item = tester.element(
        find
            .ancestor(of: find.text('Ben'), matching: find.byType(SizedBox))
            .first,
      );
      await tester.pumpWidget(
        tasks([const _Task('Ada'), const _Task('Bea'), const _Task('Cleo')]),
      );
      expect(find.text('Ben'), findsNothing);
      expect(item.mounted, true);
    });

    testWidgets('they come and go smoothly', (tester) async {
      const ada = _Task('Ada'), ben = _Task('Ben'), cleo = _Task('Cleo');
      await tester.pumpWidget(tasks([ada, cleo]));
      await tester.pumpWidget(tasks([ada, ben, cleo]));
      await tester.pump(const Duration(milliseconds: 60));
      expect(placeOf(tester, 'Cleo'), inExclusiveRange(75, 125));
      expect(tester.getSize(list).height, inExclusiveRange(100, 150));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Ben'), 75);
      await tester.pumpWidget(tasks([ben, cleo]));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Ada'), findsOne);
      expect(placeOf(tester, 'Ben'), inExclusiveRange(25, 75));
      await tester.pumpAndSettle();
      expect(find.text('Ada'), findsNothing);
      await tester.pumpWidget(tasks([]));
      await tester.pumpAndSettle();
      expect(tester.getSize(list).height, 0);
    });

    testWidgets('the one that somebody moves can be gone', (tester) async {
      const ada = _Task('Ada'), ben = _Task('Ben'), cleo = _Task('Cleo');
      await tester.pumpWidget(tasks([ada, ben, cleo]));
      final grip = find.byType(StyledGlyph).at(1);
      final finger = await tester.startGesture(tester.getCenter(grip));
      await finger.moveBy(const Offset(0, 40));
      await tester.pumpAndSettle();
      await tester.pumpWidget(tasks([ada, cleo]));
      await tester.pump(const Duration(milliseconds: 40));
      expect(placeOf(tester, 'Ben'), moreOrLessEquals(115));
      await finger.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 20));
      expect(placeOf(tester, 'Ben'), moreOrLessEquals(115));
      await tester.pumpAndSettle();
      expect(find.text('Ben'), findsNothing);
      await finger.up();
      await tester.pumpAndSettle();
      expect(moves, isEmpty);
    });

    testWidgets('somebody can still move theirs', (tester) async {
      const ada = _Task('Ada'), ben = _Task('Ben'), cleo = _Task('Cleo');
      const dan = _Task('Dan');
      await tester.pumpWidget(tasks([ada, ben, cleo]));
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(StyledGlyph).first),
      );
      await finger.moveBy(const Offset(0, 60));
      await tester.pumpAndSettle();
      final top = tester.getCenter(find.text('Ada')).dy;
      // The list gets higher, so its top is somewhere else in the window.
      await tester.pumpWidget(tasks([dan, ada, ben, cleo]));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Ada')).dy, top);
      await finger.up();
      await tester.pumpAndSettle();
      expect(moves, [(1, 2)]);
    });

    testWidgets('two of them can be equal', (tester) async {
      const ada = _Task('Ada'), other = _Task('Ada', isDone: true);
      await tester.pumpWidget(tasks([ada, other, ada]));
      expect(find.text('Ada'), findsNWidgets(3));
      await tester.pumpWidget(tasks([other, ada]));
      await tester.pumpAndSettle();
      expect(find.text('Ada'), findsNWidgets(2));
      expect(tester.takeException(), null);
    });
  });

  group('In something that scrolls,', () {
    final items = [for (var i = 10; i < 40; i++) 'Task $i'];

    Widget page(ScrollController controller) => show(
      items: items,
      around: (list) => ListView(controller: controller, children: [list]),
    );

    testWidgets('an item at the edge takes the page along', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(page(controller));
      final finger = await tester.startGesture(
        tester.getCenter(gripOf('Task 11')),
      );
      await tester.pumpAndSettle();
      await finger.moveTo(const Offset(280, 590));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        // It stays at the finger.
        expect(tester.getCenter(find.text('Task 11')).dy, 590);
      }
      expect(controller.offset, greaterThan(100));
      final before = controller.offset;
      await finger.moveTo(const Offset(280, 300));
      await tester.pumpAndSettle();
      expect(controller.offset - before, lessThan(40));
      expect(tester.getCenter(find.text('Task 11')).dy, 300);
      await finger.up();
      await tester.pumpAndSettle();
      final (from, to) = moves.single;
      expect(from, 1);
      expect((to * 50 + 25 - controller.offset - 300).abs(), lessThan(26));
      expect(
        tester.getCenter(find.text('Task 11')).dy,
        moreOrLessEquals(to * 50 + 25 - controller.offset),
      );
    });

    testWidgets('it scrolls to both ends, and stops there', (tester) async {
      final controller = ScrollController(initialScrollOffset: 400);
      addTearDown(controller.dispose);
      await tester.pumpWidget(page(controller));
      final finger = await tester.startGesture(
        tester.getCenter(gripOf('Task 20')),
      );
      await finger.moveTo(const Offset(280, 598));
      await tester.pumpAndSettle();
      expect(controller.offset, controller.position.maxScrollExtent);
      await finger.moveTo(const Offset(280, 2));
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      await finger.up();
      await tester.pumpAndSettle();
      expect(moves, [(10, 0)]);
    });

    testWidgets('a mouse can also turn its wheel', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(page(controller));
      final mouse = await tester.hover(gripOf('Task 12'));
      final place = tester.getCenter(gripOf('Task 12'));
      await mouse.down(place);
      await tester.pumpAndSettle();
      controller.jumpTo(200);
      await tester.pump();
      expect(tester.getCenter(find.text('Task 12')).dy, place.dy);
      await tester.pumpAndSettle();
      await mouse.up();
      await tester.pumpAndSettle();
      expect(moves, [(2, 6)]);
    });
  });

  testWidgets('With less motion, items only fade', (tester) async {
    tester.wantLessMotion();
    await tester.pumpWidget(show());
    double opacityOf(String name) => tester
        .widget<FadeTransition>(
          find.ancestor(
            of: find.text(name),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    final finger = await tester.startGesture(tester.getCenter(gripOf('Ada')));
    await finger.moveBy(const Offset(0, 60));
    await tester.pump();
    // The other one is there at once.
    expect(placeOf(tester, 'Ben'), 25);
    await tester.pumpAndSettle();
    await finger.up();
    await tester.pump();
    expect(placeOf(tester, 'Ada'), 75);
    expect(opacityOf('Ada'), lessThan(0.1));
    await tester.pumpAndSettle();
    expect(opacityOf('Ada'), 1);
    expect(placeOf(tester, 'Ada'), 75);
  });

  testWidgets('Items have the style of the theme and their own', (
    tester,
  ) async {
    await tester.pumpWidget(
      show(
        theme: const StyledThemeData(
          reorderableItem: Style(
            margin: EdgeInsets.only(bottom: 10),
            color: yellow,
            dragged: Style(color: blue, turns: 0.01),
          ),
        ),
        itemStyle: const Style(dragged: Style(scale: 1.5)),
      ),
    );
    // The space between them doesn't belong to any of them.
    expect(tester.getSize(list).height, 240);
    expect(placeOf(tester, 'Ben'), 85);
    expect(tester.looksIn(list).first.color, yellow);
    await tester.longPressAt(tester.getTopLeft(list) + const Offset(50, 55));
    expect(moves, isEmpty);
    final finger = await tester.startGesture(tester.getCenter(gripOf('Ada')));
    await tester.pumpAndSettle();
    final look = tester.looksIn(list).first;
    expect((look.color, look.turns, look.scale), (blue, 0.01, 1.5));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('A page can go away while somebody moves an item', (
    tester,
  ) async {
    await tester.pumpWidget(show(around: (list) => ListView(children: [list])));
    final finger = await tester.startGesture(tester.getCenter(gripOf('Ada')));
    await finger.moveBy(const Offset(0, 60));
    await tester.pump();
    await tester.pumpWidget(app(const SizedBox()));
    await finger.moveBy(const Offset(0, 60));
    await finger.up();
    await tester.pumpAndSettle();
    expect(moves, isEmpty);
  });
}

double _fifty(String name) => 50;
