@TestOn('vm')
library;

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pictures.dart';
import 'support/pixels.dart';

/// What everything looks like without a style.
void main() {
  for (final MapEntry(key: groupName, value: group) in groups.entries) {
    for (final isDark in [false, true]) {
      final page = isDark ? 'a dark page' : 'a light page';
      final file = '${groupName}_${isDark ? 'dark' : 'light'}';
      final columns = max(1, (isDark ? 1800 : 2400) ~/ group.size.width);

      if (group.onPage.isNotEmpty) {
        testWidgets('The $groupName on $page', (tester) async {
          tester.resize(group.size);
          final images = <String, Pixels>{};
          for (final MapEntry(key: name, value: build)
              in group.onPage.entries) {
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
          await expectPicture(tester, file, images, columns: columns);
        });
      }

      if (group.inFront.isNotEmpty) {
        testWidgets('The $groupName in front of $page', (tester) async {
          tester.resize(group.sizeInFront);
          final images = <String, Pixels>{};
          for (final MapEntry(key: name, value: opening)
              in group.inFront.entries) {
            await tester.pumpWidget(
              pictured(
                app(
                  key: ValueKey(name),
                  isDark: isDark,
                  isCentered: false,
                  Container(
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.all(20),
                    child: pageFor(opening),
                  ),
                ),
              ),
            );
            await opening.open(tester);
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
            await tester.pump(const Duration(seconds: 1));
            images[name] = await picture(tester);
            await tester.pump(const Duration(seconds: 5));
          }
          await expectPicture(tester, '${file}_open', images, columns: 4);
        });
      }
    }
  }
}
