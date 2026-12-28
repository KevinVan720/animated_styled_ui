import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/components_page.dart';
import 'package:animated_styled_ui_example/looks/looks.dart';
import 'package:animated_styled_ui_example/main.dart';
import 'package:animated_styled_ui_example/sign_up_form.dart';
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

  /// Opens a page with the bar of a phone, or at the side of a window.
  Future<void> goTo(WidgetTester tester, String page) async {
    await tester.tap(find.bySemanticsLabel(RegExp('^$page\\nTab . of 5\$')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (size, textScale) in const [
    (Size(390, 844), 1.0),
    (Size(320, 568), 1.6),
    (Size(1200, 800), 1.0),
  ]) {
    testWidgets('Every page works in every look, $size', (tester) async {
      await open(tester, size, textScale: textScale);
      final names = [for (final look in Look.all) look.name, 'Yours'];
      await goTo(tester, 'Components');
      for (final group in gallery.keys) {
        await tester.ensureVisible(find.text(group));
        await tester.tap(find.text(group));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: group);
      }
      for (final page in ['Chat', 'Components', 'Player', 'Theme', 'Shapes']) {
        await goTo(tester, page);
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

  /// The form is among the fields.
  Future<void> goToForm(WidgetTester tester) async {
    await goTo(tester, 'Components');
    await tester.tap(find.text('Fields'));
    await tester.pump(const Duration(seconds: 1));
  }

  Finder inForm(Finder finder) =>
      find.descendant(of: find.byType(SignUpForm), matching: finder);
  final send = inForm(find.widgetWithText(StyledButton, 'Sign up'));

  testWidgets('The form says what is missing', (tester) async {
    await open(tester, const Size(390, 1200));
    await goToForm(tester);
    await tester.tap(send);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Please enter your email.'), findsOne);
    expect(find.text('Please accept the terms.'), findsOne);

    Finder field(String label) => find.descendant(
      of: inForm(
        find.byWidgetPredicate(
          (it) => it is StyledTextField && it.labelText == label,
        ),
      ),
      matching: find.byType(EditableText),
    );
    await tester.enterText(field('Email'), 'ada@example.com');
    await tester.enterText(field('Password'), 'analytical');
    await tester.tap(inForm(find.text('Choose one')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Japan').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(inForm(find.text('I accept the terms')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(send);
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Sending'), findsOne);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Sent'), findsOne);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Welcome!'), findsOne);
    expect(send, findsOne);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Welcome!'), findsNothing);
  });

  testWidgets('The whole form can be scrolled above the keyboard', (
    tester,
  ) async {
    await open(tester, const Size(390, 844));
    await goToForm(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 360);
    await tester.pump();
    await tester.dragFrom(const Offset(200, 400), const Offset(0, -360));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getRect(send).bottom, lessThan(844 - 360));
  });

  testWidgets('The player goes to the next song', (tester) async {
    await open(tester, const Size(390, 844));
    await goTo(tester, 'Player');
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
    await goTo(tester, 'Theme');
    await tester.tap(find.bySemanticsLabel('Green'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('0xFF16A34A'), findsOne);
  });
}
