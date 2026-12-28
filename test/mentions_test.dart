@TestOn('vm')
library;

import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

const _people = RawMentionTrigger(
  '@',
  label: 'People',
  options: [
    RawMentionOption('@Ada', title: 'Ada', subtitle: 'Printing', value: 1),
    RawMentionOption('@Bo', title: 'Bo', subtitle: 'Design', value: 2),
    RawMentionOption('@Bea', title: 'Bea', subtitle: 'Design', value: 3),
  ],
);

/// People and commands in a text.
void main() {
  setUpAll(loadFonts);

  final input = find.byType(EditableText), row = find.byType(OptionRow);

  Future<RawMentionsController> show(
    WidgetTester tester, {
    String text = '',
    List<RawMention> mentions = const [],
    List<RawMentionTrigger> triggers = const [_people],
    Color Function(RawMention mention)? colorOf,
    Style? style,
    Style? titleStyle,
    Style? itemStyle,
    Style? mentionStyle,
    Style? fieldStyle,
    StyledThemeData? theme,
    bool isDark = false,
  }) async {
    final controller = RawMentionsController(text: text, mentions: mentions);
    addTearDown(controller.dispose);
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(
      filmed(
        pictured(
          app(
            isDark: isDark,
            theme: theme,
            fontFamily: 'Roboto',
            isCentered: false,
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: StyledMentions(
                  triggers: triggers,
                  colorOf: colorOf,
                  style: style,
                  titleStyle: titleStyle,
                  itemStyle: itemStyle,
                  mentionStyle: mentionStyle,
                  child: StyledTextField(
                    controller: controller,
                    maxLines: null,
                    autofocus: true,
                    style: fieldStyle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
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

  /// Where the letters from here to there are.
  Rect boxOf(WidgetTester tester, int from, int to) {
    final editable = editableOf(tester);
    return editable
        .getBoxesForSelection(TextSelection(baseOffset: from, extentOffset: to))
        .single
        .toRect()
        .shift(editable.localToGlobal(Offset.zero));
  }

  /// Where some words of the field are, and the style that they have.
  (Rect, TextStyle) wordsOf(WidgetTester tester, String words) {
    final text = editableOf(tester).text!;
    final start = text.toPlainText().indexOf(words);
    final box = boxOf(tester, start, start + words.length);
    late TextStyle style;
    bool find_(InlineSpan span, TextStyle around) {
      final now = around.merge(span.style);
      if (span case TextSpan(text: final own?) when own.contains(words)) {
        style = now;
        return true;
      }
      return span is TextSpan &&
          (span.children ?? const []).any((child) => find_(child, now));
    }

    expect(find_(text, const TextStyle()), isTrue, reason: 'No "$words"');
    return (box, style);
  }

  testWidgets('The list opens at the sign, and gets shorter with each letter', (
    tester,
  ) async {
    final controller = await show(tester, text: 'Ask ');
    expect(row, findsNothing);
    expectSmooth(
      await film(tester, () => tester.enterText(input, 'Ask @')),
      'It opens',
    );
    await tester.pumpAndSettle();
    expect(row, findsNWidgets(3));
    expect(find.text('People'), findsOne);
    expect(find.text('Design'), findsNWidgets(2));
    final list = tester.getRect(find.byType(OptionsTitle));
    final (sign, _) = wordsOf(tester, '@');
    expect(list.top, greaterThan(sign.bottom));
    expect(list.left, closeTo(sign.left, 14));

    expectSmooth(
      await film(tester, () => tester.enterText(input, 'Ask @b')),
      'It gets shorter',
    );
    await tester.pumpAndSettle();
    expect(row, findsNWidgets(2));
    // The first one is what the enter key takes.
    expect(tester.widget<OptionRow>(row.first).states, {WidgetState.focused});
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(tester.widget<OptionRow>(row.last).states, {WidgetState.focused});
    final change = await film(
      tester,
      () => tester.sendKeyEvent(LogicalKeyboardKey.enter),
    );
    expectSmooth(change, 'It closes');
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(controller.text, 'Ask @Bea ');
    expect(controller.mentions.single.value, 3);
    // It is one piece.
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controller.text, 'Ask ');
    expect(controller.mentions, isEmpty);
  });

  testWidgets('The list goes along if its sign moves', (tester) async {
    final controller = RawMentionsController(text: 'Ask ');
    addTearDown(controller.dispose);
    final space = ValueNotifier(10.0);
    addTearDown(space.dispose);
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(
      app(
        fontFamily: 'Roboto',
        isCentered: false,
        StyledMentions(
          triggers: const [_people],
          child: ValueListenableBuilder(
            valueListenable: space,
            builder: (context, space, _) => StyledTextField(
              controller: controller,
              style: Style(
                padding: EdgeInsets.all(space),
                motion: const StyleMotion.curve(
                  Duration(milliseconds: 200),
                  Curves.linear,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.showKeyboard(input);
    await tester.enterText(input, 'Ask @');
    await tester.pumpAndSettle();
    Offset placeOf(Finder text) => tester.getTopLeft(text);
    Offset away() =>
        placeOf(find.byType(OptionsTitle)) - wordsOf(tester, '@').$1.topLeft;
    final (before, first) = (away(), placeOf(find.byType(OptionsTitle)));
    space.value = 30;
    await tester.pump();
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      // It is up to three frames behind.
      expect((away() - before).distance, lessThan(7), reason: '$frame');
    }
    await tester.pumpAndSettle();
    expect((away() - before).distance, lessThan(1.5));
    expect(
      placeOf(find.byType(OptionsTitle)).dx - first.dx,
      moreOrLessEquals(20, epsilon: 1.1),
    );
  });

  testWidgets('An app can make new options each time that it builds', (
    tester,
  ) async {
    final controller = RawMentionsController(text: 'Ask ');
    addTearDown(controller.dispose);
    final news = ValueNotifier(0);
    addTearDown(news.dispose);
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(
      app(
        fontFamily: 'Roboto',
        isCentered: false,
        ValueListenableBuilder(
          valueListenable: news,
          builder: (context, news, _) => StyledMentions(
            triggers: [
              RawMentionTrigger(
                '@',
                label: 'People',
                options: [
                  for (final name in ['Ada', 'Bo', 'Bea'])
                    RawMentionOption('@$name', title: name),
                ],
              ),
            ],
            child: StyledTextField(controller: controller),
          ),
        ),
      ),
    );
    await tester.showKeyboard(input);
    await tester.enterText(input, 'Ask @');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    List<bool> marked() => [
      for (final option in tester.widgetList<OptionRow>(row))
        option.states.contains(WidgetState.focused),
    ];
    expect(marked(), [false, true, false]);
    for (var i = 0; i < 3; i++) {
      news.value++;
      await tester.pumpAndSettle();
      expect(marked(), [false, true, false]);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.text, 'Ask @Bo ');
  });

  testWidgets('A tap chooses, and the escape key closes', (tester) async {
    final controller = await show(tester);
    await tester.enterText(input, '@');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bo'));
    await tester.pumpAndSettle();
    expect(controller.text, '@Bo ');
    await tester.enterText(input, '@Bo @');
    await tester.pumpAndSettle();
    expect(row, findsNWidgets(3));
    final change = await film(
      tester,
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    );
    expectSmooth(change, 'It closes');
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(controller.text, '@Bo @');
  });

  testWidgets('A tap on something else closes the list, also on a phone', (
    tester,
  ) async {
    final controller = await show(tester);
    await tester.enterText(input, '@');
    await tester.pumpAndSettle();
    expect(row, findsNWidgets(3));
    // The keyboard stays there, so the field keeps the focus.
    await tester.tapAt(const Offset(400, 400));
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(controller.text, '@');
    expect(tester.testTextInput.isVisible, isTrue);
    // The next sign opens it again.
    await tester.enterText(input, '@ @');
    await tester.pumpAndSettle();
    expect(row, findsNWidgets(3));
  });

  for (final isDark in [false, true]) {
    testWidgets('A mention is readable in every color, isDark: $isDark', (
      tester,
    ) async {
      for (final (field, colors) in [
        (null, [blue, green, red, yellow, ink, paper]),
        (yellow, [yellow, paper, blue]),
        (blue, [blue, ink, yellow]),
      ]) {
        for (final color in colors) {
          await show(
            tester,
            text: 'Ask @Ada',
            mentions: const [RawMention(start: 4, text: '@Ada', sign: '@')],
            colorOf: (_) => color,
            fieldStyle: Style(color: field),
            // Then it has only one color.
            mentionStyle: const Style(shape: RoundedRectangleBorder()),
            isDark: isDark,
          );
          final (box, style) = wordsOf(tester, '@Ada');
          final pixels = await exactPicture(tester);
          final beside = Offset(box.left - 1.5, box.center.dy);
          final behind = pixels.at(beside);
          final page = pixels.at(beside.translate(-4, 0));
          final reason = '$color on $field';
          expect(isReadable(style.color!, behind), isTrue, reason: reason);
          expect(style.fontWeight, FontWeight.w500);
          expect(behind, isNot(page), reason: reason);
        }
      }
    });
  }

  testWidgets('It has the accent color, or what the theme says', (
    tester,
  ) async {
    const text = 'Ask @Ada';
    const ada = [RawMention(start: 4, text: '@Ada', sign: '@')];
    await show(
      tester,
      text: text,
      mentions: ada,
      theme: const StyledThemeData(accentColor: green),
    );
    final color = wordsOf(tester, '@Ada').$2.color!;
    expect(color.g, greaterThan(color.r));
    expect(color.g, greaterThan(color.b));
    await show(
      tester,
      text: text,
      mentions: ada,
      theme: const StyledThemeData(
        mention: Style(textStyle: TextStyle(color: red, fontSize: 14)),
      ),
      mentionStyle: const Style(
        textStyle: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    final style = wordsOf(tester, '@Ada').$2;
    expect(style.color, red);
    expect(style.fontWeight, FontWeight.w700);
  });

  testWidgets('The colors change smoothly along with the theme', (
    tester,
  ) async {
    const ada = [RawMention(start: 0, text: '@Ada', sign: '@')];
    final controller = RawMentionsController(text: '@Ada', mentions: ada);
    addTearDown(controller.dispose);
    Widget page(Color accent) => filmed(
      app(
        theme: StyledThemeData(accentColor: accent),
        SizedBox(
          width: 200,
          child: StyledMentions(
            triggers: const [_people],
            child: StyledTextField(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpWidget(page(blue));
    await tester.pumpAndSettle();
    final before = wordsOf(tester, '@Ada').$2.color!;
    await tester.pumpWidget(page(red));
    final colors = {before};
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      colors.add(wordsOf(tester, '@Ada').$2.color!);
    }
    await tester.pumpAndSettle();
    final after = wordsOf(tester, '@Ada').$2.color!;
    expect(after.r, greaterThan(before.r + 0.3));
    expect(colors.length, greaterThan(8));
    final reds = [for (final color in colors) color.r];
    for (var i = 1; i < reds.length; i++) {
      expect((reds[i] - reds[i - 1]).abs(), lessThan(0.2));
    }
  });

  testWidgets('A new one grows, and those before it stay as they are', (
    tester,
  ) async {
    final controller = await show(
      tester,
      text: '@Bo and ',
      mentions: const [RawMention(start: 0, text: '@Bo', sign: '@')],
      mentionStyle: const Style(
        color: blue,
        textStyle: TextStyle(color: paper),
      ),
    );
    Color? first, second;
    final seconds = <Color>{};
    await tester.enterText(input, '@Bo and @a');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(controller.mentions, hasLength(2));
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final pixels = await exactPicture(tester);
      Color edgeOf(String words) {
        final (box, _) = wordsOf(tester, words);
        return pixels.at(Offset(box.left - 1, box.center.dy));
      }

      first ??= edgeOf('@Bo');
      expect(edgeOf('@Bo'), first);
      seconds.add(second = edgeOf('@Ada'));
    }
    expect(second, first);
    expect(seconds.length, greaterThan(3));
    await tester.pumpAndSettle();
  });

  testWidgets('The same person grows again, before or after the first time', (
    tester,
  ) async {
    final controller = await show(
      tester,
      text: '@Ada',
      mentions: const [RawMention(start: 0, text: '@Ada', value: 1, sign: '@')],
      mentionStyle: const Style(
        color: blue,
        textStyle: TextStyle(color: paper),
        shape: RoundedRectangleBorder(),
      ),
    );

    /// The color above the first letter of each mention.
    Future<List<Color>> above() async {
      final pixels = await exactPicture(tester);
      return [
        for (final RawMention(:start) in controller.mentions)
          pixels.at(
            boxOf(tester, start, start + 1).topCenter.translate(0, 0.5),
          ),
      ];
    }

    Future<void> choose(String text, {required int cursor}) async {
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(controller.mentions.last.value, 1);
    }

    final [there] = await above();
    await choose('@Ada @a', cursor: 7);
    var [first, second] = await above();
    expect((first, second == there), (there, false));
    // While it grows, somebody types before it.
    await tester.pump(const Duration(milliseconds: 32));
    controller.value = TextEditingValue(
      text: 'x ${controller.text}',
      selection: const TextSelection.collapsed(offset: 2),
    );
    await tester.pump(const Duration(milliseconds: 16));
    [first, second] = await above();
    expect((first, second == there), (there, false));
    await tester.pumpAndSettle();
    expect(await above(), [there, there]);

    await choose('x @a @Ada @Ada ', cursor: 4);
    expect(controller.mentions, hasLength(3));
    final [newest, second_, third] = await above();
    expect((newest == there, second_, third), (false, there, there));
    await tester.pumpAndSettle();
    expect(await above(), [there, there, there]);
  });

  for (final (what, change) in [
    ('style', (style: const Style(color: yellow), theme: null, color: null)),
    ('theme', (style: null, theme: const Style(color: yellow), color: null)),
    ('color', (style: null, theme: null, color: red)),
  ]) {
    testWidgets('Another $what comes smoothly', (tester) async {
      final controller = RawMentionsController(
        text: 'Hi @Ada',
        mentions: const [
          RawMention(start: 3, text: '@Ada', value: 1, sign: '@'),
        ],
      );
      addTearDown(controller.dispose);
      tester.resize(const Size(420, 420));
      Future<void> build(({Style? style, Style? theme, Color? color}) look) =>
          tester.pumpWidget(
            filmed(
              app(
                fontFamily: 'Roboto',
                theme: StyledThemeData(mention: look.theme),
                SizedBox(
                  width: 300,
                  child: StyledMentions(
                    triggers: const [_people],
                    mentionStyle: look.style,
                    colorOf: look.color == null ? null : (_) => look.color!,
                    child: StyledTextField(controller: controller),
                  ),
                ),
              ),
            ),
          );
      await build((style: null, theme: null, color: null));
      await tester.pumpAndSettle();
      final before = wordsOf(tester, '@Ada').$2.color;
      final colors = <Color?>{};
      final film_ = await film(
        tester,
        () => build(change),
        onFrame: (_) => colors.add(wordsOf(tester, '@Ada').$2.color),
      );
      expectSmooth(film_, what);
      final changes = film_.changes.where((change) => change > 0);
      expect(changes.length, greaterThan(8));
      if (change.color == null) return;
      expect(colors.first, before);
      expect(colors.length, greaterThan(8));
    });
  }

  group('If a server knows them,', () {
    late List<Completer<List<RawMentionOption>>> answers;
    setUp(() => answers = []);

    RawMentionTrigger trigger() => RawMentionTrigger(
      '@',
      label: 'People',
      debounceDuration: null,
      search: (words) {
        answers.add(Completer());
        return answers.last.future;
      },
    );

    testWidgets('it only says that it is looking for them if it is slow', (
      tester,
    ) async {
      await show(tester, triggers: [trigger()]);
      // A quick answer.
      await tester.enterText(input, '@');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(StyledProgressRing).hitTestable(), findsNothing);
      answers.last.complete(_people.options);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(row, findsNWidgets(3));
      expect(find.text('Loading'), findsNothing);
      // The next ones take longer. Until then, the last ones stay.
      await tester.enterText(input, '@b');
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(row, findsNWidgets(3));
      answers.last.complete([_people.options.last]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(row, findsOne);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      // A slow answer.
      await tester.enterText(input, '@b @');
      await tester.pump();
      final looking = await film(tester, () async {}, frames: 50);
      expectSmooth(looking, 'Looking for them');
      expect(find.text('Loading'), findsOne);
      final change = await film(tester, () async {
        answers.last.complete(_people.options);
        await tester.pump();
      });
      expectSmooth(change, 'They come');
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      expect(find.text('Loading'), findsNothing);
    });

    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      testWidgets('it also says so after a choice, ${kind.name}', (
        tester,
      ) async {
        final controller = await show(tester, triggers: [trigger()]);
        await tester.enterText(input, '@');
        await tester.pump();
        answers.last.complete(_people.options);
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getCenter(row.first), kind: kind);
        // While the list closes, it is still built now and then.
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(row, findsNothing);
        expect(controller.text, '@Ada ');
        await tester.enterText(input, '@Ada @');
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(find.text('Loading'), findsOne);
        answers.last.complete(_people.options);
        await tester.pumpAndSettle();
        expect(row, findsNWidgets(3));
      });
    }

    testWidgets('somebody can try it again after an error', (tester) async {
      final controller = await show(tester, triggers: [trigger()]);
      await tester.enterText(input, '@');
      await tester.pump();
      answers.last.completeError(StateError('offline'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(OptionsError), findsOne);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(answers, hasLength(2));
      answers.last.complete(_people.options);
      await tester.pumpAndSettle();
      expect(row, findsNWidgets(3));
      await tester.tap(find.text('Ada'));
      await tester.pumpAndSettle();
      expect(controller.text, '@Ada ');
    });
  });

  testWidgets('An option can open another list, or do something', (
    tester,
  ) async {
    var count = 0;
    final controller = await show(
      tester,
      triggers: [
        RawMentionTrigger(
          '/',
          options: [
            const RawMentionOption.list(
              'Priority',
              options: [RawMentionOption('High'), RawMentionOption('Low')],
            ),
            RawMentionOption.action('Clear', onSelected: () => count++),
          ],
        ),
      ],
    );
    await tester.enterText(input, '/');
    await tester.pumpAndSettle();
    // There is a small arrow beside the one that opens a list.
    expect(
      [for (final option in tester.widgetList<OptionRow>(row)) option.trailing],
      [isA<StyledGlyph>(), isNull],
    );
    expectSmooth(
      await film(tester, () => tester.tap(find.text('Priority'))),
      'The next list',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Low'));
    await tester.pumpAndSettle();
    expect(controller.text, 'Low ');
    await tester.enterText(input, 'Low /');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(row, findsNothing);
  });

  testWidgets('All its parts have a style', (tester) async {
    await show(
      tester,
      style: const Style(width: 200, color: yellow),
      titleStyle: const Style(textStyle: TextStyle(color: red)),
      itemStyle: const Style(
        height: 50,
        textStyle: TextStyle(color: green),
        focused: Style(color: blue),
      ),
    );
    await tester.enterText(input, '@');
    await tester.pumpAndSettle();
    expect(tester.textStyleOf('People').color, red);
    expect(tester.textStyleOf('Bo').color, green);
    expect(tester.getSize(row.first).height, 50);
    expect(tester.lookIn(row.first).color, blue);
    final box = find.byWidgetPredicate(
      (widget) => widget is StyledContainer && widget.style.color == yellow,
    );
    expect(tester.getSize(box).width, 200);
  });

  testWidgets('A button can open the list, too', (tester) async {
    final controller = await show(tester, text: 'Ask');
    controller.startMention('@');
    await tester.pumpAndSettle();
    expect(controller.text, 'Ask @');
    expect(row, findsNWidgets(3));
  });

  testWidgets('A screen reader hears the options', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester);
    await tester.enterText(input, '@');
    await tester.pumpAndSettle();
    expect(
      tester.heard(RegExp('Ada')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
