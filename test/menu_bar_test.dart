import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart';

import 'support/app.dart';

void main() {
  Widget bar(
    List<String> log, {
    TextDirection direction = TextDirection.ltr,
    StyledThemeData? theme,
    List<StyledMenu>? menus,
    Style? style,
    Style? barItemStyle,
    Style? menuStyle,
    Style? itemStyle,
    String? semanticLabel,
    bool disableAnimations = false,
  }) => app(
    direction: direction,
    theme: theme,
    disableAnimations: disableAnimations,
    isCentered: false,
    Align(
      alignment: AlignmentDirectional.topStart,
      child: StyledMenuBar(
        style: style,
        barItemStyle: barItemStyle,
        menuStyle: menuStyle,
        itemStyle: itemStyle,
        semanticLabel: semanticLabel,
        menus:
            menus ??
            [
              StyledMenu(
                label: 'File',
                items: [
                  StyledMenuItem(label: 'New', onPressed: () => log.add('new')),
                  const StyledMenuItem(label: 'Revert', onPressed: null),
                  StyledMenuItem(
                    label: 'Delete',
                    onPressed: () => log.add('delete'),
                    startsGroup: true,
                    isDestructiveAction: true,
                  ),
                ],
              ),
              StyledMenu(
                label: 'Edit',
                items: [
                  StyledMenuItem(
                    label: 'Undo',
                    onPressed: () => log.add('undo'),
                  ),
                ],
              ),
              const StyledMenu(label: 'Window', items: []),
            ],
      ),
    ),
  );

  final menu = find.byType(Surface);

  /// The box around the name of a menu.
  Style name(WidgetTester tester, String label) => tester
      .widget<Part>(
        find.ancestor(of: find.text(label), matching: find.byType(Part)).first,
      )
      .look;

  /// How open the menu is.
  double open(WidgetTester tester) => tester.widget<Surface>(menu).open!.value;

  testWidgets('A tap opens a menu, and an item does something', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(bar(log));
    expect(menu, findsNothing);
    await tester.tap(find.text('File'));
    await tester.pumpAndSettle();
    expect(find.text('New'), findsOne);
    expect(
      tester.getTopLeft(menu).dy,
      greaterThan(tester.getBottomLeft(find.text('File')).dy),
    );
    await tester.tap(find.text('Revert'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    expect(menu, findsOne);
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    expect(log, ['new']);
    expect(menu, findsNothing);

    // The same name closes it, too.
    for (final count in [1, 0]) {
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(menu, findsNWidgets(count));
    }
    // There is nothing to do in here.
    await tester.tap(find.text('Window'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
  });

  testWidgets('A mouse opens the next one if one of them is open', (
    tester,
  ) async {
    await tester.pumpWidget(bar([]));
    final mouse = await tester.hover(find.text('File'));
    expect(menu, findsNothing);
    await mouse.down(tester.getCenter(find.text('File')));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('New'), findsOne);
    await mouse.moveTo(tester.getCenter(find.text('Edit')));
    await tester.pumpAndSettle();
    expect(find.text('New'), findsNothing);
    expect(find.text('Undo'), findsOne);
  });

  testWidgets('One can see which menu is open, wherever the mouse is', (
    tester,
  ) async {
    await tester.pumpWidget(
      bar(
        [],
        barItemStyle: const Style(selected: Style(color: blue)),
      ),
    );
    expect(name(tester, 'File').color, isNot(blue));
    final mouse = await tester.hover(find.text('File'));
    await mouse.down(tester.getCenter(find.text('File')));
    await mouse.up();
    for (final place in [
      tester.getCenter(find.text('File')),
      const Offset(700, 500),
      tester.getCenter(find.text('Window')),
    ]) {
      await mouse.moveTo(place);
      await tester.pumpAndSettle();
      expect(menu, findsOne);
      expect(name(tester, 'File').color, blue);
      expect(name(tester, 'Edit').color, isNot(blue));
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(name(tester, 'File').color, isNot(blue));
    await tester.pumpAndSettle();
  });

  for (final direction in TextDirection.values) {
    testWidgets('The keyboard works in it, ${direction.name}', (tester) async {
      final log = <String>[];
      final (next, back) = direction == TextDirection.ltr
          ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
          : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
      Finder focused() => find.byWidgetPredicate(
        (widget) => widget is Part && widget.look.side != null,
      );
      Finder inFocus(String label) =>
          find.descendant(of: focused(), matching: find.text(label));

      await tester.pumpWidget(bar(log, direction: direction));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(inFocus('File'), findsOne);
      await tester.pressKey(next);
      expect(inFocus('Edit'), findsOne);
      expect(menu, findsNothing);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(find.text('Undo'), findsOne);
      await tester.pressKey(back);
      expect(find.text('Undo'), findsNothing);
      expect(find.text('New'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(menu, findsNothing);
      expect(inFocus('File'), findsOne);

      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD, character: 'd');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['delete']);
      expect(menu, findsNothing);
      expect(inFocus('File'), findsOne);
    });
  }

  testWidgets('It is on the other side, right to left', (tester) async {
    await tester.pumpWidget(bar([], direction: TextDirection.rtl));
    expect(
      tester.getCenter(find.text('File')).dx,
      greaterThan(tester.getCenter(find.text('Edit')).dx),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopRight(menu).dx,
      moreOrLessEquals(
        tester
            .getTopRight(
              find.ancestor(
                of: find.text('Edit'),
                matching: find.byType(RawButton),
              ),
            )
            .dx,
      ),
    );
  });

  group('A menu opens as its style says', () {
    const slowly = StyledThemeData(
      menu: Style(
        motion: StyleMotion.curve(Duration(seconds: 2), Curves.linear),
        hidden: Style(opacity: 0),
      ),
    );

    testWidgets('and closes with ui_core', (tester) async {
      await tester.pumpWidget(bar([], theme: slowly));
      await tester.tap(find.text('File'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(open(tester), moreOrLessEquals(0.5, epsilon: 0.02));
      await tester.pump(const Duration(milliseconds: 500));
      expect(open(tester), moreOrLessEquals(0.75, epsilon: 0.02));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      // From where it is, without a jump.
      await tester.pump();
      var last = open(tester);
      expect(last, moreOrLessEquals(0.75, epsilon: 0.02));
      while (true) {
        await tester.pump(const Duration(milliseconds: 4));
        if (menu.evaluate().isEmpty) break;
        final now = open(tester);
        expect(now, lessThanOrEqualTo(last));
        expect(last - now, lessThan(0.2));
        last = now;
      }
      expect(last, lessThan(0.1));
    });

    testWidgets('also if somebody opens it again on its way', (tester) async {
      await tester.pumpWidget(bar([]));
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('File'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(open(tester), inExclusiveRange(0, 1));
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOne);
      expect(open(tester), 1);
    });
  });

  testWidgets('Each part has a style of its own', (tester) async {
    await tester.pumpWidget(
      bar(
        [],
        style: const Style(
          color: yellow,
          margin: EdgeInsets.all(20),
          padding: EdgeInsets.all(5),
        ),
        barItemStyle: const Style(
          minHeight: 50,
          focused: Style(side: BorderSide(color: red, width: 3)),
        ),
        menuStyle: const Style(color: green),
        itemStyle: const Style(minHeight: 60),
      ),
    );
    expect(tester.lookIn(find.byType(StyledMenuBar)).color, yellow);
    final box = find
        .ancestor(of: find.text('File'), matching: find.byType(Part))
        .first;
    expect(tester.getSize(box).height, 50);
    expect(tester.getTopLeft(box), const Offset(25, 25));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(name(tester, 'File').side, const BorderSide(color: red, width: 3));
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.widget<Surface>(menu).look.color, green);
    expect(
      tester
          .getSize(
            find
                .ancestor(of: find.text('New'), matching: find.byType(Part))
                .first,
          )
          .height,
      60,
    );
  });

  testWidgets('A finger can also tap a little below a name', (tester) async {
    await tester.pumpWidget(bar([]));
    final box = tester.getRect(
      find.ancestor(of: find.text('File'), matching: find.byType(Part)).first,
    );
    expect(box.height, 32);
    await tester.tapAt(box.bottomCenter + const Offset(0, 3));
    await tester.pumpAndSettle();
    expect(menu, findsOne);
  });

  for (final direction in TextDirection.values) {
    testWidgets('It has more lines in a narrow window, ${direction.name}', (
      tester,
    ) async {
      tester.resize(const Size(180, 500));
      await tester.pumpWidget(bar([], direction: direction));
      expect(tester.takeException(), isNull);
      final [file, edit, window] = [
        for (final label in ['File', 'Edit', 'Window'])
          tester.getCenter(find.text(label)),
      ];
      expect(edit.dy, file.dy);
      expect(window.dy, greaterThan(file.dy));
      expect(edit.dx > file.dx, direction == TextDirection.ltr);
    });
  }

  testWidgets('It can change while a menu is open', (tester) async {
    StyledMenu menuWith(String label, List<String> items) => StyledMenu(
      label: label,
      items: [
        for (final item in items) StyledMenuItem(label: item, onPressed: () {}),
      ],
    );
    await tester.pumpWidget(
      bar(
        [],
        menus: [
          menuWith('File', ['New']),
          menuWith('Edit', ['Undo']),
        ],
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      bar(
        [],
        menus: [
          menuWith('File', ['New']),
          menuWith('Edit', ['Undo', 'Redo']),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Redo'), findsOne);

    await tester.pumpWidget(
      bar(
        [],
        menus: [
          menuWith('File', ['New']),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    await tester.tap(find.text('File'));
    await tester.pumpAndSettle();
    expect(find.text('New'), findsOne);
    await tester.pumpWidget(bar([], menus: const []));
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A screen reader hears what it is and what is in it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(bar(log));
    expect(find.semantics.byLabel('Menu bar'), findsOne);
    await tester.pumpWidget(bar(log, semanticLabel: 'Commands'));
    expect(find.semantics.byLabel('Commands'), findsOne);
    expect(
      tester.heard('File'),
      isSemantics(
        label: 'File',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    expect(tester.heard('Window'), isSemantics(isEnabled: false));

    tester.semantics.tap(find.semantics.byLabel('File'));
    await tester.pumpAndSettle();
    expect(
      tester.heard('New'),
      isSemantics(label: 'New', isButton: true, isEnabled: true),
    );
    expect(tester.heard('Revert'), isSemantics(isEnabled: false));
    tester.semantics.tap(find.semantics.byLabel('New'));
    await tester.pumpAndSettle();
    expect(log, ['new']);
    semantics.dispose();
  });

  testWidgets('A right click on a name does nothing', (tester) async {
    await tester.pumpWidget(bar([]));
    await tester.tap(find.text('File'), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
  });
}
