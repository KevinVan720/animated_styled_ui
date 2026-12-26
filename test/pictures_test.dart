@TestOn('vm')
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pictures.dart';
import 'support/pixels.dart';

/// What everything looks like without a style.
void main() {
  for (final isDark in [false, true]) {
    final page = isDark ? 'a dark page' : 'a light page';
    final file = isDark ? 'dark' : 'light';

    testWidgets('Every component on $page', (tester) async {
      tester.resize(const Size(300, 160));
      final images = <String, Pixels>{};
      for (final MapEntry(key: name, value: build) in components.entries) {
        await tester.pumpWidget(
          pictured(
            app(
              key: ValueKey(name),
              isDark: isDark,
              Padding(padding: const EdgeInsets.all(8), child: build()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        images[name] = await picture(tester);
        if (isDark) continue;
        await tester.pressKey(LogicalKeyboardKey.tab);
        images['$name with the focus'] = await picture(tester);
      }
      await expectPicture(
        tester,
        'components_$file',
        images,
        columns: isDark ? 6 : 8,
      );
    });

    testWidgets('Everything in front of $page', (tester) async {
      tester.resize(const Size(400, 320));
      final images = <String, Pixels>{};
      for (final MapEntry(key: name, value: open) in inFront.entries) {
        await tester.pumpWidget(
          pictured(
            app(
              key: ValueKey(name),
              isDark: isDark,
              isCentered: false,
              Container(
                key: behind,
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.all(20),
                child: openerOf(name),
              ),
            ),
          ),
        );
        await open(tester);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        images[name] = await picture(tester);
        await tester.pump(const Duration(seconds: 5));
      }
      await expectPicture(tester, 'in_front_$file', images, columns: 4);
    });
  }
}
