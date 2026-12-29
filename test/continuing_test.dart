import 'dart:async';
import 'dart:math' show max;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/continuing.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/film.dart';

void main() {
  late AnimationController parent;
  late Animation<double> followed;

  Future<void> show(WidgetTester tester) async {
    parent = AnimationController.unbounded(vsync: tester);
    addTearDown(parent.dispose);
    await tester.pumpWidget(
      Continuing(
        parent,
        builder: (context, animation) {
          followed = animation;
          return const SizedBox();
        },
      ),
    );
  }

  testWidgets('It is the same as long as nothing starts again', (tester) async {
    await show(tester);
    for (final value in [0, 0.3, 0.9, 1, 1.1, 1.04, 0.99, 1, 0.6, 0.7, 0.005]) {
      parent.value = value.toDouble();
      expect(followed.value, moreOrLessEquals(parent.value));
    }
    for (final value in [0.0, -0.1, -0.02, 0.0]) {
      parent.value = value;
      expect(followed.value, value);
    }
  });

  testWidgets('It also can stop at the end for a moment', (tester) async {
    await show(tester);
    // The spring of a dialog goes too far, but a route never gets below zero.
    parent.value = 1;
    unawaited(parent.animateBackWith(GravitySimulation(0, 1, 0, -1)));
    for (final value in [0.3, 0.06, 0.0]) {
      parent.value = value;
    }
    for (final value in [0.0, 0.0, 0.004, 0.002, 0.0, 0.0]) {
      parent.value = value;
      expect(followed.value, value);
    }
  });

  testWidgets('It goes on from where it is', (tester) async {
    await show(tester);
    void expectAll(List<(double, double)> values) {
      for (final (value, expected) in values) {
        parent.value = value;
        expect(followed.value, moreOrLessEquals(expected), reason: '$value');
      }
    }

    parent
      ..value = 1
      ..value = 0.8;
    expectAll([(0.6, 0.6), (0, 0.6), (0.25, 0.7), (0.5, 0.8), (1, 1)]);
    // This is the way back, also after it goes too far.
    expectAll([(1.1, 1.1), (1.05, 1.05), (0.5, 0.5)]);
    // It turns back early, and once more.
    expectAll([(0, 0.5), (0.1, 0.55), (0.2, 0.6), (0.1, 0.3), (0.05, 0.15)]);
    expectAll([(0, 0.15), (0.5, 0.575), (0.25, 0.2875)]);
  });

  testWidgets('A popup is never gone if it opens again', (tester) async {
    for (final (button, content) in [
      (find.text('Menu'), 'Rename'),
      (find.text('Rome').first, 'Oslo'),
      (find.text('More'), 'Details'),
    ]) {
      await showFilmed(
        tester,
        Column(
          children: [
            StyledMenuButton(
              items: [StyledMenuItem(label: 'Rename', onPressed: () {})],
              child: const Text('Menu'),
            ),
            StyledSelect(
              options: const {1: 'Rome', 2: 'Oslo'},
              value: 1,
              onChanged: (_) {},
            ),
            StyledPopover(
              builder: (context, close) => const Text('Details'),
              child: const Text('More'),
            ),
          ],
        ),
        theme: const StyledThemeData(
          motion: StyleMotion.spring(duration: Duration(milliseconds: 400)),
        ),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(content), findsOne);
      final reopening = await film(
        tester,
        () => tester.tapAt(const Offset(4, 4)),
        next: () => tester.tap(button),
      );
      expect(find.text(content), findsOne);
      // That is the frame in which it turns back.
      final changes = reopening.changes;
      expect(changes[6], lessThan(changes.reduce(max) / 2), reason: '$changes');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
