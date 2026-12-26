import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/looks.dart';
import 'package:animated_styled_ui_example/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const ExampleApp());
    await tester.pump(const Duration(seconds: 1));
  }

  Finder tab(String name) => find.descendant(
    of: find.byType(StyledNavigationBar),
    matching: find.text(name),
  );

  for (final (size, textScale) in const [
    (Size(390, 844), 1.0),
    (Size(320, 568), 1.6),
    (Size(1200, 800), 1.0),
  ]) {
    testWidgets('Every page works in every look, $size', (tester) async {
      await open(tester, size, textScale: textScale);
      final names = [
        for (final look in Look.all(isDark: false)) look.name,
        'Yours',
      ];
      for (final page in ['Components', 'Sign up', 'Player', 'Theme']) {
        await tester.tap(tab(page));
        await tester.pump(const Duration(seconds: 1));
        for (final name in names) {
          await tester.ensureVisible(find.text(name));
          await tester.tap(find.text(name));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull, reason: '$page, $name');
        }
        await tester.tap(find.bySemanticsLabel('Dark'));
        await tester.pump(const Duration(seconds: 1));
      }
    });
  }

  testWidgets('The form says what is missing', (tester) async {
    await open(tester, const Size(390, 1000));
    await tester.tap(tab('Sign up'));
    await tester.pump(const Duration(seconds: 1));
    final send = find.widgetWithText(StyledButton, 'Sign up');
    await tester.tap(send);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Please enter your email.'), findsOne);
    expect(find.text('Please accept the terms.'), findsOne);

    await tester.enterText(find.byType(EditableText).at(2), 'ada@example.com');
    await tester.enterText(find.byType(EditableText).at(3), 'analytical');
    await tester.tap(find.text('Choose one'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Japan'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('I accept the terms'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(send);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('One moment …'), findsOne);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Welcome!'), findsOne);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Welcome!'), findsNothing);
  });

  testWidgets('The whole form can be scrolled above the keyboard', (
    tester,
  ) async {
    await open(tester, const Size(390, 844));
    await tester.tap(tab('Sign up'));
    await tester.pump(const Duration(seconds: 1));
    tester.view.viewInsets = const FakeViewPadding(bottom: 360);
    await tester.pump();
    await tester.dragFrom(const Offset(200, 400), const Offset(0, -800));
    await tester.pump(const Duration(seconds: 1));
    final send = find.widgetWithText(StyledButton, 'Sign up');
    expect(tester.getRect(send).bottom, lessThan(844 - 360));
  });

  testWidgets('The player goes to the next song', (tester) async {
    await open(tester, const Size(390, 844));
    await tester.tap(tab('Player'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Morning Tide'), findsOne);
    await tester.tap(find.bySemanticsLabel('Play'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.bySemanticsLabel('Next song'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Glass Garden'), findsOne);
    expect(find.textContaining('0:0'), findsOne);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('A new theme is there at once', (tester) async {
    await open(tester, const Size(390, 844));
    await tester.tap(tab('Theme'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.bySemanticsLabel('Green'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('0xFF16A34A'), findsOne);
  });
}
