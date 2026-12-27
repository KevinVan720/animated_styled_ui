import 'dart:async';
import 'dart:collection' show MapView;
import 'dart:ui' show Tristate;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/components/chip.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/floating_list.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

const cities = {'ber': 'Berlin', 'lim': 'Lima', 'lis': 'Lisbon', 'osl': 'Oslo'};

typedef _Cities = Set<String>;

void main() {
  final input = find.byType(EditableText);
  final box = find.byType(FieldBox);
  final row = find.byType(OptionRow);

  FocusNode nodeOf(WidgetTester tester) =>
      tester.widget<EditableText>(input).focusNode;
  String textOf(WidgetTester tester) =>
      tester.widget<EditableText>(input).controller.text;
  Finder option(String name) => find.widgetWithText(OptionRow, name);
  Finder tag(String name) => find.widgetWithText(ChipBox, name);
  Finder cross(String name) =>
      find.descendant(of: tag(name), matching: find.byType(InnerButton));
  List<String> tagsIn(WidgetTester tester) => [
    for (final tag in tester.widgetList<ChipBox>(find.byType(ChipBox)))
      tag.label,
  ];
  List<String> optionsIn(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: row, matching: find.byType(Text)),
    ))
      text.data!,
  ];
  Set<WidgetState> statesOf(WidgetTester tester, String name) =>
      tester.widget<OptionRow>(option(name)).states;
  bool hasMark(WidgetTester tester, String name) =>
      tester.widget<OptionRow>(option(name)).isMarked!;

  /// The option that the enter key takes.
  String litIn(WidgetTester tester) => optionsIn(
    tester,
  ).singleWhere((name) => statesOf(tester, name).contains(WidgetState.focused));

  /// Which tag the keys are at.
  String? focusedTag(WidgetTester tester) => tester
      .widgetList<ChipBox>(find.byType(ChipBox))
      .where((tag) => tag.isFocused!)
      .firstOrNull
      ?.label;

  /// A computer has a mouse and a keyboard.
  void onComputer() {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
  }

  Widget multi({
    _Cities values = const {},
    Map<String, String> options = cities,
    ValueChanged<_Cities>? onChanged,
    TextDirection direction = TextDirection.ltr,
    double width = 300,
    StyledThemeData? theme,
    StyledMultiSelect<String> Function(
      _Cities values,
      ValueChanged<_Cities> onChanged,
    )?
    builder,
  }) => app(
    direction: direction,
    theme: theme,
    Align(
      alignment: Alignment.topCenter,
      child: Keeper<_Cities>(
        values,
        builder: (values, keep) {
          void change(_Cities values) {
            onChanged?.call(values);
            keep(values);
          }

          return SizedBox(
            width: width,
            child:
                builder?.call(values, change) ??
                StyledMultiSelect(
                  labelText: 'Cities',
                  hintText: 'Where to?',
                  options: options,
                  values: values,
                  onChanged: change,
                ),
          );
        },
      ),
    ),
  );

  /// Lets somebody create a label, but none with a space in it.
  StyledMultiSelect<String> labels(
    _Cities values,
    ValueChanged<_Cities> onChanged,
  ) => StyledMultiSelect(
    options: const {'bug': 'Bug', 'big': 'Big'},
    values: values,
    onChanged: onChanged,
    onCreate: (text) => text.contains(' ') ? null : text.toLowerCase(),
  );

  group('StyledMultiSelect', () {
    testWidgets('lets somebody choose several options', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(multi(onChanged: log.add));
      expect(find.text('Where to?'), findsOne);
      expect(row, findsNothing);
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);

      // It stays open for the next one.
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      await tester.tap(option('Lima'));
      await tester.pumpAndSettle();
      expect(log, [
        {'osl'},
        {'osl', 'lim'},
      ]);
      expect(tagsIn(tester), ['Oslo', 'Lima']);
      expect(find.text('Where to?'), findsNothing);
      expect(textOf(tester), '');
      expect(nodeOf(tester).hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);

      // What is chosen has a check mark, and can be taken back.
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);
      expect(
        [for (final name in optionsIn(tester)) hasMark(tester, name)],
        [false, true, false, true],
      );
      expect(statesOf(tester, 'Lima'), contains(WidgetState.selected));
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(log.last, {'lim'});
      expect(tagsIn(tester), ['Lima']);
      expect(hasMark(tester, 'Oslo'), isFalse);

      // Nobody has changed the values that the app had before.
      expect(log.first, {'osl'});
    });

    testWidgets('has a cross in each tag', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(values: {'ber', 'lim', 'osl'}, onChanged: log.add),
      );
      await tester.tap(cross('Lima'));
      await tester.pumpAndSettle();
      expect(log, [
        {'ber', 'osl'},
      ]);
      expect(tagsIn(tester), ['Berlin', 'Oslo']);
      // Whoever only removes something doesn't need the list.
      expect(row, findsNothing);
      await tester.tap(cross('Berlin'));
      await tester.pumpAndSettle();
      await tester.tap(cross('Oslo'));
      await tester.pumpAndSettle();
      expect(log.last, isEmpty);
      expect(find.byType(ChipBox), findsNothing);
      expect(find.text('Where to?'), findsOne);
    });

    testWidgets('has fewer options while somebody types', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(multi(values: {'ber'}, onChanged: log.add));
      await tester.enterText(input, 'LI');
      await tester.pumpAndSettle();
      // Nobody looks for what is there already, so that is at the end.
      expect(optionsIn(tester), ['Lima', 'Lisbon', 'Berlin']);
      expect(hasMark(tester, 'Berlin'), isTrue);
      expect(litIn(tester), 'Lima');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, [
        {'ber', 'lim'},
      ]);

      // The field is empty again, and shows all of them.
      expect(textOf(tester), '');
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);
      await tester.enterText(input, 'xy');
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(find.text('No results'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(textOf(tester), 'xy');
      expect(log, hasLength(1));
    });

    testWidgets('works with keys', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(multi(onChanged: log.add));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(litIn(tester), 'Berlin');
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, [
        {'lis'},
      ]);
      // The keys go on from there.
      expect(litIn(tester), 'Lisbon');
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(litIn(tester), 'Oslo');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log.last, {'lis', 'osl'});
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log.last, {'lis'});
      expect(litIn(tester), 'Oslo');

      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(row, findsNothing);
      expect(nodeOf(tester).hasFocus, isTrue);
      final count = log.length;
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, hasLength(count));
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(row, findsNWidgets(4));
    });

    testWidgets('takes a key only once', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(multi(onChanged: log.add));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, [
        {'ber'},
      ]);
      // In a browser, the text field also hears about it.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      // And some people hold it for too long.
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, hasLength(1));
      expect(nodeOf(tester).hasFocus, isTrue);
    });

    testWidgets('removes the last tag with the backspace key', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(values: {'ber', 'lim', 'osl'}, onChanged: log.add),
      );
      await tester.enterText(input, 'l');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.backspace);
      await tester.enterText(input, '');
      // Whoever holds the key only wants to clear the text.
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(log, isEmpty);

      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(log, [
        {'ber', 'lim'},
      ]);
      expect(nodeOf(tester).hasPrimaryFocus, isTrue);
      await tester.pressKey(LogicalKeyboardKey.backspace);
      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(log.last, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(log, hasLength(3));
      expect(tagsIn(tester), isEmpty);
    });

    testWidgets('has tags that keys can go to', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(values: {'ber', 'lim', 'lis', 'osl'}, onChanged: log.add),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(row, findsNWidgets(4));
      Set<WidgetState> states() => tester.widget<FieldBox>(box).states;
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(focusedTag(tester), 'Oslo');
      // The field still looks as if somebody uses it, but nobody types.
      expect(states(), contains(WidgetState.focused));
      expect(row, findsNothing);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(focusedTag(tester), 'Lima');

      // The one before it is the next one.
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(log, [
        {'ber', 'lis', 'osl'},
      ]);
      expect(focusedTag(tester), 'Berlin');
      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(log.last, {'lis', 'osl'});
      expect(focusedTag(tester), isNull);
      expect(nodeOf(tester).hasFocus, isTrue);

      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(focusedTag(tester), 'Oslo');
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(focusedTag(tester), isNull);
      expect(nodeOf(tester).hasFocus, isTrue);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(nodeOf(tester).hasFocus, isTrue);
    });

    testWidgets('is one stop for the tab key', (tester) async {
      onComputer();
      await tester.pumpWidget(
        app(
          Column(
            children: [
              StyledMultiSelect(
                options: cities,
                values: const {'ber', 'osl'},
                onChanged: (_) {},
              ),
              const StyledTextField(),
            ],
          ),
        ),
      );
      Set<WidgetState> states() => tester.widget<FieldBox>(box.first).states;
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(states(), {WidgetState.focused});
      expect(row, findsNWidgets(4));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(states(), isEmpty);
      expect(row, findsNothing);
      expect(
        tester.widget<EditableText>(input.last).focusNode.hasFocus,
        isTrue,
      );
    });

    testWidgets('takes a name when a comma ends it', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(multi(onChanged: log.add));
      await tester.enterText(input, 'lisbon,');
      await tester.pumpAndSettle();
      expect(log, [
        {'lis'},
      ]);
      expect(textOf(tester), '');

      // Somebody can paste several, and maybe has to correct some.
      await tester.enterText(input, 'Lisbon, Oslo, Rome, ber');
      await tester.pumpAndSettle();
      expect(log.last, {'lis', 'osl'});
      expect(textOf(tester), 'Rome, ber');
      await tester.enterText(input, 'Rome,');
      await tester.pumpAndSettle();
      expect(textOf(tester), 'Rome,');
      expect(log, hasLength(2));

      // Not all commas look the same.
      await tester.enterText(input, 'lima、berlin،');
      await tester.pumpAndSettle();
      expect(log.last, {'lis', 'osl', 'lim', 'ber'});
    });

    testWidgets('can have names with a comma in them', (tester) async {
      final log = <_Cities>[];
      const options = {'fr': 'Paris', 'tx': 'Paris, Texas', 'or': 'Salem'};
      await tester.pumpWidget(
        multi(
          onChanged: log.add,
          builder: (values, onChanged) => StyledMultiSelect(
            options: options,
            values: values,
            onChanged: onChanged,
            onCreate: (text) => text,
          ),
        ),
      );
      await tester.enterText(input, 'paris, ');
      await tester.pumpAndSettle();
      expect(textOf(tester), 'paris, ');
      expect(optionsIn(tester).first, 'Paris, Texas');
      await tester.tap(option('Paris, Texas'));
      await tester.pumpAndSettle();
      expect(log, [
        {'tx'},
      ]);
      expect(tagsIn(tester), ['Paris, Texas']);
    });

    testWidgets('only keeps what is a value', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(multi(values: {'osl'}, onChanged: log.add));
      Future<void> leaveAfter(String text) async {
        await tester.enterText(input, text);
        nodeOf(tester).unfocus();
        await tester.pumpAndSettle();
        expect(textOf(tester), '');
      }

      await leaveAfter('li');
      await leaveAfter('Rome');
      // What is there already doesn't go away again.
      await leaveAfter('oslo');
      expect(log, isEmpty);
      await leaveAfter('lima ');
      expect(log, [
        {'osl', 'lim'},
      ]);
    });

    testWidgets('waits while another app is in front', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(onChanged: log.add, builder: labels, values: {'bug'}),
      );
      await tester.enterText(input, 'hal');
      final binding = tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      // On a computer, this happens to every focus.
      nodeOf(tester).unfocus();
      await tester.pump();
      expect(textOf(tester), 'hal');
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      nodeOf(tester).requestFocus();
      await tester.pumpAndSettle();
      expect(textOf(tester), 'hal');
      expect(log, isEmpty);
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(log, [
        {'bug', 'hal'},
      ]);
    });

    testWidgets('can create values', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(multi(onChanged: log.add, builder: labels));
      await tester.enterText(input, 'B');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Bug', 'Big', 'B']);
      expect(find.byType(StyledGlyph), findsWidgets);
      await tester.tap(option('B'));
      await tester.pumpAndSettle();
      expect(log, [
        {'b'},
      ]);
      // It is called what somebody has written.
      expect(tagsIn(tester), ['B']);
      expect(textOf(tester), '');
      expect(row, findsNWidgets(2));

      // If there is nothing else, the enter key is enough. And if there is
      // something with this name, nobody needs another one.
      await tester.enterText(input, 'Urgent');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Urgent']);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log.last, {'b', 'urgent'});
      await tester.enterText(input, 'big');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Big']);
      await tester.enterText(input, 'urgent');
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(find.text('No results'), findsOne);
      await tester.enterText(input, 'one, two,');
      await tester.pumpAndSettle();
      expect(log.last, {'b', 'urgent', 'one', 'two'});
      await tester.enterText(input, 'three');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(log.last, {'b', 'urgent', 'one', 'two', 'three'});
    });

    testWidgets('needs no options if somebody can create them', (tester) async {
      onComputer();
      await tester.pumpWidget(
        multi(
          builder: (values, onChanged) => StyledMultiSelect(
            hintText: 'Names',
            values: values,
            onChanged: onChanged,
            onCreate: (text) => text,
          ),
        ),
      );
      // There is nothing to open.
      expect(
        tester
            .widget<InnerButton>(
              find.descendant(
                of: find.byType(ListButtons),
                matching: find.byType(InnerButton),
              ),
            )
            .isThere,
        isFalse,
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      await tester.enterText(input, 'Ada');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Ada']);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tagsIn(tester), ['Ada']);
      expect(row, findsNothing);
      await tester.enterText(input, 'Ben');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Ada', 'Ben']);
    });

    testWidgets('leaves a text that can not be a value', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(multi(onChanged: log.add, builder: labels));
      await tester.enterText(input, 'a b');
      await tester.pumpAndSettle();
      await tester.tap(option('a b'));
      await tester.pump();
      expect(textOf(tester), 'a b');
      await tester.pumpAndSettle();
      expect(textOf(tester), 'a b');
      expect(optionsIn(tester), ['a b']);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(textOf(tester), 'a b');
      await tester.enterText(input, 'a b, c,');
      await tester.pumpAndSettle();
      expect(textOf(tester), 'a b, ');
      expect(log, [
        {'c'},
      ]);
      // Without a list, the enter key does the same.
      await tester.enterText(input, 'd');
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(row, findsNothing);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log.last, {'c', 'd'});
      expect(textOf(tester), '');
    });

    testWidgets('can have a limit', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(
          values: {'ber'},
          onChanged: log.add,
          builder: (values, onChanged) => StyledMultiSelect(
            options: cities,
            values: values,
            onChanged: onChanged,
            maxValues: 2,
            onCreate: (text) => text,
          ),
        ),
      );
      await tester.enterText(input, 'lima, oslo, ');
      await tester.pumpAndSettle();
      expect(log, [
        {'ber', 'lim'},
      ]);
      expect(textOf(tester), 'oslo, ');
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      expect(
        [
          for (final name in optionsIn(tester))
            statesOf(tester, name).contains(WidgetState.disabled),
        ],
        [false, false, true, true],
      );
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(log, hasLength(1));
      await tester.enterText(input, 'new');
      await tester.pumpAndSettle();
      expect(statesOf(tester, 'new'), contains(WidgetState.disabled));
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(log, hasLength(1));

      // If one is gone, there is space for another one.
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.tap(option('Berlin'));
      await tester.pumpAndSettle();
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(log.last, {'lim', 'osl'});
    });

    testWidgets('can have options that nobody can change', (tester) async {
      onComputer();
      final semantics = tester.ensureSemantics();
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(
          values: {'osl', 'ber'},
          onChanged: log.add,
          builder: (values, onChanged) => StyledMultiSelect(
            options: cities,
            values: values,
            onChanged: onChanged,
            isOptionEnabled: (city) => city != 'ber' && city != 'lis',
          ),
        ),
      );
      expect(cross('Oslo'), findsOne);
      expect(cross('Berlin'), findsNothing);
      expect(
        tester.heard('Berlin'),
        isSemantics(label: 'Berlin', customActions: const []),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(statesOf(tester, 'Berlin'), contains(WidgetState.disabled));
      expect(litIn(tester), 'Lima');
      await tester.pressKey(LogicalKeyboardKey.backspace);
      await tester.enterText(input, 'Lisbon');
      await tester.pumpAndSettle();
      await tester.tap(option('Lisbon'));
      await tester.enterText(input, 'Lisbon,');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      semantics.dispose();
    });

    testWidgets('can have two options with the same name', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(
          onChanged: log.add,
          builder: (values, onChanged) => StyledMultiSelect(
            options: const {'or': 'Portland', 'me': 'Portland'},
            values: values,
            onChanged: onChanged,
            onCreate: (text) => text,
          ),
        ),
      );
      await tester.enterText(input, 'portland,');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.tap(option('Portland').last);
      await tester.pumpAndSettle();
      expect(log, [
        {'me'},
      ]);
    });

    testWidgets('has the same parts as every field', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Column(
            children: [
              StyledMultiSelect<String>(
                options: cities,
                values: const {},
                onChanged: (_) {},
                labelText: 'Cities',
                hintText: 'Where to?',
                helperText: 'Or countries',
                errorText: 'Choose a city.',
                required: true,
                leading: const StyledGlyph(RawGlyph.search),
              ),
              const StyledMultiSelect(
                options: cities,
                values: {'osl'},
                onChanged: null,
                hintText: 'Any country',
                semanticLabel: 'Countries',
              ),
            ],
          ),
        ),
      );
      expect(find.text('Where to?'), findsOne);
      expect(find.text('Any country'), findsNothing);
      expect(find.text('Choose a city.'), findsOne);
      expect(find.text('Or countries'), findsNothing);
      expect(
        tester.getCenter(find.byType(StyledGlyph).first).dx,
        lessThan(tester.getTopLeft(input.first).dx),
      );
      expect(
        tester.heard(RegExp('Cities')),
        isSemantics(
          isTextField: true,
          isEnabled: true,
          isRequired: true,
          validationResult: SemanticsValidationResult.invalid,
        ),
      );
      expect(
        tester.heard('Countries'),
        isSemantics(isTextField: true, hasEnabledState: true, isEnabled: false),
      );
      // Its label belongs to it, too.
      await tester.tap(find.textContaining('Cities'));
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(4));
      semantics.dispose();
    });

    testWidgets('can be disabled', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const StyledMultiSelect(
            options: cities,
            values: {'osl', 'ber'},
            onChanged: null,
          ),
        ),
      );
      expect(find.byType(InnerButton), findsOne);
      expect(tester.widget<FieldBox>(box).states, {WidgetState.disabled});
      await tester.tap(find.text('Oslo'), warnIfMissed: false);
      await tester.tapAt(tester.getCenter(box));
      await tester.tap(find.byType(InnerButton), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(nodeOf(tester).hasFocus, isFalse);
      // Its tags are only texts.
      expect(
        tester.heard('Oslo'),
        isSemantics(label: 'Oslo', isButton: false, customActions: const []),
      );
      semantics.dispose();
    });

    testWidgets('can have the focus at the start', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        multi(
          builder: (values, onChanged) => StyledMultiSelect(
            options: cities,
            values: values,
            onChanged: onChanged,
            focusNode: node,
            autofocus: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(node.hasFocus, isTrue);
      expect(row, findsNWidgets(4));
    });

    testWidgets('can have more than texts in its options', (tester) async {
      await tester.pumpWidget(
        multi(
          builder: (values, onChanged) => StyledMultiSelect(
            options: cities,
            values: values,
            onChanged: onChanged,
            onCreate: (text) => text,
            itemBuilder: (context, city) => Text('$city: ${cities[city]}'),
          ),
        ),
      );
      await tester.enterText(input, 'lis');
      await tester.pumpAndSettle();
      // The app doesn't know what is still new.
      expect(optionsIn(tester), ['lis: Lisbon', 'lis']);
      await tester.tap(option('lis: Lisbon'));
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Lisbon']);
    });

    testWidgets('has a style for each part', (tester) async {
      await tester.pumpWidget(
        multi(
          values: {'osl'},
          builder: (values, onChanged) => StyledMultiSelect(
            options: cities,
            values: values,
            onChanged: onChanged,
            labelText: 'Cities',
            hintText: 'Where to?',
            helperText: 'Or countries',
            style: const Style(
              color: yellow,
              textStyle: TextStyle(color: blue),
            ),
            hintStyle: const Style(textStyle: TextStyle(color: green)),
            labelStyle: const Style(textStyle: TextStyle(color: red)),
            helperStyle: const Style(textStyle: TextStyle(color: blue)),
            tagStyle: const Style(
              color: red,
              textStyle: TextStyle(color: yellow),
            ),
            buttonStyle: const Style(color: green),
            menuStyle: const Style(color: yellow),
            itemStyle: const Style(selected: Style(color: blue)),
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(tester.lookIn(box).color, yellow);
      expect(tester.lookIn(tag('Oslo')).color, red);
      expect(tester.lookIn(tag('Oslo')).textStyle!.color, yellow);
      for (final button in [cross('Oslo'), find.byType(ListButtons)]) {
        expect(tester.lookIn(button).color, green);
      }
      expect(tester.widget<EditableText>(input).style.color, blue);
      expect(tester.textStyleOf('Cities').color, red);
      expect(tester.textStyleOf('Or countries').color, blue);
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
      await tester.enterText(input, '');
      await tester.tap(cross('Oslo'));
      await tester.pumpAndSettle();
      expect(tester.textStyleOf('Where to?').color, green);
    });

    testWidgets('has the look of the theme', (tester) async {
      await tester.pumpWidget(
        multi(
          values: {'osl'},
          theme: const StyledThemeData(
            tag: Style(
              color: red,
              focused: Style(color: blue),
            ),
            innerButton: Style(textStyle: TextStyle(color: green)),
          ),
        ),
      );
      expect(tester.lookIn(tag('Oslo')).color, red);
      expect(tester.lookIn(cross('Oslo')).textStyle!.color, green);
      nodeOf(tester).requestFocus();
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(tester.lookIn(tag('Oslo')).color, blue);
    });

    testWidgets('can be checked in a form', (tester) async {
      final form = GlobalKey<RawFormState>();
      final node = FocusNode();
      addTearDown(node.dispose);
      _Cities? saved;
      await tester.pumpWidget(
        app(
          RawForm(
            key: form,
            child: RawFormField<_Cities>(
              initialValue: const {'osl'},
              focusNode: node,
              validator: (cities) =>
                  cities!.length < 2 ? 'Choose two cities.' : null,
              onSaved: (cities) => saved = cities,
              builder: (field) => StyledMultiSelect(
                focusNode: node,
                options: cities,
                values: field.value!,
                onChanged: field.didChange,
                errorText: field.errorText,
              ),
            ),
          ),
        ),
      );
      form.currentState!.submit();
      await tester.pumpAndSettle();
      expect(find.text('Choose two cities.'), findsOne);
      expect(nodeOf(tester).hasFocus, isTrue);
      await tester.enterText(input, 'berlin');
      nodeOf(tester).unfocus();
      await tester.pumpAndSettle();
      form.currentState!.submit();
      await tester.pumpAndSettle();
      expect(find.text('Choose two cities.'), findsNothing);
      expect(saved, {'osl', 'ber'});
      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Oslo']);
    });

    testWidgets('has to know what its values are called', (tester) async {
      await tester.pumpWidget(multi(values: {'osl', 'rio'}));
      expect(
        tester.takeException(),
        isA<AssertionError>().having(
          (error) => error.message,
          'message',
          contains('not in its options: rio.'),
        ),
      );
      // If somebody can create them, they are not in there.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(multi(values: {'bug', 'rio'}, builder: labels));
      expect(tagsIn(tester), ['Bug', 'rio']);
    });

    testWidgets('is one field for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      final log = <_Cities>[];
      await tester.pumpWidget(
        multi(
          values: {'osl', 'ber'},
          onChanged: log.add,
          builder: (values, onChanged) => StyledMultiSelect(
            labelText: 'Cities',
            helperText: 'Or countries',
            options: cities,
            values: values,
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
          label: 'Cities',
          hint: 'Or countries',
          value: '',
          isTextField: true,
          hasEnabledState: true,
          isEnabled: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      // Each tag is one thing, and so is its cross.
      expect(find.semantics.byLabel('Oslo'), findsOne);
      expect(tester.heard('Remove Oslo'), isSemantics(isButton: true));

      tester.semantics.performAction(node, SemanticsAction.expand);
      await tester.pumpAndSettle();
      expect(field(), isSemantics(isFocused: true, isExpanded: true));
      expect(
        tester.heard('Lima'),
        isSemantics(isButton: true, isSelected: false),
      );
      SemanticsNode chosen(String name) => find.semantics
          .byPredicate((node) {
            final data = node.getSemanticsData();
            return !node.isMergedIntoParent &&
                data.flagsCollection.isSelected == Tristate.isTrue &&
                data.label == name;
          })
          .evaluate()
          .single;
      expect(chosen('Oslo'), isSemantics(isButton: true));
      tester.semantics.tap(find.semantics.byLabel('Lima'));
      await tester.pumpAndSettle();
      expect(log, [
        {'osl', 'ber', 'lim'},
      ]);
      expect(chosen('Lima'), isSemantics(isButton: true));
      expect(field(), isSemantics(value: '', isExpanded: true));
      tester.semantics.performAction(node, SemanticsAction.collapse);
      await tester.pumpAndSettle();
      expect(row, findsNothing);

      // A tag goes away with its cross, or with an action.
      tester.semantics.tap(find.semantics.byLabel('Remove Oslo'));
      await tester.pumpAndSettle();
      expect(log.last, {'ber', 'lim'});
      expect(find.semantics.byLabel('Oslo'), findsNothing);
      tester.semantics.customAction(
        find.semantics.byLabel('Lima'),
        const CustomSemanticsAction(label: 'Remove'),
      );
      await tester.pumpAndSettle();
      expect(log.last, {'ber'});
      semantics.dispose();
    });
  });

  group('Something else changes a StyledMultiSelect:', () {
    Future<void> show(
      WidgetTester tester, {
      _Cities values = const {},
      Map<String, String> options = cities,
      bool isEnabled = true,
      FocusNode? focusNode,
      Key? key,
    }) => tester.pumpWidget(
      app(
        isCentered: false,
        Column(
          children: [
            StyledMultiSelect(
              key: key,
              options: options,
              values: values,
              onChanged: isEnabled ? (_) {} : null,
              focusNode: focusNode,
            ),
            const StyledTextField(),
          ],
        ),
      ),
    );
    final field = input.first;
    FocusNode focusOf(WidgetTester tester) =>
        tester.widget<EditableText>(field).focusNode;

    testWidgets('its values', (tester) async {
      await show(tester, values: {'lim'});
      await show(tester, values: {'osl', 'lim'});
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Oslo', 'Lima']);
      expect(row, findsNothing);

      // Also while somebody uses it.
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(hasMark(tester, 'Oslo'), isTrue);
      await show(tester, values: {'ber'});
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Berlin']);
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);
      expect(hasMark(tester, 'Oslo'), isFalse);
      expect(hasMark(tester, 'Berlin'), isTrue);
      expect(focusOf(tester).hasFocus, isTrue);
      await show(tester);
      await tester.pumpAndSettle();
      expect(tagsIn(tester), isEmpty);
    });

    testWidgets('its options', (tester) async {
      await show(tester, values: {'lim'});
      await show(tester, values: {'lim'}, options: {'lim': 'LIM'});
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['LIM']);
      await show(tester, values: {'lim'});
      await tester.tap(field);
      await tester.pumpAndSettle();
      await show(tester, values: {'lim'}, options: {...cities, 'rio': 'Rio'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo', 'Rio']);
      await tester.enterText(field, 'o');
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lisbon', 'Oslo', 'Rio']);
      await show(tester, values: {'lim'}, options: {'lim': 'Lima', 'x': 'Xo'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Xo']);
    });

    testWidgets('it is disabled, or gone', (tester) async {
      onComputer();
      for (final change in [
        () => show(tester, values: {'lim', 'osl'}, isEnabled: false),
        () => show(tester, key: UniqueKey()),
        () => tester.pumpWidget(app(const StyledTextField())),
      ]) {
        for (final prepare in [
          () => tester.enterText(field, 'li'),
          () => tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft),
          () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
          () => tester.sendKeyEvent(LogicalKeyboardKey.enter),
        ]) {
          await show(tester, values: {'lim', 'osl'});
          await tester.pumpAndSettle();
          await tester.tap(field);
          await tester.pumpAndSettle();
          expect(row, findsNWidgets(4));
          await prepare();
          await tester.pump(const Duration(milliseconds: 32));
          await tester.pump(const Duration(milliseconds: 32));
          await change();
          await tester.pumpAndSettle();
          expect(row, findsNothing);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('its focus', (tester) async {
      final one = FocusNode(), other = FocusNode();
      addTearDown(one.dispose);
      addTearDown(other.dispose);
      await show(tester, focusNode: one);
      one.requestFocus();
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(4));
      await show(tester, focusNode: other);
      await tester.pumpAndSettle();
      other.requestFocus();
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(4));
      other.unfocus();
      await tester.pumpAndSettle();
      expect(row, findsNothing);
    });

    testWidgets('it does not take a change', (tester) async {
      onComputer();
      final log = <_Cities>[];
      await tester.pumpWidget(
        app(
          StyledMultiSelect(
            options: cities,
            values: const {'lim'},
            onChanged: log.add,
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      await tester.tap(cross('Lima'));
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.backspace);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(focusedTag(tester), 'Lima');
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(log, [
        {'lim', 'osl'},
        for (var i = 0; i < 3; i++) <String>{},
      ]);
      expect(tagsIn(tester), ['Lima']);
      expect(tester.takeException(), isNull);
    });
  });

  group('The list of a StyledMultiSelect', () {
    /// The box around the options, without the space beside it.
    Rect list(WidgetTester tester) =>
        tester.getRect(row.first).expandToInclude(tester.getRect(row.last));

    testWidgets('never closes after a choice', (tester) async {
      onComputer();
      await tester.pumpWidget(multi());
      await tester.tap(input);
      await tester.pumpAndSettle();
      Future<void> watch(Future<void> Function() choose) async {
        await choose();
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          // The name of an option is never in the text.
          expect(textOf(tester), '');
          expect(row, findsNWidgets(4));
        }
        await tester.pumpAndSettle();
      }

      await watch(() => tester.tap(option('Lisbon')));
      await watch(() => tester.tap(option('Oslo')));
      await watch(() => tester.tap(option('Lisbon')));
      await watch(() => tester.sendKeyEvent(LogicalKeyboardKey.enter));
      expect(tagsIn(tester), ['Oslo', 'Lisbon']);
    });

    testWidgets('stays where it was scrolled to', (tester) async {
      onComputer();
      final options = {for (var i = 0; i < 50; i++) '$i': 'City $i'};
      await tester.pumpWidget(
        multi(
          builder: (values, onChanged) => StyledMultiSelect(
            options: options,
            values: values,
            onChanged: onChanged,
            menuStyle: const Style(maxHeight: 200),
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      final place = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      expect(place.viewportDimension, lessThanOrEqualTo(200));
      place.jumpTo(600);
      await tester.pumpAndSettle();
      final name = optionsIn(tester)[optionsIn(tester).length ~/ 2];
      await tester.tap(option(name));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(place.pixels, 600);
      }
      expect(tagsIn(tester), [name]);
      expect(litIn(tester), name);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tagsIn(tester), isEmpty);
      expect(place.pixels, 600);
    });

    testWidgets('moves along with the field', (tester) async {
      final options = {
        for (final name in ['Amsterdam', 'Barcelona', 'Copenhagen']) name: name,
      };
      await tester.pumpWidget(
        multi(options: options, values: {'Amsterdam', 'Barcelona'}),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      final before = tester.getRect(box);
      expect(list(tester).top, before.bottom + 8);
      expect(list(tester).left, before.left + 4);
      expect(list(tester).right, before.right - 4);
      await tester.tap(option('Copenhagen'));
      final heights = <double>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        heights.add(tester.getSize(box).height);
        expect(
          list(tester).top,
          moreOrLessEquals(tester.getRect(box).bottom + 8, epsilon: 0.5),
        );
      }
      await tester.pumpAndSettle();
      // The new tag needs another line.
      final more = heights.last - before.height;
      expect(more, greaterThan(20));
      for (var i = 1; i < heights.length; i++) {
        expect(heights[i] - heights[i - 1], inInclusiveRange(-1, more * 0.4));
      }
    });

    testWidgets('can close right after it has found nothing', (tester) async {
      onComputer();
      await tester.pumpWidget(multi());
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
      await tester.pumpWidget(filmed(multi()));
      await tester.tap(input);
      await tester.pumpAndSettle();
      for (final frames in [1, 6]) {
        await tester.enterText(input, 'xyz');
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        // The options are still fading away.
        expect(row, findsNWidgets(4));
        await tester.enterText(input, '');
        await tester.pump();
        expect(row, findsNWidgets(4));
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        expect(statesOf(tester, litIn(tester)), contains(WidgetState.focused));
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

    testWidgets('stays fast with thousands of options', (tester) async {
      onComputer();
      final options = _Counting({
        for (var i = 0; i < 20000; i++) '$i': 'Person $i',
      });
      await tester.pumpWidget(multi(options: options, values: {'5', '700'}));
      options.reads = 0;
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row.evaluate().length, lessThan(30));
      expect(options.reads, lessThan(1500));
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
      expect(options.reads, lessThan(1500));
      await tester.pressKey(LogicalKeyboardKey.escape);
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      options.reads = 0;
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tagsIn(tester), hasLength(3));
      expect(options.reads, lessThan(3000));
    });
  });

  group('The box of a StyledMultiSelect', () {
    /// What can be seen of something. A finger needs more space.
    Finder boxOf(Finder tag) =>
        find.descendant(of: tag, matching: find.byType(Part)).first;

    testWidgets('can be tapped everywhere', (tester) async {
      await tester.pumpWidget(multi(values: {'osl'}));
      final place = tester.getRect(box);
      expect(place.height, 40);
      // Beside the text, above it, and on a tag.
      for (final tap in [
        place.centerRight - const Offset(60, 0),
        place.center - const Offset(0, 18),
        tester.getCenter(find.text('Oslo')),
      ]) {
        await tester.tapAt(tap);
        await tester.pumpAndSettle();
        expect(nodeOf(tester).hasFocus, isTrue, reason: '$tap');
        expect(tester.testTextInput.isVisible, isTrue);
        expect(row, findsNWidgets(4));
        expect(tagsIn(tester), ['Oslo']);
        // Another tap doesn't close it.
        await tester.tapAt(place.centerRight - const Offset(60, 0));
        await tester.pumpAndSettle();
        expect(row, findsNWidgets(4));
        nodeOf(tester).unfocus();
        await tester.pumpAndSettle();
        expect(row, findsNothing);
      }
    });

    testWidgets('has all of the line to type in', (tester) async {
      await tester.pumpWidget(multi(values: {'osl'}));
      final before = tester.getRect(box);
      final line = tester.getRect(input);
      // So somebody can also press for long there, to paste something.
      expect(line.left, tester.getRect(find.byType(ChipBox)).right + 6);
      expect(line.right, before.right - 50);
      await tester.enterText(input, 'some text');
      await tester.pumpAndSettle();
      expect(tester.getRect(input), line);

      // If that is not enough, there is another one.
      await tester.enterText(input, 'some text that is longer');
      await tester.pumpAndSettle();
      final next = tester.getRect(input);
      expect(next.left, before.left + 8);
      expect(next.right, line.right);
      expect(next.top, greaterThan(line.bottom));
      expect(tester.getRect(box).height, greaterThan(before.height + 20));
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      expect(tester.getRect(input), line);
      expect(tester.getRect(box), before);
    });

    testWidgets('has space for a finger with any padding', (tester) async {
      Future<Rect> show({
        RawTapTargets targets = RawTapTargets.fallback,
        EdgeInsets? padding,
      }) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          RawTapTargetScope(
            targets: targets,
            child: multi(
              builder: (values, onChanged) => StyledMultiSelect(
                options: cities,
                values: values,
                onChanged: onChanged,
                style: Style(padding: padding),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final place = tester.getRect(box);
        final start = tester.getRect(input).centerLeft;
        for (final y in [1 - targets.touch.height / 2, 19.0]) {
          final tap = start + Offset(5, y);
          // The box also takes a tap, but not a long press.
          final hit = tester.hitTestOnBinding(tap).path;
          expect(
            hit.map((entry) => entry.target),
            contains(tester.renderObject(input)),
            reason: '$tap in $place',
          );
        }
        return place;
      }

      expect((await show()).height, 40);
      expect((await show(targets: RawTapTargets.material)).height, 48);
      expect((await show(padding: EdgeInsets.zero)).height, 40);
      const large = EdgeInsets.all(20);
      final place = await show(padding: large);
      // It doesn't need more than the text here.
      expect(place.height, tester.getRect(input).height + 40);
    });

    testWidgets('keeps a small tag after a tap on its name', (tester) async {
      final log = <_Cities>[];
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          multi(
            options: const {'c': 'C', 'java': 'Java'},
            values: {'c', 'java'},
            onChanged: log.add,
            direction: direction,
          ),
        );
        await tester.tap(find.text('C'));
        await tester.pumpAndSettle();
        expect(log, isEmpty);
        expect(row, findsNWidgets(2));
        await tester.tap(cross('C'));
        await tester.pumpAndSettle();
        expect(log, [
          {'java'},
        ]);
        log.clear();
      }
    });

    testWidgets('has tags that can be read on any color', (tester) async {
      for (final color in const [
        yellow,
        Color(0xFF0B1030),
        Color(0xFF7C7C85),
        Color(0x33FACC15),
      ]) {
        for (final theme in [
          StyledThemeData(textField: Style(color: color)),
          StyledThemeData(tag: Style(color: color)),
        ]) {
          for (final isDark in [false, true]) {
            await tester.pumpWidget(const SizedBox());
            await tester.pumpWidget(
              app(
                isDark: isDark,
                theme: theme,
                StyledMultiSelect(
                  options: cities,
                  values: const {'osl'},
                  onChanged: (_) {},
                ),
              ),
            );
            var behind = isDark ? const Color(0xFF121214) : paper;
            final looks = [tester.lookIn(box), tester.lookIn(tag('Oslo'))];
            for (final look in looks) {
              behind = Color.alphaBlend(look.color!, behind);
            }
            final text = looks.last.textStyle!.color!;
            expect(
              contrast(Color.alphaBlend(text, behind), behind),
              greaterThanOrEqualTo(4.5),
              reason: '$theme, dark: $isDark',
            );
          }
        }
      }
    });

    testWidgets('has an arrow that opens and closes it', (tester) async {
      onComputer();
      await tester.pumpWidget(multi(values: {'osl'}));
      final arrow = tester.getRect(box).centerRight - const Offset(22, 0);
      for (var i = 0; i < 2; i++) {
        await tester.tapAt(arrow);
        await tester.pumpAndSettle();
        expect(nodeOf(tester).hasFocus, isTrue);
        expect(row, findsNWidgets(4));
        await tester.tapAt(arrow);
        await tester.pumpAndSettle();
        expect(row, findsNothing);
        expect(nodeOf(tester).hasFocus, isTrue);
      }
    });

    testWidgets('closes after a tap on something else', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          Column(
            children: [
              StyledMultiSelect(
                options: cities,
                values: const {'osl'},
                onChanged: (_) {},
              ),
              const SizedBox(height: 200),
              StyledButton(onPressed: () => taps++, child: const Text('Send')),
            ],
          ),
        ),
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(4));
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(taps, 1);
    });

    testWidgets('has crosses that a finger can hit', (tester) async {
      final log = <_Cities>[];
      for (final direction in TextDirection.values) {
        for (final by in const [Offset(0, -14), Offset(0, 14), Offset.zero]) {
          log.clear();
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            multi(
              values: {'ber', 'osl'},
              onChanged: log.add,
              direction: direction,
            ),
          );
          final place = tester.getCenter(cross('Berlin'));
          final name = tester.getCenter(find.text('Berlin'));
          expect(place.dx > name.dx, direction == TextDirection.ltr);
          await tester.tapAt(place + by);
          await tester.pumpAndSettle();
          expect(log, [
            {'osl'},
          ]);
        }
      }
    });

    testWidgets('is mirrored in Arabic', (tester) async {
      onComputer();
      await tester.pumpWidget(
        multi(values: {'ber', 'osl'}, direction: TextDirection.rtl, width: 400),
      );
      final place = tester.getRect(box);
      final first = tester.getRect(boxOf(tag('Berlin')));
      final last = tester.getRect(boxOf(tag('Oslo')));
      expect(first.right, greaterThan(last.right));
      expect(place.right - first.right, first.top - place.top);
      expect(tester.getRect(input).right, lessThan(last.left));
      // The keys go where they point to.
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(focusedTag(tester), 'Oslo');
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(focusedTag(tester), 'Berlin');
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(focusedTag(tester), 'Oslo');
      await tester.tapAt(place.centerLeft + const Offset(22, 0));
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(row, findsNothing);
    });

    testWidgets('has space for long names and large letters', (tester) async {
      final options = {
        'a': 'A very long name that does not fit into this field at all',
        'b': 'Short',
      };
      for (final width in [300.0, 180.0]) {
        await tester.pumpWidget(
          app(
            textScale: 2,
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                child: StyledMultiSelect(
                  options: options,
                  values: const {'a', 'b'},
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final place = tester.getRect(box);
        for (final name in options.values) {
          final around = tester.getRect(tag(name));
          expect(around.left, greaterThanOrEqualTo(place.left));
          expect(around.right, lessThanOrEqualTo(place.right - 40));
          expect(place.contains(around.center), isTrue);
          final letters = tester.getRect(find.text(name));
          expect(letters.height, lessThan(60));
          expect(around.expandToInclude(letters), around);
        }
        // There is always enough space to type.
        expect(tester.getSize(input).width, greaterThanOrEqualTo(32));
        await tester.enterText(input, 'something that is longer than a line');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(input).right,
          lessThanOrEqualTo(tester.getRect(box).right - 40),
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('moves smoothly', (tester) async {
      onComputer();
      var values = {'Amsterdam', 'Barcelona'};
      late StateSetter update;
      await showFilmed(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return StyledMultiSelect(
                hintText: 'Where to?',
                options: {for (final name in values) name: name},
                values: values,
                onChanged: (_) {},
              );
            },
          ),
        ),
      );
      Future<void> smooth(String what, _Cities next) async {
        final change = await film(tester, () async {
          update(() => values = next);
        });
        expectSmooth(change, what);
        expect(change.jump, lessThan(4), reason: '$what: ${change.changes}');
        await tester.pumpAndSettle();
      }

      await smooth('Another one', {'Amsterdam', 'Barcelona', 'Rome'});
      await smooth('Another line', {
        for (final name in ['Amsterdam', 'Barcelona', 'Rome']) name,
        'Copenhagen',
        'Johannesburg',
      });
      await smooth('The first one', {
        'Barcelona',
        'Rome',
        'Copenhagen',
        'Johannesburg',
      });
      await smooth('Only one', {'Rome'});
      await smooth('None', {});
      await smooth('The first of all', {'Rome'});
    });

    testWidgets('only fades for somebody who wants less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      var values = {'Berlin'};
      late StateSetter update;
      await showFilmed(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return StyledMultiSelect(
                options: const {'Berlin': 'Berlin', 'Oslo': 'Oslo'},
                values: values,
                onChanged: (_) {},
              );
            },
          ),
        ),
      );
      await expectToFade(
        tester,
        find.text('Oslo'),
        () async => update(() => values = {'Berlin', 'Oslo'}),
      );
      // The text goes to this place, so nothing else can still be there.
      update(() => values = {'Berlin'});
      await tester.pump();
      expect(find.text('Oslo'), findsNothing);
    });
  });

  group('StyledMultiSelect with a search', () {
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
      _Cities values = const {},
      Map<String, String> options = const {},
      ValueChanged<_Cities>? onChanged,
      String? Function(String text)? onCreate,
    }) => multi(
      values: values,
      onChanged: onChanged,
      builder: (values, onChanged) => StyledMultiSelect(
        labelText: 'Cities',
        options: options,
        search: search,
        values: values,
        onChanged: onChanged,
        onCreate: onCreate,
      ),
    );

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(input, text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
    }

    testWidgets('asks a server after a pause', (tester) async {
      final log = <_Cities>[];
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

      // There is nothing to take yet.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(textOf(tester), 'li');
      asked['li']!.single.complete({'lim': 'Lima', 'lis': 'Lisbon'});
      await tester.pumpAndSettle();
      expect(spinner, findsNothing);
      expect(optionsIn(tester), ['Lima', 'Lisbon']);
      await tester.tap(option('Lisbon'));
      await tester.pumpAndSettle();
      // It still knows what this is called.
      expect(log, [
        {'lis'},
      ]);
      expect(tagsIn(tester), ['Lisbon']);
      expect(textOf(tester), '');
      expect(row, findsNothing);
      expect(asked.keys, ['li']);

      // What is chosen is also there the next time.
      await type(tester, 'lis');
      asked['lis']!.single.complete({'lis': 'Lisbon', 'x': 'Lisburn'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lisburn', 'Lisbon']);
      expect(hasMark(tester, 'Lisbon'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log.last, {'lis', 'x'});
    });

    testWidgets('leaves out answers that are too late', (tester) async {
      await tester.pumpWidget(people());
      await type(tester, 'li');
      await type(tester, 'os');
      asked['os']!.single.complete({'osl': 'Oslo'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Oslo']);
      asked['li']!.single.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Oslo']);
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Oslo']);
    });

    testWidgets('says if there is nothing', (tester) async {
      await tester.pumpWidget(people());
      await type(tester, 'xy');
      asked['xy']!.single.complete({});
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOne);
      expect(spinner, findsNothing);
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsNothing);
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
      asked['li']!.last.completeError('Still no internet');
      await tester.pumpAndSettle();

      // With keys, too.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 300));
      expect(asked['li'], hasLength(3));
      asked['li']!.last.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima']);
    });

    testWidgets('can have options from the start', (tester) async {
      final log = <_Cities>[];
      await tester.pumpWidget(people(options: cities, onChanged: log.add));
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);
      await type(tester, 'rio');
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);
      asked['rio']!.single.complete({'rio': 'Rio'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Rio']);
      await tester.tap(option('Rio'));
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['Rio']);
      expect(optionsIn(tester), ['Berlin', 'Lima', 'Lisbon', 'Oslo']);
      await tester.tap(option('Oslo'));
      await tester.pumpAndSettle();
      expect(log.last, {'rio', 'osl'});
    });

    testWidgets('can create values', (tester) async {
      onComputer();
      await tester.pumpWidget(people(onCreate: (text) => text));
      await type(tester, 'li');
      asked['li']!.single.complete({'lim': 'Lima'});
      await tester.pumpAndSettle();
      expect(optionsIn(tester), ['Lima', 'li']);
      await tester.tap(option('li'));
      await tester.pumpAndSettle();
      expect(tagsIn(tester), ['li']);
      expect(textOf(tester), '');

      // Also without an answer.
      await type(tester, 'xy');
      asked['xy']!.single.completeError('No internet');
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tagsIn(tester), ['li', 'xy']);
      expect(textOf(tester), '');
    });

    testWidgets('has to know what its values are called', (tester) async {
      await tester.pumpWidget(people(values: {'rio'}));
      expect(tester.takeException(), isAssertionError);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(people(values: {'rio'}, options: {'rio': 'Rio'}));
      expect(tagsIn(tester), ['Rio']);
    });
  });
}

/// Counts how often somebody looks something up in it.
class _Counting extends MapView<String, String> {
  _Counting(super.map);

  int reads = 0;

  @override
  String? operator [](Object? key) {
    reads++;
    return super[key];
  }
}
