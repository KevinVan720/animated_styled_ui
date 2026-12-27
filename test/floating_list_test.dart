import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/components/field.dart' show plainField;
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/field_input.dart';
import 'package:animated_styled_ui/src/floating_list.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/option_finder.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawTagInput;

import 'support/app.dart';
import 'support/film.dart';

const cities = {'lim': 'Lima', 'lis': 'Lisbon', 'osl': 'Oslo'};

/// Another field that uses the same pieces as a combobox. It can have more than
/// one value.
class _Cities extends StatefulWidget {
  const _Cities();

  @override
  State<_Cities> createState() => _CitiesState();
}

class _CitiesState extends State<_Cities>
    with FieldInputState, OptionFinder<String, _Cities> {
  final _key = GlobalKey<FloatingListState>();
  List<String> values = ['osl'];

  @override
  TextEditingController? controllerOf(_Cities field) => null;
  @override
  FocusNode? focusNodeOf(_Cities field) => null;
  @override
  Map<String, String> optionsOf(_Cities field) => cities;
  @override
  OptionSearch<String>? searchOf(_Cities field) => null;
  @override
  bool isChosen(String option) => values.contains(option);
  @override
  void closeList() => _key.currentState?.close();

  @override
  Widget build(BuildContext context) {
    final states = statesOf(isEnabled: true, isWrong: false);
    final look = plainField(BaseLook.of(context), isWrong: false);
    return FloatingList(
      key: _key,
      look: (context, side) => optionsLook(context, side: side),
      isWaiting: isWaiting,
      onClosed: stopSearching,
      builder: (context, list) => RawTagInput<String>(
        values: values,
        onChanged: (values) => setState(() => this.values = values),
        options: options,
        search: search,
        displayStringForOption: (city) => cities[city]!,
        controller: controller,
        focusNode: focusNode,
        surfaceBuilder: list.buildSurface,
        optionBuilder: (context, city, states) =>
            OptionRow(states: states, child: Text(cities[city]!)),
        tagBuilder: (context, city, tag) => Text('#${cities[city]}'),
        layoutBuilder: (context, tags, entry) => FieldBox(
          look: look,
          states: states,
          leading: Row(children: tags),
          child: entry,
        ),
        fieldBuilder: (context, field) => ListField(
          list: list,
          controller: controller,
          focusNode: focusNode,
          isOpen: field.isOpen,
          child: FieldInput(
            look: look,
            states: states,
            statesController: statesController,
            controller: controller,
            focusNode: focusNode,
            onTap: list.open,
            onEditingComplete: field.submit,
            builder: (input) => input,
          ),
        ),
      ),
    );
  }
}

void main() {
  final input = find.byType(EditableText), row = find.byType(OptionRow);

  testWidgets('A FloatingList is for a field with many values, too', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await showFilmed(tester, const Column(children: [_Cities()]));
    expect(find.text('#Oslo'), findsOne);
    expectSmooth(await film(tester, () => tester.tap(input)), 'Opening');
    await tester.pumpAndSettle();
    // What is chosen isn't there any more.
    expect(row, findsNWidgets(2));
    expect(tester.heard('Lima'), isSemantics(isButton: true));
    await tester.enterText(input, 'lis');
    await tester.pumpAndSettle();
    expect(row, findsOne);
    await tester.tap(find.widgetWithText(OptionRow, 'Lisbon'));
    await tester.pumpAndSettle();
    expect(find.text('#Lisbon'), findsOne);
    expect(tester.takeException(), isNull);

    // It opens again for the next one.
    if (!tester.any(row)) await tester.tap(input);
    await tester.pumpAndSettle();
    expect(row, findsOne);
    final close = await film(
      tester,
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    );
    expectSmooth(close, 'Closing');
    await tester.pumpAndSettle();
    expect(row, findsNothing);

    // Also if there is nothing left.
    await tester.enterText(input, 'l');
    await tester.pumpAndSettle();
    expect(row, findsOne);
    expectSmooth(
      await film(tester, () => tester.enterText(input, 'lx')),
      'No options',
    );
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    semantics.dispose();
  });

  /// The fields with such a list, and one without it. They call [onChosen] for
  /// each city that somebody chooses.
  Map<String, Widget Function(void Function(String city) onChosen)> fields({
    String? value,
  }) => {
    'StyledCombobox': (onChosen) => StyledCombobox<String>(
      hintText: 'City',
      options: cities,
      value: value,
      onChanged: (city) => onChosen(city!),
    ),
    'StyledMultiSelect': (onChosen) => StyledMultiSelect<String>(
      hintText: 'City',
      options: cities,
      values: {?value},
      onChanged: (cities) => onChosen(cities.last),
    ),
    'StyledSelect': (onChosen) => StyledSelect<String>(
      hintText: 'City',
      options: cities,
      value: value,
      onChanged: onChosen,
    ),
  };

  for (final name in fields().keys) {
    testWidgets('An app can close the dialog around a $name with a choice', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(
        StyledApp(
          home: Center(
            child: Builder(
              builder: (context) => StyledButton(
                onPressed: () => showStyledDialog<void>(
                  context: context,
                  builder: (context) => fields()[name]!((city) {
                    log.add(city);
                    Navigator.pop(context);
                  }),
                ).ignore(),
                child: const Text('Order'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('City'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lima'));
      await tester.pumpAndSettle();
      expect(log, ['lim']);
      expect(find.text('Lisbon'), findsNothing);
      // The page behind it is still there.
      expect(find.text('Order'), findsOne);
    });

    testWidgets(
      'An app can go on to the next field after a choice in a $name',
      (tester) async {
        final log = <String>[];
        final next = FocusNode();
        addTearDown(next.dispose);
        await tester.pumpWidget(
          app(
            Column(
              children: [
                SizedBox(
                  width: 300,
                  child: Keeper<String?>(
                    null,
                    builder: (city, keep) => fields(value: city)[name]!((city) {
                      log.add(city);
                      keep(city);
                      next.requestFocus();
                    }),
                  ),
                ),
                Focus(focusNode: next, child: const Text('next')),
              ],
            ),
          ),
        );
        await tester.tap(find.text('City'), warnIfMissed: false);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lima'));
        await tester.pumpAndSettle();
        expect(log, ['lim']);
        expect(tester.kept<String?>(), 'lim');
        expect(next.hasPrimaryFocus, isTrue);
        expect(find.text('Lima'), findsOne);
      },
    );
  }
}
