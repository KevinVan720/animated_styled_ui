// A sheet that is closed while a finger holds it.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const content = SizedBox(height: 300, child: Center(child: Text('In it')));
  final sheets = <String, (Offset, void Function(BuildContext context))>{
    'A side sheet': (
      const Offset(1, 0),
      (context) => showStyledSideSheet<void>(
        context: context,
        builder: (_) => content,
      ).ignore(),
    ),
    'A bottom sheet': (
      const Offset(0, 1),
      (context) => showStyledBottomSheet<void>(
        context: context,
        builder: (_) => content,
      ).ignore(),
    ),
  };

  for (final MapEntry(key: name, value: (away, show)) in sheets.entries) {
    late GlobalKey<NavigatorState> navigator;
    late int taps;

    /// An app with two pages, and a sheet that a finger pushes [by] some
    /// pixels.
    Future<TestGesture> hold(WidgetTester tester, {double by = 0}) async {
      navigator = GlobalKey();
      taps = 0;
      Widget page(String name) => Align(
        alignment: Alignment.topLeft,
        child: StyledButton(onPressed: () => taps++, child: Text(name)),
      );
      await tester.pumpWidget(
        StyledApp(navigatorKey: navigator, home: page('First')),
      );
      navigator.currentState!
          .push(StyledPageRoute<void>(builder: (_) => page('Second')))
          .ignore();
      await tester.pumpAndSettle();
      show(tester.element(find.text('Second')));
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(
        tester.getCenter(find.text('In it')),
      );
      for (var i = 1; i <= 5; i++) {
        await finger.moveBy(
          away * by / 5,
          timeStamp: Duration(milliseconds: 10 * i),
        );
      }
      await tester.pump(const Duration(milliseconds: 50));
      return finger;
    }

    /// The sheet is gone, and [page] still works.
    Future<void> expectAlive(WidgetTester tester, String page) async {
      expect(tester.takeException(), isNull);
      expect(find.text('In it'), findsNothing);
      expect(navigator.currentState!.userGestureInProgress, isFalse);
      await tester.tap(find.text(page));
      expect(taps, 1);
    }

    for (final by in [0.0, 6.0, 60.0, 250.0]) {
      testWidgets('$name closes under a finger that pushed it $by pixels', (
        tester,
      ) async {
        final finger = await hold(tester, by: by);
        navigator.currentState!.pop();
        await tester.pump(const Duration(milliseconds: 50));
        await finger.moveBy(-away * 30);
        await tester.pump(const Duration(milliseconds: 50));
        await finger.up();
        await tester.pumpAndSettle();
        // The page below is still there.
        await expectAlive(tester, 'Second');
      });
    }

    testWidgets('$name that is gone at once lets go of a finger', (
      tester,
    ) async {
      final finger = await hold(tester, by: 60);
      navigator.currentState!
          .pushAndRemoveUntil(
            StyledPageRoute<void>(
              builder: (_) => Align(
                alignment: Alignment.topLeft,
                child: StyledButton(
                  onPressed: () => taps++,
                  child: const Text('Third'),
                ),
              ),
            ),
            (_) => false,
          )
          .ignore();
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      await expectAlive(tester, 'Third');
    });

    testWidgets('$name closes with the page of a router', (tester) async {
      taps = 0;
      navigator = GlobalKey();
      final names = ValueNotifier(['First', 'Second']);
      addTearDown(names.dispose);
      await tester.pumpWidget(
        WidgetsApp(
          color: blue,
          localizationsDelegates: RawWidgetsLocalizations.delegates,
          builder: (context, _) => ValueListenableBuilder(
            valueListenable: names,
            builder: (context, names, _) => Navigator(
              key: navigator,
              onDidRemovePage: (_) {},
              pages: [
                for (final name in names)
                  StyledPage<void>(
                    key: ValueKey(name),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: StyledButton(
                        onPressed: () => taps++,
                        child: Text(name),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      show(tester.element(find.text('Second')));
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(
        tester.getCenter(find.text('In it')),
      );
      await finger.moveBy(away * 60);
      await tester.pump(const Duration(milliseconds: 50));
      names.value = ['First'];
      await tester.pump(const Duration(milliseconds: 50));
      await finger.moveBy(-away * 30);
      await tester.pump(const Duration(milliseconds: 50));
      await finger.up();
      await tester.pumpAndSettle();
      await expectAlive(tester, 'First');
    });
  }
}
