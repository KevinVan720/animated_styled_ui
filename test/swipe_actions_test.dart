import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/outer_button.dart';
import 'package:animated_styled_ui/src/swiped.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart'
    show RawButton, RawHaptics, RawHapticsScope;

import 'support/app.dart';

void main() {
  final done = <String>[];
  setUp(done.clear);

  /// Something to do that is only written down.
  StyledSwipeAction action(
    String label, {
    bool isDestructiveAction = false,
    Style? style,
    VoidCallback? onPressed,
  }) => StyledSwipeAction(
    label: label,
    isDestructiveAction: isDestructiveAction,
    style: style,
    onPressed: () {
      done.add(label);
      onPressed?.call();
    },
  );

  final start = [action('Pin')],
      end = [action('Drop', isDestructiveAction: true), action('Wait')];

  /// A row that is 400 wide and 50 high. Each action is 80 wide.
  Widget row({
    Key? key,
    List<StyledSwipeAction>? startActions,
    List<StyledSwipeAction>? endActions,
    bool fullSwipe = true,
    Widget? child,
  }) => SizedBox(
    width: 400,
    child: StyledSwipeActions(
      key: key,
      startActions: startActions ?? start,
      endActions: endActions ?? end,
      fullSwipe: fullSwipe,
      child:
          child ??
          OuterButton(
            onPressed: () => done.add('Row'),
            builder: (context, states) => const SizedBox(
              height: 50,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Call Ada'),
              ),
            ),
          ),
    ),
  );

  final all = find.byType(StyledSwipeActions).first;
  final box = find.byType(OuterButton).first;

  /// How far the row is from its place.
  double shift(WidgetTester tester) =>
      tester.getTopLeft(box).dx - tester.getTopLeft(all).dx;

  /// Where a button is in the row.
  Rect placeOf(WidgetTester tester, String label) => tester
      .getRect(
        find.ancestor(of: find.text(label), matching: find.byType(RawButton)),
      )
      .shift(-tester.getTopLeft(all));

  /// What the box of a button looks like, or will look like soon.
  Style lookOf(WidgetTester tester, String label) => tester
      .looksIn(
        find.ancestor(of: find.text(label), matching: find.byType(RawButton)),
      )
      .single;

  /// Lets a screen reader do something with a row.
  void perform(WidgetTester tester, String name, String action) {
    final node = tester.heard(name);
    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: action)),
    );
  }

  /// A finger that has just started to swipe.
  Future<TestGesture> touch(WidgetTester tester, {bool isRight = false}) async {
    final finger = await tester.startGesture(tester.getCenter(all));
    await finger.moveBy(Offset(isRight ? 20 : -20, 0));
    return finger;
  }

  Future<void> swipe(WidgetTester tester, double way) async {
    final finger = await touch(tester, isRight: way > 0);
    await finger.moveBy(Offset(way, 0));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
  }

  testWidgets('A finger takes the row along', (tester) async {
    await tester.pumpWidget(app(row()));
    expect(find.text('Drop'), findsNothing);
    final finger = await touch(tester);
    await finger.moveBy(const Offset(-40, 0));
    await tester.pump();
    expect(shift(tester), -40);
    // The actions have all of the space that is there. The first one is at the
    // edge.
    expect(placeOf(tester, 'Drop'), const Rect.fromLTRB(380, 0, 400, 50));
    expect(placeOf(tester, 'Wait'), const Rect.fromLTRB(360, 0, 380, 50));
    expect(tester.getRect(find.text('Drop')).width, lessThan(20));
    await finger.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(shift(tester), -160);
    expect(placeOf(tester, 'Drop'), const Rect.fromLTRB(320, 0, 400, 50));
    expect(tester.getRect(find.text('Drop')).width, greaterThan(40));
    // It can also turn around.
    await finger.moveBy(const Offset(100, 0));
    await tester.pump();
    expect(shift(tester), -60);
    expect(placeOf(tester, 'Drop').left, 370);
    // And it can go to the other side.
    await finger.moveBy(const Offset(120, 0));
    await tester.pump();
    expect(shift(tester), 60);
    expect(find.text('Drop'), findsNothing);
    expect(placeOf(tester, 'Pin'), const Rect.fromLTRB(0, 0, 60, 50));
    await finger.up();
    await tester.pump();
    expect(shift(tester), 60);
    await tester.pump(const Duration(milliseconds: 40));
    expect(shift(tester), inExclusiveRange(60, 80));
    await tester.pumpAndSettle();
    expect(shift(tester), 80);
    expect(done, isEmpty);
  });

  testWidgets('It stays open after half of the way', (tester) async {
    await tester.pumpWidget(app(row()));
    await swipe(tester, -70);
    expect(shift(tester), 0);
    expect(find.text('Drop'), findsNothing);
    await swipe(tester, -90);
    expect(shift(tester), -160);
    // The same is so for the way back.
    await swipe(tester, 70);
    expect(shift(tester), -160);
    await swipe(tester, 90);
    expect(shift(tester), 0);
    // A fast finger doesn't have to go that far.
    await tester.fling(all, const Offset(-50, 0), 900);
    await tester.pumpAndSettle();
    expect(shift(tester), -160);
    await tester.fling(all, const Offset(50, 0), 900);
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
    // This is the direction to the other side.
    await tester.fling(all, const Offset(50, 0), 900);
    await tester.pumpAndSettle();
    expect(shift(tester), 80);
  });

  testWidgets('A finger that is gone before the next frame counts, too', (
    tester,
  ) async {
    await tester.pumpWidget(app(row()));
    await tester.drag(all, const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(shift(tester), -160);
    await tester.drag(all, const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
    await tester.drag(all, const Offset(-50, 0));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
  });

  testWidgets('A tap on an action closes the row', (tester) async {
    await tester.pumpWidget(app(row()));
    await swipe(tester, -160);
    await tester.tap(find.text('Wait'));
    // Somebody can tap twice.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.text('Wait'), warnIfMissed: false);
    expect(done, ['Wait']);
    expect(shift(tester), inExclusiveRange(-160, 0));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
    expect(find.text('Wait'), findsNothing);
  });

  testWidgets('A tap anywhere else closes it, too', (tester) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [
            row(),
            GestureDetector(
              onTap: () => done.add('Other'),
              child: const Text('Other'),
            ),
          ],
        ),
      ),
    );
    await swipe(tester, 80);
    // On the row, this only closes it.
    await tester.tap(find.text('Call Ada'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
    expect(done, isEmpty);
    await tester.tap(find.text('Call Ada'));
    expect(done, ['Row']);
    await swipe(tester, 80);
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
    expect(done, ['Row', 'Other']);
  });

  testWidgets('In a box of a fixed size, a tap closes it as well', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [
            SizedBox(height: 50, child: row()),
            const SizedBox(height: 50, child: Text('Other')),
          ],
        ),
      ),
    );
    await swipe(tester, 80);
    expect(shift(tester), 80);
    await tester.tapAt(tester.getCenter(find.text('Other')));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
  });

  testWidgets('Only one row is open', (tester) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [
            row(),
            row(key: const ValueKey('other')),
          ],
        ),
      ),
    );
    await swipe(tester, 80);
    expect(find.text('Pin'), findsOne);
    await tester.drag(
      find.byKey(const ValueKey('other')),
      const Offset(-160, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pin'), findsNothing);
    expect(find.text('Drop'), findsOne);
    expect(shift(tester), 0);
  });

  group('A full swipe', () {
    testWidgets('does what the first action does', (tester) async {
      final buzzes = <String>[];
      await tester.pumpWidget(
        app(
          RawHapticsScope(
            haptics: RawHaptics(
              thresholdCrossed: () => buzzes.add('threshold'),
            ),
            child: row(endActions: [action('Done'), action('Wait')]),
          ),
        ),
      );
      final finger = await touch(tester);
      await finger.moveBy(const Offset(-230, 0));
      await tester.pump(const Duration(seconds: 1));
      expect(placeOf(tester, 'Done').width, 115);
      expect(lookOf(tester, 'Done').overlayColor, null);
      expect(buzzes, isEmpty);
      // A little further, it takes all of the space.
      await finger.moveBy(const Offset(-20, 0));
      await tester.pump();
      expect(buzzes, hasLength(1));
      expect(placeOf(tester, 'Done').width, 125);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(placeOf(tester, 'Done').width, inExclusiveRange(125, 250));
      expect(placeOf(tester, 'Done').right, 400);
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Done').width, 250);
      expect(lookOf(tester, 'Done').overlayColor, isNotNull);
      // Somebody can change their mind.
      await finger.moveBy(const Offset(50, 0));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Done').width, 100);
      expect(lookOf(tester, 'Done').overlayColor, null);
      await finger.moveBy(const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(buzzes, hasLength(2));
      expect(done, isEmpty);
      await finger.up();
      expect(done, ['Done']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      // It still has all of the space on its way back.
      expect(placeOf(tester, 'Done').width, -shift(tester));
      await tester.pumpAndSettle();
      expect(shift(tester), 0);
      expect(done, ['Done']);
    });

    testWidgets('takes a row away', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper(
            true,
            builder: (isThere, onChanged) => isThere
                ? row(
                    endActions: [
                      action(
                        'Drop',
                        isDestructiveAction: true,
                        onPressed: () => onChanged(false),
                      ),
                    ],
                  )
                : const Text('Gone'),
          ),
        ),
      );
      final finger = await touch(tester);
      await finger.moveBy(const Offset(-250, 0));
      await tester.pumpAndSettle();
      await finger.up();
      expect(done, isEmpty);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(shift(tester), inExclusiveRange(-400, -250));
      expect(placeOf(tester, 'Drop').width, -shift(tester));
      // Nobody has to wait for long.
      await tester.pump(const Duration(milliseconds: 260));
      expect(done, ['Drop']);
      await tester.pumpAndSettle();
      expect(find.text('Gone'), findsOne);
      await tester.pump(const Duration(seconds: 2));
      expect(done, ['Drop']);
    });

    testWidgets('gives the row back if it still exists', (tester) async {
      Widget page() => app(row());
      await tester.pumpWidget(page());
      for (final isRebuilt in [false, true]) {
        await swipe(tester, -250);
        expect(done, ['Drop']);
        done.clear();
        expect(shift(tester), -400);
        if (isRebuilt) {
          await tester.pumpWidget(page());
        } else {
          await tester.pump(const Duration(milliseconds: 1100));
        }
        await tester.pump(const Duration(milliseconds: 60));
        expect(shift(tester), inExclusiveRange(-400, 0));
        await tester.pumpAndSettle();
        expect(shift(tester), 0);
      }
    });

    testWidgets('is not always wanted', (tester) async {
      await tester.pumpWidget(app(row(fullSwipe: false)));
      final finger = await touch(tester);
      await finger.moveBy(const Offset(-160, 0));
      await tester.pump();
      expect(shift(tester), -160);
      // From here, it gets harder.
      await finger.moveBy(const Offset(-20, 0));
      await tester.pump();
      expect(shift(tester), inExclusiveRange(-180, -170));
      await finger.moveBy(const Offset(-150, 0));
      await tester.pump();
      expect(shift(tester), inExclusiveRange(-220, -190));
      expect(
        placeOf(tester, 'Drop').width,
        moreOrLessEquals(placeOf(tester, 'Wait').width),
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(shift(tester), -160);
      expect(done, isEmpty);
    });
  });

  testWidgets('A row waits for the app after a tap on delete', (tester) async {
    await tester.pumpWidget(app(row()));
    await swipe(tester, -160);
    await tester.tap(find.text('Drop'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(shift(tester), -160);
    await tester.tap(find.text('Drop'));
    expect(done, ['Drop']);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
  });

  testWidgets('From right to left, everything is mirrored', (tester) async {
    await tester.pumpWidget(app(row(), direction: TextDirection.rtl));
    await swipe(tester, 160);
    expect(shift(tester), 160);
    expect(placeOf(tester, 'Drop'), const Rect.fromLTRB(0, 0, 80, 50));
    expect(placeOf(tester, 'Wait'), const Rect.fromLTRB(80, 0, 160, 50));
    await tester.fling(all, const Offset(-50, 0), 900);
    await tester.pumpAndSettle();
    await swipe(tester, -80);
    expect(placeOf(tester, 'Pin'), const Rect.fromLTRB(320, 0, 400, 50));
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(shift(tester), 160);
    await tester.pressKey(LogicalKeyboardKey.arrowLeft);
    expect(shift(tester), 0);
  });

  group('The keyboard', () {
    bool hasFocus(WidgetTester tester, String label) =>
        Focus.of(tester.element(find.text(label))).ancestors
            .followedBy([Focus.of(tester.element(find.text(label)))])
            .any((node) => node.hasPrimaryFocus);

    testWidgets('opens and closes a row', (tester) async {
      await tester.pumpWidget(app(row()));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(tester, 'Call Ada'), true);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(shift(tester), inExclusiveRange(-160, 0));
      expect(hasFocus(tester, 'Drop'), true);
      await tester.pumpAndSettle();
      expect(shift(tester), -160);
      expect(lookOf(tester, 'Drop').outline, isNotNull);
      // Then the arrows go to the next one.
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(hasFocus(tester, 'Wait'), true);
      expect(shift(tester), -160);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(hasFocus(tester, 'Drop'), true);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(shift(tester), 0);
      expect(hasFocus(tester, 'Call Ada'), true);
      // Now for the other side.
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(shift(tester), 80);
      expect(hasFocus(tester, 'Pin'), true);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(shift(tester), 0);
      expect(hasFocus(tester, 'Call Ada'), true);
      expect(done, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(done, ['Pin']);
      expect(shift(tester), 0);
      expect(hasFocus(tester, 'Call Ada'), true);
    });

    testWidgets('can also hold an arrow', (tester) async {
      await tester.pumpWidget(app(row()));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 30));
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowLeft);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(shift(tester), -160);
      expect(hasFocus(tester, 'Drop'), true);
    });

    testWidgets('closes a row by leaving it', (tester) async {
      final other = FocusNode();
      addTearDown(other.dispose);
      await tester.pumpWidget(
        app(
          Column(
            children: [
              row(),
              Focus(focusNode: other, child: const Text('Other')),
            ],
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(shift(tester), 80);
      other.requestFocus();
      await tester.pumpAndSettle();
      expect(shift(tester), 0);
      expect(other.hasPrimaryFocus, true);
      // If a finger has opened it, an arrow only takes the focus there.
      await tester.pressTabAtTheEnd();
      await swipe(tester, 80);
      expect(hasFocus(tester, 'Pin'), false);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(shift(tester), 80);
      expect(hasFocus(tester, 'Pin'), true);
    });

    testWidgets('moves the cursor of a text field', (tester) async {
      await tester.pumpWidget(
        app(row(child: const StyledTextField(autofocus: true))),
      );
      await tester.enterText(find.byType(EditableText), 'Ada');
      if (await tester.pressKeyInField(LogicalKeyboardKey.arrowLeft)) {
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.controller.selection.baseOffset, 2);
      }
      expect(find.text('Drop'), findsNothing);
    });

    testWidgets('stays in a menu that opens from the row', (tester) async {
      await tester.pumpWidget(
        app(
          row(
            child: StyledMenuButton(
              items: [
                for (final label in const ['Copy', 'Paste'])
                  StyledMenuItem(
                    label: label,
                    onPressed: () => done.add(label),
                  ),
              ],
              child: const Text('More'),
            ),
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      for (final arrow in const [
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
      ]) {
        await tester.pressKey(arrow);
        expect(find.text('Copy'), findsOne);
        expect(find.text('Drop'), findsNothing);
        expect(find.text('Pin'), findsNothing);
      }
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(done, ['Paste']);
      // The focus is in the row again.
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(find.text('Drop'), findsOne);
    });

    testWidgets('goes on if there is nothing on a side', (tester) async {
      await tester.pumpWidget(app(row(endActions: const [])));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(shift(tester), 0);
    });
  });

  testWidgets('A page around it scrolls, and that closes it', (tester) async {
    final controller = ScrollController(), pages = PageController();
    addTearDown(controller.dispose);
    addTearDown(pages.dispose);
    await tester.pumpWidget(
      app(
        PageView(
          controller: pages,
          children: [
            const Text('First page'),
            ListView(
              controller: controller,
              children: [
                row(startActions: const []),
                const SizedBox(height: 2000),
              ],
            ),
          ],
        ),
      ),
    );
    pages.jumpToPage(1);
    await tester.pumpAndSettle();
    await tester.drag(all, const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(find.text('Drop'), findsOne);
    expect(pages.page, 1);
    // There is no finger for this, like with a wheel.
    controller
        .animateTo(
          20,
          duration: const Duration(milliseconds: 50),
          curve: Curves.linear,
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Drop'), findsNothing);
    await tester.drag(all, const Offset(0, -100));
    expect(controller.offset, greaterThan(50));
    controller.jumpTo(0);
    // There is nothing at this side, so the page moves.
    await tester.drag(all, const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('First page'), findsOne);
  });

  group('A screen reader', () {
    /// What it finds, except for the actions. In a browser, those are buttons
    /// below the row.
    List<String> names(WidgetTester tester) => [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (node.getSemanticsData().label case final label
            when !const {
              'Pin',
              'Drop',
              'Wait',
              'Move up',
              'Move down',
            }.contains(label))
          label,
    ];

    const actions = [
      CustomSemanticsAction(label: 'Pin'),
      CustomSemanticsAction(label: 'Drop'),
      CustomSemanticsAction(label: 'Wait'),
    ];

    testWidgets('finds the actions at the row', (tester) async {
      await tester.pumpWidget(app(row()));
      expect(
        tester.heard('Call Ada'),
        isSemantics(
          label: 'Call Ada',
          isButton: true,
          hasTapAction: true,
          customActions: actions,
        ),
      );
      perform(tester, 'Call Ada', 'Wait');
      await tester.pumpAndSettle();
      expect(done, ['Wait']);
      // While they are open, they are buttons, too.
      await swipe(tester, -160);
      expect(
        tester.heard('Wait'),
        isSemantics(label: 'Wait', isButton: true, hasTapAction: true),
      );
    });

    testWidgets('finds other controls in the row', (tester) async {
      Widget button(String text, {Widget? child}) => RawButton(
        onPressed: () {},
        mergeSemantics: false,
        builder: (context, states, _) =>
            SizedBox(height: 50, child: Row(children: [Text(text), ?child])),
      );
      // They are beside each other, so the row is something around them.
      await tester.pumpWidget(
        app(row(child: Row(children: [button('Call'), button('Write')]))),
      );
      expect(names(tester), ['Call\nWrite', 'Call', 'Write']);
      expect(tester.heard('Call\nWrite'), isSemantics(customActions: actions));
      // One of them is in the other one, which takes the actions.
      await tester.pumpWidget(
        app(
          row(
            child: StyledListTile(
              onPressed: () {},
              title: const Text('Ada'),
              trailing: button('Call'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(names(tester), ['Ada', 'Call']);
      expect(
        tester.heard('Ada'),
        isSemantics(hasTapAction: true, customActions: actions),
      );
      // There can be a list around it that somebody puts in order.
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: StyledReorderableList(
              items: const ['Ada', 'Ben'],
              labelOf: (name) => name,
              onReorder: (_, _) {},
              itemBuilder: (context, name, grip) => row(
                startActions: const [],
                child: StyledListTile(
                  onPressed: () {},
                  leading: StyledCheckbox(
                    value: true,
                    onChanged: (_) {},
                    semanticLabel: 'Friend',
                  ),
                  title: Text(name),
                  trailing: grip,
                ),
              ),
            ),
          ),
        ),
      );
      expect(names(tester), [
        for (final name in ['Ada', 'Ben']) ...[
          // In a browser, the item is around the row and its buttons.
          if (kIsWeb) name,
          name,
          'Friend',
        ],
      ]);
      if (kIsWeb) return;
      expect(
        tester.heard('Ben'),
        isSemantics(
          hasTapAction: true,
          customActions: const [
            CustomSemanticsAction(label: 'Drop'),
            CustomSemanticsAction(label: 'Wait'),
            CustomSemanticsAction(label: 'Move up'),
            CustomSemanticsAction(label: 'Move to the start'),
          ],
        ),
      );
    });

    testWidgets('finds the actions after a control has come or gone', (
      tester,
    ) async {
      Widget build({required bool hasUndo}) => app(
        row(
          child: Row(
            children: [
              Expanded(
                child: StyledListTile(
                  onPressed: () {},
                  title: const Text('Ada'),
                ),
              ),
              // It keeps its space.
              Visibility(
                visible: hasUndo,
                maintainState: true,
                maintainAnimation: true,
                maintainSize: true,
                child: StyledButton(
                  onPressed: () {},
                  child: const Text('Undo'),
                ),
              ),
            ],
          ),
        ),
      );
      List<String> withActions() => [
        for (final node
            in find.semantics.byAction(SemanticsAction.customAction).evaluate())
          node.getSemanticsData().label,
      ];
      await tester.pumpWidget(build(hasUndo: false));
      expect(withActions(), ['Ada']);
      for (final hasUndo in [true, false, true, false]) {
        await tester.pumpWidget(build(hasUndo: hasUndo));
        await tester.pump();
        expect(withActions(), [if (hasUndo) 'Ada\nUndo' else 'Ada']);
      }
      perform(tester, 'Ada', 'Wait');
      expect(done, ['Wait']);
    });

    testWidgets('finds everything in a row that scrolls', (tester) async {
      Widget build({required bool hasButtons}) => app(
        row(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 300,
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [
                    SizedBox(width: 200, child: Text('Lake')),
                    SizedBox(width: 200, child: Text('Hill')),
                  ],
                ),
              ),
              if (hasButtons)
                for (final name in ['Like', 'Share'])
                  StyledButton(onPressed: () {}, child: Text(name)),
            ],
          ),
        ),
      );
      for (final hasButtons in [false, true, false, true]) {
        await tester.pumpWidget(build(hasButtons: hasButtons));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(names(tester), [
          if (hasButtons) 'Lake\nHill\nLike\nShare' else 'Lake\nHill',
          'Lake',
          'Hill',
          if (hasButtons) ...['Like', 'Share'],
        ]);
      }
      perform(tester, names(tester).first, 'Wait');
      expect(done, ['Wait']);
    });

    testWidgets('finds everything in a list that has an order', (tester) async {
      final moves = <(int, int)>[];
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 400,
            child: StyledReorderableList<String>(
              items: const ['Ada', 'Ben'],
              labelOf: (name) => name,
              onReorder: (from, to) => moves.add((from, to)),
              itemBuilder: (context, name, grip) => StyledSwipeActions(
                endActions: end,
                child: Row(
                  children: [
                    Expanded(child: Text(name)),
                    grip,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      if (kIsWeb) {
        for (final name in ['Wait', 'Move down']) {
          tester.semantics.tap(find.semantics.byLabel(name).first);
        }
      } else {
        final all = tester.semantics.simulatedAccessibilityTraversal();
        expect(all, hasLength(2));
        expect(
          tester.heard('Ada'),
          isSemantics(
            customActions: const [
              CustomSemanticsAction(label: 'Drop'),
              CustomSemanticsAction(label: 'Wait'),
              CustomSemanticsAction(label: 'Move down'),
              CustomSemanticsAction(label: 'Move to the end'),
            ],
          ),
        );
        perform(tester, 'Ada', 'Wait');
        perform(tester, 'Ada', 'Move down');
      }
      await tester.pumpAndSettle();
      expect(done, ['Wait']);
      expect(moves, [(0, 1)]);
      // A finger can do both, too.
      await tester.drag(find.text('Ada'), const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(find.text('Drop'), findsOne);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(StyledGlyph).first, const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(moves, hasLength(2));
    });
  });

  testWidgets('A mouse sees that a click closes the row', (tester) async {
    MouseCursor cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1)!;
    await tester.pumpWidget(app(row(child: const SizedBox(height: 50))));
    final mouse = await tester.hover(all);
    expect(cursor(), SystemMouseCursors.basic);
    await mouse.down(tester.getCenter(all));
    await mouse.moveBy(const Offset(-5, 0));
    await mouse.moveBy(const Offset(-160, 0));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('Drop'), findsOne);
    expect(cursor(), SystemMouseCursors.click);
    await mouse.down(tester.getTopLeft(all) + const Offset(30, 20));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('Drop'), findsNothing);
  });

  testWidgets('With less motion, everything only fades', (tester) async {
    tester.wantLessMotion();
    await tester.pumpWidget(app(row()));
    double opacity() => tester
        .widget<FadeTransition>(
          find.descendant(of: all, matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;
    final finger = await touch(tester);
    await finger.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(shift(tester), -100);
    await finger.up();
    await tester.pump();
    final seen = <double>{};
    while (opacity() > 0) {
      seen.add(shift(tester));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump();
    while (opacity() < 1) {
      seen.add(shift(tester));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(seen, {-100, -160});
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(shift(tester), 80);
    expect(opacity(), 1);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(done, ['Pin']);
    expect(shift(tester), 0);
    expect(find.text('Pin'), findsNothing);
  });

  testWidgets('The actions have the style of the theme and their own', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          swipeAction: Style(
            minWidth: 100,
            color: yellow,
            pressed: Style(color: green),
          ),
        ),
        row(
          endActions: [
            action('Wait', style: const Style(color: blue, turns: 0.01)),
            action('Done'),
          ],
        ),
      ),
    );
    await swipe(tester, -200);
    expect(shift(tester), -216);
    expect(lookOf(tester, 'Wait').color, blue);
    expect(lookOf(tester, 'Wait').turns, 0.01);
    expect(lookOf(tester, 'Done').color, yellow);
    expect(tester.textStyleOf('Wait').color, isNot(ink));
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Done')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(lookOf(tester, 'Done').color, green);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('A finger moves actions of any style', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          swipeAction: Style(
            motion: StyleMotion.spring(bounce: 0.4),
            hidden: Style(width: 0, margin: EdgeInsets.zero, scale: 0),
          ),
        ),
        row(),
      ),
    );
    final finger = await touch(tester);
    await finger.moveBy(const Offset(-20, 0));
    for (var way = 20.0; way < 160; way += 20) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(shift(tester), -way);
      expect(placeOf(tester, 'Drop').width, way / 2);
      // Their style can make them smaller, but they open along with the finger.
      final strip = tester.widget<SwipeStrip>(find.byType(SwipeStrip));
      expect(strip.swipe.opening.value, way / 160);
      await finger.moveBy(const Offset(-20, 0));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(shift(tester), -160);
  });

  group('While it is open,', () {
    testWidgets('there can be another action', (tester) async {
      await tester.pumpWidget(app(row(endActions: [action('Wait')])));
      await swipe(tester, -80);
      expect(shift(tester), -80);
      await tester.pumpWidget(
        app(row(endActions: [action('Wait'), action('Copy')])),
      );
      expect(shift(tester), -80);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(shift(tester), inExclusiveRange(-160, -80));
      await tester.pumpAndSettle();
      expect(shift(tester), -160);
      await tester.pumpWidget(app(row(endActions: [action('Wait')])));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(shift(tester), inExclusiveRange(-160, -80));
      await tester.pumpAndSettle();
      expect(shift(tester), -80);
      // Without any, there is nothing to see.
      await tester.pumpWidget(app(row(endActions: const [])));
      expect(find.text('Wait'), findsOne);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(shift(tester), inExclusiveRange(-80, 0));
      await tester.pumpAndSettle();
      expect(shift(tester), 0);
      expect(find.text('Wait'), findsNothing);
    });

    testWidgets('an action can get another name', (tester) async {
      Widget page(String name) => app(row(endActions: [action(name)]));
      await tester.pumpWidget(page('Wait'));
      final finger = await touch(tester);
      await finger.moveBy(const Offset(-50, 0));
      await tester.pumpAndSettle();
      await tester.pumpWidget(page('Wait for a day'));
      await tester.pumpAndSettle();
      expect(shift(tester), -50);
      await finger.up();
      var last = shift(tester);
      await tester.pump();
      while (tester.hasRunningAnimations) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((shift(tester) - last).abs(), lessThan(16));
        last = shift(tester);
      }
      expect(last, lessThan(-100));
      expect(placeOf(tester, 'Wait for a day').width, -last);
    });

    testWidgets('an action that changes the row keeps its name', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          Keeper(
            false,
            builder: (isPinned, onChanged) => row(
              startActions: [
                action(
                  isPinned ? 'Unpin' : 'Pin',
                  onPressed: () => onChanged(!isPinned),
                ),
              ],
            ),
          ),
        ),
      );
      await swipe(tester, 80);
      await tester.tap(find.text('Pin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(find.text('Pin'), findsOne);
      expect(find.text('Unpin'), findsNothing);
      await tester.pumpAndSettle();
      await swipe(tester, 80);
      expect(find.text('Unpin'), findsOne);
    });

    testWidgets('somebody can take it again', (tester) async {
      await tester.pumpWidget(app(row()));
      await tester.fling(all, const Offset(-50, 0), 900);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final place = shift(tester);
      expect(place, inExclusiveRange(-160, 0));
      final finger = await touch(tester);
      await tester.pump(const Duration(milliseconds: 100));
      final caught = shift(tester);
      await finger.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(shift(tester), caught - 10);
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(shift(tester), 0);
    });

    testWidgets('it can go away', (tester) async {
      await tester.pumpWidget(app(row()));
      final finger = await touch(tester);
      await finger.moveBy(const Offset(-250, 0));
      await tester.pump();
      await tester.pumpWidget(app(const SizedBox()));
      await finger.up();
      await tester.pumpAndSettle();
      expect(done, isEmpty);
      await tester.pumpWidget(app(row()));
      await swipe(tester, -250);
      expect(done, ['Drop']);
      await tester.pumpWidget(app(const SizedBox()));
      await tester.pump(const Duration(seconds: 2));
    });
  });

  testWidgets('A row keeps what is in it', (tester) async {
    await tester.pumpWidget(app(row()));
    final state = tester.state(box);
    await swipe(tester, -160);
    expect(tester.state(box), state);
    await swipe(tester, 160);
    expect(tester.state(box), state);
    await tester.pumpWidget(
      app(row(startActions: const [], endActions: const [])),
    );
    expect(tester.state(box), state);
    await tester.drag(all, const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(shift(tester), 0);
  });

  testWidgets('Long names and large letters have enough space', (tester) async {
    for (final textScale in [1.0, 3.0]) {
      await tester.pumpWidget(
        app(
          key: UniqueKey(),
          textScale: textScale,
          row(
            endActions: [
              for (final day in ['tomorrow', 'on Monday', 'next year'])
                action('Remind me $day'),
            ],
          ),
        ),
      );
      await swipe(tester, -330);
      // Somebody always sees some of the row, and can close it.
      expect(shift(tester), greaterThanOrEqualTo(-320));
      for (final label in ['tomorrow', 'on Monday', 'next year']) {
        final text = find.text('Remind me $label');
        final button = find.ancestor(
          of: text,
          matching: find.byType(RawButton),
        );
        expect(
          tester.getRect(button).contains(tester.getRect(text).topLeft),
          true,
        );
        expect(
          tester.getRect(button).contains(tester.getRect(text).bottomRight),
          true,
        );
      }
    }
  });
}
