import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const left = ValueKey('first'), right = ValueKey('second');
  final fractions = <double>[];
  setUp(fractions.clear);

  /// Two parts that have 401 by 200 pixels, so 400 without the line.
  Widget show({
    Key? key,
    double width = 401,
    double height = 200,
    Axis axis = Axis.horizontal,
    double initialFraction = 0.5,
    double minFirst = 0,
    double minSecond = 0,
    TextDirection direction = TextDirection.ltr,
    Style? handleStyle,
    StyledThemeData? theme,
    String? semanticLabel,
    FocusNode? focusNode,
    bool autofocus = false,
    Widget first = const SizedBox(),
    Widget second = const SizedBox(),
  }) => app(
    key: key,
    direction: direction,
    theme: theme,
    SizedBox(
      width: width,
      height: height,
      child: StyledSplitView(
        axis: axis,
        initialFraction: initialFraction,
        minFirst: minFirst,
        minSecond: minSecond,
        onFractionChanged: fractions.add,
        handleStyle: handleStyle,
        semanticLabel: semanticLabel,
        focusNode: focusNode,
        autofocus: autofocus,
        first: KeyedSubtree(key: left, child: first),
        second: KeyedSubtree(key: right, child: second),
      ),
    ),
  );

  final view = find.byType(StyledSplitView).first;
  Rect partOf(WidgetTester tester, Key key) =>
      tester.getRect(find.byKey(key)).shift(-tester.getTopLeft(view));
  double widthOf(WidgetTester tester, Key key) =>
      partOf(tester, key).size.width;

  /// The middle of the line, on the screen.
  Offset line(WidgetTester tester) {
    final part = tester.getRect(find.byKey(left));
    return part.centerRight + const Offset(0.5, 0);
  }

  testWidgets('Both parts share the space', (tester) async {
    await tester.pumpWidget(show(initialFraction: 0.25));
    expect(partOf(tester, left), const Rect.fromLTWH(0, 0, 100, 200));
    expect(partOf(tester, right), const Rect.fromLTWH(101, 0, 300, 200));
    await tester.pumpWidget(show(initialFraction: 0.25, width: 601));
    expect(partOf(tester, left), const Rect.fromLTWH(0, 0, 150, 200));
    await tester.pumpWidget(
      show(
        key: const ValueKey('vertical'),
        axis: Axis.vertical,
        initialFraction: 0.25,
        height: 401,
      ),
    );
    expect(partOf(tester, left), const Rect.fromLTWH(0, 0, 401, 100));
    expect(partOf(tester, right), const Rect.fromLTWH(0, 101, 401, 300));
  });

  testWidgets('A mouse moves the line', (tester) async {
    await tester.pumpWidget(show(minFirst: 100, minSecond: 50));
    final mouse = await tester.startGesture(
      line(tester),
      kind: PointerDeviceKind.mouse,
    );
    // The first pixels say that this is a drag.
    await mouse.moveBy(const Offset(4, 0));
    await tester.pumpAndSettle();
    final start = widthOf(tester, left);
    await mouse.moveBy(const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), start + 40);
    expect(fractions.last, (start + 40) / 400);
    // It stays at the end, and comes back with the mouse.
    await mouse.moveBy(const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 350);
    await mouse.moveBy(const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), start + 40);
    await mouse.moveBy(const Offset(-400, 30));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 100);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 100);
    expect(fractions.last, 0.25);
  });

  testWidgets('The line stays below the finger', (tester) async {
    await tester.pumpWidget(show());
    final finger = await tester.startGesture(line(tester));
    for (var i = 0; i < 5; i++) {
      await finger.moveBy(const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    final before = widthOf(tester, left);
    // There is no delay any more.
    await finger.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(widthOf(tester, left), before + 10);
    await finger.up();
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), before + 10);
  });

  testWidgets('A finger can also be beside the line', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      show(
        second: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
        ),
      ),
    );
    final beside = line(tester) + const Offset(16, 0);
    await tester.tapAt(beside);
    expect(taps, 1);
    await tester.dragFrom(beside, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), greaterThan(240));
    final after = widthOf(tester, left);
    // A mouse is there for something else.
    await tester.dragFrom(
      line(tester) + const Offset(16, 0),
      const Offset(80, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), after);
  });

  testWidgets('Everything answers to the mouse again after a drag', (
    tester,
  ) async {
    MouseCursor? cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    await tester.pumpWidget(show(second: const Text('Tasks')));
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    await mouse.addPointer(location: Offset.zero);
    expect(cursor(), SystemMouseCursors.basic);
    await mouse.moveTo(line(tester));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.resizeLeftRight);
    await mouse.down(line(tester));
    await mouse.moveBy(const Offset(10, 0));
    await tester.pump();
    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.resizeLeftRight);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(cursor(), SystemMouseCursors.basic);
  });

  testWidgets('No part gets less than it needs', (tester) async {
    tester.resize(const Size(1200, 600));
    await tester.pumpWidget(
      show(initialFraction: 0.1, minFirst: 100, minSecond: 200),
    );
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 100);
    expect(tester.heard('Resize').value, '25%');
    await tester.pumpWidget(
      show(initialFraction: 0.1, minFirst: 100, minSecond: 200, width: 1101),
    );
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 110);
    // If there isn't enough for both, the first one has what it needs.
    await tester.pumpWidget(
      show(initialFraction: 0.1, minFirst: 100, minSecond: 200, width: 251),
    );
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 100);
    expect(widthOf(tester, right), 150);
    await tester.pumpWidget(show(minFirst: 100, minSecond: 200, width: 0));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 0);
    expect(tester.takeException(), null);
  });

  group('The keyboard', () {
    testWidgets('moves the line', (tester) async {
      await tester.pumpWidget(show(minFirst: 100, minSecond: 40));
      Future<double> press(LogicalKeyboardKey key) async {
        await tester.pressKey(key);
        return widthOf(tester, left);
      }

      await press(LogicalKeyboardKey.tab);
      expect(tester.heard('Resize'), isSemantics(isFocused: true));
      expect(await press(LogicalKeyboardKey.arrowRight), 208);
      expect(fractions.last, 0.52);
      expect(await press(LogicalKeyboardKey.arrowLeft), 200);
      expect(await press(LogicalKeyboardKey.home), 100);
      expect(await press(LogicalKeyboardKey.arrowLeft), 100);
      expect(await press(LogicalKeyboardKey.end), 360);
      expect(await press(LogicalKeyboardKey.enter), 100);
      expect(fractions.last, 0.25);
      expect(await press(LogicalKeyboardKey.numpadEnter), 360);
      // Whoever moves it in the meantime wants something else.
      await press(LogicalKeyboardKey.enter);
      expect(await press(LogicalKeyboardKey.arrowRight), 108);
      expect(await press(LogicalKeyboardKey.enter), 100);
      expect(await press(LogicalKeyboardKey.enter), 108);
    });

    testWidgets('goes the way that people read', (tester) async {
      await tester.pumpWidget(show(direction: TextDirection.rtl));
      expect(partOf(tester, left).right, 401);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(widthOf(tester, left), 208);
      await tester.dragFrom(
        tester.getRect(find.byKey(left)).centerLeft,
        const Offset(-60, 0),
      );
      await tester.pumpAndSettle();
      expect(widthOf(tester, left), greaterThan(240));
      expect(partOf(tester, left).right, 401);
    });

    testWidgets('goes up and down between two that are below each other', (
      tester,
    ) async {
      await tester.pumpWidget(show(axis: Axis.vertical, height: 401));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(partOf(tester, left).height, 208);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(partOf(tester, left).height, 192);
    });

    testWidgets('moves it smoothly', (tester) async {
      await tester.pumpWidget(show());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      var last = 200.0, frames = 0;
      while (last > 0) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = widthOf(tester, left);
        expect(last - now, inInclusiveRange(0, 40));
        last = now;
        frames++;
      }
      expect(frames, greaterThan(10));
      tester.wantLessMotion();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump();
      expect(widthOf(tester, left), 200);
    });

    testWidgets('goes through one part after the other', (tester) async {
      Widget buttons(String name) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, space) in [40.0, 0.0].indexed)
            Padding(
              padding: EdgeInsets.only(left: space),
              child: StyledButton(
                onPressed: () {},
                child: Text('$name $index'),
              ),
            ),
        ],
      );
      await tester.pumpWidget(
        show(first: buttons('first'), second: buttons('second')),
      );
      for (final name in [
        'first 0',
        'first 1',
        'Resize',
        'second 0',
        'second 1',
      ]) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.heard(name), isSemantics(isFocused: true));
      }
    });

    testWidgets('does not reach what nobody can see', (tester) async {
      await tester.pumpWidget(
        show(
          first: OverflowBox(
            minWidth: 0,
            maxWidth: 200,
            child: StyledButton(onPressed: () {}, child: const Text('Save')),
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.heard('Resize'), isSemantics(isFocused: true));
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressTabAtTheEnd();
      expect(tester.heard('Resize'), isSemantics(isFocused: true));
    });

    testWidgets('can start at the handle', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(show(focusNode: node, autofocus: true));
      await tester.pump();
      expect(node.hasPrimaryFocus, true);
    });
  });

  testWidgets('A screen reader can move the line', (tester) async {
    await tester.pumpWidget(
      show(
        minFirst: 190,
        semanticLabel: 'Width of the projects',
        first: const Text('Projects'),
        second: const Text('Tasks'),
      ),
    );
    await tester.pumpAndSettle();
    final handle = tester.heard('Width of the projects');
    expect(
      handle,
      isSemantics(
        isSlider: true,
        value: '50%',
        increasedValue: '52%',
        decreasedValue: '48%',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    tester.semantics.increase(find.semantics.byLabel('Width of the projects'));
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 208);
    for (var i = 0; i < 3; i++) {
      tester.semantics.decrease(
        find.semantics.byLabel('Width of the projects'),
      );
      await tester.pumpAndSettle();
    }
    expect(widthOf(tester, left), 190);
    expect(
      tester.heard('Width of the projects'),
      isSemantics(hasDecreaseAction: false),
    );
    final order = [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label,
    ];
    expect(order, ['Projects', 'Width of the projects', 'Tasks']);
  });

  testWidgets('Where nothing limits it, it is as large as both need', (
    tester,
  ) async {
    Widget box(double width, double height) =>
        SizedBox(width: width, height: height);
    Future<Size> sizeOf(Axis axis, Widget Function(Widget view) around) async {
      await tester.pumpWidget(
        app(
          around(
            StyledSplitView(
              axis: axis,
              initialFraction: 0.25,
              first: box(100, 80),
              second: box(60, 50),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSize(view);
    }

    Widget inColumn(Widget view) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [SizedBox(width: 201, child: view)],
    );
    Widget inRow(Widget view) =>
        Row(mainAxisSize: MainAxisSize.min, children: [view]);
    Widget anywhere(Widget view) => UnconstrainedBox(child: view);
    expect(await sizeOf(Axis.horizontal, inColumn), const Size(201, 80));
    expect(await sizeOf(Axis.vertical, inColumn), const Size(201, 321));
    expect((await sizeOf(Axis.horizontal, inRow)).width, 401);
    expect(await sizeOf(Axis.horizontal, anywhere), const Size(401, 80));
    expect(await sizeOf(Axis.vertical, anywhere), const Size(100, 321));
  });

  testWidgets('Its line looks like its style', (tester) async {
    await tester.pumpWidget(
      show(
        theme: const StyledThemeData(splitHandle: Style(color: red)),
        handleStyle: const Style(
          width: 5,
          height: 40,
          margin: EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );
    Rect handle() => tester
        .getRect(
          find.descendant(
            of: view,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox ||
                  widget is StyledContainer && widget.style.color == red,
            ),
          ),
        )
        .shift(-tester.getTopLeft(view));
    expect(tester.lookIn(view).color, red);
    expect(widthOf(tester, right), 401 - 21 - 190);
    expect(partOf(tester, right).left, 190 + 21);
    expect(handle().center, const Offset(200.5, 100));
    // The other one is on its side.
    await tester.pumpWidget(
      show(
        axis: Axis.vertical,
        height: 401,
        handleStyle: const Style(
          width: 5,
          height: 40,
          margin: EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(partOf(tester, right).top, 190 + 21);
    expect(tester.lookIn(view).height, 5);
    expect(tester.lookIn(view).width, 40);
  });

  testWidgets('It gets thicker under a mouse, and nothing else moves', (
    tester,
  ) async {
    await tester.pumpWidget(show());
    expect(tester.lookIn(view).width, 1);
    final mouse = await tester.hover(find.byKey(left));
    await mouse.moveTo(line(tester));
    await tester.pumpAndSettle();
    expect(tester.lookIn(view).width, 3);
    expect(widthOf(tester, left), 200);
    expect(partOf(tester, right).left, 201);
  });

  testWidgets('Its parts stay the same in another direction', (tester) async {
    Widget part(Axis axis) => show(
      axis: axis,
      height: 401,
      first: Keeper(
        0,
        builder: (value, onChanged) => StyledButton(
          onPressed: () => onChanged(value + 1),
          child: Text('$value'),
        ),
      ),
    );
    await tester.pumpWidget(part(Axis.horizontal));
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(part(Axis.vertical));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOne);
    expect(partOf(tester, left), const Rect.fromLTWH(0, 0, 401, 200));
  });

  testWidgets('Nobody has the line any more after it has turned', (
    tester,
  ) async {
    var taps = 0;
    Widget page(Axis axis) => show(
      axis: axis,
      second: Align(
        alignment: Alignment.bottomRight,
        child: GestureDetector(onTap: () => taps++, child: const Text('Tasks')),
      ),
    );
    double thickness() => tester.lookIn(view).height!;
    await tester.pumpWidget(page(Axis.horizontal));
    for (final kind in const [
      PointerDeviceKind.touch,
      PointerDeviceKind.mouse,
    ]) {
      await tester.pumpWidget(page(Axis.horizontal));
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(line(tester), kind: kind);
      await finger.moveBy(const Offset(40, 0));
      await finger.moveBy(const Offset(40, 0));
      await tester.pump();
      // Somebody turns a tablet.
      await tester.pumpWidget(page(Axis.vertical));
      await finger.moveBy(const Offset(40, 40));
      await finger.moveTo(Offset.zero);
      await finger.up();
      await tester.pumpAndSettle();
      expect(thickness(), 1);
      await tester.tap(find.text('Tasks'));
      if (kind == PointerDeviceKind.mouse) await finger.removePointer();
    }
    expect(taps, 2);
  });

  testWidgets('It can turn while somebody only touches the line', (
    tester,
  ) async {
    // The finger can still tap on what is around it.
    Widget page(Axis axis) => GestureDetector(
      onTap: () {},
      child: show(axis: axis),
    );
    await tester.pumpWidget(page(Axis.horizontal));
    final finger = await tester.startGesture(line(tester));
    await tester.pumpWidget(page(Axis.vertical));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
    expect(fractions, isEmpty);
  });

  testWidgets('It can go away while somebody moves the line', (tester) async {
    await tester.pumpWidget(show());
    final finger = await tester.startGesture(line(tester));
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(40, 0));
    await tester.pump();
    await tester.pumpWidget(app(const Text('empty')));
    await finger.moveBy(const Offset(40, 0));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
    expect(find.byType(MouseRegion).evaluate().length, lessThan(3));
  });

  testWidgets('Another one in it makes three parts', (tester) async {
    await tester.pumpWidget(
      show(
        width: 602,
        initialFraction: 200 / 601,
        second: const StyledSplitView(
          first: SizedBox(key: ValueKey('middle')),
          second: SizedBox(key: ValueKey('last')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(widthOf(tester, left), 200);
    expect(widthOf(tester, const ValueKey('middle')), 200);
    expect(widthOf(tester, const ValueKey('last')), 200);
  });
}
