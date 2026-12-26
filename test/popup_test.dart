import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

void main() {
  group('StyledMenuButton', () {
    Widget more(
      List<String> log, {
      TextDirection direction = TextDirection.ltr,
      Alignment alignment = Alignment.center,
      int count = 0,
      StyledThemeData? theme,
      Style? style,
      Style? menuStyle,
    }) => app(
      direction: direction,
      theme: theme,
      isCentered: false,
      Align(
        alignment: alignment,
        child: StyledMenuButton(
          style: style,
          menuStyle: menuStyle,
          items: [
            StyledMenuItem('Rename', onPressed: () => log.add('rename')),
            const StyledMenuItem('Move', onPressed: null),
            StyledMenuItem(
              'Delete',
              onPressed: () => log.add('delete'),
              startsGroup: true,
              style: const Style(textStyle: TextStyle(color: red)),
            ),
            for (var i = 0; i < count; i++)
              StyledMenuItem('Item $i', onPressed: () => log.add('$i')),
          ],
          child: const Text('More'),
        ),
      ),
    );

    testWidgets('opens, does something, and closes', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(more(log));
      expect(find.text('Rename'), findsNothing);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOne);
      expect(tester.textStyleOf('Delete').color, red);
      await tester.tap(find.text('Move'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(log, ['rename']);
      expect(find.text('Rename'), findsNothing);
    });

    testWidgets('works with the keyboard', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(more(log));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Rename'), findsOne);
      // The first item that can be used has the focus already, and the next
      // one is disabled.
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['delete']);

      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Rename'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Rename'), findsNothing);
      // The button has the focus again.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Rename'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
    });

    testWidgets('opens beside the button, and not beside its margin', (
      tester,
    ) async {
      for (final margin in [0.0, 40.0]) {
        await tester.pumpWidget(
          more([], style: Style(margin: EdgeInsets.all(margin))),
        );
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        final button = tester.getRect(
          find.ancestor(of: find.text('More'), matching: find.byType(Part)),
        );
        final menu = tester.getRect(find.byType(Surface));
        expect(menu.top - button.bottom, 4);
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('can be disabled', (tester) async {
      for (final button in [
        StyledMenuButton(
          enabled: false,
          items: [StyledMenuItem('inside', onPressed: () {})],
          child: const Text('button'),
        ),
        const StyledMenuButton.secondary(items: [], child: Text('button')),
        StyledPopover(
          enabled: false,
          builder: (context, close) => const Text('inside'),
          child: const Text('button'),
        ),
      ]) {
        await tester.pumpWidget(app(button));
        expect(
          tester.heard('button'),
          isSemantics(hasEnabledState: true, isEnabled: false),
        );
        expect(tester.lookIn(find.byWidget(button)).opacity, lessThan(1));
        await tester.tap(find.text('button'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.text('inside'), findsNothing);
      }
    });

    testWidgets('looks like a plain button', (tester) async {
      Style lookOf(Widget button) => tester.lookIn(find.byWidget(button));
      final buttons = [
        StyledButton.plain(onPressed: () {}, child: const Text('a')),
        StyledMenuButton.plain(
          items: [StyledMenuItem('inside', onPressed: () {})],
          child: const Text('b'),
        ),
        StyledPopover.plain(
          builder: (context, close) => const Text('inside'),
          child: const Text('c'),
        ),
      ];
      const theme = StyledThemeData(
        button: Style(minHeight: 50, side: BorderSide(color: red)),
        plainButton: Style(textStyle: TextStyle(color: green)),
      );
      await tester.pumpWidget(app(theme: theme, Row(children: buttons)));
      // There is nothing around it, whatever the other buttons have.
      expect(lookOf(buttons[0]).color!.a, 0);
      expect(lookOf(buttons[0]).side, isNull);
      expect(lookOf(buttons[0]).textStyle!.color, green);
      expect(lookOf(buttons[1]), lookOf(buttons[0]));
      expect(lookOf(buttons[2]), lookOf(buttons[0]));
    });

    testWidgets('looks like a secondary button', (tester) async {
      Style lookOf(Widget button) => tester.lookIn(find.byWidget(button));
      final buttons = [
        StyledButton.secondary(onPressed: () {}, child: const Text('a')),
        StyledMenuButton.secondary(
          items: [StyledMenuItem('inside', onPressed: () {})],
          child: const Text('b'),
        ),
        StyledPopover.secondary(
          builder: (context, close) => const Text('inside'),
          child: const Text('c'),
        ),
      ];
      const theme = StyledThemeData(
        accentColor: green,
        button: Style(minHeight: 50, side: BorderSide(color: red)),
        secondaryButton: Style(color: yellow),
      );
      await tester.pumpWidget(app(theme: theme, Row(children: buttons)));
      expect(lookOf(buttons[0]).color, yellow);
      expect(lookOf(buttons[0]).minHeight, 50);
      expect(lookOf(buttons[1]), lookOf(buttons[0]));
      expect(lookOf(buttons[2]), lookOf(buttons[0]));
    });

    testWidgets('closes if somebody taps beside it', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(more(log));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(790, 590));
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsNothing);
      expect(log, isEmpty);
    });

    testWidgets('goes on at the other end, and shows it', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(more(log, count: 40));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Rename').hitTestable(), findsOne);
      expect(find.text('Item 39').hitTestable(), findsNothing);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(find.text('Item 39').hitTestable(), findsOne);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(find.text('Rename').hitTestable(), findsOne);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['rename']);
    });

    testWidgets('only says what is chosen if something is', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          StyledMenuButton(
            items: [
              StyledMenuItem('By name', onPressed: () {}, selected: true),
              StyledMenuItem('Reverse', onPressed: () {}),
            ],
            child: const Text('Sort'),
          ),
        ),
      );
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      expect(
        tester.heard('By name'),
        isSemantics(hasSelectedState: true, isSelected: true),
      );
      expect(tester.heard('Reverse'), isSemantics(hasSelectedState: false));
      semantics.dispose();
    });

    testWidgets('closes if its last item goes away', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget copied(List<String> names) => app(
        StyledMenuButton(
          items: [for (final it in names) StyledMenuItem(it, onPressed: () {})],
          child: const Text('Copied'),
        ),
      );
      await tester.pumpWidget(copied(['A link']));
      await tester.tap(find.text('Copied'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(copied([]));
      await tester.pumpAndSettle();
      expect(find.byType(Surface), findsNothing);
      await tester.pumpWidget(copied(['A link', 'A picture']));
      await tester.pumpAndSettle();
      expect(find.byType(Surface), findsNothing);
      await tester.tap(find.text('Copied'));
      await tester.pumpAndSettle();
      expect(find.text('A picture'), findsOne);
      semantics.dispose();
    });

    testWidgets('is a menu for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(more([]));
      expect(
        tester.heard('More'),
        isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(tester.heard('Rename').getSemanticsData().role.name, 'menuItem');
      expect(
        tester.heard('Move'),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      semantics.dispose();
    });

    for (final direction in TextDirection.values) {
      testWidgets('stays on the screen, ${direction.name}', (tester) async {
        for (final alignment in [
          Alignment.topLeft,
          Alignment.topRight,
          Alignment.bottomLeft,
          Alignment.bottomRight,
        ]) {
          await tester.pumpWidget(
            more([], direction: direction, alignment: alignment),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('More'));
          await tester.pumpAndSettle();
          final menu = tester.getRect(
            find.ancestor(
              of: find.text('Rename'),
              matching: find.byType(IntrinsicWidth),
            ),
          );
          expect(
            const Rect.fromLTWH(0, 0, 800, 600).intersect(menu),
            menu,
            reason: '$alignment',
          );
          final button = tester.getRect(find.byType(StyledMenuButton));
          expect(menu.overlaps(button), isFalse, reason: '$alignment');
          await tester.pressKey(LogicalKeyboardKey.escape);
          expect(find.text('Rename'), findsNothing);
        }
      });
    }

    testWidgets('scrolls if it is long', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(more(log, count: 40));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Item 39'),
        200,
        scrollable: find
            .ancestor(
              of: find.text('Rename'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Item 39'));
      await tester.pumpAndSettle();
      expect(log, ['39']);
    });

    testWidgets('stays where somebody has scrolled it', (tester) async {
      await tester.pumpWidget(more([], count: 40));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      final list = find.ancestor(
        of: find.text('Rename'),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(list.first).position
        ..jumpTo(100);
      await tester.pump();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Item 2')));
      await tester.pumpAndSettle();
      expect(position.pixels, 100);
      // The app can also change it while it is open.
      await tester.pumpWidget(more([], count: 50));
      await tester.pumpAndSettle();
      expect(position.pixels, 100);
    });

    testWidgets('has the look of its theme', (tester) async {
      await tester.pumpWidget(
        more(
          [],
          theme: const StyledThemeData(
            menu: Style(color: yellow),
            menuItem: Style(minHeight: 60),
          ),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      final looks = [
        for (final box in tester.widgetList<StyledContainer>(
          find.byType(StyledContainer),
        ))
          box.style,
      ];
      expect(looks.where((look) => look.color == yellow), isNotEmpty);
      expect(looks.where((look) => look.minHeight == 60), hasLength(3));
    });
  });

  for (final (name, opener, inside) in [
    ('menu button', 'More', 'Rename'),
    ('popover', 'Filter', 'Done'),
    ('select', 'Small', 'Large'),
  ]) {
    group('What a $name opens', () {
      Future<void> open(WidgetTester tester) async {
        await tester.tap(find.text(opener).first);
        await tester.pumpAndSettle();
        expect(find.text(inside), findsOne);
      }

      testWidgets('has a margin', (tester) async {
        Future<double> top(double margin) async {
          final style = Style(margin: EdgeInsets.only(top: margin));
          await tester.pumpWidget(
            app(
              key: ValueKey(margin),
              theme: StyledThemeData(menu: style, popover: style),
              components[name]!(),
            ),
          );
          await open(tester);
          return tester.getRect(find.text(inside)).top;
        }

        final before = await top(0);
        expect(await top(12), before + 12);
      });

      testWidgets('can unfold and fold', (tester) async {
        final semantics = tester.ensureSemantics();
        const folded = Style(hidden: Style(height: 0));
        await tester.pumpWidget(
          app(
            theme: const StyledThemeData(menu: folded, popover: folded),
            components[name]!(),
          ),
        );
        // The box around everything that is in it.
        double height() => tester
            .getSize(
              find
                  .ancestor(
                    of: find.text(inside, skipOffstage: false),
                    matching: find.byType(Part),
                  )
                  .last,
            )
            .height;
        await tester.tap(find.text(opener).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final onItsWay = height();
        await tester.pumpAndSettle();
        expect(onItsWay, inExclusiveRange(0, height()));
        await tester.tapAt(const Offset(790, 590));
        await tester.pumpAndSettle();
        expect(find.text(inside), findsNothing);
        semantics.dispose();
      });

      testWidgets('closes alone if somebody taps beside a dialog', (
        tester,
      ) async {
        await tester.pumpWidget(app(const Text('page')));
        showStyledDialog<void>(
          context: tester.element(find.text('page')),
          builder: (context) => components[name]!(),
        ).ignore();
        await tester.pumpAndSettle();
        await open(tester);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text(inside), findsNothing);
        expect(find.text(opener), findsOne);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text(opener), findsNothing);
      });
    });
  }

  group('StyledPopover', () {
    testWidgets('shows anything, and can close itself', (tester) async {
      await tester.pumpWidget(
        app(
          StyledPopover(
            builder: (context, close) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Everything about it'),
                StyledButton(onPressed: close, child: const Text('Done')),
              ],
            ),
            child: const Text('Info'),
          ),
        ),
      );
      await tester.tap(find.text('Info'));
      await tester.pumpAndSettle();
      expect(find.text('Everything about it'), findsOne);
      // A tap in it doesn't close it.
      await tester.tap(find.text('Everything about it'));
      await tester.pumpAndSettle();
      expect(find.text('Everything about it'), findsOne);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Everything about it'), findsNothing);
    });

    testWidgets('works with the keyboard', (tester) async {
      var count = 0;
      await tester.pumpWidget(
        app(
          StyledPopover(
            builder: (context, close) => StyledButton(
              onPressed: () => count++,
              child: const Text('Count'),
            ),
            child: const Text('Info'),
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Count'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(count, 1);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Count'), findsNothing);
    });

    testWidgets('changes along with the page', (tester) async {
      final text = ValueNotifier('one');
      addTearDown(text.dispose);
      await tester.pumpWidget(
        app(
          ValueListenableBuilder(
            valueListenable: text,
            builder: (context, text, _) => StyledPopover(
              builder: (context, close) => Text('It is $text'),
              child: const Text('Info'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Info'));
      await tester.pumpAndSettle();
      expect(find.text('It is one'), findsOne);
      text.value = 'two';
      await tester.pumpAndSettle();
      expect(find.text('It is two'), findsOne);
    });
  });

  group('StyledTooltip', () {
    Widget undo() => app(
      StyledTooltip(
        message: 'Undo the last change',
        child: StyledButton(
          onPressed: () {},
          semanticLabel: 'Undo',
          child: const Text('U'),
        ),
      ),
    );
    final message = find.text('Undo the last change');

    testWidgets('appears for a mouse, and goes away again', (tester) async {
      await tester.pumpWidget(undo());
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('U')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(message, findsOne);
      await mouse.moveTo(Offset.zero);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(message, findsNothing);
      await mouse.removePointer();
    });

    testWidgets('appears for a long press', (tester) async {
      await tester.pumpWidget(undo());
      final finger = await tester.startGesture(
        tester.getCenter(find.text('U')),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(message, findsOne);
      await finger.up();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(message, findsNothing);
    });

    testWidgets('appears for the keyboard', (tester) async {
      await tester.pumpWidget(undo());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(message, findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(message, findsNothing);
    });

    testWidgets('is heard along with the name', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(undo());
      expect(
        tester.heard('Undo'),
        isSemantics(tooltip: 'Undo the last change', isButton: true),
      );
      semantics.dispose();
    });
  });
}
