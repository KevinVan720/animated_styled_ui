@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawButton;

import 'support/app.dart';
import 'support/components.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

/// Nothing may jump from one look to another one.
void main() {
  setUpAll(loadFonts);

  final moves = {for (final group in groups.values) ...group.moves};
  for (final MapEntry(key: name, value: (there, back)) in moves.entries) {
    testWidgets('$name moves smoothly', (tester) async {
      await showFilmed(tester, componentNamed(name));
      expectSmooth(await film(tester, () => there(tester)), 'there');
      await tester.pumpAndSettle();
      expectSmooth(await film(tester, () => back(tester)), 'back');
      await tester.pumpAndSettle();
      // Also if somebody changes their mind on the way.
      final both = await film(
        tester,
        () => there(tester),
        next: () => back(tester),
      );
      expect(both.jump, lessThan(4), reason: '${both.changes}');
      await tester.pumpAndSettle();
    });
  }

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    testWidgets('The $name opens and closes smoothly', (tester) async {
      await showFilmed(tester, pageFor(opening));
      expectSmooth(await film(tester, () => opening.open(tester)), 'open');
      await tester.pumpAndSettle();
      expectSmooth(await film(tester, () => opening.close(tester)), 'close');
      await tester.pumpAndSettle();
      expect(find.text(opening.text), findsNothing);
    });
  }

  // What slides has this color.
  const color = green;
  final sliding = {
    for (final MapEntry(key: name, value: part) in parts.entries)
      if (part.slides) name: (part.component, moves[part.component]!.$1),
  };
  final slider = find.byWidgetPredicate(
    (widget) =>
        widget is StyledContainer &&
        !widget.hidden &&
        widget.style.color == color,
  );
  double place(WidgetTester tester) {
    // A color picker has several thumbs, which move together.
    final center = tester.getCenter(slider.first);
    return center.dx + center.dy;
  }

  group('With a bounce in the theme,', () {
    StyleMotion spring(double bounce) => StyleMotion.spring(
      duration: const Duration(milliseconds: 300),
      bounce: bounce,
    );

    /// How far something is after each frame, from 0 at the start of its way to
    /// 1 at the end.
    Future<List<double>> way(
      WidgetTester tester,
      double Function() place,
    ) async {
      final places = <double>[];
      for (var frame = 0; frame < 90; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        places.add(place());
      }
      final start = places.first, end = places.last;
      return [for (final place in places) (place - start) / (end - start)];
    }

    for (final MapEntry(key: name, value: opening) in inFront.entries) {
      // Its box grows and not its texts, see grown_test.dart.
      if (name.endsWith('that was a button')) continue;
      // Its look is only what is behind the picture and the bars.
      if (name == 'image viewer') continue;
      testWidgets('the $name grows a little too large first', (tester) async {
        for (final bounce in [0.0, 0.5]) {
          await showFilmed(
            tester,
            theme: themeOf({
              opening.part: const Style(hidden: Style(scale: 0.5)),
            }, motion: spring(bounce)),
            pageFor(opening),
          );
          await opening.open(tester);
          final text = find.text(opening.text);
          for (var i = 0; i < 40 && !tester.any(text); i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          final most = (await way(
            tester,
            () => tester.getRect(text).width,
          )).reduce(max);
          expect(most, bounce == 0 ? lessThan(1.01) : greaterThan(1.03));
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        }
      });
    }

    for (final MapEntry(key: name, value: (component, move))
        in sliding.entries) {
      testWidgets('the $name goes a little too far first', (tester) async {
        for (final bounce in [0.0, 0.5]) {
          await showFilmed(
            tester,
            componentNamed(component),
            theme: themeOf({
              name: const Style(color: color),
            }, motion: spring(bounce)),
          );
          await move(tester);
          final most = (await way(tester, () => place(tester))).reduce(max);
          expect(most, bounce == 0 ? lessThan(1.01) : greaterThan(1.03));
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });

  group('For somebody who wants less motion,', () {
    // Everything has another size.
    final others = themeOf({
      for (final MapEntry(:key, :value) in allParts.entries) key: value.other,
    });

    // Everything would come from far away, from another size, and slowly.
    const slow = StyleMotion.spring(duration: Duration(seconds: 1));
    const far = Style(
      motion: slow,
      hidden: Style(
        offset: Offset(0, 90),
        scale: 0.5,
        height: 20,
        motion: slow,
      ),
    );

    for (final MapEntry(key: name, value: opening) in inFront.entries) {
      testWidgets('the $name only fades', (tester) async {
        tester.wantLessMotion();
        await showFilmed(
          tester,
          theme: themeOf({opening.part: far}),
          pageFor(opening),
        );
        final text = find.text(opening.text);
        await expectToFade(tester, text, () => opening.open(tester));
        await expectToFade(tester, text, () => opening.close(tester));
        expect(text, findsNothing);
      });
    }

    /// What something looks like when it has stopped, after each of [actions].
    ///
    /// If it [isCalm], that has to be soon, and also when the app turns dark,
    /// even with a slow theme. It can take longer if everything gets another
    /// size.
    Future<List<Pixels>> ends(
      WidgetTester tester,
      Widget component,
      List<Future<void> Function(WidgetTester)> actions, {
      bool isCalm = false,
    }) async {
      final ends = <Pixels>[];
      // It doesn't blink.
      EditableText.debugDeterministicCursor = true;
      addTearDown(() => EditableText.debugDeterministicCursor = false);
      Future<void> show({
        Key? key,
        StyledThemeData? theme,
        bool isDark = false,
      }) async {
        await tester.pumpWidget(
          pictured(
            app(
              key: key ?? tester.widget(find.byType(WidgetsApp)).key,
              theme: theme,
              isDark: isDark,
              Padding(padding: const EdgeInsets.all(40), child: component),
            ),
          ),
        );
        // This makes the focus visible, also if nothing has done that before.
        await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      }

      Future<void> look({Duration? after}) async {
        if (isCalm && after != null) {
          await tester.pump();
          final most = after + const Duration(milliseconds: 110);
          for (var time = 0; time < most.inMilliseconds; time += 10) {
            await tester.pump(const Duration(milliseconds: 10));
          }
          final soon = await exactPicture(tester);
          await tester.pumpAndSettle();
          final end = await exactPicture(tester);
          expect(soon.differencesTo(end), 0, reason: '${ends.length}: soon');
        }
        await tester.pumpAndSettle();
        ends.add(await picture(tester));
      }

      tester.resize(const Size(420, 420));
      await show(key: UniqueKey());
      await look();
      for (final action in actions) {
        await action(tester);
        // Whatever somebody has pressed stays so for a moment.
        await look(after: RawButton.minimumPressDuration);
      }
      await show(
        isDark: true,
        theme: isCalm ? const StyledThemeData(motion: slow) : null,
      );
      await look(after: Duration.zero);
      await show(theme: others);
      await look();
      tester.resize(const Size(500, 380));
      await look();
      return ends;
    }

    void expectSame(List<Pixels> usual, List<Pixels> calm) {
      for (final (index, end) in usual.indexed) {
        expect(calm[index].differencesTo(end), 0, reason: '$index');
      }
    }

    for (final group in groups.values) {
      for (final name in group.onPage.keys) {
        // A finger still holds this one.
        if (name == 'refresh indicator') continue;
        testWidgets('the $name ends in the same place', (tester) async {
          final actions = switch (moves[name]) {
            (final there, final back) => [there, back],
            null => const <Future<void> Function(WidgetTester)>[],
          };
          final usual = await ends(tester, componentNamed(name), actions);
          tester.wantLessMotion();
          final calm = await ends(
            tester,
            componentNamed(name),
            actions,
            isCalm: true,
          );
          expectSame(usual, calm);
        });
      }
    }

    for (final MapEntry(key: name, value: opening) in inFront.entries) {
      testWidgets('the $name opens in the same place', (tester) async {
        final usual = await ends(tester, pageFor(opening), [opening.open]);
        await tester.pumpWidget(const SizedBox());
        tester.wantLessMotion();
        final calm = await ends(tester, pageFor(opening), [
          opening.open,
        ], isCalm: true);
        expectSame(usual, calm);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }

    for (final MapEntry(key: name, value: (component, move))
        in sliding.entries) {
      testWidgets('the $name is there at once', (tester) async {
        tester.wantLessMotion();
        await showFilmed(
          tester,
          componentNamed(component),
          theme: themeOf({name: const Style(color: color)}),
        );
        final before = place(tester);
        await move(tester);
        await tester.pump();
        final after = place(tester);
        expect((after - before).abs(), greaterThan(10));
        await tester.pumpAndSettle();
        expect(place(tester), after);
      });
    }
  });
}
