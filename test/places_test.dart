@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/code_lines.dart';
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
  Style styleOf(ThemePart part) {
    Style sized(double size) => part.sized(size + more, hasLetters: hasLetters);
    return sized(8).merge(
      Style(
        hovered: sized(11),
        pressed: sized(4),
        focused: sized(13),
        selected: sized(16),
      ),
    );
  }

  return themeOf(
    {
      for (final MapEntry(key: name, value: part) in parts.entries)
        name: styleOf(part),
    },
    motion: const StyleMotion.curve(Duration(milliseconds: 200), Curves.linear),
  );
}

/// The boxes and the texts on the screen, and where they are.
Map<Object, (String, Rect)> _places(WidgetTester tester) {
  final result = <Object, (String, Rect)>{};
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
        var place = Offset.zero & object.size;
        // A text that is still being written has the size for its new words
        // before anybody can see them. But its first letter never moves.
        if ('${object.runtimeType}' == '_RenderArriving') {
          const first = TextSelection(baseOffset: 0, extentOffset: 1);
          place = (object as RenderParagraph)
              .getBoxesForSelection(first)
              .first
              .toRect();
        }
        // A line of a code fades into another one in the same place. So that is
        // another text, as if it had an element of its own.
        final code = element.findAncestorWidgetOfExactType<CodeLines>();
        result[code == null ? element : (element, name)] = (
          name,
          MatrixUtils.transformRect(object.getTransformTo(null), place),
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
    for (
      int time = 0;
      // Something may only start to move after a while.
      time <= 210 || time <= 420 && tester.hasRunningAnimations;
      time += 3
    ) {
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

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    testWidgets('An open $name moves to the sizes of a new theme', (
      tester,
    ) async {
      final theme = await show(tester, pageFor(opening));
      await opening.open(tester);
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

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    if (opening.opener == null) continue;
    testWidgets('Every text in an open $name stays in one line', (
      tester,
    ) async {
      final theme = await show(tester, pageFor(opening), hasLetters: true);
      await opening.open(tester);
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
