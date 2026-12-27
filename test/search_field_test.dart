import 'dart:ui' show SemanticsInputType;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  final input = find.byType(EditableText);
  final field = find.byType(StyledSearchField);
  FocusNode nodeOf(WidgetTester tester) =>
      tester.widget<EditableText>(input).focusNode;
  // It is at the end of the box, which is 40 high.
  Offset cross(WidgetTester tester) =>
      tester.getRect(field).centerRight - const Offset(22, 0);

  testWidgets('StyledSearchField says what somebody looks for', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      app(
        StyledSearchField(
          onChanged: log.add,
          onSubmitted: (text) => log.add('sent $text'),
        ),
      ),
    );
    expect(find.text('Search'), findsOne);
    await tester.enterText(input, 'soup');
    expect(
      tester.testTextInput.setClientArgs!['inputAction'],
      'TextInputAction.search',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(log, ['soup', 'sent soup']);
  });

  testWidgets('StyledSearchField can be cleared with its cross', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(app(StyledSearchField(onChanged: log.add)));
    await tester.pumpAndSettle();
    // Without a text, there is no cross, so a tap goes to the field.
    await tester.tapAt(cross(tester));
    await tester.pumpAndSettle();
    expect(nodeOf(tester).hasFocus, isTrue);
    expect(log, isEmpty);

    await tester.enterText(input, 'soup');
    nodeOf(tester).unfocus();
    await tester.pumpAndSettle();
    await tester.tapAt(cross(tester));
    await tester.pumpAndSettle();
    expect(log, ['soup', '']);
    expect(find.text('soup'), findsNothing);
    // So the next text can be written at once.
    expect(nodeOf(tester).hasFocus, isTrue);
  });

  testWidgets('StyledSearchField can be cleared with the escape key', (
    tester,
  ) async {
    final log = <String>[];
    var closed = 0;
    await tester.pumpWidget(
      app(
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () => closed++,
          },
          child: StyledSearchField(onChanged: log.add, autofocus: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(nodeOf(tester).hasFocus, isTrue);
    await tester.enterText(input, 'soup');
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(log, ['soup', '']);
    expect(nodeOf(tester).hasFocus, isTrue);
    // Now there is nothing to clear, so the page gets the key.
    expect(closed, 0);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(log, ['soup', '']);
    expect(closed, 1);
  });

  testWidgets('The tab key does not stop at the cross of a StyledSearchField', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Prefilled('soup', builder: _search),
            StyledTextField(key: ValueKey('next')),
          ],
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.widget<EditableText>(input.first).focusNode.hasFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.widget<EditableText>(input.last).focusNode.hasFocus, isTrue);
  });

  testWidgets('The cross of a StyledSearchField comes and goes smoothly', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      filmed(
        app(
          StyledSearchField(
            controller: controller,
            buttonStyle: const Style(color: blue),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final width = tester.getSize(input).width;
    // Beside the cross, in the box around it.
    Future<double> strength() async => contrast(
      await colorAt(tester, cross(tester) + const Offset(7, 7)),
      paper,
    );
    expect(await strength(), 1);

    // The app can change the text, too.
    controller.text = 'soup';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 32));
    final appearing = await strength();
    await tester.pumpAndSettle();
    final full = await strength();
    expect(full, greaterThan(3));
    expect(appearing, inExclusiveRange(1.05, full * 0.9));
    // The text has as much space as before.
    expect(tester.getSize(input).width, width);

    controller.clear();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 32));
    expect(await strength(), inExclusiveRange(1.05, full * 0.9));
    await tester.pumpAndSettle();
    expect(await strength(), 1);
  });

  testWidgets('A screen reader hears what a StyledSearchField is for', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Future<void> show({String? semanticLabel, bool enabled = true}) async {
      await tester.pumpWidget(
        app(
          StyledSearchField(
            hintText: 'Find a recipe',
            semanticLabel: semanticLabel,
            enabled: enabled,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show();
    final search = isSemantics(
      label: 'Find a recipe',
      isTextField: true,
      isEnabled: true,
      inputType: SemanticsInputType.search,
    );
    expect(tester.heard('Find a recipe'), search);
    expect(find.semantics.byLabel('Clear'), findsNothing);
    // It keeps its name if there is something in it.
    await tester.enterText(input, 'soup');
    await tester.pumpAndSettle();
    expect(tester.heard('Find a recipe'), search);
    expect(tester.heard('Find a recipe').value, 'soup');
    final clear = tester.heard('Clear');
    expect(clear, isSemantics(isButton: true, hasTapAction: true));
    tester.semantics.tap(find.semantics.byLabel('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('soup'), findsNothing);

    await show(semanticLabel: 'Recipes', enabled: false);
    expect(
      tester.heard(RegExp('Recipes')),
      isSemantics(isTextField: true, hasEnabledState: true, isEnabled: false),
    );
    semantics.dispose();
  });

  testWidgets('StyledSearchField can be disabled', (tester) async {
    final controller = TextEditingController(text: 'soup');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(StyledSearchField(controller: controller, enabled: false)),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(cross(tester));
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(controller.text, 'soup');
    expect(nodeOf(tester).hasFocus, isFalse);
    expect(tester.lookIn(field).opacity, lessThan(1));
  });

  testWidgets('StyledSearchField can get and lose its focus node', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Future<void> show(FocusNode? node) async {
      await tester.pumpWidget(app(StyledSearchField(focusNode: node)));
      await tester.pump();
    }

    await show(null);
    await tester.enterText(find.byType(EditableText), 'soup');
    await show(node);
    node.requestFocus();
    await tester.pumpAndSettle();
    expect((nodeOf(tester), node.hasFocus), (node, true));
    // The cross keeps the focus in the field.
    await tester.tapAt(cross(tester));
    await tester.pumpAndSettle();
    expect(find.text('soup'), findsNothing);
    expect(node.hasFocus, isTrue);
    await show(null);
    expect(nodeOf(tester), isNot(node));
    expect(tester.takeException(), isNull);
  });

  testWidgets('StyledSearchField has its own styles', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          searchField: Style(minHeight: 60, color: yellow),
          fieldHint: Style(textStyle: TextStyle(color: blue)),
        ),
        const StyledSearchField(
          style: Style(textStyle: TextStyle(fontSize: 20)),
          hintStyle: Style(textStyle: TextStyle(fontSize: 21)),
          buttonStyle: Style(color: green),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, 60);
    final look = tester.lookIn(field);
    expect((look.color, look.textStyle!.fontSize), (yellow, 20));
    expect(tester.textStyleOf('Search').color, blue);
    expect(tester.textStyleOf('Search').fontSize, 21);
    expect(tester.looksIn(field).map((look) => look.color), contains(green));
  });

  testWidgets('The escape key belongs to the input method while that writes', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(_search(controller)));
    await tester.showKeyboard(input);
    // In Japanese, somebody types this and then chooses how it is written.
    const word = TextEditingValue(
      text: 'soup にほん',
      selection: TextSelection.collapsed(offset: 8),
      composing: TextRange(start: 5, end: 8),
    );
    tester.testTextInput.updateEditingValue(word);
    await tester.pump();
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(controller.value, word);
    // When that is done, the key clears everything as before.
    controller.value = word.copyWith(composing: TextRange.empty);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(controller.text, isEmpty);
  });

  testWidgets('A StyledField shows that a StyledSearchField is wrong', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(errorColor: red),
        const StyledField(
          labelText: 'Recipe',
          errorText: 'There is no such recipe.',
          child: StyledSearchField(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.lookIn(field).side!.color, red);
  });
}

Widget _search(TextEditingController controller) =>
    StyledSearchField(controller: controller);
