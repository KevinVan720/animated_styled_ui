import 'dart:ui' show SemanticsValidationResult;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// Several checkboxes that belong together.
void main() {
  const options = {'orders': 'Orders', 'news': 'News', 'tips': 'Tips'};

  Widget group({
    Set<String> first = const {'news'},
    Map<String, String> options = options,
    bool Function(String option)? isOptionEnabled,
    String? selectAllLabel,
    Axis direction = Axis.vertical,
    FocusNode? focusNode,
    ValueChanged<Set<String>>? onChanged,
  }) => Keeper(
    first,
    builder: (values, set) => StyledCheckboxGroup<String>(
      labelText: 'Alerts',
      options: options,
      values: values,
      onChanged: (values) {
        set(values);
        onChanged?.call(values);
      },
      isOptionEnabled: isOptionEnabled,
      selectAllLabel: selectAllLabel,
      direction: direction,
      focusNode: focusNode,
    ),
  );
  Finder box(String label) => find.widgetWithText(StyledCheckbox, label).first;
  Rect mark(WidgetTester tester, String label) => tester.getRect(
    find.descendant(of: box(label), matching: find.byType(Center)).first,
  );

  testWidgets('Each option can be checked and cleared', (tester) async {
    final all = <Set<String>>[];
    await tester.pumpWidget(app(group(onChanged: all.add)));
    await tester.tap(find.text('Tips'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('News'));
    await tester.pumpAndSettle();
    // They are always in the order of the options.
    expect(all.map((values) => values.join(' ')), [
      'news tips',
      'orders news tips',
      'orders tips',
    ]);
    expect(tester.widget<StyledCheckbox>(box('News')).value, isFalse);
    expect(tester.widget<StyledCheckbox>(box('Tips')).value, isTrue);
  });

  testWidgets('One more can check or clear all of them', (tester) async {
    await tester.pumpWidget(app(group(selectAllLabel: 'All')));
    bool? all() => tester.widget<StyledCheckbox>(box('All')).value;
    expect(all(), isNull);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(tester.kept<Set<String>>(), {'orders', 'news', 'tips'});
    expect(all(), isTrue);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(tester.kept<Set<String>>(), isEmpty);
    expect(all(), isFalse);
  });

  testWidgets('What is disabled stays as it is', (tester) async {
    await tester.pumpWidget(
      app(
        group(
          selectAllLabel: 'All',
          isOptionEnabled: (option) => option != 'news',
        ),
      ),
    );
    await tester.tap(find.text('News'), warnIfMissed: false);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(tester.kept<Set<String>>(), {'orders', 'news', 'tips'});
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(tester.kept<Set<String>>(), {'news'});

    await tester.pumpWidget(
      app(
        const StyledCheckboxGroup(
          labelText: 'Alerts',
          options: options,
          values: {'news'},
          selectAllLabel: 'All',
          onChanged: null,
        ),
      ),
    );
    for (final checkbox in tester.widgetList<StyledCheckbox>(
      find.byType(StyledCheckbox),
    )) {
      expect(checkbox.onChanged, isNull);
    }
    expect(tester.lookIn(find.byType(StyledCheckboxGroup<String>)).opacity, .4);
  });

  testWidgets('The keyboard stops at each box', (tester) async {
    await tester.pumpWidget(app(group(selectAllLabel: 'All')));
    for (final label in ['All', 'Orders', 'News', 'Tips']) {
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(box(label)).outline, isNotNull, reason: label);
    }
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(tester.kept<Set<String>>(), {'news', 'tips'});
  });

  testWidgets('A screen reader hears the question and each answer', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Widget alerts({String? errorText}) => app(
      StyledCheckboxGroup(
        labelText: 'Alerts',
        helperText: 'Only by email.',
        errorText: errorText,
        required: true,
        selectAllLabel: 'All',
        options: options,
        values: const {'news'},
        onChanged: (_) {},
      ),
    );
    await tester.pumpWidget(alerts());
    expect(find.text(' *'), findsOne);
    final question = tester.heard(RegExp('^Alerts'));
    expect(question.label, 'Alerts, required');
    expect(question.hint, contains('Only by email.'));
    expect(
      tester.heard('News'),
      isSemantics(
        label: 'News',
        hasCheckedState: true,
        isChecked: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.heard('Orders'),
      isSemantics(hasCheckedState: true, isChecked: false),
    );
    expect(
      tester.heard('All'),
      isSemantics(hasCheckedState: true, isCheckStateMixed: true),
    );

    await tester.pumpWidget(alerts(errorText: 'Please choose something.'));
    await tester.pumpAndSettle();
    final wrong = tester.heard(RegExp('^Alerts'));
    expect(wrong.hint, contains('Please choose something.'));
    expect(
      wrong.getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
    expect(tester.lookIn(box('News')).side, isNotNull);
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
    await tester.pumpWidget(
      app(group(focusNode: node, isOptionEnabled: (id) => id != 'orders')),
    );
    // The first one that can be used.
    node.requestFocus();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.lookIn(box('News')).outline, isNotNull);
    expect(node.hasFocus, isTrue);
    expect(node.hasPrimaryFocus, isFalse);
    // It isn't a stop of its own.
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(box('Tips')).outline, isNotNull);
    expect(node.hasFocus, isTrue);
    // A tap on the label goes there, too.
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    expect(tester.lookIn(box('News')).outline, isNotNull);

    // Another node, or none.
    final other = FocusNode();
    addTearDown(other.dispose);
    await tester.pumpWidget(app(group(focusNode: other)));
    node.unfocus();
    await tester.pumpAndSettle();
    other.requestFocus();
    await tester.pumpAndSettle();
    expect(tester.lookIn(box('Orders')).outline, isNotNull);
    await tester.pumpWidget(app(group()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('A form goes to it if it is wrong', (tester) async {
    showFocus();
    final form = GlobalKey<RawFormState>(), node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        RawForm(
          key: form,
          child: RawFormField<Set<String>>(
            focusNode: node,
            initialValue: const {},
            validator: (alerts) => alerts!.isEmpty ? 'Choose something.' : null,
            builder: (field) => StyledCheckboxGroup<String>(
              focusNode: node,
              labelText: 'Alerts',
              options: options,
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
    expect(find.text('Choose something.'), findsOne);
    expect(tester.lookIn(box('Orders')).outline, isNotNull);
    await tester.pressKey(LogicalKeyboardKey.space);
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('Choose something.'), findsNothing);
  });

  testWidgets('The options are below or beside each other', (tester) async {
    tester.resize(const Size(260, 400));
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(app(group(focusNode: node)));
    final places = [
      for (final label in options.values) tester.getTopLeft(box(label)),
    ];
    expect(places[1], places[0] + const Offset(0, 40));
    expect(places[2], places[0] + const Offset(0, 80));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(box('News')).outline, isNotNull);

    await tester.pumpWidget(
      app(group(focusNode: node, direction: Axis.horizontal)),
    );
    await tester.pumpAndSettle();
    final orders = tester.getRect(box('Orders'));
    expect(tester.getTopLeft(box('News')).dy, orders.top);
    expect(tester.getTopLeft(box('News')).dx, orders.right + 20);
    expect(tester.lookIn(box('News')).outline, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The options stand below the text of the one for all', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final width in [20.0, 32.0]) {
        await tester.pumpWidget(
          app(
            direction: direction,
            StyledCheckboxGroup<String>(
              options: options,
              values: const {},
              onChanged: (_) {},
              selectAllLabel: 'All',
              checkboxStyle: Style(width: width, height: width),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final all = tester.getRect(find.text('All'));
        final first = mark(tester, 'Orders');
        if (direction == TextDirection.ltr) {
          expect(first.left, all.left);
        } else {
          expect(first.right, all.right);
        }
        expect(first.width, width);
      }
    }
  });

  testWidgets('Options come and go without a jump', (tester) async {
    double tips() => tester.getTopLeft(find.text('Tips')).dy;
    await tester.pumpWidget(app(isCentered: false, group()));
    Future<void> expectSmooth(double end) async {
      var before = tips();
      final start = before;
      var isBetween = false;
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((tips() - before).abs(), lessThan(12));
        before = tips();
        isBetween |= before != start && before != end;
      }
      expect(before, end);
      expect(isBetween, isTrue);
    }

    final there = tips();
    await tester.pumpWidget(
      app(
        isCentered: false,
        group(options: const {'orders': 'Orders', 'tips': 'Tips'}),
      ),
    );
    await expectSmooth(there - 40);
    await tester.pumpWidget(
      app(isCentered: false, group(selectAllLabel: 'All')),
    );
    await expectSmooth(there + 40);
  });

  testWidgets('An option can go away while it has the focus', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(app(group(focusNode: node)));
    node.requestFocus();
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      app(group(focusNode: node, options: const {'tips': 'Tips'})),
    );
    await tester.pumpAndSettle();
    expect(find.text('Orders'), findsNothing);
    await tester.pumpWidget(app(group(focusNode: node, options: const {})));
    await tester.pumpAndSettle();
    expect(find.byType(StyledCheckbox), findsNothing);
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Each part has a style', (tester) async {
    await tester.pumpWidget(
      app(
        StyledCheckboxGroup<String>(
          labelText: 'Alerts',
          helperText: 'By email',
          options: options,
          values: const {'news'},
          onChanged: (_) {},
          checkboxStyle: const Style(selected: Style(color: blue)),
          markStyle: const Style(color: yellow),
          optionStyle: const Style(textStyle: TextStyle(color: green)),
          labelStyle: const Style(textStyle: TextStyle(color: red)),
          helperStyle: const Style(textStyle: TextStyle(color: blue)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.lookIn(box('News')).color, blue);
    expect(tester.lookIn(box('News'), 1).color, yellow);
    expect(tester.textStyleOf('News').color, green);
    expect(tester.textStyleOf('Alerts').color, red);
    expect(tester.textStyleOf('By email').color, blue);
  });

  testWidgets('Long texts stay beside their box', (tester) async {
    tester.resize(const Size(200, 600));
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        app(
          direction: direction,
          textScale: 2,
          group(
            options: const {
              'orders': 'Everything that happens with my orders',
              'tips': 'Tips',
            },
            direction: Axis.horizontal,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final text = tester.getRect(
        find.text('Everything that happens with my orders'),
      );
      final box = mark(tester, 'Everything that happens with my orders');
      expect(text.height, greaterThan(60));
      expect(text.center.dy, closeTo(box.center.dy, 1));
      expect(text.overlaps(box), isFalse);
      expect(tester.takeException(), isNull);
    }
  });
}
