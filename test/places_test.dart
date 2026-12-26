@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/fonts.dart';

/// Each part of a component has another size in every state, and [more] of it.
/// Everything moves for 200 milliseconds, always as fast. If it [hasLetters],
/// those have other sizes, too.
StyledThemeData _theme(double more, {bool hasLetters = false}) {
  Map<String, dynamic> style(Style Function(double size) of) =>
      of(8 + more)
          .merge(
            Style(
              hovered: of(11 + more),
              pressed: of(4 + more),
              focused: of(13 + more),
              selected: of(16 + more),
            ),
          )
          .toJson();
  final box = style(
    (size) => Style(
      padding: EdgeInsets.fromLTRB(size + 6, size, size + 2, size + 1),
      textStyle: hasLetters ? TextStyle(fontSize: 10 + size / 3) : null,
    ),
  );
  final mark = style((size) => Style(width: size + 4, height: size + 3));
  final indicator = style(
    (size) => Style(
      margin: EdgeInsets.fromLTRB(size / 2, size / 3, size / 4, size / 3),
    ),
  );
  Map<String, dynamic> track(double width, double height) => style(
    (size) => Style(
      width: width == 0 ? null : width + size,
      height: height + size,
      padding: EdgeInsets.fromLTRB(size, 2, size / 2, 4),
    ),
  );
  final fill = style((size) => Style(height: 6 + size));
  return StyledThemeData.fromJson({
    'motion': const Style(
      motion: StyleMotion.curve(Duration(milliseconds: 200), Curves.linear),
    ).toJson()['motion'],
    for (final name in [
      'button',
      'secondaryButton',
      'plainButton',
      'destructiveButton',
      'toggle',
      'checkboxLabel',
      'radioLabel',
      'switchLabel',
      'segmentedButton',
      'segment',
      'tabBar',
      'tab',
      'navigationBar',
      'navigationItem',
      'textField',
      'select',
      'fieldLabel',
      'fieldHelper',
      'accordion',
      'accordionItem',
      'accordionTitle',
      'accordionBody',
      'menu',
      'menuItem',
      'popover',
      'tooltip',
      'dialog',
      'dialogTitle',
      'sheet',
      'toast',
    ])
      name: box,
    for (final name in [
      'checkbox',
      'checkboxMark',
      'radio',
      'radioMark',
      'switchThumb',
      'sliderThumb',
      'sheetHandle',
    ])
      name: mark,
    'segmentIndicator': indicator,
    'navigationIndicator': indicator,
    'switchTrack': track(60, 40),
    'slider': track(0, 30),
    'progressBar': track(0, 20),
    'sliderFill': fill,
    'progressFill': fill,
  });
}

/// The boxes and the texts on the screen, and where they are.
Map<Element, (String, Rect)> _places(WidgetTester tester) {
  final result = <Element, (String, Rect)>{};
  void visit(Element element) {
    if (element is RenderObjectElement) {
      final object = element.renderObject;
      final name = object is RenderParagraph
          ? '"${object.text.toPlainText()}"'
          : '${element.widget.runtimeType}';
      if ((object is RenderParagraph || name == '_StyledBox') &&
          object is RenderBox &&
          object.attached &&
          object.hasSize) {
        result[element] = (
          name,
          MatrixUtils.transformRect(
            object.getTransformTo(null),
            Offset.zero & object.size,
          ),
        );
      }
    }
    element.visitChildren(visit);
  }

  visit(tester.binding.rootElement!);
  return result;
}

