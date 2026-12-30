@TestOn('vm')
library;

import 'dart:async';
import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/pixels.dart';

/// A button that somebody has to hold for a moment.
void main() {
  final hold = find.byType(StyledHoldToConfirm);

  /// The part of it that has this color.
  Finder partIn(Color color) => find.descendant(
    of: hold,
    matching: find.byWidgetPredicate(
      (widget) => widget is Part && widget.look.color == color,
    ),
  );

  StyledHoldToConfirm coloredHold({
    String label = 'Hold it',
    RawConfirmCallback? onConfirm,
    Widget? icon,
    Style style = const Style(),
    Style fillStyle = const Style(),
  }) => StyledHoldToConfirm(
    label: label,
    onConfirm: onConfirm ?? () {},
    duration: const Duration(seconds: 1),
    icon: icon,
    style: const Style(
      color: paper,
      textStyle: TextStyle(color: ink),
      shape: RoundedRectangleBorder(),
      side: BorderSide.none,
      pressed: Style(scale: 1),
    ).merge(style),
    fillStyle: const Style(
      color: blue,
      textStyle: TextStyle(color: yellow),
    ).merge(fillStyle),
  );

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    StyledThemeData? theme,
  }) async {
    tester.resize(const Size(300, 120));
    await tester.pumpWidget(
      filmed(pictured(app(child, direction: direction, theme: theme))),
    );
    await tester.pumpAndSettle();
  }

  for (final direction in TextDirection.values) {
    testWidgets('It gets full while somebody holds it, ${direction.name}', (
      tester,
    ) async {
      var count = 0;
      await show(
        tester,
        coloredHold(onConfirm: () => count++),
        direction: direction,
      );
      final box = tester.getRect(partIn(paper));
      expect(tester.getSize(partIn(blue)).width, 0);
      final hand = await tester.startGesture(box.center);
      await tester.pump();
      for (final part in [0.25, 0.5, 0.75]) {
        await tester.pump(const Duration(milliseconds: 250));
        final fill = tester.getRect(partIn(blue));
        expect(fill.width / box.width, moreOrLessEquals(part, epsilon: 0.02));
        expect(fill.height, moreOrLessEquals(box.height));
        direction == TextDirection.ltr
            ? expect(fill.left, moreOrLessEquals(box.left))
            : expect(fill.right, moreOrLessEquals(box.right));
      }
      expect(count, 0);
      await tester.pump(const Duration(milliseconds: 260));
      await hand.up();
      await tester.pumpAndSettle();
      expect(count, 1);
      expect(tester.getRect(partIn(blue)), box);
    });

    testWidgets('The words change their color at the edge, ${direction.name}', (
      tester,
    ) async {
      await show(tester, coloredHold(), direction: direction);
      // Without a font, each letter is a block.
      final words = tester.getRect(find.text('Hold it').last);
      final hand = await tester.startGesture(words.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final pixels = await exactPicture(tester);
      final colors = [
        for (final x in [words.left + 3, words.right - 3])
          pixels.at(Offset(x, words.center.dy)),
      ];
      expect(colors, switch (direction) {
        TextDirection.ltr => [yellow, ink],
        TextDirection.rtl => [ink, yellow],
      });
      await hand.up();
      await tester.pumpAndSettle();
    });
  }

  for (final bounce in [0.0, 0.5]) {
    testWidgets('It gets empty if somebody lets go too early, with a bounce of '
        '$bounce', (tester) async {
      var count = 0;
      await show(
        tester,
        coloredHold(onConfirm: () => count++),
        theme: StyledThemeData(motion: StyleMotion.spring(bounce: bounce)),
      );
      final hand = await tester.startGesture(tester.getCenter(hold));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await hand.up();
      await tester.pump();
      final widths = <double>[];
      for (var frame = 0; frame < 120; frame++) {
        widths.add(tester.getSize(partIn(blue)).width);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(widths.indexOf(0), inExclusiveRange(5, 60));
      for (final (index, width) in widths.skip(1).indexed) {
        // The box around it gets wider for "Keep holding".
        expect(width, lessThan(widths[index] + 0.1));
      }
      expect(widths.last, 0);
      expect(count, 0);
      await tester.pumpAndSettle();
    });
  }

  for (final MapEntry(key: way, value: press)
      in <String, Future<void> Function(WidgetTester tester)>{
        'A click': (tester) => tester.tapAt(tester.getCenter(hold)),
        'A click of one frame': (tester) async {
          final hand = await tester.startGesture(tester.getCenter(hold));
          await tester.pump(const Duration(milliseconds: 16));
          await hand.up();
        },
        'A touch before a list scrolls': (tester) async {
          final hand = await tester.startGesture(tester.getCenter(hold));
          await hand.cancel();
        },
        'A short press of a key': (tester) =>
            tester.sendKeyEvent(LogicalKeyboardKey.space),
      }.entries) {
    testWidgets('$way never fills it, however often', (tester) async {
      var count = 0;
      await show(
        tester,
        StyledTheme(
          data: const StyledThemeData(motion: StyleMotion.spring(bounce: 0.5)),
          child: StyledHoldToConfirm(
            label: 'Hold it',
            onConfirm: () => count++,
            autofocus: true,
            fillStyle: const Style(color: blue),
          ),
        ),
      );
      double full() =>
          tester.getSize(partIn(blue)).width / tester.getSize(hold).width;
      for (final pause in [2000, 100, 20, 2000]) {
        await press(tester);
        for (var time = 0; time < pause; time += 10) {
          await tester.pump(const Duration(milliseconds: 10));
          expect(full(), lessThan(0.05), reason: 'after $time ms');
          if (time == 100) expect(find.text('Keep holding'), findsWidgets);
        }
      }
      expect(full(), 0);
      expect(find.text('Hold it'), findsWidgets);

      // And it still takes as long as before.
      final hand = await tester.startGesture(tester.getCenter(hold));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      expect(full(), moreOrLessEquals(1000 / 1100, epsilon: 0.02));
      expect(count, 0);
      await tester.pump(const Duration(milliseconds: 200));
      await hand.up();
      await tester.pumpAndSettle();
      expect(count, 1);
    });
  }

  for (final (label, how) in [
    ('Hold to send it to Ada', 'keeps its size'),
    ('Send', 'gets wider smoothly'),
  ]) {
    testWidgets('It $how if it says something else', (tester) async {
      final sent = Completer<void>();
      await show(
        tester,
        coloredHold(label: label, onConfirm: () => sent.future),
      );
      final before = tester.getSize(partIn(paper));
      final widths = <double>[before.width];
      void look() {
        final size = tester.getSize(partIn(paper));
        expect(size.height, before.height);
        widths.add(size.width);
      }

      final hand = await tester.startGesture(tester.getCenter(hold));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 990));
      look();
      final change = await film(
        tester,
        () => tester.pump(const Duration(milliseconds: 20)),
        onFrame: (_) => look(),
      );
      expectSmooth(change, 'It starts');
      await hand.up();
      expect(find.text('Working'), findsWidgets);
      sent.complete();
      await tester.pump();
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        look();
      }
      expect(find.text('Done'), findsWidgets);
      expect(widths, everyElement(greaterThanOrEqualTo(before.width)));
      final most = widths.reduce(max) - before.width;
      if (how == 'keeps its size') {
        expect(most, 0);
      } else {
        expect(most, greaterThan(40));
        for (final (index, width) in widths.skip(1).indexed) {
          expect((width - widths[index]).abs(), lessThan(most / 3));
        }
      }
      await tester.pumpAndSettle();
    });
  }

  testWidgets('What fills it can have a shape of its own', (tester) async {
    await show(
      tester,
      coloredHold(fillStyle: const Style(shape: StadiumBorder())),
    );
    final box = tester.getRect(partIn(paper));
    final hand = await tester.startGesture(box.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final pixels = await exactPicture(tester);
    final edge = tester.getRect(partIn(blue)).right;
    // Its end is round.
    expect(pixels.at(Offset(edge - 2, box.top + 2)), paper);
    expect(pixels.at(Offset(edge - 9, box.center.dy + 13)), blue);
    await hand.up();
    await tester.pumpAndSettle();
  });

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('${key.keyLabel} holds it, too', (tester) async {
      var count = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await show(
        tester,
        StyledHoldToConfirm(
          label: 'Hold it',
          onConfirm: () => count++,
          focusNode: node,
        ),
      );
      // The app gives it the focus.
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(key);
      await tester.pump();
      for (var time = 0; time < 1000; time += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(count, 0);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
      expect(count, 1);
    });
  }

  testWidgets('It is a button in the theme, with styles of its own', (
    tester,
  ) async {
    await show(
      tester,
      StyledHoldToConfirm(label: 'Hold it', onConfirm: () {}),
      theme: const StyledThemeData(
        button: Style(minHeight: 60, shape: StadiumBorder(), color: red),
        holdToConfirm: Style(padding: EdgeInsets.all(20)),
        holdToConfirmFill: Style(color: green),
      ),
    );
    final look = tester.lookIn(hold);
    expect(look.shape, const StadiumBorder());
    // It has the form of the buttons, but colors of its own.
    expect(look.color, isNot(red));
    expect(tester.getSize(hold).height, 60);
    final hand = await tester.startGesture(tester.getCenter(hold));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(partIn(green), findsOne);
    await hand.up();
    await tester.pumpAndSettle();
  });

  for (final isDestructive in [false, true]) {
    final what = isDestructive ? 'one that deletes something' : 'a button';
    testWidgets('It is filled like $what', (tester) async {
      await show(
        tester,
        StyledHoldToConfirm(
          label: 'Hold it',
          onConfirm: () {},
          isDestructiveAction: isDestructive,
        ),
        theme: StyledThemeData(
          button: const Style(color: blue),
          secondaryButton: const Style(color: yellow),
          destructiveButton: const Style(color: red),
          // This is only for the other ones.
          holdToConfirmFill: isDestructive ? const Style(color: green) : null,
        ),
      );
      // It is a button that isn't filled yet.
      expect(tester.lookIn(hold).color, yellow);
      final text = tester.textStyleOf('Hold it').color!;
      expect(isReadable(text, yellow), isTrue, reason: '$text');
      final hand = await tester.startGesture(tester.getCenter(hold));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(partIn(isDestructive ? red : blue), findsOne);
      expect(partIn(green), findsNothing);
      await hand.up();
      await tester.pumpAndSettle();
    });
  }
}
