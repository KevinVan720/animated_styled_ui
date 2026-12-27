import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_styled/stint_styled.dart';

import 'support/fonts.dart';

/// Where the middle of every text and icon is right now.
Map<Element, Offset> _places(WidgetTester tester) => {
  for (final text in find.byType(RichText).evaluate())
    if (text.renderObject case final RenderBox box when !box.size.isEmpty)
      text: box.localToGlobal(box.size.center(Offset.zero)),
};

void main() {
  setUpAll(loadFonts);

  // In a window of this width, there is only just enough space for everything
  // that is beside each other. So this is where a look with wider buttons could
  // move one of them to another line.
  const window = Size(1024, 900);

  for (final page in ['today', 'tasks', 'project', 'settings']) {
    testWidgets('On the way to another look, nothing jumps: $page', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = window;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        withFonts(
          StintStyled(
            launch: StintLaunch.fromUri(Uri.parse('/?page=$page&preset=plain')),
            repository: StintRepository(clock: () => studyMorning),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final settings = tester
          .widgetList<ListenableBuilder>(find.byType(ListenableBuilder))
          .map((builder) => builder.listenable)
          .whereType<StintSettings>()
          .first;

      for (final look in ['soft', 'print', 'cut']) {
        settings.update(() => settings.preset = look);
        await tester.pump();
        final film = [_places(tester)];
        for (var frame = 0; frame < 40; frame++) {
          await tester.pump(const Duration(milliseconds: 32));
          film.add(_places(tester));
        }
        final texts = film.first.keys.toSet();
        expect(film.last.keys.toSet(), texts, reason: 'Something is new.');
        for (final text in texts) {
          final way = (film.last[text]! - film.first[text]!).distance;
          var longest = 0.0;
          for (var i = 1; i < film.length; i++) {
            final step = (film[i][text]! - film[i - 1][text]!).distance;
            longest = math.max(longest, step);
          }
          expect(
            longest,
            lessThan(math.max(24, way * 0.4)),
            reason:
                'To $look, ${(text.widget as RichText).text.toPlainText()} '
                'jumps on its way of $way pixels.',
          );
        }
      }
    });
  }
}