/// Everything goes to its new place without a jump, whatever has changed.
void main() {
  setUpAll(loadFonts);

  /// Follows everything while the [action] moves it.
  Future<void> expectNoJump(
    WidgetTester tester,
    String what,
    Future<void> Function() action,
  ) async {
    final places = [_places(tester)];
    await action();
    for (int time = 0; time <= 210; time += 3) {
      await tester.pump(Duration(milliseconds: time == 0 ? 0 : 3));
      places.add(_places(tester));
    }
    for (final MapEntry(key: element, value: (name, _))
        in places.first.entries) {
      final way = [
        for (final all in places)
          if (all[element] case (_, final place)) place,
      ];
      for (final (side, of) in <(String, double Function(Rect))>[
        ('left', (place) => place.left),
        ('top', (place) => place.top),
        ('right', (place) => place.right),
        ('bottom', (place) => place.bottom),
      ]) {
        final numbers = way.map(of).toList();
        final all = numbers.reduce(max) - numbers.reduce(min);
        for (int i = 1; i < numbers.length; i++) {
          // ui_core puts small targets on whole pixels, and moves the marker of
          // tabs with a spring.
          expect(
            (numbers[i] - numbers[i - 1]).abs(),
            lessThan(1.2 + 0.05 * all),
            reason:
                '$what: $name, $side, frame $i of ${numbers.length}, '
                'from ${numbers.first} to ${numbers.last}',
          );
        }
      }
    }
    await tester.pumpAndSettle();
  }

  Future<ValueNotifier<StyledThemeData>> show(
    WidgetTester tester,
    Widget child, {
    bool hasLetters = false,
  }) async {
    tester.resize(const Size(420, 620));
    final theme = ValueNotifier(_theme(0, hasLetters: hasLetters));
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: theme,
        builder: (context, theme, _) => app(
          theme: theme,
          fontFamily: 'Roboto',
          Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return theme;
  }

  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets('$name moves to the sizes of each state', (tester) async {
      final theme = await show(tester, build());
      final texts = find.byType(RichText);
      final box = find.byWidgetPredicate(
        (widget) => '${widget.runtimeType}' == '_StyledBox',
      );
      final spot = name.contains('slider')
          ? tester.getRect(box.first).centerLeft + const Offset(90, 0)
          : texts.evaluate().isEmpty
          ? tester.getCenter(box.first)
          : tester.getCenter(texts.at(min(1, texts.evaluate().length - 1)));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await expectNoJump(tester, 'hovered', () => mouse.moveTo(spot));
      await expectNoJump(tester, 'left', () => mouse.moveTo(Offset.zero));
      await mouse.removePointer();
      if (find.byType(EditableText).evaluate().isEmpty) {
        late TestGesture finger;
        await expectNoJump(
          tester,
          'pressed',
          () async => finger = await tester.startGesture(spot),
        );
        await expectNoJump(tester, 'tapped', () => finger.up());
        await tester.tapAt(const Offset(3, 3));
        await tester.pumpAndSettle();
        await expectNoJump(
          tester,
          'focused',
          () => tester.sendKeyEvent(LogicalKeyboardKey.tab),
        );
      }
      for (final more in [5.0, 0.0]) {
        await expectNoJump(
          tester,
          'with another theme',
          () async => theme.value = _theme(more),
        );
      }
    });
  }

  for (final MapEntry(key: name, value: open) in inFront.entries) {
    testWidgets('An open $name moves to the sizes of a new theme', (
      tester,
    ) async {
      final theme = await show(
        tester,
        KeyedSubtree(key: behind, child: openerOf(name) ?? const Text('page')),
      );
      await open(tester);
      await tester.pumpAndSettle();
      for (final more in [5.0, 0.0]) {
        await expectNoJump(
          tester,
          'with another theme',
          () async => theme.value = _theme(more),
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }

  for (final name in ['menu', 'list of a select', 'popover', 'tooltip']) {
    testWidgets('Every text in an open $name stays in one line', (
      tester,
    ) async {
      final theme = await show(tester, openerOf(name)!, hasLetters: true);
      await inFront[name]!(tester);
      await tester.pumpAndSettle();
      for (final more in [5.0, 0.0]) {
        theme.value = _theme(more, hasLetters: true);
        for (int time = 0; time <= 210; time += 3) {
          await tester.pump(Duration(milliseconds: time == 0 ? 0 : 3));
          for (final text in tester.renderObjectList<RenderParagraph>(
            find.byType(RichText),
          )) {
            expect(
              text.constraints.maxWidth,
              greaterThan(text.getMaxIntrinsicWidth(double.infinity) - 0.01),
              reason: '"${text.text.toPlainText()}" after $time ms',
            );
          }
        }
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
