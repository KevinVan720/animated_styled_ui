import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  final input = find.byType(EditableText);

  group('StyledTextField', () {
    testWidgets('can be written in', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        app(
          StyledTextField(
            labelText: 'Name',
            onChanged: log.add,
            onSubmitted: (text) => log.add('sent $text'),
          ),
        ),
      );
      await tester.enterText(input, 'Ada');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(log, ['Ada', 'sent Ada']);
    });

    testWidgets('starts with a value, and follows a controller', (
      tester,
    ) async {
      await tester.pumpWidget(app(const StyledTextField(initialValue: 'Ada')));
      expect(find.text('Ada'), findsOne);

      final controller = TextEditingController(text: 'Grace');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(StyledTextField(key: const ValueKey(1), controller: controller)),
      );
      expect(find.text('Grace'), findsOne);
      controller.text = 'Joan';
      await tester.pump();
      expect(find.text('Joan'), findsOne);
      await tester.enterText(input, 'Mary');
      expect(controller.text, 'Mary');
    });

    testWidgets('can get and lose its controller', (tester) async {
      final controller = TextEditingController(text: 'Grace');
      addTearDown(controller.dispose);
      await tester.pumpWidget(app(const StyledTextField(initialValue: 'Ada')));
      await tester.pumpWidget(app(StyledTextField(controller: controller)));
      expect(find.text('Grace'), findsOne);
      await tester.pumpWidget(app(const StyledTextField()));
      await tester.enterText(input, 'Mary');
      expect(tester.takeException(), isNull);
      expect(controller.text, 'Grace');
    });

    testWidgets('can get and lose its focus node', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      Future<void> show(FocusNode? focusNode) async {
        await tester.pumpWidget(app(StyledTextField(focusNode: focusNode)));
        await tester.pump();
      }

      await show(null);
      await tester.enterText(input, 'Ada');
      await show(node);
      node.requestFocus();
      await tester.pump();
      expect(tester.state<EditableTextState>(input).widget.focusNode, node);
      expect(tester.testTextInput.isVisible, isTrue);
      await show(null);
      expect(node.hasFocus, isFalse);
      await tester.enterText(input, 'Grace');
      expect(find.text('Grace'), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says what somebody does', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        app(
          StyledTextField(
            onTap: () => log.add('tap'),
            onTapOutside: (_) => log.add('outside'),
            onEditingComplete: () => log.add('done'),
          ),
        ),
      );
      await tester.tap(input);
      await tester.pump();
      expect(log, ['tap']);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(log, ['tap', 'done']);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(log, ['tap', 'done', 'outside']);
    });

    testWidgets('shows that it has the focus if it is wrong, too', (
      tester,
    ) async {
      const theme = StyledThemeData(accentColor: blue, errorColor: red);
      Future<Style> look({String? error}) async {
        await tester.pumpWidget(
          app(theme: theme, StyledTextField(errorText: error)),
        );
        await tester.pumpAndSettle();
        return tester.lookIn(find.byType(StyledTextField));
      }

      final plain = await look();
      expect((plain.side!.color == blue, plain.outline), (false, null));
      final wrong = await look(error: 'No');
      expect((wrong.side!.color, wrong.outline), (red, null));
      await tester.showKeyboard(input);
      final both = await look(error: 'No');
      expect(both.side!.color, red);
      // The same as around a button.
      expect(both.outline, const BorderSide(color: ink, width: 2));
      final focused = await look();
      expect(focused.side!.color, blue);
    });

    testWidgets('has a hint while it is empty', (tester) async {
      await tester.pumpWidget(
        app(const StyledTextField(hintText: 'you@example.com')),
      );
      await tester.pumpAndSettle();
      double visible() => tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text('you@example.com'),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
      expect(visible(), 1);
      await tester.enterText(input, 'a');
      await tester.pumpAndSettle();
      expect(visible(), 0);
    });

    testWidgets('has a hint that fades if it comes or goes', (tester) async {
      final hint = ValueNotifier<String?>('Where to?');
      addTearDown(hint.dispose);
      await showFilmed(
        tester,
        ValueListenableBuilder(
          valueListenable: hint,
          builder: (_, hint, _) => StyledTextField(hintText: hint),
        ),
      );
      for (final next in [null, 'Where to?']) {
        final change = await film(tester, () async => hint.value = next);
        expectSmooth(change, '$next');
        await tester.pumpAndSettle();
        expect(find.text('Where to?'), findsExactly(next == null ? 0 : 1));
      }
    });

    testWidgets('is as high as others with a button in it', (tester) async {
      Widget field({Widget? trailing, Style? style, int? maxLines = 1}) => app(
        StyledTextField(
          leading: const Icon(IconData(0x2713), size: 24),
          trailing: trailing,
          style: style,
          maxLines: maxLines,
        ),
      );
      Rect box() => tester.getRect(find.byType(StyledTextField));
      Rect text() => tester.getRect(input);
      await tester.pumpWidget(field());
      expect(box().height, 40);
      expect(text().center.dy, box().center.dy);

      var taps = 0;
      final clear = StyledButton(
        onPressed: () => taps++,
        style: const Style(minHeight: 32, padding: EdgeInsets.zero),
        semanticLabel: 'Clear',
        child: const SizedBox(width: 32),
      );
      await tester.pumpWidget(field(trailing: clear));
      expect(box().height, 40);
      expect(text().center.dy, box().center.dy);
      // All of the button can be tapped, also what is beside the padding.
      final button = tester.getRect(find.byType(StyledButton));
      await tester.tapAt(button.topCenter + const Offset(0, 5));
      await tester.tapAt(button.bottomCenter - const Offset(0, 5));
      expect(taps, 2);

      // With more space around the text, the field is higher.
      const padding = EdgeInsets.fromLTRB(12, 20, 12, 30);
      await tester.pumpWidget(
        field(
          trailing: clear,
          style: const Style(padding: padding),
        ),
      );
      await tester.pumpAndSettle();
      expect(box().height, 50 + text().height);
      expect(text().top, box().top + 20);

      // With several lines, everything starts at the top.
      await tester.pumpWidget(
        field(
          trailing: clear,
          style: const Style(padding: padding),
          maxLines: 3,
        ),
      );
      await tester.pumpAndSettle();
      expect(text().top, box().top + 20);
      expect(tester.getRect(find.byType(Icon)).top, box().top + 20);
    });

    testWidgets('shows the focus, an error, and that it is disabled', (
      tester,
    ) async {
      Widget field({String? error, bool enabled = true}) => app(
        theme: const StyledThemeData(errorColor: red, accentColor: blue),
        StyledTextField(
          labelText: 'Email',
          helperText: 'Only for receipts.',
          errorText: error,
          enabled: enabled,
        ),
      );
      Style box() => tester
          .looksIn(find.byType(StyledTextField))
          .firstWhere((look) => look.shape != null);
      await tester.pumpWidget(field());
      expect(find.text('Only for receipts.'), findsOne);
      final rest = box();
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(box().side, isNot(rest.side));
      expect(box().side?.color, blue);

      await tester.pumpWidget(field(error: 'It has no @.'));
      await tester.pumpAndSettle();
      expect(box().side?.color, red);
      expect(tester.textStyleOf('It has no @.').color, red);
      expect(find.text('Only for receipts.'), findsNothing);

      await tester.pumpWidget(field(enabled: false));
      await tester.pumpAndSettle();
      expect(box().opacity, lessThan(1));
      expect(
        tester.widget<EditableText>(input).focusNode.canRequestFocus,
        isFalse,
      );
    });

    testWidgets('tells a screen reader everything', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const StyledTextField(
            labelText: 'Email',
            helperText: 'Only for receipts.',
            required: true,
          ),
        ),
      );
      expect(
        tester.heard(RegExp('^Email')),
        isSemantics(
          isTextField: true,
          isEnabled: true,
          hint: 'Only for receipts.',
        ),
      );
      semantics.dispose();
    });

    testWidgets('keeps its name beside anything else', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final (what, extra) in <(String, Widget)>[
        ('nothing to tap', const Text('kg')),
        ('a button', StyledButton(onPressed: () {}, child: const Text('Show'))),
        (
          'a plain gesture',
          GestureDetector(onTap: () {}, child: const Text('Show')),
        ),
        (
          'a gesture without a name',
          GestureDetector(
            onTap: () {},
            child: const SizedBox.square(dimension: 20),
          ),
        ),
      ]) {
        for (final isLeading in [false, true]) {
          await tester.pumpWidget(
            app(
              StyledTextField(
                key: ValueKey((what, isLeading)),
                labelText: 'Secret',
                errorText: 'Too short',
                leading: isLeading ? extra : null,
                trailing: isLeading ? null : extra,
              ),
            ),
          );
          final fields = [
            for (final node
                in find.semantics.byFlag(SemanticsFlag.isTextField).evaluate())
              node.getSemanticsData(),
          ];
          expect(fields, hasLength(1), reason: what);
          expect(fields.single.label, startsWith('Secret'), reason: what);
          expect(
            '${fields.single.label} ${fields.single.hint}',
            contains('Too short'),
            reason: what,
          );
        }
      }
      semantics.dispose();
    });

    testWidgets('gets the focus by a tap on its label and in its padding', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const StyledTextField(
            labelText: 'Email',
            leading: Icon(IconData(0x40)),
          ),
        ),
      );
      FocusNode node() => tester.widget<EditableText>(input).focusNode;
      expect(node().hasFocus, isFalse);
      await tester.tap(find.byType(Icon));
      await tester.pumpAndSettle();
      expect(node().hasFocus, isTrue);
    });

    testWidgets('keeps its box, whether it has an error or not', (
      tester,
    ) async {
      Widget field(String? error) => app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StyledTextField(labelText: 'Email', errorText: error),
            const Text('below'),
          ],
        ),
      );
      await tester.pumpWidget(field(null));
      await tester.pumpAndSettle();
      final size = tester.getSize(find.byType(StyledTextField));
      await tester.pumpWidget(field('It has no @.'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(StyledTextField)).height,
        greaterThan(size.height),
      );
      expect(tester.getSize(find.byType(StyledTextField)).width, size.width);
    });

    testWidgets('does not move sideways when there is an error', (
      tester,
    ) async {
      Future<double> left(String? error) async {
        await tester.pumpWidget(
          app(
            StyledField(
              labelText: 'Terms',
              errorText: error,
              child: StyledCheckbox(value: false, onChanged: (_) {}),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return tester.getRect(find.byType(StyledCheckbox)).left;
      }

      final before = await left(null);
      expect(await left('You have to accept them.'), before);
      expect(await left(null), before);
    });

    testWidgets('lets an error fade away', (tester) async {
      Widget field(String? error) =>
          filmed(app(isCentered: false, StyledTextField(errorText: error)));
      await tester.pumpWidget(field('It has no @.'));
      await tester.pumpAndSettle();
      final letter =
          tester.getTopLeft(find.text('It has no @.')) + const Offset(4, 4);
      final before = contrast(await colorAt(tester, letter), paper);
      await tester.pumpWidget(field(null));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final onTheWay = contrast(await colorAt(tester, letter), paper);
      expect(onTheWay, inInclusiveRange(1.2, before * 0.8));
      await tester.pumpAndSettle();
      expect(find.text('It has no @.'), findsNothing);
    });

    testWidgets('grows with several lines, up to its limit', (tester) async {
      await tester.pumpWidget(
        app(const StyledTextField(minLines: 1, maxLines: 3)),
      );
      await tester.pumpAndSettle();
      double height() => tester.getSize(find.byType(StyledTextField)).height;
      final one = height();
      await tester.enterText(input, 'a\nb');
      await tester.pumpAndSettle();
      final two = height();
      await tester.enterText(input, 'a\nb\nc');
      await tester.pumpAndSettle();
      final three = height();
      await tester.enterText(input, 'a\nb\nc\nd\ne');
      await tester.pumpAndSettle();
      expect(two, greaterThan(one));
      expect(three, greaterThan(two));
      expect(height(), three);
    });

    testWidgets('tells the device what to write in it', (tester) async {
      await tester.pumpWidget(
        app(
          StyledTextField(
            autofocus: true,
            maxLength: 5,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.words,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.email],
            inputFormatters: [FilteringTextInputFormatter.deny(' ')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final input = tester.widget<EditableText>(find.byType(EditableText));
      expect(input.focusNode.hasFocus, isTrue);
      expect(input.keyboardType, TextInputType.emailAddress);
      expect(input.textInputAction, TextInputAction.send);
      expect(input.textCapitalization, TextCapitalization.words);
      expect((input.autocorrect, input.enableSuggestions), (false, false));
      expect(input.autofillHints, [AutofillHints.email]);
      await tester.enterText(find.byType(EditableText), 'a b c d e f g');
      expect(find.text('abcde'), findsOne);
    });

    testWidgets('has a style for each of its texts', (tester) async {
      TextStyle sized(double size) => TextStyle(fontSize: size);
      Future<void> show({String? errorText}) async {
        await tester.pumpWidget(
          app(
            StyledTextField(
              labelText: 'Weight',
              hintText: 'About',
              helperText: 'In the evening',
              errorText: errorText,
              suffixText: 'kg',
              style: Style(textStyle: sized(21)),
              labelStyle: Style(textStyle: sized(22)),
              hintStyle: Style(textStyle: sized(23)),
              helperStyle: Style(
                textStyle: sized(24),
                error: Style(textStyle: sized(25)),
              ),
              addOnStyle: Style(textStyle: sized(26)),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show();
      for (final (text, size) in [
        ('Weight', 22.0),
        ('About', 23.0),
        ('In the evening', 24.0),
        ('kg', 26.0),
      ]) {
        expect(tester.textStyleOf(text).fontSize, size, reason: text);
      }
      final input = tester.widget<EditableText>(find.byType(EditableText));
      expect(input.style.fontSize, 21);
      await show(errorText: 'Too heavy');
      expect(tester.textStyleOf('Too heavy').fontSize, 25);
    });

    testWidgets('hides a password, and can be read-only', (tester) async {
      await tester.pumpWidget(
        app(const StyledTextField(initialValue: 'secret', obscureText: true)),
      );
      expect(tester.widget<EditableText>(input).obscureText, isTrue);
      await tester.pumpWidget(
        app(
          const StyledTextField(
            key: ValueKey(1),
            initialValue: 'fixed',
            readOnly: true,
          ),
        ),
      );
      expect(tester.widget<EditableText>(input).readOnly, isTrue);
    });
  });

  group('A form', () {
    final form = GlobalKey<FormState>();
    final saved = <String, Object?>{};

    Widget signUp({
      AutovalidateMode mode = AutovalidateMode.disabled,
      TextEditingController? controller,
    }) => app(
      Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StyledTextField(
              labelText: 'Email',
              controller: controller,
              initialValue: controller == null ? 'ada' : null,
              autovalidateMode: mode,
              validator: (text) =>
                  text!.contains('@') ? null : 'This has no @.',
              onSaved: (text) => saved['email'] = text,
            ),
          ],
        ),
      ),
    );

    setUp(saved.clear);

    testWidgets('checks, saves and resets a text field', (tester) async {
      await tester.pumpWidget(signUp());
      expect(find.text('This has no @.'), findsNothing);
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('This has no @.'), findsOne);

      await tester.enterText(input, 'ada@example.com');
      expect(form.currentState!.validate(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('This has no @.'), findsNothing);
      form.currentState!.save();
      expect(saved, {'email': 'ada@example.com'});

      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(find.text('ada'), findsOne);
    });

    testWidgets('can check while somebody is writing', (tester) async {
      await tester.pumpWidget(signUp(mode: AutovalidateMode.onUserInteraction));
      expect(find.text('This has no @.'), findsNothing);
      await tester.enterText(input, 'grace');
      await tester.pumpAndSettle();
      expect(find.text('This has no @.'), findsOne);
      await tester.enterText(input, 'grace@');
      await tester.pumpAndSettle();
      expect(find.text('This has no @.'), findsNothing);
    });

    testWidgets('works with a controller', (tester) async {
      final controller = TextEditingController(text: 'joan');
      addTearDown(controller.dispose);
      await tester.pumpWidget(signUp(controller: controller));
      await tester.enterText(input, 'mary@');
      form.currentState!.save();
      expect(saved, {'email': 'mary@'});
      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(controller.text, 'joan');
    });

    testWidgets('goes to what is wrong', (tester) async {
      final form = GlobalKey<RawFormState>();
      final size = FocusNode(), terms = FocusNode();
      addTearDown(size.dispose);
      addTearDown(terms.dispose);
      await tester.pumpWidget(
        app(
          RawForm(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RawFormField<String>(
                  focusNode: size,
                  validator: (value) => value == null ? 'Choose one.' : null,
                  builder: (field) => StyledSelect<String>(
                    focusNode: size,
                    options: const {'s': 'Small', 'l': 'Large'},
                    value: field.value,
                    hintText: 'Size',
                    onChanged: field.didChange,
                    errorText: field.errorText,
                  ),
                ),
                RawFormField<bool>(
                  focusNode: terms,
                  validator: (value) => value ?? false ? null : 'Accept them.',
                  builder: (field) => StyledField(
                    errorText: field.errorText,
                    child: StyledCheckbox(
                      focusNode: terms,
                      value: field.value ?? false,
                      onChanged: field.didChange,
                      label: const Text('Terms'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(form.currentState!.submit(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Choose one.'), findsOne);
      expect(find.text('Accept them.'), findsOne);
      expect(size.hasPrimaryFocus, isTrue);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Small'), findsOne);
      expect(form.currentState!.submit(), isFalse);
      await tester.pumpAndSettle();
      expect(terms.hasPrimaryFocus, isTrue);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(form.currentState!.submit(), isTrue);
    });

    testWidgets('checks a select, too', (tester) async {
      await tester.pumpWidget(
        app(
          Form(
            key: form,
            child: FormField<String>(
              validator: (value) => value == null ? 'Choose a size.' : null,
              onSaved: (value) => saved['size'] = value,
              builder: (field) => StyledSelect<String>(
                labelText: 'Size',
                options: const {'s': 'Small', 'l': 'Large'},
                value: field.value,
                onChanged: field.didChange,
                errorText: field.errorText,
              ),
            ),
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Choose a size.'), findsOne);
      await tester.tap(find.byType(StyledSelect<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Large').last);
      await tester.pumpAndSettle();
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saved, {'size': 'l'});
    });
  });

  group('StyledSelect', () {
    Widget size({
      String? first = 's',
      bool Function(String)? isOptionEnabled,
      bool enabled = true,
    }) => app(
      SizedBox(
        width: 300,
        child: Keeper<String?>(
          first,
          builder: (value, onChanged) => StyledSelect<String>(
            labelText: 'Size',
            hintText: 'Choose one',
            options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'},
            value: value,
            onChanged: enabled ? onChanged : null,
            isOptionEnabled: isOptionEnabled,
          ),
        ),
      ),
    );
    final select = find.byType(StyledSelect<String>);

    testWidgets('opens a list as wide as itself, and chooses', (tester) async {
      await tester.pumpWidget(size(first: null));
      expect(find.text('Choose one'), findsOne);
      expect(find.text('Large'), findsNothing);
      await tester.tap(find.text('Choose one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Large'));
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'l');
      expect(find.text('Large'), findsOne);
      expect(find.text('Small'), findsNothing);
      expect(find.text('Choose one'), findsNothing);
    });

    testWidgets('works with the keyboard', (tester) async {
      await tester.pumpWidget(size());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Large'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<String?>(), 'm');
      expect(find.text('Large'), findsNothing);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Large'), findsNothing);
      expect(tester.kept<String?>(), 'm');
    });

    testWidgets('says that it does not have an option', (tester) async {
      await tester.pumpWidget(size(first: 'xl'));
      final error = tester.takeException() as AssertionError;
      expect(
        error.message,
        'The value of this StyledSelect is xl, but there is no such option.',
      );
    });

    testWidgets('shows what is chosen in a long list', (tester) async {
      await tester.pumpWidget(
        app(
          StyledSelect<int>(
            options: {for (var i = 0; i < 80; i++) i: 'Number $i'},
            value: 60,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.text('Number 60'));
      await tester.pumpAndSettle();
      // One is in the field, and one in the list.
      expect(find.text('Number 60').hitTestable(), findsExactly(2));
      expect(find.text('Number 0').hitTestable(), findsNothing);
      // The arrows go on from there.
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(find.text('Number 61').hitTestable(), findsOne);
    });

    testWidgets('leaves out disabled options', (tester) async {
      await tester.pumpWidget(size(isOptionEnabled: (value) => value != 'm'));
      await tester.tap(select);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Medium'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 's');
    });

    testWidgets('keeps its focus, and can get and lose a focus node', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      Future<void> show(FocusNode? focusNode) async {
        await tester.pumpWidget(
          app(
            StyledSelect(
              options: const {'s': 'Small', 'm': 'Medium'},
              value: 's',
              onChanged: (_) {},
              focusNode: focusNode,
            ),
          ),
        );
        await tester.pump();
      }

      await show(null);
      await tester.pressKey(LogicalKeyboardKey.tab);
      final own = primaryFocus;
      expect(own!.context!.widget, isNot(isA<FocusScope>()));
      await show(null);
      expect(primaryFocus, own);
      await show(node);
      node.requestFocus();
      await tester.pump();
      expect(node.hasPrimaryFocus, isTrue);
      await show(null);
      expect(node.hasFocus, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('closes if somebody taps beside it', (tester) async {
      await tester.pumpWidget(size());
      await tester.tap(select);
      await tester.pumpAndSettle();
      expect(find.text('Large'), findsOne);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Large'), findsNothing);
      expect(tester.kept<String?>(), 's');
    });

    testWidgets('does not open if it is disabled', (tester) async {
      await tester.pumpWidget(size(enabled: false));
      await tester.tap(select, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Large'), findsNothing);
    });

    testWidgets('tells a screen reader its name and its value', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(size());
      expect(
        tester.heard('Size'),
        isSemantics(
          label: 'Size',
          value: 'Small',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('can have options that are more than a text', (tester) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StyledSelect<int>(
              options: const {1: 'One', 2: 'Two'},
              value: 1,
              onChanged: (_) {},
              itemBuilder: (context, value) =>
                  Row(children: [Text('Nr. $value')]),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(StyledSelect<int>));
      await tester.pumpAndSettle();
      expect(find.text('Nr. 2'), findsOne);
    });
  });

  group('StyledField', () {
    testWidgets('gives anything a label, a help and an error', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget terms(String? error) => app(
        theme: const StyledThemeData(errorColor: red),
        StyledField(
          labelText: 'Terms',
          helperText: 'Please read them.',
          errorText: error,
          child: StyledCheckbox(
            value: false,
            onChanged: (_) {},
            label: const Text('I accept them'),
          ),
        ),
      );
      await tester.pumpWidget(terms(null));
      expect(find.text('Please read them.'), findsOne);
      final box = find.byType(StyledCheckbox);
      expect(tester.lookIn(box).side?.color, isNot(red));
      await tester.pumpWidget(terms('You have to accept them.'));
      await tester.pumpAndSettle();
      expect(find.text('You have to accept them.'), findsOne);
      // What is in it knows about the error, too.
      expect(tester.lookIn(box).side?.color, red);
      semantics.dispose();
    });

    for (final MapEntry(key: name, value: control) in <String, Widget>{
      'text field': const StyledTextField(),
      'select': StyledSelect<int>(
        options: const {1: 'One'},
        value: null,
        onChanged: (_) {},
      ),
      'radio': StyledRadioGroup<int>.custom(
        value: null,
        onChanged: (_) {},
        child: const StyledRadio(value: 1),
      ),
      'switch': StyledSwitch(value: false, onChanged: (_) {}),
      'segmented button': StyledSegmentedButton<int>(
        options: const {1: Text('One')},
        value: null,
        onChanged: (_) {},
      ),
    }.entries) {
      testWidgets('shows that a $name in it is wrong', (tester) async {
        for (final error in [null, 'Choose one.']) {
          await tester.pumpWidget(
            app(
              theme: const StyledThemeData(errorColor: red),
              StyledField(errorText: error, child: control),
            ),
          );
          await tester.pumpAndSettle();
          final lines = [
            for (final look in tester.looksIn(find.byWidget(control)))
              look.side?.color,
          ];
          expect(lines.contains(red), error != null);
        }
      });
    }
  });

  testWidgets('Fields have a width where nothing gives them one', (
    tester,
  ) async {
    for (final child in [
      const StyledTextField(),
      const StyledTextField(labelText: 'Name', helperText: 'Any name'),
      StyledSelect<int>(
        options: const {1: 'One'},
        value: null,
        hintText: 'Choose one',
        onChanged: (_) {},
      ),
      const StyledField(labelText: 'Name', child: StyledTextField()),
    ]) {
      await tester.pumpWidget(app(Row(children: [child])));
      expect(tester.getSize(find.byWidget(child)).width, 240);
      await tester.pumpWidget(app(Row(children: [Expanded(child: child)])));
      expect(tester.getSize(find.byWidget(child)).width, 800);
      await tester.pumpWidget(app(SizedBox(width: 90, child: child)));
      expect(tester.getSize(find.byWidget(child)).width, 90);
    }
  });
}
