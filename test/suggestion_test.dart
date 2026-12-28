@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/suggesting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

/// How a text could go on.
void main() {
  setUpAll(loadFonts);

  final input = find.byType(EditableText);

  /// The small key behind the words.
  final button = find.descendant(
    of: find.byType(Suggesting),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is GestureDetector &&
          widget.behavior == HitTestBehavior.opaque &&
          widget.child is Align,
    ),
  );

  Future<TextEditingController> show(
    WidgetTester tester,
    String? suggestion, {
    String text = 'See',
    int? maxLines = 1,
    int? maxLength,
    double width = 340,
    Style? style,
    Style? hintStyle,
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    TextEditingController? controller,
    bool settle = true,
  }) async {
    if (controller == null) {
      controller = TextEditingController(text: text);
      addTearDown(controller.dispose);
    }
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(
      filmed(
        app(
          textScale: textScale,
          direction: direction,
          disableAnimations: disableAnimations,
          fontFamily: 'Roboto',
          SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledTextField(
                  controller: controller,
                  suggestion: suggestion,
                  maxLines: maxLines,
                  maxLength: maxLength,
                  hintStyle: hintStyle,
                  style: style,
                ),
                StyledButton(onPressed: () {}, child: const Text('Send')),
              ],
            ),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return controller;
  }

  RenderEditable editableOf(WidgetTester tester) => tester.renderObject(
    find.descendant(
      of: input,
      matching: find.byWidgetPredicate(
        (widget) => '${widget.runtimeType}' == '_Editable',
      ),
    ),
  );

  /// The words that are suggested, with their style.
  TextSpan? wordsIn(WidgetTester tester) {
    TextSpan? words;
    editableOf(tester).text!.visitChildren((span) {
      if (span case TextSpan(semanticsLabel: '')) words = span;
      return true;
    });
    return words;
  }

  /// Where the letters from here to there are.
  Rect lettersOf(WidgetTester tester, int from, int to) {
    final editable = editableOf(tester);
    return editable
        .getBoxesForSelection(TextSelection(baseOffset: from, extentOffset: to))
        .last
        .toRect()
        .shift(editable.localToGlobal(Offset.zero));
  }

  testWidgets(
    'There is a key behind them that takes them',
    (tester) async {
      final isPhone = defaultTargetPlatform == TargetPlatform.iOS;
      final controller = await show(tester, 'See you on Monday');
      // Nobody writes yet.
      expect(wordsIn(tester), isNull);
      expect(button, findsNothing);
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(wordsIn(tester)!.text, ' you on Monday');
      expect(
        find.descendant(of: button, matching: find.text('Tab')),
        isPhone ? findsNothing : findsOne,
      );
      expect(
        find.descendant(of: button, matching: find.byType(StyledGlyph)),
        isPhone ? findsOne : findsNothing,
      );
      // It is close behind the last word, and in the field.
      final editable = editableOf(tester);
      final end = editable
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 17),
          )
          .last
          .toRect()
          .shift(editable.localToGlobal(Offset.zero));
      final key = tester.getRect(button);
      expect(key.left, closeTo(end.right, 1));
      expect(key.center.dy, closeTo(end.center.dy, 1));

      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(controller.text, 'See you on Monday');
      expect(controller.selection, const TextSelection.collapsed(offset: 17));
      expect(wordsIn(tester), isNull);
      expect(button, findsNothing);
      expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('The tab key takes them, and otherwise it leaves the field', (
    tester,
  ) async {
    final controller = await show(tester, 'See you on Monday');
    await tester.tap(input);
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(controller.text, 'See you on Monday');
    final field = tester.widget<EditableText>(input).focusNode;
    expect(field.hasFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(field.hasFocus, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('They look like the hint', (tester) async {
    await show(tester, 'See you');
    await tester.tap(input);
    await tester.pumpAndSettle();
    final text = tester.widget<EditableText>(input).style;
    final pale = Color.alphaBlend(wordsIn(tester)!.style!.color!, paper);
    expect(contrast(pale, paper), lessThan(contrast(text.color!, paper) / 2));
    expect(isReadable(pale, paper), isTrue);

    await show(
      tester,
      'See you',
      hintStyle: const Style(textStyle: TextStyle(color: red)),
    );
    await tester.tap(input);
    await tester.pumpAndSettle();
    expect(wordsIn(tester)!.style!.color, red);
  });

  testWidgets('They come softly, and are gone at once', (tester) async {
    await show(tester, 'See you on Monday');
    await tester.tap(input);
    await tester.pumpAndSettle();
    await tester.enterText(input, 'See x');
    await tester.pumpAndSettle();
    expect(wordsIn(tester), isNull);
    // The color of a hint is half transparent itself.
    final alphas = <double>[];
    void look() => alphas.add(wordsIn(tester)!.style!.color!.a / 0.62);
    final change = await film(
      tester,
      () => tester.enterText(input, 'See y'),
      onFrame: (_) => look(),
    );
    expectSmooth(change, 'They come');
    expect(alphas.first, lessThan(0.05));
    expect(alphas.last, greaterThan(0.95));
    expect(alphas.toSet().length, greaterThan(8));
    // While somebody types on, they stay.
    await tester.enterText(input, 'See you');
    await tester.pump();
    look();
    expect(alphas.last, greaterThan(0.95));
    await tester.enterText(input, 'See you?');
    await tester.pump();
    expect(wordsIn(tester), isNull);
    expect(button, findsNothing);
  });

  testWidgets('They never get too dark, whatever the motion does', (
    tester,
  ) async {
    await show(
      tester,
      'See you',
      hintStyle: const Style(
        motion: StyleMotion.spring(
          duration: Duration(milliseconds: 400),
          bounce: 0.6,
        ),
      ),
    );
    await tester.tap(input);
    final alphas = <double>[];
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (wordsIn(tester) case final words?) alphas.add(words.style!.color!.a);
    }
    expect(alphas.first, lessThan(0.1));
    expect(alphas.last, closeTo(0.62, 0.01));
    expect(alphas, everyElement(lessThan(0.63)));
  });

  testWidgets('With less motion, they are there at once', (tester) async {
    await show(tester, 'See you', disableAnimations: true);
    await tester.tap(input);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final color = wordsIn(tester)!.style!.color!;
    await tester.pumpAndSettle();
    expect(color, wordsIn(tester)!.style!.color);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('The field keeps its height, textScale: $textScale', (
      tester,
    ) async {
      for (final maxLines in [1, null]) {
        await show(tester, 'See you', maxLines: maxLines, textScale: textScale);
        final field = find.byType(StyledTextField);
        final before = tester.getSize(field);
        await tester.tap(input);
        await tester.pumpAndSettle();
        expect(button, findsOne);
        expect(tester.getSize(field), before);
        final key = tester.getRect(button);
        expect(key.height, lessThan(before.height));
        expect(key.height, greaterThan(14 * textScale));
      }
    });
  }

  testWidgets('They go on in the next line of a long text', (tester) async {
    await show(
      tester,
      'Dear Ada, see you on Monday in the new office, after lunch.',
      text: 'Dear Ada',
      maxLines: null,
      width: 220,
    );
    final field = find.byType(StyledTextField);
    final before = tester.getSize(field).height;
    await tester.tap(input);
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, greaterThan(before + 15));
    expect(
      tester.getRect(field),
      tester.getRect(field).expandToInclude(tester.getRect(button)),
    );
    // The key is in the last line.
    expect(
      tester.getCenter(button).dy,
      greaterThan(tester.getCenter(field).dy + 8),
    );
  });

  testWidgets('In one line, the key stays in the field', (tester) async {
    for (final direction in TextDirection.values) {
      final controller = await show(
        tester,
        'See you on Monday in the new office, after lunch.',
        width: 200,
        direction: direction,
      );
      await tester.tap(input);
      controller.selection = const TextSelection.collapsed(offset: 3);
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byType(StyledTextField));
      expect(field, field.expandToInclude(tester.getRect(button)));
    }
  });

  group('In a full line,', () {
    const text = 'Dear Ada, see you in the new office on';

    for (final (text, words, direction) in [
      (text, ' Monday', TextDirection.ltr),
      (text, ' Monday, after lunch and a long walk', TextDirection.ltr),
      ('עדה היקרה, נתראה במשרד החדש ביום', ' שני הבא', TextDirection.rtl),
    ]) {
      testWidgets('the text moves over for "$words", ${direction.name}', (
        tester,
      ) async {
        final controller = await show(
          tester,
          null,
          text: '',
          width: 200,
          direction: direction,
        );
        await tester.tap(input);
        await tester.enterText(input, text);
        await tester.pumpAndSettle();
        final left = <double>[];
        void look(int frame) {
          final view = tester.getRect(input);
          final last = lettersOf(tester, text.length - 1, text.length);
          left.add(last.left);
          expect(last.left, greaterThanOrEqualTo(view.left), reason: '$frame');
          expect(
            last.right,
            lessThanOrEqualTo(view.right + 0.5),
            reason: '$frame',
          );
        }

        look(-1);
        await show(
          tester,
          '$text$words',
          controller: controller,
          width: 200,
          direction: direction,
          settle: false,
        );
        for (var frame = 0; frame < 40; frame++) {
          look(frame);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();
        look(40);
        // Some of the words are in view, and the key is behind them.
        final view = tester.getRect(input);
        final some = lettersOf(tester, text.length, text.length + 7);
        expect(some.left, greaterThanOrEqualTo(view.left));
        expect(some.right, lessThanOrEqualTo(view.right + 0.5));
        final key = tester.getRect(button);
        if (direction == TextDirection.ltr) {
          expect(key.left, greaterThan(some.right - 1));
        } else {
          expect(key.right, lessThan(some.left + 1));
        }
        final field = tester.getRect(find.byType(StyledTextField));
        expect(field.expandToInclude(key), field);
        // Nothing has jumped.
        if (direction == TextDirection.ltr) {
          final way = left.first - left.last;
          expect(way, greaterThan(40));
          for (var i = 1; i < left.length; i++) {
            expect(left[i - 1] - left[i], inInclusiveRange(-0.5, way * 0.3));
          }
        }
        // Whoever types on still sees some of them.
        await tester.enterText(input, '$text${words.substring(0, 2)}');
        await tester.pumpAndSettle();
        final next = lettersOf(tester, text.length + 2, text.length + 5);
        expect(
          tester.getRect(input).inflate(0.5).contains(next.topRight),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('nothing is cut off with less motion either', (tester) async {
      for (final words in [' at', ' Monday']) {
        final controller = await show(
          tester,
          null,
          text: '',
          width: 200,
          disableAnimations: true,
        );
        await tester.tap(input);
        await tester.enterText(input, text);
        await tester.pumpAndSettle();
        await show(
          tester,
          '$text$words',
          controller: controller,
          width: 200,
          disableAnimations: true,
        );
        final all = lettersOf(tester, text.length, text.length + words.length);
        expect(all.right, lessThanOrEqualTo(tester.getRect(input).right + 0.5));
      }
    });

    testWidgets('a text that fits does not move', (tester) async {
      final controller = await show(tester, null, text: 'See you', width: 200);
      await tester.tap(input);
      await tester.pumpAndSettle();
      final before = lettersOf(tester, 0, 1);
      await show(
        tester,
        'See you on Monday in the new office',
        controller: controller,
        width: 200,
      );
      expect(button, findsOne);
      expect(lettersOf(tester, 0, 1), before);
    });
  });

  testWidgets('If they are too long, the tab key still leaves the field', (
    tester,
  ) async {
    for (final (maxLength, isThere) in [(16, false), (17, true), (-1, true)]) {
      final controller = await show(
        tester,
        'See you on Monday',
        maxLength: maxLength,
      );
      await tester.tap(input);
      await tester.pumpAndSettle();
      expect(button, isThere ? findsOne : findsNothing, reason: '$maxLength');
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(controller.text, isThere ? 'See you on Monday' : 'See');
      final field = tester.widget<EditableText>(input).focusNode;
      expect(field.hasFocus, isThere);
    }
  });

  testWidgets('They change along with the look of the hint', (tester) async {
    const text = 'See you on Monday';
    final controller = await show(
      tester,
      text,
      hintStyle: const Style(textStyle: TextStyle(color: ink)),
    );
    await tester.tap(input);
    await tester.pumpAndSettle();
    final reds = <double>[];
    void look() => reds.add(wordsIn(tester)!.style!.color!.r);
    look();
    final change = await film(
      tester,
      () => show(
        tester,
        text,
        controller: controller,
        hintStyle: const Style(textStyle: TextStyle(color: red)),
        settle: false,
      ),
      onFrame: (_) => look(),
    );
    expectSmooth(change, 'The color');
    expect((reds.first, reds.last), (ink.r, red.r));
    expect(reds.toSet().length, greaterThan(8));
  });

  testWidgets('A finger also finds the key above and below it', (tester) async {
    for (final (maxLines, text, isHigh) in [
      (1, 'See', true),
      (null, 'See', true),
      (null, 'Dear Ada\nSee', false),
    ]) {
      for (final (dy, takes) in [(16.0, true), (-16.0, isHigh)]) {
        final controller = await show(
          tester,
          '$text you on Monday',
          text: text,
          maxLines: maxLines,
        );
        await tester.tap(input);
        controller.selection = TextSelection.collapsed(offset: text.length);
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getCenter(button).translate(0, dy));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(
          controller.text,
          takes ? '$text you on Monday' : text,
          reason: '$maxLines $text $dy',
        );
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Nobody has to hear them as a part of the text', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, 'See you on Monday');
    await tester.tap(input);
    await tester.pumpAndSettle();
    expect(find.semantics.byValue('See'), findsOne);
    expect(find.semantics.byLabel('Tab'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    semantics.dispose();
  });
}
