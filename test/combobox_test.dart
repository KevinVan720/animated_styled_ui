import 'dart:async';
import 'dart:collection';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/floating_list.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

const cities = {'lim': 'Lima', 'lis': 'Lisbon', 'osl': 'Oslo'};

/// Counts how often somebody asks what an option is called.
class _Counting extends MapBase<int, String> {
  _Counting(this._all);

  final Map<int, String> _all;
  int reads = 0;

  @override
  String? operator [](Object? key) {
    reads++;
    return _all[key];
  }

  @override
  Iterable<int> get keys => _all.keys;

  @override
  void operator []=(int key, String value) => throw UnsupportedError('fixed');

  @override
  void clear() => throw UnsupportedError('fixed');

  @override
  String? remove(Object? key) => throw UnsupportedError('fixed');
}

/// What is in the box around the options.
Rect _boxAround(WidgetTester tester) {
  final rows = find.byType(OptionRow);
  return tester.getRect(
    find
        .ancestor(
          of: tester.any(rows) ? rows.last : find.text('No results'),
          matching: find.byWidgetPredicate(
            (widget) => widget is MovingBox && widget.ground != null,
          ),
        )
        .first,
  );
}

void main() {
  final input = find.byType(EditableText);
  final box = find.byType(StyledCombobox<String>);
  final row = find.byType(OptionRow);

  FocusNode nodeOf(WidgetTester tester) =>
      tester.widget<EditableText>(input).focusNode;
  String textOf(WidgetTester tester) =>
      tester.widget<EditableText>(input).controller.text;
  List<String> optionsIn(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: row, matching: find.byType(Text)),
    ))
      text.data!,
  ];
  Finder option(String name) => find.widgetWithText(OptionRow, name);
  Set<WidgetState> statesOf(WidgetTester tester, String name) =>
      tester.widget<OptionRow>(option(name)).states;

  // Both are at the end of the box, and 40 wide.
  Offset arrow(WidgetTester tester) =>
      Offset(tester.getRect(box).right - 22, tester.getCenter(input).dy);
  Offset cross(WidgetTester tester) => arrow(tester) - const Offset(40, 0);

  /// A computer has a mouse and a keyboard.
  void onComputer() {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
  }

  Widget combobox({
    String? value,
    Map<String, String> options = cities,
    ValueChanged<String?>? onChanged,
    TextDirection direction = TextDirection.ltr,
    StyledThemeData? theme,
    Alignment alignment = Alignment.topCenter,
    StyledCombobox<String> Function(
      String? value,
      ValueChanged<String?> onChanged,
    )?
    builder,
  }) => app(
    direction: direction,
    theme: theme,
    Align(
      alignment: alignment,
      child: Keeper<String?>(
        value,
        builder: (value, keep) {
          void change(String? value) {
            onChanged?.call(value);
            keep(value);
          }

          return SizedBox(
            width: 300,
            child:
                builder?.call(value, change) ??
                StyledCombobox(
                  labelText: 'City',
                  hintText: 'Where to?',
                  options: options,
                  value: value,
                  onChanged: change,
                ),
          );
        },
      ),
    ),
  );

  group('StyledCombobox', () {
    testWidgets('lets somebody choose an option', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(combobox(onChanged: log.add));
      expect(find.text('Where to?'), findsOne);
      expect(row, findsNothing);
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(option('Lisbon'));
      await tester.pumpAndSettle();
      expect(log, ['lis']);
      expect(textOf(tester), 'Lisbon');
      expect(row, findsNothing);
      // A finger is done with it, so the keyboard goes away.
      expect(nodeOf(tester).hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);

      // The next time, all of them are there, and the chosen one looks like it.
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      expect(statesOf(tester, 'Lisbon'), contains(WidgetState.selected));
      expect(statesOf(tester, 'Lima'), isNot(contains(WidgetState.selected)));

      // Also after somebody has typed something.
      await tester.enterText(input, 'os');
      await tester.pumpAndSettle();
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getTopLeft(input) + const Offset(2, 5));
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
    });

    testWidgets('has fewer options while somebody types', (tester) async {
      await tester.pumpWidget(combobox());
      await tester.enterText(input, 'LI');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon']);
      await tester.enterText(input, 'lis');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lisbon']);
      await tester.enterText(input, 'xy');
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(find.text('No results'), findsOne);
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
    });

    testWidgets('works with keys', (tester) async {
      onComputer();
      final log = <String?>[];
      await tester.pumpWidget(combobox(onChanged: log.add));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      expect(statesOf(tester, 'Lima'), contains(WidgetState.focused));
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(statesOf(tester, 'Oslo'), contains(WidgetState.focused));
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['osl']);
      expect(textOf(tester), 'Oslo');
      expect(row, findsNothing);
      // The next key can go on from here.
      expect(nodeOf(tester).hasFocus, isTrue);

      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      expect(statesOf(tester, 'Oslo'), contains(WidgetState.focused));
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(row, findsNothing);
      expect(log, ['osl']);
      expect(textOf(tester), 'Oslo');
    });

    testWidgets('takes the option if a phone says that somebody is done', (
      tester,
    ) async {
      final log = <String?>[];
      await tester.pumpWidget(combobox(onChanged: log.add));
      await tester.showKeyboard(input);
      await tester.enterText(input, 'os');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Oslo']);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(log, ['osl']);
      expect(textOf(tester), 'Oslo');
      expect(row, findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('goes back to the chosen option if somebody leaves it', (
      tester,
    ) async {
      final log = <String?>[];
      await tester.pumpWidget(combobox(value: 'osl', onChanged: log.add));
      await tester.enterText(input, 'li');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(textOf(tester), 'Oslo');
      expect(log, isEmpty);

      // Whoever has typed all of a name doesn't have to choose it, too.
      await tester.enterText(input, 'lima ');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(textOf(tester), 'Lima');
      expect(log, ['lim']);
    });

    testWidgets('waits while another app is in front', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(combobox(value: 'osl', onChanged: log.add));
      await tester.enterText(input, 'lima');
      final binding = tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      // On a computer, this happens to every focus.
      nodeOf(tester).unfocus();
      await tester.pump();
      expect(textOf(tester), 'lima');
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      nodeOf(tester).requestFocus();
      await tester.pumpAndSettle();
      expect(textOf(tester), 'lima');
      expect(log, isEmpty);
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(textOf(tester), 'Lima');
      expect(log, ['lim']);
    });

    testWidgets('doesn\'t guess what somebody means', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(
        combobox(
          onChanged: log.add,
          builder: (value, onChanged) => StyledCombobox(
            options: const {'or': 'Portland', 'me': 'Portland', 'x': 'Salem'},
            isOptionEnabled: (option) => option != 'x',
            value: value,
            onChanged: onChanged,
          ),
        ),
      );
      for (final text in ['portland', 'salem', 'port']) {
        await tester.enterText(input, text);
        nodeOf(tester).unfocus();
        await tester.pumpAndSettle();
        expect(textOf(tester), '');
      }
      expect(log, isEmpty);
    });

    testWidgets('can be cleared', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(combobox(value: 'osl', onChanged: log.add));
      // There is no cross yet, so this goes to the text.
      await tester.tapAt(cross(tester));
      await tester.pumpAndSettle();
      expect(nodeOf(tester).hasFocus, isTrue);
      expect(log, isEmpty);
      await tester.tapAt(cross(tester));
      await tester.pumpAndSettle();
      expect(log, [null]);
      expect(textOf(tester), '');
      expect(nodeOf(tester).hasFocus, isTrue);
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);

      // Keys can do that, too. Only what was there before counts.
      await tester.enterText(input, 'l');
      await tester.enterText(input, '');
      expect(log, [null]);
      await tester.tap(option('Lima'));
      await tester.pumpAndSettle();
      await tester.enterText(input, '');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(log, [null, 'lim', null]);
      expect(textOf(tester), '');
    });

    testWidgets('has an arrow that opens and closes it', (tester) async {
      onComputer();
      await tester.pumpWidget(combobox(value: 'osl'));
      await tester.tapAt(arrow(tester));
      await tester.pumpAndSettle();
      expect(nodeOf(tester).hasFocus, isTrue);
      expect(row, findsNWidgets(3));
      await tester.tapAt(arrow(tester));
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(nodeOf(tester).hasFocus, isTrue);
      await tester.tapAt(arrow(tester));
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));

      // A tap on the text only opens it.
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(row, findsNothing);
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
    });

    testWidgets('closes after a tap on something else', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          Column(
            children: [
              StyledCombobox(options: cities, value: null, onChanged: (_) {}),
              const SizedBox(height: 200),
              StyledButton(onPressed: () => taps++, child: const Text('Send')),
            ],
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(taps, 1);
    });

    testWidgets('leaves the escape key to a dialog when it is closed', (
      tester,
    ) async {
      var closed = 0;
      await tester.pumpWidget(
        app(
          Actions(
            actions: {
              DismissIntent: CallbackAction<DismissIntent>(
                onInvoke: (_) => closed++,
              ),
            },
            child: Column(
              children: [
                StyledCombobox(
                  options: cities,
                  value: null,
                  onChanged: (_) {},
                  autofocus: true,
                ),
                const SizedBox(width: 50, height: 300),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(row, findsNothing);
      expect(closed, 0);
      // There is nothing to close for a tap beside it.
      await tester.tapAt(const Offset(400, 500));
      await tester.pumpAndSettle();
      expect(closed, 0);
      // In a browser, the field has lost the focus by this tap.
      if (kIsWeb) return;
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(closed, 1);
    });

    testWidgets('has the same parts as every field', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Column(
            children: [
              StyledCombobox(
                options: cities,
                value: null,
                onChanged: (_) {},
                labelText: 'City',
                hintText: 'Where to?',
                helperText: 'Or a country',
                errorText: 'Choose a city.',
                required: true,
                leading: const StyledGlyph(RawGlyph.search),
              ),
              StyledCombobox(
                options: cities,
                value: null,
                onChanged: null,
                semanticLabel: 'Country',
              ),
            ],
          ),
        ),
      );
      expect(find.text('Where to?'), findsOne);
      expect(find.text('Choose a city.'), findsOne);
      expect(find.text('Or a country'), findsNothing);
      expect(
        tester.getCenter(find.byType(StyledGlyph).first).dx,
        lessThan(tester.getTopLeft(input.first).dx),
      );
      expect(
        tester.heard(RegExp('City')),
        isSemantics(
          isTextField: true,
          isEnabled: true,
          isRequired: true,
          validationResult: SemanticsValidationResult.invalid,
        ),
      );
      expect(
        tester.heard('Country'),
        isSemantics(isTextField: true, hasEnabledState: true, isEnabled: false),
      );
      // Its label belongs to it, too.
      await tester.tap(find.textContaining('City'));
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      semantics.dispose();
    });

    testWidgets('can have the focus at the start', (tester) async {
      await tester.pumpWidget(
        combobox(
          builder: (value, onChanged) => StyledCombobox(
            options: cities,
            value: value,
            onChanged: onChanged,
            autofocus: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(nodeOf(tester).hasFocus, isTrue);
      expect(row, findsNWidgets(3));
    });

    testWidgets('can have more than texts in its options', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(
        combobox(
          onChanged: log.add,
          builder: (value, onChanged) => StyledCombobox(
            options: cities,
            value: value,
            onChanged: onChanged,
            isOptionEnabled: (city) => city != 'lis',
            itemBuilder: (context, city) => Text('$city: ${cities[city]}'),
          ),
        ),
      );
      await tester.enterText(input, 'lisbon');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['lis: Lisbon']);
      expect(statesOf(tester, 'lis: Lisbon'), contains(WidgetState.disabled));
      await tester.tap(option('lis: Lisbon'));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      await tester.enterText(input, 'lim');
      await tester.pumpAndSettle();
      await tester.tap(option('lim: Lima'));
      await tester.pumpAndSettle();
      expect(log, ['lim']);
      expect(textOf(tester), 'Lima');
    });

    testWidgets('has a style for each part', (tester) async {
      await tester.pumpWidget(
        combobox(
          value: 'osl',
          builder: (value, onChanged) => StyledCombobox(
            options: cities,
            value: value,
            onChanged: onChanged,
            labelText: 'City',
            hintText: 'Where to?',
            helperText: 'Or a country',
            style: const Style(
              color: yellow,
              textStyle: TextStyle(color: blue),
            ),
            hintStyle: const Style(textStyle: TextStyle(color: green)),
            labelStyle: const Style(textStyle: TextStyle(color: red)),
            helperStyle: const Style(textStyle: TextStyle(color: blue)),
            buttonStyle: const Style(color: green),
            menuStyle: const Style(color: yellow),
            itemStyle: const Style(selected: Style(color: blue)),
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(tester.lookIn(find.byType(FieldBox)).color, yellow);
      expect(
        tester.looksIn(find.byType(ListButtons)).map((look) => look.color),
        [green, green],
      );
      expect(tester.widget<EditableText>(input).style.color, blue);
      expect(tester.textStyleOf('City').color, red);
      expect(tester.textStyleOf('Or a country').color, blue);
      expect(tester.lookIn(option('Oslo')).color, blue);
      expect(
        tester
            .widgetList<StyledContainer>(
              find.ancestor(
                of: option('Oslo'),
                matching: find.byType(StyledContainer),
              ),
            )
            .map((box) => box.style.color),
        contains(yellow),
      );
      await tester.enterText(input, 'xy');
      await tester.pumpAndSettle();
      expect(tester.textStyleOf('No results').color, green);
    });

    testWidgets('can be checked in a form', (tester) async {
      final form = GlobalKey<RawFormState>();
      final node = FocusNode();
      addTearDown(node.dispose);
      String? saved;
      await tester.pumpWidget(
        app(
          RawForm(
            key: form,
            child: RawFormField<String>(
              focusNode: node,
              validator: (city) => city == null ? 'Choose a city.' : null,
              onSaved: (city) => saved = city,
              builder: (field) => StyledCombobox(
                focusNode: node,
                options: cities,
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
      expect(find.text('Choose a city.'), findsOne);
      expect(nodeOf(tester).hasFocus, isTrue);
      await tester.enterText(input, 'oslo');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      form.currentState!.submit();
      await tester.pumpAndSettle();
      expect(find.text('Choose a city.'), findsNothing);
      expect(saved, 'osl');
      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(textOf(tester), '');
    });

    testWidgets('has to know what its value is called', (tester) async {
      await tester.pumpWidget(combobox(value: 'rio'));
      expect(
        tester.takeException(),
        isA<AssertionError>().having(
          (error) => error.message,
          'message',
          contains('The value of this StyledCombobox is rio'),
        ),
      );
    });

    testWidgets('is one thing for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      final log = <String?>[];
      await tester.pumpWidget(
        combobox(
          value: 'osl',
          onChanged: log.add,
          builder: (value, onChanged) => StyledCombobox(
            labelText: 'City',
            helperText: 'Or a country',
            options: cities,
            value: value,
            onChanged: onChanged,
          ),
        ),
      );
      final node = find.semantics.byPredicate(
        (node) =>
            !node.isMergedIntoParent &&
            node.getSemanticsData().flagsCollection.isTextField,
      );
      SemanticsNode field() => node.evaluate().single;
      expect(
        field(),
        isSemantics(
          label: 'City',
          hint: 'Or a country',
          value: 'Oslo',
          isTextField: true,
          hasEnabledState: true,
          isEnabled: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      tester.semantics.performAction(node, SemanticsAction.expand);
      await tester.pumpAndSettle();
      // The cross is no thing of its own.
      expect(find.semantics.byLabel('Clear'), findsNothing);
      const clear = CustomSemanticsAction(label: 'Clear');
      expect(
        field(),
        isSemantics(
          label: 'City',
          value: 'Oslo',
          isTextField: true,
          isFocused: true,
          isExpanded: true,
          customActions: const [clear],
        ),
      );
      expect(tester.heard('Lima'), isSemantics(isButton: true));
      expect(tester.heard('Oslo'), isSemantics(isSelected: true));
      tester.semantics.tap(find.semantics.byLabel('Lima'));
      await tester.pumpAndSettle();
      expect(log, ['lim']);
      expect(field(), isSemantics(value: 'Lima', isExpanded: false));
      expect(find.semantics.byLabel('Lisbon'), findsNothing);

      tester.semantics.tap(node);
      await tester.pumpAndSettle();
      tester.semantics.customAction(node, clear);
      await tester.pumpAndSettle();
      expect(log, ['lim', null]);
      expect(field(), isSemantics(value: '', isExpanded: true));
      tester.semantics.performAction(node, SemanticsAction.collapse);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      semantics.dispose();
    });
  });

  group('Something else changes a StyledCombobox:', () {
    Future<void> show(
      WidgetTester tester, {
      String? value,
      Map<String, String> options = cities,
      bool isEnabled = true,
      FocusNode? focusNode,
      Key? key,
    }) => tester.pumpWidget(
      app(
        isCentered: false,
        Column(
          children: [
            StyledCombobox(
              key: key,
              options: options,
              value: value,
              onChanged: isEnabled ? (_) {} : null,
              focusNode: focusNode,
            ),
            const StyledTextField(),
          ],
        ),
      ),
    );
    final field = input.first;
    String text(WidgetTester tester) =>
        tester.widget<EditableText>(field).controller.text;
    bool hasFocus(WidgetTester tester) =>
        tester.widget<EditableText>(field).focusNode.hasFocus;

    testWidgets('its value', (tester) async {
      await show(tester, value: 'lim');
      expect(text(tester), 'Lima');
      await show(tester, value: 'osl');
      await tester.pumpAndSettle();
      expect(text(tester), 'Oslo');
      expect(row, findsNothing);

      // Also while somebody uses it. If the list was closed, it stays so.
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.escape);
      await show(tester, value: 'lis');
      await tester.pump();
      expect(text(tester), 'Lisbon');
      expect(hasFocus(tester), isTrue);
      expect(row, findsNothing);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await show(tester);
      await tester.pumpAndSettle();
      expect(text(tester), '');
      expect(row, findsNWidgets(3));
    });

    testWidgets('its options', (tester) async {
      await show(tester, value: 'lim');
      await show(tester, value: 'lim', options: {'lim': 'LIM'});
      expect(text(tester), 'LIM');
      await show(tester, value: 'lim');
      await tester.tap(field);
      await tester.pumpAndSettle();
      await show(tester, value: 'lim', options: {...cities, 'rio': 'Rio'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo', 'Rio']);
      await tester.enterText(field, 'o');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lisbon', 'Oslo', 'Rio']);
      await show(tester, value: 'lim', options: {'lim': 'Lima', 'rio': 'Rio'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Rio']);
      expect(text(tester), 'o');
    });

    testWidgets('it is disabled, or gone', (tester) async {
      await show(tester, value: 'lim', isEnabled: false);
      expect(text(tester), 'Lima');
      await tester.tap(field, warnIfMissed: false);
      await tester.tapAt(tester.getRect(box).centerRight - const Offset(22, 0));
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(hasFocus(tester), isFalse);

      for (final change in [
        () => show(tester, value: 'lim', isEnabled: false),
        () => show(tester, key: UniqueKey()),
        () => tester.pumpWidget(app(const StyledTextField())),
      ]) {
        await show(tester, value: 'lim');
        await tester.pumpAndSettle();
        await tester.tap(field);
        await tester.pumpAndSettle();
        expect(row, findsNWidgets(3));
        await tester.enterText(field, 'li');
        await tester.pump(const Duration(milliseconds: 50));
        await change();
        await tester.pumpAndSettle();
        expect(row, findsNothing);
        expect(tester.takeException(), isNull);
      }
      // Also while the list is still closing.
      await show(tester);
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 32));
      await tester.pump(const Duration(milliseconds: 32));
      expect(row, findsNWidgets(3));
      await tester.pumpWidget(app(const StyledTextField()));
      expect(row, findsNothing);
    });

    testWidgets('its focus', (tester) async {
      final one = FocusNode(), other = FocusNode();
      addTearDown(one.dispose);
      addTearDown(other.dispose);
      await show(tester, value: 'lim', focusNode: one);
      one.requestFocus();
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      one.unfocus();
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      await show(tester, value: 'lim', focusNode: other);
      other.requestFocus();
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await tester.enterText(field, 'x');
      other.unfocus();
      await tester.pumpAndSettle();
      expect(text(tester), 'Lima');
      await show(tester, value: 'lim');
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
    });

    testWidgets('it does not take an option', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(
        app(StyledCombobox(options: cities, value: 'lim', onChanged: log.add)),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(log, ['osl']);
      expect(textOf(tester), 'Lima');
      expect(row, findsNothing);
    });
  });

  group('The list of a StyledCombobox', () {
    /// The box around the options, without the space beside it.
    Rect list(WidgetTester tester) =>
        tester.getRect(row.first).expandToInclude(tester.getRect(row.last));
    Rect fieldBox(WidgetTester tester) => tester.getRect(find.byType(FieldBox));

    testWidgets('is as wide as the field, and below it', (tester) async {
      await tester.pumpWidget(combobox());
      await tester.tap(input);
      await tester.pumpAndSettle();
      final field = fieldBox(tester);
      expect(list(tester).left, field.left + 4);
      expect(list(tester).right, field.right - 4);
      expect(list(tester).top, field.bottom + 8);
    });

    testWidgets('is above the field if there is no space', (tester) async {
      await tester.pumpWidget(combobox(alignment: Alignment.bottomCenter));
      await tester.tap(input);
      await tester.pumpAndSettle();
      final field = fieldBox(tester), places = <double>{};
      expect(list(tester).bottom, field.top - 8);
      // It stays at the field while there are fewer options, and also while it
      // closes.
      await tester.enterText(input, 'li');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        places.add(list(tester).bottom);
      }
      expect(places, {field.top - 8});
      await tester.enterText(input, 'lis');
      await tester.pumpAndSettle();
      expect(list(tester).bottom, field.top - 8);
      expect(list(tester).height, 40);
      nodeOf(tester).unfocus();
      await tester.pump();
      expect(list(tester).bottom, field.top - 8);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
    });

    testWidgets('can be narrower', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          combobox(
            direction: direction,
            builder: (value, onChanged) => StyledCombobox(
              options: cities,
              value: value,
              onChanged: onChanged,
              menuStyle: const Style(width: 200),
            ),
          ),
        );
        await tester.tap(input);
        await tester.pumpAndSettle();
        final field = fieldBox(tester), open = list(tester);
        expect(open.width, 192);
        if (direction == TextDirection.ltr) {
          expect(open.left, field.left + 4);
          expect(arrow(tester).dx, greaterThan(tester.getCenter(input).dx));
        } else {
          expect(open.right, field.right - 4);
        }
        // It closes in the same place.
        nodeOf(tester).unfocus();
        await tester.pump();
        expect(list(tester), open);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
        expect(list(tester).center.dx, moreOrLessEquals(open.center.dx));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('scrolls if it is long', (tester) async {
      final options = {for (var i = 0; i < 50; i++) i: 'City $i'};
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topCenter,
            child: StyledCombobox(
              options: options,
              value: 40,
              onChanged: (_) {},
              menuStyle: const Style(maxHeight: 200),
            ),
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      final around = tester.getRect(find.byType(ListView));
      expect(around.height, lessThanOrEqualTo(200));
      final chosen = tester.getRect(option('City 40'));
      expect(chosen.top, greaterThanOrEqualTo(around.top));
      expect(chosen.bottom, lessThanOrEqualTo(around.bottom));
    });

    testWidgets('stays fast with thousands of options', (tester) async {
      final options = _Counting({
        for (var i = 0; i < 20000; i++) i: 'Person $i',
      });
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topCenter,
            child: StyledCombobox(
              options: options,
              value: null,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      options.reads = 0;
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row.evaluate().length, lessThan(30));
      expect(options.reads, lessThan(1000));
      // Each letter goes through all of them once.
      options.reads = 0;
      await tester.enterText(input, '1999');
      await tester.pumpAndSettle();
      expect(optionsIn(tester).first, 'Person 1999');
      expect(options.reads, lessThan(25000));
      // Everything else doesn't.
      options.reads = 0;
      for (var i = 0; i < 5; i++) {
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
      }
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(options.reads, lessThan(1000));
    });

    testWidgets('moves smoothly', (tester) async {
      onComputer();
      await showFilmed(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: StyledCombobox(
            options: cities,
            value: null,
            onChanged: (_) {},
          ),
        ),
      );
      Future<void> smooth(
        String what,
        Future<void> Function() action, {
        double jump = 4,
      }) async {
        final change = await film(tester, action);
        expectSmooth(change, what);
        expect(change.jump, lessThan(jump), reason: '${change.changes}');
        await tester.pumpAndSettle();
      }

      await smooth('Opening', () => tester.tap(input));
      // Letters are there at once, but the box around the options isn't.
      final heights = <double>[];
      Future<void> watch(String text) async {
        heights.clear();
        await tester.enterText(input, text);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          heights.add(_boxAround(tester).height);
        }
        await tester.pumpAndSettle();
        final whole = (heights.last - heights.first).abs();
        for (var i = 1; i < heights.length; i++) {
          expect((heights[i] - heights[i - 1]).abs(), lessThan(whole * 0.4));
        }
      }

      final all = _boxAround(tester).height;
      await watch('os');
      expect(heights.first, moreOrLessEquals(all, epsilon: 8));
      expect(heights.last, all - 80);
      await watch('');
      expect(heights.last, all);
      await watch('nothing');
      expect(heights.last, lessThan(all - 60));
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      await smooth(
        'Closing',
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      );
      expect(row, findsNothing);
    });

    testWidgets('gets shorter in one go, also while it still opens', (
      tester,
    ) async {
      onComputer();
      const swing = StyleMotion.spring(
        duration: Duration(milliseconds: 420),
        bounce: 0.5,
      );
      for (final alignment in [Alignment.topCenter, Alignment.bottomCenter]) {
        for (final wait in [100, 400, 1000]) {
          await tester.pumpWidget(
            combobox(
              alignment: alignment,
              theme: const StyledThemeData(motion: swing),
            ),
          );
          await tester.tap(input);
          for (var time = 0; time < wait; time += 20) {
            await tester.pump(const Duration(milliseconds: 20));
          }
          await tester.enterText(input, 'os');
          final heights = <double>[];
          for (var time = 0; time < 700; time += 20) {
            await tester.pump(const Duration(milliseconds: 20));
            heights.add(_boxAround(tester).height);
          }
          await tester.pumpAndSettle();
          final low = _boxAround(tester).height;
          expect(heights.first, greaterThan(low + 60), reason: '$wait');
          for (var i = 1; i < heights.length; i++) {
            expect(heights[i], lessThan(heights[i - 1] + 0.01), reason: '$i');
          }
          // It is never too low for its options, and it gets there in time.
          expect(heights.last, moreOrLessEquals(low, epsilon: 1));
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('can open again while it closes', (tester) async {
      onComputer();
      await tester.pumpWidget(combobox());
      await tester.tap(input);
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(milliseconds: 32));
        await tester.pump(const Duration(milliseconds: 32));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 32));
      }
      // The old ones fade away in front of the new one.
      expect(row.evaluate().length, greaterThan(3));
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(textOf(tester), 'Oslo');
      expect(row, findsNothing);
    });

    testWidgets('can close right after it has found nothing', (tester) async {
      onComputer();
      await tester.pumpWidget(combobox());
      for (final close in <Future<void> Function()>[
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () => tester.tapAt(const Offset(400, 500)),
      ]) {
        await tester.tap(input);
        await tester.pumpAndSettle();
        await tester.enterText(input, 'xyz');
        await tester.pump();
        await close();
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(find.text('No results'), findsNothing);
      }
    });

    testWidgets('comes back if there was nothing for a moment', (tester) async {
      onComputer();
      tester.resize(const Size(420, 420));
      await tester.pumpWidget(filmed(combobox()));
      await tester.tap(input);
      await tester.pumpAndSettle();
      for (final frames in [1, 6]) {
        await tester.enterText(input, 'xyz');
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        // The options are still fading away.
        expect(row, findsNWidgets(3));
        await tester.enterText(input, '');
        await tester.pump();
        expect(row, findsNWidgets(3));
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        expect(statesOf(tester, 'Lisbon'), contains(WidgetState.focused));
        expect(find.text('No results'), findsNothing);
      }
      expectSmooth(
        await film(
          tester,
          () => tester.enterText(input, 'xyz'),
          next: () => tester.enterText(input, ''),
        ),
        'Coming back',
      );
    });

    testWidgets('only fades for somebody who wants less motion', (
      tester,
    ) async {
      onComputer();
      tester.wantLessMotion();
      await showFilmed(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: StyledCombobox(
            options: cities,
            value: null,
            onChanged: (_) {},
            menuStyle: const Style(hidden: Style(offset: Offset(0, 90))),
          ),
        ),
      );
      final text = find.text('Oslo');
      await expectToFade(tester, text, () => tester.tap(input));
      await expectToFade(
        tester,
        text,
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      );
      expect(text, findsNothing);
    });
  });

  group('StyledCombobox with a search', () {
    final spinner = find.byType(StyledProgressRing);

    /// A server that answers when the test wants it to.
    late Map<String, List<Completer<Map<String, String>>>> asked;
    setUp(() => asked = {});
    Future<Map<String, String>> search(String text) {
      final answer = Completer<Map<String, String>>();
      asked.putIfAbsent(text, () => []).add(answer);
      return answer.future;
    }

    Widget people({
      String? value,
      Map<String, String> options = const {},
      ValueChanged<String?>? onChanged,
    }) => combobox(
      value: value,
      onChanged: onChanged,
      builder: (value, onChanged) => StyledCombobox(
        labelText: 'City',
        options: options,
        search: search,
        value: value,
        onChanged: onChanged,
      ),
    );

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(input, text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
    }

    testWidgets('asks a server after a pause', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(people(onChanged: log.add));
      await tester.tap(input);
      await tester.pumpAndSettle();
      // Nobody knows yet what there is.
      expect(row, findsNothing);
      expect(spinner, findsNothing);
      await tester.enterText(input, 'l');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(input, 'li');
      await tester.pump(const Duration(milliseconds: 200));
      expect(asked, isEmpty);
      expect(spinner, findsOne);
      await tester.pump(const Duration(milliseconds: 100));
      expect(asked.keys, ['li']);
      await tester.pump(const Duration(seconds: 1));
      expect(spinner, findsOne);

      // There is nothing to take yet.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(nodeOf(tester).hasFocus, isTrue);
      asked['li']!.single.complete({'lim': 'Lima', 'lis': 'Lisbon'});
      await tester.pumpAndSettle();
      expect(spinner, findsNothing);
      expect(optionsIn(tester), ['Lima', 'Lisbon']);
      await tester.tap(option('Lisbon'));
      await tester.pumpAndSettle();
      // It still knows what this is called.
      expect(log, ['lis']);
      expect(textOf(tester), 'Lisbon');
      expect(asked.keys, ['li']);

      // Now, there is nothing to see again before somebody types.
      onComputer();
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(find.byType(ListView), findsNothing);
      expect(asked.keys, ['li']);
    });

    testWidgets('leaves the enter key to an input method', (tester) async {
      await tester.pumpWidget(people());
      await tester.tap(input);
      await tester.pumpAndSettle();
      for (final (composing, isHandled) in [
        // It needs the key to end a word, also while the field waits.
        (const TextRange(start: 0, end: 1), isFalse),
        (TextRange.empty, isTrue),
      ]) {
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: '日',
            selection: const TextSelection.collapsed(offset: 1),
            composing: composing,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(spinner, findsOne);
        expect(await tester.sendKeyEvent(LogicalKeyboardKey.enter), isHandled);
      }
      await tester.pump(const Duration(milliseconds: 300));
      asked['日']!.last.complete({'nih': '日本'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['日本']);
    });

    testWidgets('leaves out answers that are too late', (tester) async {
      await tester.pumpWidget(people());
      await type(tester, 'li');
      await type(tester, 'os');
      expect(asked.keys, ['li', 'os']);
      asked['os']!.single.complete({'osl': 'Oslo'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Oslo']);
      asked['li']!.single.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Oslo']);

      // What was there before stays until there is something else.
      await type(tester, 'l');
      expect(optionsIn(tester), ['Oslo']);
      expect(spinner, findsOne);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(textOf(tester), 'l');
      asked['l']!.single.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima']);
    });

    testWidgets('says if there is nothing', (tester) async {
      await tester.pumpWidget(people());
      await type(tester, 'xy');
      asked['xy']!.single.complete({});
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOne);
      expect(spinner, findsNothing);

      // Without a text, there is nothing to say.
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsNothing);
      expect(asked.keys, ['xy']);
    });

    testWidgets('can be tried again', (tester) async {
      onComputer();
      await tester.pumpWidget(people());
      await type(tester, 'li');
      asked['li']!.last.completeError('No internet');
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load results"), findsOne);
      await tester.tap(find.text('Try again'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(asked['li'], hasLength(2));
      expect(nodeOf(tester).hasFocus, isTrue);
      expect(spinner, findsOne);
      expect(find.text('Loading'), findsOne);
      asked['li']!.last.completeError('Still no internet');
      await tester.pumpAndSettle();

      // With keys, too.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(
        tester.widget<OptionRow>(row).states,
        contains(WidgetState.focused),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 300));
      expect(asked['li'], hasLength(3));
      asked['li']!.last.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima']);
    });

    testWidgets('stops waiting when it closes', (tester) async {
      onComputer();
      await tester.pumpWidget(people());
      await tester.enterText(input, 'li');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));
      expect(asked, isEmpty);
      expect(spinner, findsNothing);

      // It goes on when it opens again.
      await tester.tap(input);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(asked.keys, ['li']);
      expect(spinner, findsOne);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(spinner, findsNothing);
      asked['li']!.single.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(row, findsNothing);
    });

    testWidgets('can have options from the start', (tester) async {
      final log = <String?>[];
      await tester.pumpWidget(people(options: cities, onChanged: log.add));
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      await type(tester, 'rio');
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      asked['rio']!.single.complete({'rio': 'Rio'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Rio']);
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Oslo']);
      expect(log, isEmpty);
    });

    testWidgets('knows what its value is called', (tester) async {
      await tester.pumpWidget(
        people(value: 'rio', options: const {'rio': 'Rio'}),
      );
      expect(textOf(tester), 'Rio');
      // The only option is there for its name, so there is nothing to choose.
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
    });

    testWidgets('says that it is loading', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(people());
      await type(tester, 'li');
      expect(tester.heard('Loading'), isSemantics(isLiveRegion: true));
      asked['li']!.last.completeError('No internet');
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Loading'), findsNothing);
      expect(
        tester.heard(RegExp('Couldn.t load results')),
        isSemantics(isLiveRegion: true),
      );
      expect(tester.heard('Try again'), isSemantics(isButton: true));
      tester.semantics.tap(find.semantics.byLabel('Try again'));
      await tester.pump(const Duration(milliseconds: 300));
      asked['li']!.last.complete({});
      await tester.pumpAndSettle();
      expect(tester.heard('No results'), isSemantics(isLiveRegion: true));
      semantics.dispose();
    });
  });

  testWidgets('What is at the end of a field is at the same place in each', (
    tester,
  ) async {
    for (final theme in [
      const StyledThemeData(),
      const StyledThemeData(fields: Style(color: Color(0xFF10101A))),
      const StyledThemeData(
        innerButton: Style(textStyle: TextStyle(color: red)),
      ),
    ]) {
      for (final scale in [1.0, 2.0]) {
        const options = {1: 'One', 2: 'Two'};
        final fields = [
          StyledSelect(value: 1, options: options, onChanged: (_) {}),
          StyledCombobox(value: 1, options: options, onChanged: (_) {}),
          StyledMultiSelect(
            values: const {1},
            options: options,
            onChanged: (_) {},
          ),
          StyledDatePicker(value: DateTime(2026, 6), onChanged: (_) {}),
          StyledNumberField(value: 1, onChanged: (_) {}),
          const StyledTextField(trailing: StyledGlyph(RawGlyph.search)),
        ];
        await tester.pumpWidget(
          app(
            theme: theme,
            textScale: scale,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final field in fields)
                  Hug(key: ObjectKey(field), child: field),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final icons = [
          for (final field in fields)
            tester.getRect(
              find
                  .descendant(
                    of: find.byWidget(field),
                    matching: find.byType(StyledGlyph),
                  )
                  .last,
            ),
        ];
        final reason = '$theme, $scale, $icons';
        final heights = {
          for (final field in fields)
            tester.getSize(find.byWidget(field)).height,
        };
        // Letters of a test have no space around them, so larger icons need
        // more than those.
        if (scale == 1) expect(heights, {40});
        for (final (index, icon) in icons.indexed) {
          expect(icon.right, moreOrLessEquals(788), reason: reason);
          // The last one is an icon of the app, which is a little larger.
          expect(
            icon.size,
            within(
              distance: 0.01,
              from: Size.square(index < 5 ? 17 : 18) * scale,
            ),
            reason: reason,
          );
        }
        final colors = {
          for (final field in fields.take(5))
            IconTheme.of(
              tester.element(
                find
                    .descendant(
                      of: find.byWidget(field),
                      matching: find.byType(StyledGlyph),
                    )
                    .last,
              ),
            ).color,
        };
        expect(colors, hasLength(1), reason: reason);
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
