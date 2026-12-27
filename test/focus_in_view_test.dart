@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core_test/ui_core_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// After somebody has scrolled, the tab key brings what it goes to into view.
Future<void> _check(
  WidgetTester tester,
  Widget home, {
  double tolerance = 1,
}) async {
  await tester.pumpWidget(StyledApp(home: home));
  await tester.pump(const Duration(seconds: 1));
  final check = DesignFocusInViewCheck(tolerance: tolerance);
  expect(await tester.runDesignCheck(check), hasNoDesignProblems);
}

Iterable<Widget> _buttons(int count, {String name = 'Button'}) => [
  for (var number = 1; number <= count; number++)
    StyledButton(onPressed: () {}, child: Text('$name $number')),
];

void main() {
  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets('The tab key shows what it goes to: $name', (tester) async {
      // From the bottom of the page, the tab key has to scroll up to get to
      // what comes after the component.
      tester.resize(const Size(800, 330));
      await _check(
        tester,
        // From its button to its text, Flutter scrolls 2 pixels, so that there
        // is some space around the cursor.
        tolerance: name.startsWith('password') ? 2 : 1,
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              ..._buttons(2, name: 'Before'),
              Row(children: [Flexible(child: build())]),
              ..._buttons(8, name: 'After'),
            ],
          ),
        ),
      );
    });
  }

  for (final width in [500.0, 800.0, 1300.0]) {
    testWidgets('Also on a page beside a menu, ${width.round()} wide', (
      tester,
    ) async {
      tester.resize(Size(width, 700));
      await _check(
        tester,
        StyledAppShell(
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          destinations: const [
            StyledDestination(label: 'Home', icon: Text('h')),
            StyledDestination(label: 'Saved', icon: Text('s')),
          ],
          body: StyledScaffold(
            appBar: const StyledAppBar(title: 'Home'),
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [..._buttons(24)],
              ),
            ),
          ),
        ),
      );
    });
  }
}
