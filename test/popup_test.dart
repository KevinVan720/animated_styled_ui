import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/film.dart';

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
            StyledMenuItem(label: 'Rename', onPressed: () => log.add('rename')),
            const StyledMenuItem(label: 'Move', onPressed: null),
            StyledMenuItem(
              label: 'Delete',
              onPressed: () => log.add('delete'),
              startsGroup: true,
              style: const Style(textStyle: TextStyle(color: red)),
            ),
            for (var i = 0; i < count; i++)
              StyledMenuItem(label: 'Item $i', onPressed: () => log.add('$i')),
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
          items: [StyledMenuItem(label: 'inside', onPressed: () {})],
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
          items: [StyledMenuItem(label: 'inside', onPressed: () {})],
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
          items: [StyledMenuItem(label: 'inside', onPressed: () {})],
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
              StyledMenuItem(
                label: 'By name',
                onPressed: () {},
                selected: true,
              ),
              StyledMenuItem(label: 'Reverse', onPressed: () {}),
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
          items: [
            for (final it in names) StyledMenuItem(label: it, onPressed: () {}),
          ],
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
              componentNamed(name),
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
            componentNamed(name),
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
          builder: (context) => componentNamed(name),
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

  group('A menu', () {
    /// The menu, its rows and the keys in them all have this padding.
    StyledThemeData sized(double padding) => StyledThemeData(
      motion: const StyleMotion.curve(
        Duration(milliseconds: 200),
        Curves.linear,
      ),
      menu: Style(padding: EdgeInsets.all(padding)),
      menuItem: Style(padding: EdgeInsets.all(padding)),
      kbd: Style(padding: EdgeInsets.all(padding)),
    );

    final items = [
      StyledMenuItem(
        label: 'New',
        onPressed: () {},
        shortcut: const SingleActivator(LogicalKeyboardKey.keyN, control: true),
      ),
      StyledMenuItem(label: 'Rename', onPressed: () {}, startsGroup: true),
    ];
    for (final (name, menu) in [
      (
        'a menu button',
        StyledMenuButton(items: items, child: const Text('File')),
      ),
      (
        'a menu button that opens beside it',
        StyledMenuButton(
          placement: const RawPopoverPlacement(side: RawPopoverSide.end),
          items: items,
          child: const Text('File'),
        ),
      ),
      (
        'a menu bar',
        StyledMenuBar(
          menus: [StyledMenu(label: 'File', items: items)],
        ),
      ),
      (
        'a context menu',
        StyledContextMenu(items: items, child: const Text('File')),
      ),
    ]) {
      testWidgets('of $name moves smoothly to the sizes of a new theme', (
        tester,
      ) async {
        Widget page(double padding) => app(theme: sized(padding), menu);
        await tester.pumpWidget(page(8));
        await (menu is StyledContextMenu
            ? tester.longPress(find.text('File'))
            : tester.tap(find.text('File')));
        await tester.pumpAndSettle();
        List<double> places() => [
          for (final text in ['New', 'Ctrl', 'N', 'Rename'])
            tester.getRect(find.text(text)).left,
          for (final text in ['New', 'Rename'])
            tester.getRect(find.text(text)).right,
        ];
        for (final padding in [13.0, 8.0]) {
          final way = [places()];
          await tester.pumpWidget(page(padding));
          for (var time = 0; time <= 220; time += 10) {
            way.add(places());
            await tester.pump(const Duration(milliseconds: 10));
          }
          await tester.pumpAndSettle();
          way.add(places());
          for (var i = 0; i < way.first.length; i++) {
            for (var frame = 1; frame < way.length; frame++) {
              expect(
                way[frame][i],
                // Nothing goes further than 30 in 20 frames.
                moreOrLessEquals(way[frame - 1][i], epsilon: 3),
                reason: 'place $i in frame $frame, with $padding',
              );
            }
          }
        }
      });
    }
  });

  group('A menu that closes', () {
    for (final (name, menu)
        in <(String, Widget Function(List<StyledMenuItem>))>[
          (
            'a menu button',
            (items) =>
                StyledMenuButton(items: items, child: const Text('File')),
          ),
          (
            'a menu bar',
            (items) => StyledMenuBar(
              menus: [StyledMenu(label: 'File', items: items)],
            ),
          ),
          (
            'a context menu',
            (items) =>
                StyledContextMenu(items: items, child: const Text('File')),
          ),
        ]) {
      testWidgets('keeps the items it had, in $name', (tester) async {
        final isPinned = ValueNotifier(false);
        addTearDown(isPinned.dispose);
        await tester.pumpWidget(
          app(
            ValueListenableBuilder(
              valueListenable: isPinned,
              builder: (context, value, _) => menu([
                StyledMenuItem(
                  label: value ? 'Unpin it from here' : 'Pin',
                  onPressed: () => isPinned.value = !value,
                ),
                if (!value) StyledMenuItem(label: 'Rename', onPressed: () {}),
              ]),
            ),
          ),
        );
        Future<void> open() => name == 'a context menu'
            ? tester.longPress(find.text('File'))
            : tester.tap(find.text('File'));

        await open();
        await tester.pumpAndSettle();
        final size = tester.getSize(find.byType(Surface));
        await tester.tap(find.text('Pin'));
        await tester.pump();
        expect(isPinned.value, isTrue);
        await tester.pump(const Duration(milliseconds: 30));
        // It closes, and nothing in it changes any more.
        expect(find.text('Pin'), findsOne);
        expect(find.text('Rename'), findsOne);
        expect(tester.getSize(find.byType(Surface)), size);
        await tester.pumpAndSettle();
        expect(find.byType(Surface), findsNothing);

        await open();
        await tester.pumpAndSettle();
        expect(find.text('Unpin it from here'), findsOne);
        expect(find.text('Rename'), findsNothing);
        // While it is open, it still changes.
        isPinned.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Pin'), findsOne);
      });
    }

    testWidgets('has its new items if it opens again', (tester) async {
      final isPinned = ValueNotifier(false);
      addTearDown(isPinned.dispose);
      await tester.pumpWidget(
        app(
          ValueListenableBuilder(
            valueListenable: isPinned,
            builder: (context, value, _) => StyledMenuButton(
              items: [
                StyledMenuItem(
                  label: value ? 'Unpin' : 'Pin',
                  onPressed: () => isPinned.value = !value,
                ),
              ],
              child: const Text('File'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(find.text('Pin'), findsOne);
      await tester.tap(find.text('File'));
      await tester.pump();
      expect(find.text('Unpin'), findsOne);
      await tester.pumpAndSettle();
      expect(find.text('Unpin'), findsOne);
      expect(find.text('Pin'), findsNothing);
    });
  });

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

    testWidgets('goes away smoothly when it has nothing to say any more', (
      tester,
    ) async {
      const icon = StyledGlyph(RawGlyph.add);
      final message = find.text('Something new');
      for (final (what, withTooltip) in [
        (
          'its message',
          (bool isThere) => StyledTooltip(
            message: isThere ? 'Something new' : '',
            child: const SizedBox.square(dimension: 40),
          ),
        ),
        (
          'a button',
          (bool isThere) => StyledIconButton(
            onPressed: () {},
            icon: icon,
            semanticLabel: 'Something new',
            showTooltip: isThere,
          ),
        ),
      ]) {
        Widget page({required bool isThere}) =>
            filmed(app(key: ValueKey(what), withTooltip(isThere)));
        await tester.pumpWidget(page(isThere: true));
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(const Offset(400, 300));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(message, findsOne, reason: what);
        final change = await film(
          tester,
          () => tester.pumpWidget(page(isThere: false)),
          // Its box and its text go away together.
          onFrame: (frame) {
            if (frame < 3) expect(message, findsOne, reason: what);
          },
        );
        expectSmooth(change, what);
        expect(message, findsNothing, reason: what);
        // It can come again.
        await tester.pumpWidget(page(isThere: true));
        await mouse.moveTo(Offset.zero);
        await tester.pumpAndSettle();
        await mouse.moveTo(const Offset(400, 300));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(message, findsOne, reason: what);
        await mouse.removePointer();
      }
    });

    testWidgets('can be around a button that has none of its own', (
      tester,
    ) async {
      const icon = StyledGlyph(RawGlyph.add);
      final buttons = <Widget>[
        StyledIconButton(
          onPressed: () {},
          icon: icon,
          semanticLabel: 'New',
          showTooltip: false,
        ),
        StyledButton.floating(
          onPressed: () {},
          icon: icon,
          child: const Text('New'),
        ),
      ];
      final message = find.text('Write a page');
      for (final button in buttons) {
        Widget page() => app(
          key: ValueKey(button.runtimeType),
          StyledTooltip(message: 'Write a page', child: button),
        );
        await tester.pumpWidget(page());
        final mouse = await tester.hover(find.byType(button.runtimeType));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(message, findsOne, reason: 'mouse, $button');
        await mouse.removePointer();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(message, findsNothing, reason: 'mouse, $button');

        final finger = await tester.startGesture(
          tester.getCenter(find.byType(button.runtimeType)),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(message, findsOne, reason: 'finger, $button');
        await finger.up();
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(message, findsNothing, reason: 'finger, $button');
      }
    });

    testWidgets('is there for each button with only an icon', (tester) async {
      const icon = StyledGlyph(RawGlyph.add);
      const name = 'Something new';
      final buttons = <Widget>[
        StyledIconButton(onPressed: () {}, icon: icon, semanticLabel: name),
        StyledButton.floating(
          onPressed: () {},
          icon: icon,
          semanticLabel: name,
        ),
        StyledMenuButton.icon(
          semanticLabel: name,
          items: [StyledMenuItem(label: 'Page', onPressed: () {})],
        ),
        StyledPopover.icon(
          semanticLabel: name,
          icon: icon,
          builder: (context, close) => const Text('Page'),
        ),
      ];
      for (final button in buttons) {
        await tester.pumpWidget(app(key: UniqueKey(), button));
        final mouse = await tester.hover(find.byType(button.runtimeType));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text(name), findsOne, reason: '$button');
        await mouse.removePointer();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text(name), findsNothing, reason: '$button');
      }
      // This one says it anyway.
      await tester.pumpWidget(
        app(
          StyledButton.floating(
            onPressed: () {},
            icon: icon,
            semanticLabel: name,
            child: const Text('New'),
          ),
        ),
      );
      final mouse = await tester.hover(find.byType(StyledButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(name), findsNothing);
      await mouse.removePointer();
    });

    testWidgets("isn't in front of an open menu", (tester) async {
      await tester.pumpWidget(
        app(
          StyledMenuButton.icon(
            semanticLabel: 'More',
            items: [StyledMenuItem(label: 'Page', onPressed: () {})],
          ),
        ),
      );
      final button = find.byType(StyledMenuButton);
      final place = tester.getCenter(button);
      final mouse = await tester.hover(button);
      Future<void> wait() async {
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      }

      await wait();
      expect(find.text('More'), findsOne);
      await mouse.down(place);
      await mouse.up();
      await wait();
      expect(find.text('Page'), findsOne);
      expect(find.text('More'), findsNothing);
      for (final to in [Offset.zero, place]) {
        await mouse.moveTo(to);
        await wait();
        expect(find.text('More'), findsNothing);
      }
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Page'), findsNothing);
      for (final to in [Offset.zero, place]) {
        await mouse.moveTo(to);
        await wait();
      }
      expect(find.text('More'), findsOne);
      await mouse.removePointer();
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

    testWidgets('is not heard if it only says the name again', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const StyledTooltip(
            message: 'Undo',
            child: StyledButton(onPressed: _nothing, child: Text('Undo')),
          ),
        ),
      );
      expect(tester.heard('Undo'), isSemantics(tooltip: '', isButton: true));
      semantics.dispose();
    });
  });

  for (final MapEntry(key: name, value: (opener, inside)) in {
    'a menu': (
      const StyledMenuButton(
        items: [StyledMenuItem(label: 'Rename', onPressed: _nothing)],
        child: Text('Open'),
      ),
      'Rename',
    ),
    'a menu that was a button': (
      const StyledMenuButton(
        morphs: true,
        items: [StyledMenuItem(label: 'Rename', onPressed: _nothing)],
        child: Text('Open'),
      ),
      'Rename',
    ),
    'a popover': (
      StyledPopover(
        builder: (context, close) => const Text('Hello'),
        child: const Text('Open'),
      ),
      'Hello',
    ),
    'the list of a select': (
      const StyledSelect<String>(
        hintText: 'Open',
        options: {'s': 'Small', 'l': 'Large'},
        value: null,
        onChanged: _choose,
      ),
      'Small',
    ),
  }.entries) {
    testWidgets('A tap beside $name closes it, and the next one is for the '
        'page', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          Column(
            children: [
              GestureDetector(onTap: () => taps++, child: const Text('Page')),
              const SizedBox(height: 200),
              opener,
            ],
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Page'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text(inside), findsOne);
      expect(taps, 0);
      // It is still on its way out.
      await tester.tap(find.text('Page'));
      expect(taps, 1);
      await tester.pumpAndSettle();
      expect(find.text(inside), findsNothing);
    });
  }
}

void _nothing() {}

void _choose(String? value) {}
