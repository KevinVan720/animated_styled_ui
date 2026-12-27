import 'dart:ui' show SemanticsValidationResult;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// One question with a few answers.
void main() {
  const options = {'s': 'Small', 'm': 'Medium', 'l': 'Large'};

  Widget group({
    String? first,
    Map<String, String> options = options,
    bool Function(String option)? isOptionEnabled,
    Axis direction = Axis.vertical,
    FocusNode? focusNode,
  }) => Keeper<String?>(
    first,
    builder: (value, onChanged) => StyledRadioGroup<String>(
      labelText: 'Size',
      options: options,
      value: value,
      onChanged: onChanged,
      isOptionEnabled: isOptionEnabled,
      direction: direction,
      focusNode: focusNode,
    ),
  );
  Finder radio(String label) =>
      find.widgetWithText(StyledRadio<String>, label).first;
  bool hasFocus(WidgetTester tester, String label) =>
      tester.lookIn(radio(label)).outline != null;

  testWidgets('A tap chooses one of them', (tester) async {
    await tester.pumpWidget(app(group(isOptionEnabled: (size) => size != 'm')));
    await tester.tap(find.text('Small'));
    await tester.pumpAndSettle();
    expect(tester.kept<String?>(), 's');
    expect(tester.lookIn(radio('Small'), 1).scale, 1);
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    expect(tester.kept<String?>(), 'l');
    expect(tester.lookIn(radio('Small'), 1).scale, 0);
    await tester.tap(find.text('Medium'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.kept<String?>(), 'l');
  });

  testWidgets('Without a callback, it only shows the answer', (tester) async {
    await tester.pumpWidget(
      app(
        const StyledRadioGroup(
          labelText: 'Size',
          options: options,
          value: 'm',
          onChanged: null,
        ),
      ),
    );
    await tester.tap(find.text('Small'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.lookIn(radio('Medium'), 1).scale, 1);
    // The label, and each circle and its text.
    final looks = tester.looksIn(find.byType(StyledRadioGroup<String>));
    expect(looks.where((look) => look.opacity == 0.4), hasLength(7));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(options.values.any((label) => hasFocus(tester, label)), isFalse);
  });

  for (final direction in TextDirection.values) {
    testWidgets('The arrow keys choose (${direction.name})', (tester) async {
      await tester.pumpWidget(
        app(
          direction: direction,
          group(first: 'm', direction: Axis.horizontal),
        ),
      );
      final start = tester.getCenter(radio('Small'));
      final isRtl = direction == TextDirection.rtl;
      expect(start.dx > tester.getCenter(radio('Large')).dx, isRtl);
      // The tab key comes to the chosen one, and then leaves the group.
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(tester, 'Medium'), isTrue);
      await tester.pressKey(
        isRtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight,
      );
      expect(tester.kept<String?>(), 'l');
      expect(hasFocus(tester, 'Large'), isTrue);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(tester.kept<String?>(), 's');
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.kept<String?>(), 'l');
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(tester, 'Small'), isFalse);
    });
  }

  testWidgets('A screen reader hears the question and each answer', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Widget sizes({String? errorText, String? labelText = 'Size'}) => app(
      StyledRadioGroup(
        labelText: labelText,
        semanticLabel: labelText == null ? 'Which size' : null,
        helperText: 'You can change it later.',
        errorText: errorText,
        required: true,
        options: options,
        value: 'm',
        onChanged: (_) {},
      ),
    );
    await tester.pumpWidget(sizes());
    expect(find.text(' *'), findsOne);
    final question = tester.heard(RegExp('^Size'));
    expect(question.label, 'Size, required');
    expect(question.hint, contains('You can change it later.'));
    expect(
      tester.heard('Medium'),
      isSemantics(
        label: 'Medium',
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: true,
      ),
    );
    expect(tester.heard('Small'), isSemantics(isChecked: false));

    await tester.pumpWidget(sizes(errorText: 'We have none of these.'));
    await tester.pumpAndSettle();
    final wrong = tester.heard(RegExp('^Size'));
    expect(wrong.hint, contains('We have none of these.'));
    expect(
      wrong.getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
    await tester.pumpWidget(sizes(labelText: null));
    expect(tester.heard(RegExp('^Which size')), isNotNull);
    semantics.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  /// Shows the focus as after a key.
  void showFocus() {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic;
    });
  }

  testWidgets('It has one focus for all of them', (tester) async {
    showFocus();
    final node = FocusNode();
    addTearDown(node.dispose);
    // Without a choice, the first one that can be used has it.
    await tester.pumpWidget(
      app(group(focusNode: node, isOptionEnabled: (size) => size != 's')),
    );
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocus(tester, 'Medium'), isTrue);
    expect(node.hasFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<String?>(), 'l');
    expect(node.hasFocus, isTrue);
    node.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(node.hasFocus, isFalse);
    // With one, that has it.
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(hasFocus(tester, 'Large'), isTrue);
  });

  testWidgets('A form goes to it if it is wrong', (tester) async {
    showFocus();
    final form = GlobalKey<RawFormState>(), node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        RawForm(
          key: form,
          child: RawFormField<String>(
            focusNode: node,
            validator: (size) => size == null ? 'Choose a size.' : null,
            builder: (field) => StyledRadioGroup<String>(
              focusNode: node,
              labelText: 'Size',
              options: options,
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
    expect(find.text('Choose a size.'), findsOne);
    expect(hasFocus(tester, 'Small'), isTrue);
  });

  testWidgets('Options can come, go and turn into a row', (tester) async {
    await tester.pumpWidget(app(isCentered: false, group(first: 'm')));
    await tester.pressKey(LogicalKeyboardKey.tab);
    Offset large() => tester.getTopLeft(radio('Large'));
    final below = large();
    for (final (widget, end) in [
      (
        group(options: const {'m': 'Medium', 'l': 'Large'}),
        const Offset(0, -40),
      ),
      (group(), Offset.zero),
      (group(direction: Axis.horizontal), null),
      (group(), Offset.zero),
    ]) {
      await tester.pumpWidget(app(isCentered: false, widget));
      var before = large();
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((large() - before).distance, lessThan(45));
        before = large();
      }
      if (end != null) expect(large(), below + end);
      expect(hasFocus(tester, 'Medium'), isTrue);
    }
    // Also the chosen one, while it has the focus.
    await tester.pumpWidget(
      app(isCentered: false, group(options: const {'l': 'Large'})),
    );
    await tester.pumpAndSettle();
    expect(find.text('Medium'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Each part has a style', (tester) async {
    await tester.pumpWidget(
      app(
        StyledRadioGroup<String>(
          labelText: 'Size',
          helperText: 'As usual',
          options: options,
          value: 'm',
          onChanged: (_) {},
          radioStyle: const Style(selected: Style(color: blue)),
          markStyle: const Style(color: yellow),
          optionStyle: const Style(textStyle: TextStyle(color: green)),
          labelStyle: const Style(textStyle: TextStyle(color: red)),
          helperStyle: const Style(textStyle: TextStyle(color: blue)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.lookIn(radio('Medium')).color, blue);
    expect(tester.lookIn(radio('Medium'), 1).color, yellow);
    expect(tester.textStyleOf('Medium').color, green);
    expect(tester.textStyleOf('Size').color, red);
    expect(tester.textStyleOf('As usual').color, blue);
  });
}
