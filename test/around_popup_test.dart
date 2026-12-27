// The keys in a popup, and what is around its button.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

void main() {
  final popups = {
    for (final MapEntry(:key, :value) in inFront.entries)
      if (value.opener != null && !value.isModal) key: value,
  };

  /// Whether the focus is in something in front of the page.
  bool isInPopup(WidgetTester tester) {
    final page = FocusScope.of(tester.element(find.byKey(behind)));
    return FocusManager.instance.primaryFocus!.nearestScope != page;
  }

  for (final MapEntry(key: name, value: opening) in popups.entries) {
    testWidgets('No key in $name does something around it', (tester) async {
      final heard = <LogicalKeyboardKey>[];
      final typed = <LogicalKeyboardKey>[];
      await tester.pumpWidget(
        app(
          Focus(
            canRequestFocus: false,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent) heard.add(event.logicalKey);
              return KeyEventResult.ignored;
            },
            child: Shortcuts(
              shortcuts: {
                for (final key in [
                  LogicalKeyboardKey.arrowLeft,
                  LogicalKeyboardKey.arrowRight,
                  LogicalKeyboardKey.home,
                ])
                  SingleActivator(key): VoidCallbackIntent(
                    () => typed.add(key),
                  ),
              },
              child: pageFor(opening),
            ),
          ),
        ),
      );
      await opening.open(tester);
      await tester.pumpAndSettle();
      if (!isInPopup(tester)) {
        // The focus stays in a field, or somebody only looks at it.
        await tester.pressKey(LogicalKeyboardKey.tab);
        if (!isInPopup(tester)) return;
      }
      heard.clear();
      for (final key in [
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.home,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.pageDown,
        LogicalKeyboardKey.delete,
        LogicalKeyboardKey.keyX,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pump();
        expect(heard, isEmpty);
      }
      expect(typed, isEmpty);
      expect(isInPopup(tester), isTrue);
      // A shortcut of the page can still be used.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      heard.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.f1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
      expect(heard, [LogicalKeyboardKey.f1]);
    });

    // A row of a list has no space in a toolbar.
    if (name == 'swiped row') continue;

    testWidgets('The keys work in $name in a toolbar', (tester) async {
      await tester.pumpWidget(
        app(
          StyledToolbar(
            children: [
              StyledButton(onPressed: () {}, child: const Text('Pen')),
              pageFor(opening),
            ],
          ),
        ),
      );
      await opening.open(tester);
      await tester.pumpAndSettle();
      final seen = <FocusNode>{};
      for (var i = 0; i < 4; i++) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.takeException(), isNull);
        if (isInPopup(tester)) seen.add(FocusManager.instance.primaryFocus!);
      }
      final places = seen.firstOrNull?.nearestScope?.traversalDescendants;
      expect(
        seen.length,
        greaterThanOrEqualTo(places?.length.clamp(0, 2) ?? 0),
      );
    });
  }

  /// How an app can hide something that keeps its state.
  final ways = <String, Widget Function(Widget page, bool isShown)>{
    'by a Visibility': (page, isShown) =>
        Visibility(visible: isShown, maintainState: true, child: page),
    'in an IndexedStack': (page, isShown) => IndexedStack(
      index: isShown ? 0 : 1,
      children: [page, const SizedBox()],
    ),
    // This is what go_router does with its branches.
    'with its navigator': (page, isShown) => Offstage(
      offstage: !isShown,
      child: TickerMode(
        enabled: isShown,
        child: HeroControllerScope.none(
          child: Navigator(
            onGenerateRoute: (_) => StyledPageRoute<void>(builder: (_) => page),
          ),
        ),
      ),
    ),
    'by a page that is there at once': (page, isShown) =>
        HeroControllerScope.none(
          child: Navigator(
            onDidRemovePage: (_) {},
            pages: [
              _AtOnce(child: page),
              if (!isShown) const _AtOnce(child: SizedBox()),
            ],
          ),
        ),
  };

  for (final MapEntry(key: name, value: opening) in popups.entries) {
    // These are a part of what opens them.
    if (name == 'swiped row' || opening.part == 'chartReadout') continue;
    for (final MapEntry(key: way, value: hide) in ways.entries) {
      testWidgets('If the page of $name is hidden $way, both are gone', (
        tester,
      ) async {
        var pressed = 0;
        final page = Center(child: pageFor(opening));
        Widget build({bool isShown = true}) => app(
          isCentered: false,
          Column(
            children: [
              StyledButton(
                onPressed: () => pressed++,
                child: const Text('Beside'),
              ),
              Expanded(child: hide(page, isShown)),
            ],
          ),
        );
        // What is hidden keeps its place in the tree, but nobody sees it.
        final it = find.text(opening.text).hitTestable();
        await tester.pumpWidget(build());
        await tester.pumpAndSettle();
        final before = it.evaluate().length;
        await opening.open(tester);
        await tester.pumpAndSettle();
        expect(it.evaluate().length, greaterThan(before));

        await tester.pumpWidget(build(isShown: false));
        await tester.pumpAndSettle();
        expect(it, findsNothing);
        for (var times = 1; times <= 2; times++) {
          await tester.tap(find.text('Beside'));
          await tester.pumpAndSettle();
          expect(pressed, times);
        }

        // It is closed when the page comes back, and can open again. But the
        // list of a field also opens if that only gets the focus back.
        await tester.pumpWidget(build());
        await tester.pump();
        if (name.startsWith('list ')) return;
        expect(it.evaluate().length, before);
        await tester.pumpAndSettle();
        await opening.open(tester);
        await tester.pumpAndSettle();
        expect(it.evaluate().length, greaterThan(before));
      });
    }
  }

  for (final MapEntry(key: name, value: opening) in popups.entries) {
    if (name == 'swiped row' || opening.part == 'chartReadout') continue;
    testWidgets('In a popover, a press beside $name closes only that', (
      tester,
    ) async {
      tester.resize(const Size(1200, 1200));
      await tester.pumpWidget(
        app(
          isCentered: false,
          Align(
            alignment: Alignment.topLeft,
            child: StyledPopover(
              popoverStyle: const Style(width: 500, maxWidth: 500),
              builder: (context, close) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 200, child: Text('Title')),
                  pageFor(opening),
                ],
              ),
              child: const Text('Settings'),
            ),
          ),
        ),
      );
      final it = find.text(opening.text).hitTestable();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      // The first field gets the focus, which opens its list.
      await tester.tap(find.text('Title'));
      await tester.pumpAndSettle();
      final before = it.evaluate().length;
      await opening.open(tester);
      await tester.pumpAndSettle();
      expect(it.evaluate().length, greaterThan(before));
      await tester.tap(find.text('Title'));
      await tester.pumpAndSettle();
      expect(it.evaluate().length, before);
      expect(find.text('Title'), findsOne);
    });
  }

  testWidgets('In a popover, a button still closes its menu', (tester) async {
    await tester.pumpWidget(
      app(
        StyledPopover(
          builder: (context, close) => StyledMenuButton(
            items: [StyledMenuItem(label: 'One', onPressed: () {})],
            child: const Text('More'),
          ),
          child: const Text('Settings'),
        ),
      ),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    for (final isOpen in const [true, false, true, false]) {
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('One'), isOpen ? findsOne : findsNothing);
    }
  });

  testWidgets('A toolbar still is one stop for the tab key', (tester) async {
    final before = FocusNode(), after = FocusNode();
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    await tester.pumpWidget(
      app(
        Column(
          children: [
            Focus(focusNode: before, child: const Text('before')),
            StyledToolbar(
              children: [
                StyledButton(onPressed: () {}, child: const Text('Pen')),
                StyledMenuButton(
                  items: [StyledMenuItem(label: 'One', onPressed: () {})],
                  child: const Text('More'),
                ),
                StyledPopover(
                  builder: (context, close) => const Text('In it'),
                  child: const Text('Color'),
                ),
              ],
            ),
            Focus(focusNode: after, child: const Text('after')),
          ],
        ),
      ),
    );
    before.requestFocus();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.tab);
    final pen = FocusManager.instance.primaryFocus;
    // The arrow keys go to the others.
    final stops = <FocusNode?>{pen};
    for (var i = 0; i < 2; i++) {
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      stops.add(FocusManager.instance.primaryFocus);
    }
    expect(stops, hasLength(3));
    await tester.pressKey(LogicalKeyboardKey.home);
    expect(FocusManager.instance.primaryFocus, pen);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(after.hasPrimaryFocus, isTrue);
  });
}

/// A page that covers the one below it from one frame to the next, as those of
/// many apps in a browser do.
class _AtOnce extends Page<void> {
  const _AtOnce({required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => PageRouteBuilder<void>(
    settings: this,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => (settings: this, child: child).child,
  );
}
