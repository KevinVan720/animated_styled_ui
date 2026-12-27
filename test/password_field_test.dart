import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final input = find.byType(EditableText);
  final field = find.byType(StyledPasswordField);
  EditableText text(WidgetTester tester) => tester.widget(input);
  // It is at the end of the box, which is 40 high.
  Offset eye(WidgetTester tester) =>
      Offset(tester.getRect(field).right - 22, tester.getRect(input).center.dy);

  testWidgets(
    'StyledPasswordField shows the password, and nothing else changes',
    (tester) async {
      final controller = TextEditingController(text: 'secret');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(StyledPasswordField(controller: controller, labelText: 'Password')),
      );
      expect(text(tester).obscureText, isTrue);
      await tester.tap(input);
      await tester.pump();
      const chosen = TextSelection(baseOffset: 2, extentOffset: 4);
      controller.selection = chosen;
      await tester.pumpAndSettle();
      final place = tester.getRect(input);

      for (final isHidden in [false, true]) {
        await tester.tapAt(eye(tester));
        await tester.pumpAndSettle();
        expect(text(tester).obscureText, isHidden);
        expect(controller.selection, chosen);
        expect(text(tester).focusNode.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);
        expect(tester.getRect(input), place);
      }
      expect(controller.text, 'secret');
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('A phone never changes a password, also while it is shown', (
    tester,
  ) async {
    await tester.pumpWidget(app(const StyledPasswordField()));
    for (final isHidden in [true, false]) {
      expect(text(tester).obscureText, isHidden);
      // An iPhone would make one long dash of two, and other quotes.
      expect(text(tester).smartDashesType, SmartDashesType.disabled);
      expect(text(tester).smartQuotesType, SmartQuotesType.disabled);
      expect(text(tester).autocorrect, isFalse);
      expect(text(tester).enableSuggestions, isFalse);
      await tester.tapAt(eye(tester));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('A key can show the password of a StyledPasswordField', (
    tester,
  ) async {
    await tester.pumpWidget(app(const StyledPasswordField()));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(text(tester).focusNode.hasFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(text(tester).focusNode.hasFocus, isFalse);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(text(tester).obscureText, isFalse);
    // The button keeps the focus, so the same key hides it again.
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(text(tester).obscureText, isTrue);
  });

  testWidgets('A password manager knows what a StyledPasswordField is for', (
    tester,
  ) async {
    for (final (isNew, hint) in [
      (false, AutofillHints.password),
      (true, AutofillHints.newPassword),
    ]) {
      await tester.pumpWidget(app(StyledPasswordField(isNew: isNew)));
      expect(text(tester).autofillHints, [hint]);
      // No keyboard should learn it.
      expect(text(tester).enableSuggestions, isFalse);
      expect(text(tester).autocorrect, isFalse);
    }
  });

  testWidgets('A screen reader hears one name for each part of it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const StyledPasswordField(
          labelText: 'Password',
          helperText: 'At least 12 characters.',
          required: true,
        ),
      ),
    );
    await tester.enterText(input, 'secret');
    await tester.pumpAndSettle();
    expect(
      tester.heard(RegExp('^Password')),
      isSemantics(
        isTextField: true,
        isObscured: true,
        hint: 'At least 12 characters.',
      ),
    );
    expect(tester.heard('Show password'), isSemantics(isButton: true));
    tester.semantics.tap(find.semantics.byLabel('Show password'));
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Show password'), findsNothing);
    expect(tester.heard('Hide password'), isSemantics(isButton: true));
    expect(
      tester.heard(RegExp('^Password')),
      isSemantics(isTextField: true, isObscured: false),
    );
    semantics.dispose();
  });

  testWidgets('A form checks a StyledPasswordField', (tester) async {
    final form = GlobalKey<RawFormState>();
    final log = <String?>[];
    await tester.pumpWidget(
      app(
        RawForm(
          key: form,
          child: StyledPasswordField(
            hintText: 'Choose one',
            validator: (text) => text!.length < 12 ? 'Too short' : null,
            onChanged: log.add,
            onSaved: (text) => log.add('saved $text'),
          ),
        ),
      ),
    );
    expect(find.text('Choose one'), findsOne);
    await tester.enterText(input, 'secret');
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('Too short'), findsOne);
    expect(text(tester).focusNode.hasFocus, isTrue);
    await tester.enterText(input, 'a long secret');
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('Too short'), findsNothing);
    expect(log, ['secret', 'a long secret', 'saved a long secret']);
  });

  testWidgets('StyledPasswordField has all that a text field has', (
    tester,
  ) async {
    final log = <String>[];
    Future<void> show({String? errorText}) async {
      await tester.pumpWidget(
        app(
          StyledPasswordField(
            semanticLabel: 'PIN',
            autofocus: true,
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.always,
            validator: (text) => text!.isEmpty ? 'Missing' : null,
            errorText: errorText,
            onEditingComplete: () => log.add('complete'),
            onSubmitted: log.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final semantics = tester.ensureSemantics();
    await show();
    expect(text(tester).focusNode.hasFocus, isTrue);
    expect(text(tester).textInputAction, TextInputAction.next);
    expect(tester.heard('PIN'), isSemantics(isTextField: true));
    expect(find.text('Missing'), findsOne);
    await tester.enterText(input, 'secret');
    await tester.pumpAndSettle();
    expect(find.text('Missing'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    expect(log, ['complete', 'secret']);
    // Only a server knows this.
    await show(errorText: 'This is wrong.');
    expect(find.text('This is wrong.'), findsOne);
    semantics.dispose();
  });

  testWidgets('StyledPasswordField can be disabled or read-only', (
    tester,
  ) async {
    Future<void> show({bool enabled = true, bool readOnly = false}) async {
      await tester.pumpWidget(
        app(StyledPasswordField(enabled: enabled, readOnly: readOnly)),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(eye(tester));
      await tester.pumpAndSettle();
    }

    await show(enabled: false);
    expect(text(tester).obscureText, isTrue);
    // Somebody can still see what they can't change.
    await show(readOnly: true);
    expect(text(tester).obscureText, isFalse);
    expect(text(tester).readOnly, isTrue);
  });

  testWidgets('StyledPasswordField can get and lose its focus node', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Future<void> show(FocusNode? node) async {
      await tester.pumpWidget(app(StyledPasswordField(focusNode: node)));
      await tester.pump();
    }

    await show(null);
    await tester.enterText(input, 'secret');
    await show(node);
    node.requestFocus();
    await tester.pump();
    expect(text(tester).focusNode, node);
    await tester.tapAt(eye(tester));
    await tester.pumpAndSettle();
    expect((text(tester).obscureText, node.hasFocus), (false, true));
    await show(null);
    expect(find.text('secret'), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('StyledPasswordField has a style for each part', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(textField: Style(minHeight: 60)),
        const StyledPasswordField(
          labelText: 'Password',
          hintText: 'Choose one',
          helperText: 'Long',
          leading: SizedBox(key: ValueKey('key'), width: 9),
          style: Style(color: yellow),
          labelStyle: Style(textStyle: TextStyle(color: red)),
          hintStyle: Style(textStyle: TextStyle(color: blue)),
          helperStyle: Style(textStyle: TextStyle(color: green)),
          buttonStyle: Style(color: ink),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('key')), findsOne);
    expect(tester.textStyleOf('Password').color, red);
    expect(tester.textStyleOf('Choose one').color, blue);
    expect(tester.textStyleOf('Long').color, green);
    final looks = tester.looksIn(field);
    expect(looks.map((look) => look.color), containsAll([yellow, ink]));
    expect(looks.map((look) => look.minHeight), contains(60));
  });
}
