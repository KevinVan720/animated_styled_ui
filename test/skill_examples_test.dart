import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/skill/app_page.dart';
import 'support/skill/expenses_page.dart';
import 'support/skill/invite_form.dart';
import 'support/skill/looks.dart';
import 'support/skill/moving.dart';
import 'support/skill/trip.dart';

/// The examples in the skill for coding agents do what it says about them.
void main() {
  Widget app(Widget home) => StyledApp(
    theme: const StyledThemeData(motion: StyleMotion.none),
    home: home,
  );

  void resize(WidgetTester tester, double width) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
  }

  group('The form', () {
    late List<String> sent;
    late String? answer;

    Future<void> show(WidgetTester tester) async {
      sent = [];
      answer = null;
      await tester.pumpWidget(
        app(
          InviteForm(
            invite: (email, role) async {
              sent.add('$email $role');
              await Future<void>.delayed(const Duration(seconds: 1));
              return answer;
            },
          ),
        ),
      );
    }

    final email = find.widgetWithText(StyledTextField, 'Email');
    final button = find.widgetWithText(StyledButton, 'Invite');

    /// Whether the focus is on this, or on something in it.
    bool isFocused(Finder finder) {
      final box = finder.evaluate().single.renderObject! as RenderBox;
      return (box.localToGlobal(Offset.zero) & box.size).contains(
        FocusManager.instance.primaryFocus!.rect.center,
      );
    }

    Future<void> fillIn(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(EditableText), text);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(isFocused(find.byType(StyledSelect<String>)), isTrue);
      await tester.tap(find.text('Choose one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Only look').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('They know that I invite them'));
      await tester.pumpAndSettle();
    }

    testWidgets('goes to what is wrong, one after the other', (tester) async {
      await show(tester);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('An email has an @ in it.'), findsOne);
      expect(find.text('Please choose one.'), findsOne);
      expect(find.text('Please check this first.'), findsOne);
      expect(isFocused(email), isTrue);

      await tester.enterText(find.byType(EditableText), 'ada@example.com');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(isFocused(find.byType(StyledSelect<String>)), isTrue);

      await tester.tap(find.text('Choose one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add expenses').last);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(isFocused(find.byType(StyledCheckbox)), isTrue);
      expect(sent, isEmpty);
    });

    testWidgets('is sent once, also if somebody is impatient', (tester) async {
      await show(tester);
      await fillIn(tester, 'ada@example.com');
      for (var i = 0; i < 9 && !isFocused(button); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.widget<StyledButton>(button).busy, isTrue);
        expect(isFocused(button), isTrue);
      }
      expect(sent, ['ada@example.com read']);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<StyledButton>(button).busy, isFalse);
      expect(find.text('ada@example.com gets an invitation.'), findsOne);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('shows what only the server knows', (tester) async {
      const error = 'They are already here.';
      await show(tester);
      await fillIn(tester, 'taken@example.com');
      answer = error;
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 500));
      // The answer belongs to this email.
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.readOnly, isTrue);
      expect(find.text(error), findsNothing);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(field.widget.readOnly, isFalse);
      expect(find.text(error), findsOne);
      expect(isFocused(email), isTrue);
      expect(sent, hasLength(1));

      await tester.enterText(find.byType(EditableText), 'free@example.com');
      await tester.pumpAndSettle();
      expect(find.text(error), findsNothing);
      answer = null;
      await tester.tap(button);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(sent.last, 'free@example.com read');
      expect(find.text('free@example.com gets an invitation.'), findsOne);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });

  group('The frame of a page', () {
    Widget page({List<Widget> actions = const [], Widget? footer}) => app(
      AppPage(
        title: 'Page',
        actions: actions,
        footer: footer,
        aside: Column(
          children: [
            for (final name in ['Aside 1', 'Aside 2'])
              StyledButton(onPressed: () {}, child: Text(name)),
          ],
        ),
        child: Column(
          children: [
            const StyledTextField(labelText: 'Name'),
            for (final name in ['Main 1', 'Main 2'])
              StyledButton(onPressed: () {}, child: Text(name)),
          ],
        ),
      ),
    );

    Rect place(WidgetTester tester, String text) =>
        tester.getRect(find.text(text));

    testWidgets('has two columns in a wide window, unless the letters are '
        'large', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final (width, scale, isWide) in [
        (1440.0, 1.0, true),
        (1000.0, 1.0, true),
        (800.0, 1.0, false),
        (1000.0, 2.0, false),
        (2000.0, 2.0, true),
      ]) {
        resize(tester, width);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(page());
        await tester.pumpAndSettle();
        final main = place(tester, 'Main 1');
        final aside = place(tester, 'Aside 1');
        isWide
            ? expect(aside.left, greaterThan(main.right))
            : expect(aside.bottom, lessThan(main.top));
      }
    });

    testWidgets('keeps what somebody has typed if it gets wider', (
      tester,
    ) async {
      resize(tester, 1000);
      await tester.pumpWidget(page());
      await tester.enterText(find.byType(EditableText), 'Ada');
      for (final width in [500.0, 1200.0]) {
        resize(tester, width);
        await tester.pumpAndSettle();
        expect(find.text('Ada'), findsOne);
      }
    });

    testWidgets('has one column after the other for the tab key', (
      tester,
    ) async {
      for (final (width, names) in [
        (1200.0, ['Main 1', 'Main 2', 'Aside 1', 'Aside 2']),
        (500.0, ['Aside 1', 'Aside 2', 'Main 1', 'Main 2']),
      ]) {
        resize(tester, width);
        await tester.pumpWidget(page());
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        final way = <String>[];
        for (var i = 0; i < 5; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final at = FocusManager.instance.primaryFocus!.rect;
          way.addAll(
            names.where((name) => at.contains(place(tester, name).center)),
          );
        }
        expect(way, names);
      }
    });

    testWidgets('has everything on one line', (tester) async {
      for (final width in [360.0, 1440.0]) {
        resize(tester, width);
        for (final direction in TextDirection.values) {
          for (final action in [
            StyledButton(onPressed: () {}, child: const Text('Edit')),
            StyledIconButton(
              onPressed: () {},
              semanticLabel: 'Edit',
              icon: const StyledGlyph(RawGlyph.more),
            ),
          ]) {
            await tester.pumpWidget(
              Directionality(
                textDirection: direction,
                child: page(
                  actions: [action],
                  footer: StyledButton(
                    onPressed: () {},
                    child: const Text('Save'),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final footer = tester.getRect(
              find.widgetWithText(StyledButton, 'Save'),
            );
            expect(place(tester, 'Page').left, footer.left);
            final end = action is StyledButton
                ? tester.getRect(find.widgetWithText(StyledButton, 'Edit'))
                : tester.getRect(find.byType(StyledGlyph).last);
            expect(end.right, moreOrLessEquals(footer.right, epsilon: 4));
          }
        }
      }
    });
  });

  group('The look', () {
    for (final (name, theme, darkTheme) in [
      ('quiet', quiet, quietDark),
      ('soft', soft, softDark),
      ('printed', printed(), printed(isDark: true)),
      ('of underlined buttons', underlined, null),
    ]) {
      for (final brightness in Brightness.values) {
        testWidgets('$name can be read, ${brightness.name}', (tester) async {
          resize(tester, 1200);
          await tester.pumpWidget(
            StyledApp(
              theme: theme,
              darkTheme: darkTheme,
              brightness: brightness,
              home: const ExpensesPage(),
            ),
          );
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.tap(find.byType(StyledMenuButton).last);
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.pumpAndSettle(const Duration(seconds: 6));
        });
      }
    }
  });

  testWidgets('An expense comes from the sheet to the list', (tester) async {
    await tester.pumpWidget(app(const ExpensesPage()));
    expect(find.text('Coffee'), findsNothing);
    await tester.tap(find.bySemanticsLabel('New expense').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'Coffee');
    await tester.enterText(find.byType(EditableText).last, '4');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Coffee'), findsOne);
    expect(find.text('€4.00'), findsOne);
  });

  testWidgets('Every page shows what the others have changed', (tester) async {
    final trip = Trip([const Expense('Coffee', 4, day: 0)]);
    addTearDown(trip.dispose);
    await tester.pumpWidget(app(SpentSoFar(trip: trip)));
    expect(find.text('€4.00'), findsOne);
    trip.add(const Expense('Bus', 2.5, day: 1));
    await tester.pumpAndSettle();
    expect(find.text('€6.50'), findsOne);
  });
}
