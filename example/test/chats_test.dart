import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/gallery/chats.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> show(WidgetTester tester, String name) async {
    final demo = chatDemos.firstWhere((demo) => demo.name == name);
    await tester.pumpWidget(
      StyledApp(
        home: Center(
          child: SizedBox(width: 340, child: Builder(builder: demo.builder)),
        ),
      ),
    );
    await wait(tester, 1000);
  }

  testWidgets('What is in the basket goes to the end, until it is paid', (
    tester,
  ) async {
    await show(tester, 'Animated rows');
    double topOf(String item) => tester.getTopLeft(find.text(item)).dy;
    await tester.tap(find.text('Apricots'));
    await wait(tester, 1000);
    expect(topOf('Apricots'), greaterThan(topOf('Olives')));
    await tester.tap(find.text('Add something'));
    await wait(tester, 1000);
    expect(topOf('Coffee'), lessThan(topOf('Bread')));
    await tester.tap(find.text('Pay'));
    await wait(tester, 1000);
    expect(find.text('Apricots'), findsNothing);
    expect(find.text('Olives'), findsNothing);
    expect(find.text('Coffee'), findsOne);
  });

  testWidgets('The chat counts what somebody has not seen', (tester) async {
    await show(tester, 'Follow end');
    await tester.tap(find.text('Next message'));
    await wait(tester, 1000);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 120));
    await wait(tester, 1000);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Next message'));
      await wait(tester, 1000);
    }
    await tester.tap(find.text('2 new'));
    await wait(tester, 1500);
    expect(find.textContaining('new'), findsNothing);
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable).first).position,
      isA<ScrollPosition>().having((it) => it.extentAfter, 'after', 0),
    );
  });

  testWidgets('Somebody plays a voice message and records another one', (
    tester,
  ) async {
    await show(tester, 'Sound bars');
    Duration position() =>
        tester.widget<StyledSoundBars>(find.byType(StyledSoundBars)).position;
    await tester.tap(find.bySemanticsLabel('Play'));
    await wait(tester, 2000);
    expect(position().inMilliseconds, closeTo(5000, 200));
    await tester.tapAt(tester.getCenter(find.byType(StyledSoundBars)));
    await wait(tester, 1000);
    expect(position().inMilliseconds, closeTo(5500, 200));
    await tester.tap(find.bySemanticsLabel('Pause'));
    await wait(tester, 1000);
    expect(position().inMilliseconds, closeTo(5500, 200));
    // It plays to its end, and is at its start again.
    await tester.tap(find.bySemanticsLabel('Play'));
    await wait(tester, 5000);
    expect(position(), Duration.zero);

    await tester.tap(find.bySemanticsLabel('Record a new one'));
    await wait(tester, 3000);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await wait(tester, 1000);
    final bars = tester.widget<StyledSoundBars>(find.byType(StyledSoundBars));
    expect(bars.duration.inMilliseconds, closeTo(3000, 200));
    expect(bars.position, Duration.zero);
  });

  testWidgets('The work goes on until it is done', (tester) async {
    await show(tester, 'Work mark');
    List<RawWorkState> states() => [
      for (final mark in tester.widgetList<StyledWorkMark>(
        find.byType(StyledWorkMark),
      ))
        mark.state,
    ];
    final seen = {...states()};
    for (var press = 0; press < 20 && states().last != .done; press++) {
      await tester.tap(find.text('What comes next'));
      await wait(tester, 500);
      seen.addAll(states());
    }
    expect(seen, {...RawWorkState.values});
    expect({...states()}, {RawWorkState.done});
  });
}
