// Going back on a phone: with the button of Android, and with a swipe.

@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

final _android = TargetPlatformVariant.only(TargetPlatform.android);

/// These go away on their own, or somebody has only looked at them.
const _isNotOpen = {
  'name of a point',
  'number of a cell',
  'numbers of a bar chart',
  'numbers of a line chart',
  'swiped row',
  'toast',
  'tooltip',
};

void main() {
  final page = find.byKey(behind);

  Future<void> pressButton(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Swipes from the left side of the screen for some [time].
  ///
  /// Android takes the finger away from the app as soon as it knows what this
  /// is. When the finger goes up, it says that somebody goes back.
  Future<void> swipe(
    WidgetTester tester, {
    Duration time = const Duration(milliseconds: 150),
    bool isTurnedAround = false,
  }) async {
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final finger = await tester.startGesture(Offset(2, height / 2));
    await tester.pump();
    await finger.moveBy(const Offset(20, 0));
    await tester.pump(const Duration(milliseconds: 20));
    await finger.cancel();
    await tester.pump(time);
    if (!isTurnedAround) await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Shows the second page of an app.
  Future<void> showPage(WidgetTester tester, WidgetBuilder builder) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      app(key: UniqueKey(), navigator: navigator, const Text('first')),
    );
    navigator.currentState!
        .push(
          StyledPageRoute<void>(
            builder: (context) =>
                Center(child: SizedBox(width: 340, child: builder(context))),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
  }

  /// Shows a page with something [open] on it.
  Future<void> show(WidgetTester tester, Opening opening) async {
    await showPage(tester, (_) => pageFor(opening));
    await opening.open(tester);
    await tester.pumpAndSettle();
  }

  /// Shows a page with something that can leave it with [Navigator.maybePop].
  Future<void> showLeaving(
    WidgetTester tester,
    Widget Function(VoidCallback leave) builder,
  ) => showPage(
    tester,
    (context) => KeyedSubtree(
      key: behind,
      child: builder(() => Navigator.maybePop(context)),
    ),
  );

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    if (_isNotOpen.contains(name)) continue;
    testWidgets('Going back closes the $name, and nothing else', (
      tester,
    ) async {
      for (final goBack in [
        pressButton,
        swipe,
        (WidgetTester tester) =>
            swipe(tester, time: const Duration(seconds: 1)),
      ]) {
        await show(tester, opening);
        final inside = find.textContaining(opening.text, findRichText: true);
        final count = inside.evaluate().length;
        await goBack(tester);
        expect(inside.evaluate().length, lessThan(count));
        expect(page, findsOne);
        await goBack(tester);
        expect(page, findsNothing);
      }
    }, variant: _android);

    // Dialogs and sheets stay there, too.
    testWidgets('On an iPhone, a swipe back keeps the page of the $name', (
      tester,
    ) async {
      await show(tester, opening);
      final finger = await tester.startGesture(const Offset(3, 300));
      for (var i = 0; i < 12; i++) {
        await finger.moveBy(const Offset(45, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(page, findsOne);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }

  // Most apps do that with `pop`, and nothing can keep the page then.
  group('With maybePop, an app can leave the page', () {
    const cities = {1: 'Rome', 2: 'Oslo'};
    final field = find.byType(EditableText);
    final choices =
        <String, (Finder, String, Widget Function(VoidCallback leave))>{
          'a menu': (
            find.text('More'),
            'Leave',
            (leave) => StyledMenuButton(
              items: [StyledMenuItem(label: 'Leave', onPressed: leave)],
              child: const Text('More'),
            ),
          ),
          'a select': (
            find.text('Rome'),
            'Oslo',
            (leave) => StyledSelect(
              labelText: 'City',
              options: cities,
              value: 1,
              onChanged: (_) => leave(),
            ),
          ),
          'a combobox': (
            field,
            'Oslo',
            (leave) => StyledCombobox(
              labelText: 'City',
              options: cities,
              value: null,
              onChanged: (_) => leave(),
            ),
          ),
          'a multi-select': (
            field,
            'Oslo',
            (leave) => StyledMultiSelect<int>(
              labelText: 'Cities',
              options: cities,
              values: const {},
              onChanged: (_) => leave(),
            ),
          ),
        };
    for (final MapEntry(key: name, value: (button, choice, builder))
        in choices.entries) {
      testWidgets('when somebody chooses something in $name', (tester) async {
        await showLeaving(tester, builder);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text(choice).last);
        await tester.pumpAndSettle();
        expect(page, findsNothing);
      });
    }

    testWidgets('while a finger is still on a popover', (tester) async {
      await showLeaving(
        tester,
        (leave) => StyledPopover(
          builder: (context, close) => GestureDetector(
            onLongPress: () {
              close();
              leave();
            },
            child: const Text('Hold to leave'),
          ),
          child: const Text('More'),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Hold to leave')),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(page, findsNothing);
      await finger.up();
    }, variant: _android);

    testWidgets('with a button beside an open list', (tester) async {
      await showLeaving(
        tester,
        (leave) => Column(
          mainAxisSize: MainAxisSize.min,
          verticalDirection: VerticalDirection.up,
          children: [
            StyledCombobox(
              labelText: 'City',
              options: cities,
              value: null,
              onChanged: (_) {},
            ),
            StyledButton(onPressed: leave, child: const Text('Leave')),
          ],
        ),
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.text('Oslo'), findsOne);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(page, findsNothing);
    }, variant: _android);
  });

  group('A swipe back', () {
    // Only one of the groups has one.
    final menu = inFront['menu'];
    if (menu == null) return;

    testWidgets('that somebody turns around does nothing later', (
      tester,
    ) async {
      await show(tester, menu);
      await swipe(tester, isTurnedAround: true);
      expect(find.text(menu.text), findsNothing);
      await tester.tapAt(const Offset(700, 500));
      await pressButton(tester);
      expect(page, findsNothing);
    }, variant: _android);

    testWidgets('closes the page after a tap has closed the menu', (
      tester,
    ) async {
      await show(tester, menu);
      await tester.tapAt(const Offset(700, 500));
      await tester.pump(const Duration(milliseconds: 40));
      expect(find.text(menu.text), findsOne, reason: 'It is still closing.');
      await swipe(tester);
      expect(page, findsNothing);
    }, variant: _android);

    testWidgets('only closes a popover after a press in it', (tester) async {
      await showLeaving(
        tester,
        (_) => StyledPopover(
          builder: (context, close) =>
              const SizedBox(width: 90, height: 60, child: Text('inside')),
          child: const Text('More'),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('inside'));
      await tester.pumpAndSettle();
      expect(find.text('inside'), findsOne);
      await swipe(tester);
      expect(find.text('inside'), findsNothing);
      expect(page, findsOne);
    }, variant: _android);

    testWidgets('does not leave the app', (tester) async {
      final isOurs = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            isOurs.add(call.arguments);
          }
          return null;
        },
      );
      // Until it is in front, Flutter doesn't say anything.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(app(pageFor(menu)));
      await menu.open(tester);
      await tester.pumpAndSettle();
      expect(isOurs.last, true);
      final finger = await tester.startGesture(const Offset(2, 300));
      await tester.pumpAndSettle();
      await finger.cancel();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(menu.text), findsNothing);
      // So Android asks the app, and not the home screen.
      expect(isOurs.last, true);
      await pressButton(tester);
      expect(isOurs.last, false);
    }, variant: _android);

    testWidgets('closes a menu in a dialog, and then the dialog', (
      tester,
    ) async {
      await tester.pumpWidget(app(const Text('page')));
      showStyledDialog<void>(
        context: tester.element(find.text('page')),
        title: 'dialog',
        builder: (context) => Center(child: pageFor(menu)),
      ).ignore();
      await tester.pumpAndSettle();
      await menu.open(tester);
      await tester.pumpAndSettle();
      await swipe(tester);
      expect(find.text(menu.text), findsNothing);
      expect(find.text('dialog'), findsOne);
      await swipe(tester);
      expect(find.text('dialog'), findsNothing);
      expect(find.text('page'), findsOne);
    }, variant: _android);

    testWidgets('closes a menu on a page behind a tab', (tester) async {
      await tester.pumpWidget(
        app(
          isCentered: false,
          StyledAppShell.branches(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            destinations: const [
              StyledDestination(icon: Text('1'), label: 'Home'),
              StyledDestination(icon: Text('2'), label: 'Other'),
            ],
            branches: [
              (context) => const Text('home page'),
              (context) => const Text('other page'),
            ],
          ),
        ),
      );
      Navigator.of(tester.element(find.text('home page')))
          .push(
            StyledPageRoute<void>(
              builder: (context) => Center(child: pageFor(menu)),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      await menu.open(tester);
      await tester.pumpAndSettle();
      await swipe(tester);
      expect(find.text(menu.text), findsNothing);
      expect(page, findsOne);
      await swipe(tester);
      expect(page, findsNothing);
      expect(find.text('home page'), findsOne);
    }, variant: _android);
  });
}
