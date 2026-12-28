import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/gallery/texts.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> show(WidgetTester tester, String name) async {
    final demo = textDemos.firstWhere((demo) => demo.name == name);
    await tester.pumpWidget(
      StyledApp(
        home: Center(
          child: SizedBox(width: 340, child: Builder(builder: demo.builder)),
        ),
      ),
    );
    await wait(tester, 1000);
  }

  testWidgets('Each day has its weather, and Friday comes again', (
    tester,
  ) async {
    await show(tester, 'Swap');
    for (final day in ['Friday', 'Saturday', 'Sunday', 'Monday', 'Friday']) {
      expect(find.textContaining('day'), findsOne);
      expect(find.text(day), findsOne);
      await tester.tap(find.bySemanticsLabel('The next day'));
      await wait(tester, 1000);
    }
    await tester.tap(find.text('Follow'));
    await wait(tester, 1000);
    expect(find.text('Follow'), findsNothing);
    expect(find.text('Following'), findsOne);
  });

  testWidgets('Somebody likes it, and a larger boat costs more', (
    tester,
  ) async {
    await show(tester, 'Counter');
    expect(find.bySemanticsLabel('1,239'), findsOne);
    await tester.tap(find.byType(StyledButton));
    await wait(tester, 1000);
    expect(find.bySemanticsLabel('1,240'), findsOne);

    expect(find.bySemanticsLabel('74.00 €'), findsOne);
    final slider = tester.getRect(find.byType(StyledSlider));
    await tester.tapAt(slider.centerRight - const Offset(4, 0));
    await wait(tester, 1000);
    expect(find.bySemanticsLabel('222.00 €'), findsOne);
  });

  testWidgets('The answer comes again for each question', (tester) async {
    await show(tester, 'Arriving text');
    StyledArrivingText answer() =>
        tester.widget(find.byType(StyledArrivingText).last);
    final all = answer().data!;
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(StyledButton));
      await wait(tester, 1000);
      expect(all, startsWith(answer().data!));
      expect(answer().data!.length, inExclusiveRange(0, all.length));
      expect(answer().done, isFalse);
    }
    await wait(tester, 5000);
    expect((answer().data, answer().done), (all, true));

    // Nobody waits for the rest of it.
    await tester.tap(find.byType(StyledButton));
    await wait(tester, 500);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Somebody copies the command and looks at the change', (
    tester,
  ) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call case MethodCall(
          method: 'Clipboard.setData',
          arguments: {'text': final text},
        )) {
          copied.add(text);
        }
        return null;
      },
    );
    await show(tester, 'Code block');
    await tester.tap(find.bySemanticsLabel('Copy').first);
    await wait(tester, 500);
    expect(copied, ['flutter pub add animated_styled_ui']);

    int lines() => tester
        .widget<StyledCodeBlock>(find.byType(StyledCodeBlock).last)
        .lines!
        .length;
    expect(lines(), 5);
    await tester.tap(find.byType(StyledSwitch));
    await wait(tester, 1000);
    expect(lines(), 4);
    await wait(tester, 3000);
  });
}
