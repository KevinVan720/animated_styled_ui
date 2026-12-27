import 'dart:ui' show SemanticsValidationResult;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  final input = find.byType(EditableText);
  final field = find.byType(StyledOtpField);

  /// What is in the clipboard. The tests have none of their own.
  String? clipboard;
  setUp(() {
    clipboard = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => switch (call.method) {
            'Clipboard.getData' => {'text': clipboard},
            'Clipboard.hasStrings' => {'value': clipboard != null},
            _ => null,
          },
        );
  });

  /// The boxes, from the first digit to the last one.
  Finder boxes() => find.descendant(of: field, matching: find.byType(Part));
  List<Set<WidgetState>> statesOf(WidgetTester tester) => [
    for (final box in tester.widgetList<Part>(boxes())) box.states,
  ];
  String codeIn(WidgetTester tester) =>
      tester.widget<EditableText>(input).controller.text;
  bool hasFocus(WidgetTester tester) =>
      tester.widget<EditableText>(input).focusNode.hasFocus;

  Future<void> paste(WidgetTester tester, String text) async {
    clipboard = text;
    Actions.invoke(
      tester.widget<EditableText>(input).focusNode.context!,
      const PasteTextIntent(SelectionChangedCause.keyboard),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('StyledOtpField has a box for each digit', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      app(
        StyledOtpField(
          length: 4,
          onChanged: log.add,
          onCompleted: (code) => log.add('all $code'),
        ),
      ),
    );
    expect(boxes(), findsNWidgets(4));
    await tester.enterText(input, '12');
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOne);
    expect(find.text('2'), findsOne);
    expect(log, ['12']);
    await tester.enterText(input, '1234');
    await tester.enterText(input, '123');
    await tester.enterText(input, '1235');
    await tester.pumpAndSettle();
    expect(log, ['12', '1234', 'all 1234', '123', '1235', 'all 1235']);
    // Nothing else fits in there, and letters don't either.
    await tester.enterText(input, '12356');
    await tester.enterText(input, '12a');
    await tester.pumpAndSettle();
    expect(codeIn(tester), '12');
    expect(log.last, '12');
  });

  testWidgets('A phone knows what a StyledOtpField is for', (tester) async {
    await tester.pumpWidget(app(const StyledOtpField()));
    final EditableText(:autofillHints, :keyboardType, :enableSuggestions) =
        tester.widget(input);
    expect(autofillHints, [AutofillHints.oneTimeCode]);
    expect(keyboardType, TextInputType.number);
    expect(enableSuggestions, isFalse);
    // So this is what it does with the code from a message.
    await tester.showKeyboard(input);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: '123456'),
    );
    await tester.pumpAndSettle();
    expect(codeIn(tester), '123456');
  });

  testWidgets('Somebody can paste a code, also in place of a wrong one', (
    tester,
  ) async {
    final completed = <String>[];
    await tester.pumpWidget(
      app(StyledOtpField(autofocus: true, onCompleted: completed.add)),
    );
    await tester.pump();
    await paste(tester, '123456');
    expect(codeIn(tester), '123456');
    await paste(tester, 'Your code is 654-321.\n');
    expect(codeIn(tester), '654321');
    // Whoever has started to type it can still paste it.
    await tester.enterText(input, '1');
    await paste(tester, '123456');
    expect(codeIn(tester), '123456');
    // Without the whole code, it goes on where the cursor is.
    await tester.enterText(input, '12');
    await paste(tester, '34');
    expect(codeIn(tester), '1234');
    await paste(tester, 'abc');
    expect(codeIn(tester), '1234');
    expect(completed, ['123456', '654321', '123456']);
  }, variant: TargetPlatformVariant.all());

  testWidgets('A new code is complete, also in place of a wrong one', (
    tester,
  ) async {
    final completed = <String>[];
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var clears = false;
    await tester.pumpWidget(
      app(
        StyledOtpField(
          length: 4,
          controller: controller,
          onCompleted: (code) {
            completed.add(code);
            // Some apps let somebody start again.
            if (clears) controller.clear();
          },
        ),
      ),
    );
    // This is what a phone does with the code from a message.
    await tester.showKeyboard(input);
    Future<void> fillIn(String code) async {
      tester.testTextInput.updateEditingValue(TextEditingValue(text: code));
      await tester.pumpAndSettle();
    }

    await fillIn('1234');
    await fillIn('5678');
    expect(completed, ['1234', '5678']);
    // The last digit again.
    await fillIn('567');
    await fillIn('5679');
    expect(completed, ['1234', '5678', '5679']);
    completed.clear();
    clears = true;
    await fillIn('4321');
    await fillIn('8765');
    expect(completed, ['4321', '8765']);
    expect(codeIn(tester), isEmpty);
  });

  testWidgets('StyledOtpField takes the digits of the language', (
    tester,
  ) async {
    await tester.pumpWidget(
      const StyledApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('ar')],
        home: Center(child: StyledOtpField(length: 4)),
      ),
    );
    await tester.enterText(input, '\u0661\u0662\u0663');
    await tester.pumpAndSettle();
    expect(codeIn(tester), '123');
  });

  testWidgets('The box for the next digit has the focus', (tester) async {
    await tester.pumpWidget(app(const StyledOtpField(length: 3)));
    const focused = WidgetState.focused, filled = WidgetState.selected;
    expect(statesOf(tester), everyElement(isEmpty));
    // Any box is the whole field.
    await tester.tapAt(tester.getCenter(boxes().last));
    await tester.pumpAndSettle();
    expect(hasFocus(tester), isTrue);
    expect(statesOf(tester), [
      {focused},
      <WidgetState>{},
      <WidgetState>{},
    ]);
    await tester.enterText(input, '12');
    await tester.pumpAndSettle();
    expect(statesOf(tester), [
      {filled},
      {filled},
      {focused},
    ]);
    await tester.enterText(input, '123');
    await tester.pumpAndSettle();
    expect(statesOf(tester), [
      {filled},
      {filled},
      {filled, focused},
    ]);
    // The key deletes the last one.
    if (await tester.pressKeyInField(LogicalKeyboardKey.backspace)) {
      expect(codeIn(tester), '12');
    }
  });

  testWidgets('A digit comes and goes smoothly', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      filmed(app(StyledOtpField(length: 1, controller: controller))),
    );
    await tester.pumpAndSettle();
    final size = tester.getSize(boxes());
    Future<double> strength() async =>
        contrast(await colorAt(tester, tester.getCenter(boxes())), paper);
    Future<void> someFrames() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 32));
    }

    expect(await strength(), 1);
    controller.text = '8';
    await someFrames();
    final onTheWay = await strength();
    await tester.pumpAndSettle();
    final full = await strength();
    expect(full, greaterThan(7));
    expect(onTheWay, inExclusiveRange(1.05, full * 0.9));
    controller.clear();
    await someFrames();
    expect(await strength(), inExclusiveRange(1.05, full * 0.9));
    await tester.pumpAndSettle();
    expect(await strength(), 1);
    expect(tester.getSize(boxes()), size);
  });

  testWidgets('StyledOtpField can hide the digits', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(const StyledOtpField(length: 4, obscureText: true)),
    );
    await tester.enterText(input, '123');
    await tester.pumpAndSettle();
    expect(find.text('•'), findsNWidgets(3));
    expect(find.text('1'), findsNothing);
    final heard = tester.heard('One-time code');
    expect(heard, isSemantics(isObscured: true, isTextField: true));
    expect(heard.value, isNot(contains('1')));
    semantics.dispose();
  });

  testWidgets('A long press on a StyledOtpField opens a menu', (tester) async {
    final completed = <String>[];
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          menu: Style(color: yellow),
          menuItem: Style(textStyle: TextStyle(fontSize: 19)),
        ),
        StyledOtpField(length: 4, onCompleted: completed.add),
      ),
    );
    // There is nothing to paste.
    await tester.longPressAt(tester.getCenter(boxes().first));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsNothing);

    clipboard = '1234';
    await tester.longPressAt(tester.getCenter(boxes().first));
    await tester.pumpAndSettle();
    expect(tester.textStyleOf('Paste').fontSize, 19);
    final menu = find.ancestor(
      of: find.text('Paste'),
      matching: find.byType(StyledContainer),
    );
    expect(
      tester.widgetList<StyledContainer>(menu).map((box) => box.style.color),
      contains(yellow),
    );
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsNothing);
    expect(completed, ['1234']);

    // It goes away with the field.
    await tester.longPressAt(tester.getCenter(boxes().first));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsOne);
    await tester.pumpWidget(app(const SizedBox()));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  /// Presses something as long as a hand does, so that there are frames in
  /// between.
  Future<void> press(
    WidgetTester tester,
    Finder finder,
    PointerDeviceKind kind,
  ) async {
    final gesture = await tester.startGesture(
      tester.getCenter(finder),
      kind: kind,
    );
    await tester.pump(const Duration(milliseconds: 80));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('A mouse opens the same menu', (tester) async {
    clipboard = '1234';
    await tester.pumpWidget(app(const StyledOtpField(length: 4)));
    await tester.tapAt(
      tester.getCenter(boxes().first),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    await press(tester, find.text('Paste'), PointerDeviceKind.mouse);
    expect(codeIn(tester), '1234');
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('Its menu also belongs to a popover around it', (tester) async {
    clipboard = '1234';
    await tester.pumpWidget(
      app(
        StyledPopover(
          builder: (context, close) => const StyledOtpField(length: 4),
          child: const Text('Sign in'),
        ),
      ),
    );
    for (final kind in const [
      PointerDeviceKind.touch,
      PointerDeviceKind.mouse,
    ]) {
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      final field = tester.getCenter(boxes().first);
      kind == PointerDeviceKind.touch
          ? await tester.longPressAt(field)
          : await tester.tapAt(field, buttons: kSecondaryButton, kind: kind);
      await tester.pumpAndSettle();
      await press(tester, find.text('Paste'), kind);
      expect(codeIn(tester), '1234');
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.byType(StyledOtpField), findsNothing);
    }
  });

  testWidgets('On an iPhone, it is the menu of the system', (tester) async {
    tester.platformDispatcher.supportsShowingSystemContextMenu = true;
    addTearDown(
      tester.platformDispatcher.resetSupportsShowingSystemContextMenu,
    );
    tester.resize(const Size(800, 600));
    clipboard = '1234';
    await tester.pumpWidget(app(const StyledOtpField(length: 4)));
    await tester.longPressAt(tester.getCenter(boxes().first));
    await tester.pumpAndSettle();
    final menu = tester.widget<SystemContextMenu>(
      find.byType(SystemContextMenu),
    );
    expect(menu.items, const [IOSSystemContextMenuItemPaste()]);
    expect(find.text('Paste'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('A screen reader hears a StyledOtpField as one field', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const StyledOtpField(
          labelText: 'PIN',
          errorText: 'That is not right.',
          length: 4,
        ),
      ),
    );
    await tester.enterText(input, '12');
    await tester.pumpAndSettle();
    expect(
      tester.heard(RegExp('^PIN')),
      isSemantics(
        label: 'PIN',
        value: '12',
        hint: 'That is not right.',
        isTextField: true,
        maxValueLength: 4,
        currentValueLength: 2,
        validationResult: SemanticsValidationResult.invalid,
        hasTapAction: true,
      ),
    );
    expect(find.semantics.byLabel('One-time code'), findsNothing);
    expect(find.semantics.byLabel('1'), findsNothing);

    await tester.pumpWidget(app(const StyledOtpField(key: ValueKey(1))));
    expect(tester.heard('One-time code'), isSemantics(isTextField: true));
    await tester.pumpWidget(
      app(const StyledOtpField(key: ValueKey(1), semanticLabel: 'Bank code')),
    );
    expect(tester.heard('Bank code'), isSemantics(isTextField: true));
    semantics.dispose();
  });

  testWidgets('A code goes from left to right in every language', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        direction: TextDirection.rtl,
        const SizedBox(
          width: 400,
          child: StyledOtpField(length: 3, labelText: 'Code'),
        ),
      ),
    );
    await tester.enterText(input, '123');
    await tester.pumpAndSettle();
    final places = [
      for (final digit in ['1', '2', '3'])
        tester.getCenter(find.text(digit)).dx,
    ];
    expect(places, [...places]..sort());
    // But the whole field is on the right.
    final right = tester.getRect(field).right;
    expect(tester.getRect(find.text('Code')).right, right);
    expect(tester.getRect(boxes().last).right, right);
  });

  testWidgets('The boxes get smaller if there is no space for them', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(textScale: 2, const SizedBox(width: 280, child: StyledOtpField())),
    );
    await tester.enterText(input, '123456');
    await tester.pumpAndSettle();
    expect(tester.getSize(boxes().first).width, 40);
    await tester.pumpWidget(
      app(
        textScale: 2,
        const SizedBox(width: 280, child: StyledOtpField(length: 8)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(boxes().first).width, 28);
    expect(tester.getRect(boxes().last).right, 540);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A form checks, saves and resets a StyledOtpField', (
    tester,
  ) async {
    final form = GlobalKey<RawFormState>();
    final log = <String?>[];
    await tester.pumpWidget(
      app(
        RawForm(
          key: form,
          child: StyledOtpField(
            length: 4,
            validator: (code) =>
                code!.length < 4 ? 'All of them, please' : null,
            onChanged: log.add,
            onSaved: (code) => log.add('saved $code'),
          ),
        ),
      ),
    );
    await tester.enterText(input, '12');
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('All of them, please'), findsOne);
    expect(hasFocus(tester), isTrue);
    for (final states in statesOf(tester)) {
      expect(states, contains(WidgetState.error));
    }
    await tester.enterText(input, '1234');
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('All of them, please'), findsNothing);
    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(codeIn(tester), '');
    expect(log, ['12', '1234', 'saved 1234', '']);
  });

  testWidgets('StyledOtpField can say at once that it needs a code', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledOtpField(
          length: 4,
          labelText: 'Code',
          required: true,
          autovalidateMode: AutovalidateMode.always,
          validator: (code) => code!.isEmpty ? 'Look at your phone' : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Look at your phone'), findsOne);
    // A browser has a word for that itself.
    expect(
      kIsWeb ? tester.heard('Code') : tester.heard(RegExp('^Code, required')),
      isSemantics(isTextField: true, isRequired: true),
    );
    await tester.enterText(input, '1');
    await tester.pumpAndSettle();
    expect(find.text('Look at your phone'), findsNothing);
    semantics.dispose();
  });

  testWidgets('An app can change everything about a StyledOtpField', (
    tester,
  ) async {
    final one = TextEditingController(text: '12a34567');
    final other = TextEditingController(text: '9');
    addTearDown(one.dispose);
    addTearDown(other.dispose);
    final node = FocusNode();
    addTearDown(node.dispose);
    Future<void> show({
      TextEditingController? controller,
      FocusNode? focusNode,
      int length = 6,
      bool enabled = true,
    }) async {
      await tester.pumpWidget(
        app(
          StyledOtpField(
            controller: controller,
            focusNode: focusNode,
            length: length,
            enabled: enabled,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(controller: one);
    expect(one.text, '123456');
    await show(controller: one, length: 4);
    expect((one.text, tester.widgetList(boxes()).length), ('1234', 4));
    await show(controller: other, length: 4);
    expect(codeIn(tester), '9');
    // It keeps the code without the controller.
    await show(length: 4, focusNode: node);
    expect(codeIn(tester), '9');
    node.requestFocus();
    await tester.pumpAndSettle();
    await tester.enterText(input, '98');
    expect(other.text, '9');
    await show(length: 4, enabled: false);
    expect(statesOf(tester).first, {
      WidgetState.disabled,
      WidgetState.selected,
    });
    await tester.tapAt(tester.getCenter(boxes().first));
    await tester.pumpAndSettle();
    expect(hasFocus(tester), isFalse);
    expect(codeIn(tester), '98');
    await show(controller: other, length: 4);
    expect(codeIn(tester), '9');
    expect(tester.takeException(), isNull);
  });

  testWidgets('StyledOtpField has a style for its boxes and its texts', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(otpSlot: Style(color: yellow)),
        const StyledOtpField(
          length: 3,
          labelText: 'Code',
          helperText: 'From the app',
          style: Style(
            width: 50,
            margin: EdgeInsets.zero,
            selected: Style(color: green),
          ),
          labelStyle: Style(textStyle: TextStyle(color: red)),
          helperStyle: Style(textStyle: TextStyle(color: blue)),
        ),
      ),
    );
    await tester.enterText(input, '1');
    await tester.pumpAndSettle();
    expect(tester.textStyleOf('Code').color, red);
    expect(tester.textStyleOf('From the app').color, blue);
    final [_, first, second, third] = tester.looksIn(field);
    expect((first.color, second.color), (green, yellow));
    expect(contrast(tester.textStyleOf('1').color!, green), greaterThan(4.5));
    // Without a margin, they touch each other.
    final places = [for (var i = 1; i < 4; i++) tester.getRect(boxes().at(i))];
    expect(places[0].width, 50);
    expect(places[0].right, places[1].left);
    expect(places[1].right, places[2].left);
    expect(third.color, yellow);

    // Another margin makes space on each side of them.
    final height = tester.getSize(field).height;
    await tester.pumpWidget(
      app(
        const StyledOtpField(
          length: 3,
          labelText: 'Code',
          helperText: 'From the app',
          style: Style(width: 50, margin: EdgeInsets.all(5)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(boxes().at(2)).left, places[1].left + 10);
    expect(tester.getRect(boxes().at(1)).left, places[0].left);
    expect(tester.getSize(field).height, height + 10);
  });

  testWidgets(
    'A StyledOtpField that gets shorter tells the app about it later',
    (tester) async {
      final controller = TextEditingController(text: '123456');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // This would throw if it had to change while the field is built.
              ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, value, _) => Text('typed: ${value.text}'),
              ),
              Keeper<int>(
                6,
                builder: (length, _) =>
                    StyledOtpField(length: length, controller: controller),
              ),
            ],
          ),
        ),
      );
      final page = tester.state<KeeperState<int>>(find.byType(Keeper<int>))
        ..set(4);
      await tester.pumpAndSettle();
      expect(find.text('typed: 1234'), findsOne);
      expect(boxes(), findsNWidgets(4));
      expect([for (final box in statesOf(tester)) box.length], [1, 1, 1, 1]);

      // It still works like one that was so short from the start.
      await tester.enterText(input, '5678');
      await tester.pumpAndSettle();
      expect(find.text('typed: 5678'), findsOne);
      page.set(6);
      await tester.pump();
      await tester.enterText(input, '567809');
      await tester.pumpAndSettle();
      expect(find.text('typed: 567809'), findsOne);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A StyledOtpField takes the digits of a longer text at the start',
    (tester) async {
      final controller = TextEditingController(text: '12-34-56');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, value, _) => Text('typed: ${value.text}'),
              ),
              StyledOtpField(length: 4, controller: controller),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('typed: 1234'), findsOne);
      expect(boxes(), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    },
  );
}
