import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final input = find.byType(EditableText);
  final field = find.byType(StyledNumberField);
  final computer = TargetPlatformVariant.desktop();
  final phone = TargetPlatformVariant.mobile();

  String textIn(WidgetTester tester) =>
      tester.widget<EditableText>(input).controller.text;
  bool hasFocus(WidgetTester tester) =>
      tester.widget<EditableText>(input).focusNode.hasFocus;
  // Both are at the end of the box, 40 wide.
  Offset more(WidgetTester tester) =>
      Offset(tester.getRect(field).right - 22, tester.getRect(input).center.dy);
  Offset less(WidgetTester tester) => more(tester) - const Offset(40, 0);

  Set<WidgetState> statesOf(WidgetTester tester) =>
      tester.widget<FieldBox>(find.byType(FieldBox)).states;

  /// Shows a number field, and says what the app hears from it.
  Future<List<double?>> show(
    WidgetTester tester, {
    double? value = 2,
    double? min,
    double? max,
    double step = 1,
    int? fractionDigits,
    bool Function(double? value)? takes,
    Widget? beside,
    bool autofocus = false,
    TextDirection direction = TextDirection.ltr,
  }) async {
    final told = <double?>[];
    await tester.pumpWidget(
      app(
        direction: direction,
        SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Keeper<double?>(
                value,
                builder: (value, onChanged) => StyledNumberField(
                  labelText: 'Amount',
                  hintText: 'None',
                  autofocus: autofocus,
                  value: value,
                  min: min,
                  max: max,
                  step: step,
                  fractionDigits: fractionDigits,
                  onChanged: (value) {
                    told.add(value);
                    if (takes?.call(value) ?? true) onChanged(value);
                  },
                ),
              ),
              ?beside,
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return told;
  }

  testWidgets('StyledNumberField has two buttons for its steps', (
    tester,
  ) async {
    final told = await show(tester, min: 1, max: 3);
    await tester.tapAt(more(tester));
    await tester.pumpAndSettle();
    expect((textIn(tester), tester.kept<double?>()), ('3', 3));
    // It is at its limit.
    await tester.tapAt(more(tester));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(less(tester));
      await tester.pumpAndSettle();
    }
    expect(textIn(tester), '1');
    expect(told, [3, 2, 1]);
    // Nobody has to see a keyboard for that.
    expect(hasFocus(tester), isFalse);
  });

  testWidgets('A button of a StyledNumberField at its limit looks disabled', (
    tester,
  ) async {
    await show(tester, min: 1, max: 2);
    final looks = tester.looksIn(field);
    final [lessLook, moreLook] = looks.sublist(looks.length - 2);
    expect(lessLook.opacity ?? 1, 1);
    expect(moreLook.opacity, 0.4);
  });

  testWidgets('A button of a StyledNumberField goes on while it is held', (
    tester,
  ) async {
    await show(tester, max: 9);
    final finger = await tester.startGesture(more(tester));
    await tester.pump(const Duration(milliseconds: 150));
    expect(textIn(tester), '3');
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(textIn(tester), '6');
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(textIn(tester), '9');
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 9);
  });

  testWidgets('The arrow keys change a StyledNumberField', (tester) async {
    await show(tester, value: 0.2, min: 0, step: 0.1, autofocus: true);
    expect(hasFocus(tester), isTrue);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    // Not 0.30000000000000004.
    expect((textIn(tester), tester.kept<double?>()), ('0.3', 0.3));
    await tester.pressKey(LogicalKeyboardKey.pageUp);
    expect(textIn(tester), '1');
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(textIn(tester), '1.1');
    await tester.pressKey(LogicalKeyboardKey.pageDown);
    expect(textIn(tester), '1');
    await tester.pressKey(LogicalKeyboardKey.pageDown);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(textIn(tester), '0');
  }, variant: computer);

  testWidgets('On a computer, the enter key leaves the focus in the field', (
    tester,
  ) async {
    final told = await show(tester);
    await tester.tap(input);
    await tester.enterText(input, '12');
    expect(told, isEmpty);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(told, [12]);
    expect(hasFocus(tester), isTrue);
  }, variant: computer);

  testWidgets('On a phone, the enter key closes the keyboard', (tester) async {
    final told = await show(tester);
    await tester.tap(input);
    await tester.enterText(input, '12');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(told, [12]);
    expect(hasFocus(tester), isFalse);
  }, variant: phone);

  testWidgets('A button of the app gets the number that is just typed', (
    tester,
  ) async {
    final saved = <double?>[];
    await show(
      tester,
      beside: StyledButton(
        onPressed: () => saved.add(tester.kept<double?>()),
        child: const Text('Save'),
      ),
    );
    await tester.tap(input);
    await tester.enterText(input, '12');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, [12]);
  }, variant: TargetPlatformVariant.all());

  testWidgets('Nobody can type a letter in a StyledNumberField', (
    tester,
  ) async {
    await show(tester, value: 12);
    await tester.tap(input);
    Future<void> type(String text, {TextSelection? over}) async {
      final before = tester.widget<EditableText>(input).controller;
      if (over != null) before.selection = over;
      final TextSelection(:start, :end) = before.selection;
      final now = before.text.replaceRange(start, end, text);
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: now,
          selection: TextSelection.collapsed(offset: start + text.length),
        ),
      );
      await tester.pumpAndSettle();
    }

    TextSelection from(int start, int end) =>
        TextSelection(baseOffset: start, extentOffset: end);

    await type('a', over: from(2, 2));
    expect(textIn(tester), '12');
    // It doesn't delete anything either.
    await type('a', over: from(0, 2));
    expect(textIn(tester), '12');
    await type('ab', over: from(0, 2));
    expect(textIn(tester), '12');
    // Only the number is taken out of what somebody pastes.
    await type('35 kg', over: from(0, 2));
    expect(textIn(tester).trim(), '35');
    await type(r'$1,250', over: from(0, textIn(tester).length));
    expect(textIn(tester), '1,250');
    // There are no parts of a guest.
    await type('.', over: from(5, 5));
    expect(textIn(tester), '1,250');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 1250);
  });

  testWidgets('A StyledNumberField without a number is null', (tester) async {
    final told = await show(tester);
    await tester.enterText(input, '');
    await tester.pumpAndSettle();
    expect(find.text('None'), findsOne);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(told, [null]);
    expect(find.text('None'), findsOne);
    // The first step goes to the start.
    await tester.tapAt(more(tester));
    await tester.pumpAndSettle();
    expect(told, [null, 0]);
  });

  for (final (how, leave) in <(String, Future<void> Function(WidgetTester))>[
    ('the enter key', (t) => t.testTextInput.receiveAction(.done)),
    ('a tap beside it', (t) => t.tapAt(const Offset(5, 5))),
    (
      'the focus',
      (t) async => t.widget<EditableText>(input).focusNode.unfocus(),
    ),
  ]) {
    testWidgets('An app does not have to take what a StyledNumberField tells '
        'it after $how', (tester) async {
      final told = await show(tester, takes: (value) => value != null);
      await tester.tap(input);
      await tester.enterText(input, '');
      await leave(tester);
      await tester.pumpAndSettle();
      expect(told, [null]);
      // The number is there again, and nobody hears about it.
      expect(textIn(tester), '2');
      await tester.enterText(input, '3');
      await leave(tester);
      await tester.pumpAndSettle();
      expect(textIn(tester), '3');
      expect(told, [null, 3]);
    }, variant: TargetPlatformVariant.all());
  }

  testWidgets(
    'A number that is too large looks wrong until it is the largest',
    (tester) async {
      await show(tester, min: 10, max: 99);
      bool isWrong() => statesOf(tester).contains(WidgetState.error);
      await tester.tap(input);
      // This can still get larger.
      await tester.enterText(input, '4');
      await tester.pump();
      expect(isWrong(), isFalse);
      await tester.enterText(input, '99');
      await tester.pump();
      expect(isWrong(), isFalse);
      await tester.enterText(input, '500');
      await tester.pump();
      expect(isWrong(), isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect((textIn(tester), tester.kept<double?>()), ('99', 99));
      expect(isWrong(), isFalse);
      // If there is no more, it is the smallest one.
      await tester.enterText(input, '4');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect((textIn(tester), tester.kept<double?>()), ('10', 10));
    },
  );

  testWidgets('A negative number can be too small', (tester) async {
    await show(tester, min: -20, max: -5);
    bool isWrong() => statesOf(tester).contains(WidgetState.error);
    for (final (text, wrong) in [
      ('-', false),
      ('-1', false),
      ('-12', false),
      ('-123', true),
    ]) {
      await tester.enterText(input, text);
      await tester.pump();
      expect(textIn(tester), text);
      expect(isWrong(), wrong, reason: text);
    }
  });

  testWidgets('An app can give a StyledNumberField a number that is wrong', (
    tester,
  ) async {
    await show(tester, value: 500, max: 99);
    expect(textIn(tester), '500');
    expect(statesOf(tester), contains(WidgetState.error));
    await tester.tapAt(less(tester));
    await tester.pumpAndSettle();
    expect(textIn(tester), '99');
    expect(statesOf(tester), isNot(contains(WidgetState.error)));
  });

  testWidgets('A StyledNumberField has as many decimals as it should', (
    tester,
  ) async {
    await show(tester, value: 1.25, step: 0.25, min: 0);
    await tester.enterText(input, '3.456');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 3.46);
    await tester.pumpWidget(const SizedBox());

    // The steps can be larger than what somebody can type.
    await show(tester, step: 5, fractionDigits: 1);
    await tester.enterText(input, '3.44');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 3.4);
    await tester.tapAt(more(tester));
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 5);
  });

  testWidgets('A StyledNumberField has the numbers of the language', (
    tester,
  ) async {
    await tester.pumpWidget(
      StyledApp(
        locale: const Locale('de'),
        supportedLocales: const [Locale('de')],
        home: Center(
          child: Keeper<double?>(
            1234.5,
            builder: (value, onChanged) => StyledNumberField(
              value: value,
              step: 0.1,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(textIn(tester), '1.234,5');
    await tester.enterText(input, '0,25');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect((textIn(tester), tester.kept<double?>()), ('0,3', 0.3));
  });

  testWidgets('A step starts from what is typed', (tester) async {
    final told = await show(tester);
    await tester.tap(input);
    await tester.enterText(input, '12');
    await tester.tapAt(more(tester));
    await tester.pumpAndSettle();
    expect(told, [13]);
    // Somebody can go on with the keys.
    expect(hasFocus(tester), isTrue);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(told, [13, 14]);
  }, variant: computer);

  testWidgets('A number can be very large, also if the steps are small', (
    tester,
  ) async {
    void leave() => tester.widget<EditableText>(input).focusNode.unfocus();
    await show(tester, step: 0.01);
    await tester.enterText(input, '123456789012345');
    leave();
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 123456789012345);
    // This is the smallest step that such a number can still have.
    await tester.tapAt(more(tester));
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 123456789012345.1);
    // The steps are as small as before once the number is.
    await tester.tap(input);
    await tester.enterText(input, '99999999999999');
    await tester.pump();
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(tester.kept<double?>(), 99999999999999.1);
    await tester.enterText(input, '7');
    leave();
    await tester.pumpAndSettle();
    await tester.tapAt(less(tester));
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 6.99);
    await tester.pumpWidget(const SizedBox());

    // An app can also have such a number. It still has as many decimals.
    await show(tester, value: 123456789012345, step: 0.01);
    expect(textIn(tester), '123,456,789,012,345');
    await tester.enterText(input, '123456789012345.67');
    leave();
    await tester.pumpAndSettle();
    expect(tester.kept<double?>(), 123456789012345.67);
    await tester.pumpWidget(const SizedBox());
    // Only its limit is so large.
    await show(tester, value: 5, step: 0.01, max: 6);
    await tester.tap(input);
    await tester.enterText(input, '123456789012345');
    await tester.pump();
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<double?>(), 5.99);
    await tester.pumpWidget(const SizedBox());
    // Every number is very large for this.
    await show(tester, value: 0.5, step: 0.00000001);
    expect(textIn(tester), '0.5');
  });

  testWidgets('An app can change the number of a StyledNumberField, also while '
      'somebody types', (tester) async {
    final told = await show(tester);
    void set(double? value) => tester
        .state<KeeperState<double?>>(find.byType(Keeper<double?>))
        .set(value);
    set(5);
    await tester.pumpAndSettle();
    expect(textIn(tester), '5');

    await tester.tap(input);
    await tester.enterText(input, '12');
    set(7);
    await tester.pumpAndSettle();
    expect((textIn(tester), hasFocus(tester)), ('7', true));
    // Back to a number that it has had before.
    await tester.enterText(input, '8');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    set(7);
    await tester.pumpAndSettle();
    expect(textIn(tester), '7');
    set(null);
    await tester.pumpAndSettle();
    expect(textIn(tester), '');
    tester.widget<EditableText>(input).focusNode.unfocus();
    await tester.pumpAndSettle();
    expect(textIn(tester), '');
    expect(told, [8]);
  });

  testWidgets('StyledNumberField can be disabled while somebody types', (
    tester,
  ) async {
    final told = <double?>[];
    Future<void> show({required bool isEnabled, double value = 2}) async {
      await tester.pumpWidget(
        app(
          StyledNumberField(
            semanticLabel: 'Amount',
            value: value,
            onChanged: isEnabled ? told.add : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final (typed, value) in [('12', 2.0), ('2', 2.0), ('12', 5.0)]) {
      await show(isEnabled: true);
      await tester.tap(input);
      await tester.enterText(input, typed);
      await tester.pump();
      await show(isEnabled: false, value: value);
      expect(hasFocus(tester), isFalse);
      // That number has never been taken.
      expect(textIn(tester), '${value.round()}');
      expect(statesOf(tester), {WidgetState.disabled});
      await tester.tapAt(more(tester));
      await tester.tap(input, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(hasFocus(tester), isFalse);
      expect(textIn(tester), '${value.round()}');
    }
    expect(told, isEmpty);
  });

  testWidgets('StyledNumberField can go away while somebody holds a button', (
    tester,
  ) async {
    await show(tester);
    final finger = await tester.startGesture(more(tester));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    expect(tester.takeException(), isNull);
  });

  testWidgets('A tap anywhere beside the buttons goes to the number', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await show(tester, direction: direction);
      final box = tester.getRect(field);
      final y = tester.getRect(input).center.dy;
      final isLeft = direction == TextDirection.ltr;
      for (final place in [
        // Beside the edge, above the text, and beside the buttons.
        Offset(isLeft ? box.left + 3 : box.right - 3, y),
        Offset(box.center.dx, y - 19),
        Offset(box.center.dx, y + 19),
        Offset(isLeft ? box.right - 86 : box.left + 86, y),
      ]) {
        expect(hasFocus(tester), isFalse);
        await tester.tapAt(place);
        await tester.pumpAndSettle();
        expect(hasFocus(tester), isTrue, reason: '$place');
        tester.widget<EditableText>(input).focusNode.unfocus();
        await tester.pumpAndSettle();
      }
      // The buttons are at the end, and the one for more is the last one.
      await tester.tapAt(Offset(isLeft ? box.right - 22 : box.left + 22, y));
      await tester.pumpAndSettle();
      expect(textIn(tester), '3');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('The box of a StyledNumberField is hovered with its buttons', (
    tester,
  ) async {
    await show(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: more(tester));
    await tester.pumpAndSettle();
    expect(statesOf(tester), {WidgetState.hovered});
    await mouse.moveTo(tester.getCenter(input));
    await tester.pumpAndSettle();
    expect(statesOf(tester), {WidgetState.hovered});
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(statesOf(tester), isEmpty);
  });

  testWidgets('A screen reader can read and change a StyledNumberField', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        Keeper<double?>(
          2,
          builder: (value, onChanged) => StyledNumberField(
            labelText: 'Weight',
            helperText: 'In the evening',
            suffixText: 'kg',
            required: true,
            value: value,
            max: 3,
            onChanged: onChanged,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final weight = RegExp('^Weight');
    expect(
      tester.heard(weight),
      isSemantics(
        label: 'Weight, required\nkg',
        value: '2',
        increasedValue: '3',
        decreasedValue: '1',
        hint: 'In the evening',
        isTextField: true,
        isEnabled: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    tester.semantics.increase(find.semantics.byLabel(weight));
    await tester.pumpAndSettle();
    expect(
      tester.heard(weight),
      isSemantics(value: '3', hasIncreaseAction: false),
    );
    semantics.dispose();
  }, variant: phone);

  testWidgets('StyledNumberField can be in a form', (tester) async {
    final form = GlobalKey<RawFormState>(), node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        RawForm(
          key: form,
          child: RawFormField<double>(
            focusNode: node,
            validator: (value) => value == null ? 'How many?' : null,
            builder: (field) => StyledNumberField(
              focusNode: node,
              value: field.value,
              onChanged: field.didChange,
              errorText: field.errorText,
            ),
          ),
        ),
      ),
    );
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('How many?'), findsOne);
    expect(hasFocus(tester), isTrue);
    expect(statesOf(tester), {WidgetState.error, WidgetState.focused});
    await tester.enterText(input, '3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(form.currentState!.submit(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('How many?'), findsNothing);
  });

  testWidgets('StyledNumberField has a style for each part', (tester) async {
    Style text(Color color) => Style(textStyle: TextStyle(color: color));
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          textField: Style(minHeight: 60),
          innerButton: Style(padding: EdgeInsets.all(2)),
        ),
        StyledNumberField(
          labelText: 'Weight',
          hintText: 'None',
          helperText: 'In the evening',
          prefixText: 'about',
          suffixText: 'kg',
          value: null,
          onChanged: (_) {},
          style: const Style(color: yellow),
          labelStyle: text(red),
          hintStyle: text(blue),
          addOnStyle: text(green),
          helperStyle: text(ink),
          buttonStyle: const Style(color: paper),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.textStyleOf('Weight').color, red);
    expect(tester.textStyleOf('None').color, blue);
    expect(tester.textStyleOf('about').color, green);
    expect(tester.textStyleOf('kg').color, green);
    expect(tester.textStyleOf('In the evening').color, ink);
    final looks = tester.looksIn(field);
    expect(
      looks,
      contains(
        isA<Style>()
            .having((look) => look.color, 'color', yellow)
            .having((look) => look.minHeight, 'minHeight', 60),
      ),
    );
    final buttons = looks.sublist(looks.length - 2);
    for (final look in buttons) {
      expect((look.color, look.padding), (paper, const EdgeInsets.all(2)));
    }
  });
}
