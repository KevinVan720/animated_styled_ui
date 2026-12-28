import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';
import 'package:ui_core/ui_core.dart';

import 'support/edition.dart';

void main() {
  /// How many marks turn, because somebody is at work. They never stop.
  int working(WidgetTester tester) => tester
      .widgetList<RawWorkMark>(find.byType(RawWorkMark))
      .where((mark) => mark.state == RawWorkState.working)
      .length;

  for (final (name, launch) in const [
    ('Today', StintLaunch()),
    ('Tasks with an open one', StintLaunch(place: Place.tasks, detail: true)),
    ('Time', StintLaunch(place: Place.time)),
    ('Settings', StintLaunch(place: Place.settings)),
  ]) {
    testWidgets('$name comes to rest after its window changes', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(390, 900);
      await tester.pumpWidget(
        edition(launch, StintRepository(clock: () => studyMorning)),
      );
      for (final width in [390.0, 1440.0, 390.0]) {
        tester.view.physicalSize = Size(width, 900);
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          tester.binding.transientCallbackCount,
          working(tester),
          reason: 'at $width',
        );
      }
    });
  }
}
