import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  final card = find.byType(StyledCard), more = find.byType(StyledButton);

  Widget trip({
    required List<String> log,
    bool? selected,
    Style? style,
    FocusNode? focusNode,
    bool autofocus = false,
  }) => StyledCard(
    onPressed: () => log.add('card'),
    selected: selected,
    style: style,
    focusNode: focusNode,
    autofocus: autofocus,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        const Text('Our trip'),
        StyledButton.secondary(
          onPressed: () => log.add('more'),
          child: const Text('More'),
        ),
      ],
    ),
  );

  testWidgets('A card is as large as its content', (tester) async {
    const content = ValueKey('content');
    await tester.pumpWidget(
      app(
        const StyledCard(child: SizedBox(key: content, width: 90, height: 50)),
      ),
    );
    expect(tester.getSize(card), const Size(90 + 32, 50 + 32));
    expect(tester.getCenter(card), tester.getCenter(find.byKey(content)));
  });

  testWidgets('A picture can reach the edges of a card', (tester) async {
    Future<List<Color>> colors(Style style) async {
      const picture = SizedBox(width: 120, height: 80);
      await tester.pumpWidget(
        filmed(
          app(
            StyledCard(
              style: const Style(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
                side: BorderSide(color: red, width: 4),
              ).merge(style),
              child: const ColoredBox(color: blue, child: picture),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final place = tester.getRect(card);
      expect(place.size, const Size(120, 80));
      return [
        for (final spot in [
          place.topLeft + const Offset(1, 1),
          place.centerLeft + const Offset(2, 0),
          place.center,
        ])
          await colorAt(tester, spot),
      ];
    }

    // It is cut off at the corners, and the border is in front of it.
    expect(await colors(const Style()), [paper, red, blue]);
    expect(await colors(const Style(clipBehavior: Clip.none)), [
      blue,
      red,
      blue,
    ]);
  });

  testWidgets('All of a card can be tapped, but not its margin', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      app(
        trip(
          log: log,
          style: const Style(margin: EdgeInsets.all(20)),
        ),
      ),
    );
    final place = tester.getRect(card);
    await tester.tap(find.text('Our trip'));
    // In a corner of the padding.
    await tester.tapAt(place.topLeft + const Offset(24, 24));
    await tester.pumpAndSettle();
    expect(log, ['card', 'card']);
    await tester.tapAt(place.topLeft + const Offset(10, 40));
    await tester.pumpAndSettle();
    expect(log, hasLength(2));
  });

  testWidgets('A button in a card has nothing to do with the card', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      app(
        trip(
          log: log,
          style: const Style(pressed: Style(color: yellow)),
        ),
      ),
    );
    Color? color() => tester.lookIn(card).color;
    final usual = color();
    Future<void> press(Finder finder, Color? expected) async {
      final finger = await tester.startGesture(tester.getCenter(finder));
      await tester.pump(const Duration(milliseconds: 300));
      expect(color(), expected);
      await finger.up();
      await tester.pumpAndSettle();
      expect(color(), usual);
    }

    await press(more, usual);
    expect(log, ['more']);
    await press(find.text('Our trip'), yellow);
    expect(log, ['more', 'card']);
    // Also after the other one.
    await press(more, usual);
    expect(log, ['more', 'card', 'more']);
  });

  testWidgets('A slider in a card moves without a tap on the card', (
    tester,
  ) async {
    final log = <Object>[];
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 300,
          child: Keeper(
            0.5,
            builder: (value, onChanged) => StyledCard(
              onPressed: () => log.add('card'),
              child: StyledSlider(
                value: value,
                onChanged: onChanged,
                semanticLabel: 'Volume',
              ),
            ),
          ),
        ),
      ),
    );
    final slider = find.byType(StyledSlider);
    await tester.tapAt(tester.getCenter(slider) + const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), greaterThan(0.6));
    await tester.drag(slider, const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), lessThan(0.6));
    expect(log, isEmpty);
  });

  testWidgets('It works with the keyboard', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(app(trip(log: log)));
    expect(tester.lookIn(card).outline, isNull);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(card).outline, isNotNull);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(log, ['card', 'card']);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(card).outline, isNull);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(log, ['card', 'card', 'more', 'more']);
  });

  testWidgets('It can get the focus', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(trip(log: [], focusNode: node, autofocus: true)),
    );
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
  });

  testWidgets('A screen reader finds the card and the button', (tester) async {
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(app(trip(log: log)));
    expect(
      tester.heard('Our trip'),
      isSemantics(
        label: 'Our trip',
        isButton: true,
        hasTapAction: true,
        hasSelectedState: false,
      ),
    );
    expect(
      tester.heard('More'),
      isSemantics(label: 'More', isButton: true, hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Our trip'));
    tester.semantics.tap(find.semantics.byLabel('More'));
    await tester.pumpAndSettle();
    expect(log, ['card', 'more']);
    semantics.dispose();
  });

  testWidgets('A card can be chosen, also without a tap', (tester) async {
    final semantics = tester.ensureSemantics();
    Widget plan({required bool? isChosen, VoidCallback? onPressed}) => app(
      StyledCard(
        selected: isChosen,
        onPressed: onPressed,
        child: const Text('Every month'),
      ),
    );
    BorderSide? border() => tester.lookIn(card).side;

    await tester.pumpWidget(plan(isChosen: null));
    final usual = border();
    expect(tester.heard('Every month'), isSemantics(hasSelectedState: false));
    for (final onPressed in [null, () {}]) {
      await tester.pumpWidget(plan(isChosen: false, onPressed: onPressed));
      expect(border(), usual);
      expect(
        tester.heard('Every month'),
        isSemantics(hasSelectedState: true, isSelected: false),
      );
      await tester.pumpWidget(plan(isChosen: true, onPressed: onPressed));
      expect(border(), isNot(usual));
      expect(
        tester.heard('Every month'),
        isSemantics(
          label: 'Every month',
          hasSelectedState: true,
          isSelected: true,
          isButton: onPressed != null,
        ),
      );
    }
    semantics.dispose();
  });

  testWidgets('It keeps its content while it becomes a button', (tester) async {
    Widget page({required bool isButton, bool? isChosen}) => app(
      StyledCard(
        onPressed: isButton ? () {} : null,
        selected: isChosen,
        child: const SizedBox(
          width: 200,
          child: StyledTextField(hintText: 'Name'),
        ),
      ),
    );
    await tester.pumpWidget(page(isButton: false));
    await tester.enterText(find.byType(EditableText), 'Ana');
    final field = tester.state<EditableTextState>(find.byType(EditableText));
    for (final (isButton, isChosen) in [
      (true, null),
      (false, true),
      (true, true),
      (false, null),
    ]) {
      await tester.pumpWidget(page(isButton: isButton, isChosen: isChosen));
      expect(tester.state(find.byType(EditableText)), field);
      expect(find.text('Ana'), findsOne);
      // Somebody can go on with what they are writing.
      expect(field.widget.focusNode.hasFocus, isTrue);
    }
  });

  testWidgets('A small card is large enough for a finger', (tester) async {
    for (final (targets, size) in const [
      (RawTapTargets(), 40.0),
      (RawTapTargets.material, 48.0),
    ]) {
      var taps = 0;
      await tester.pumpWidget(
        app(
          RawTapTargetScope(
            targets: targets,
            child: StyledCard(
              onPressed: () => taps++,
              style: const Style(padding: EdgeInsets.zero),
              child: const SizedBox(width: 12, height: 12),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(card), Size.square(size));
      await tester.tapAt(tester.getRect(card).topLeft + const Offset(2, 2));
      expect(taps, 1);
    }
  });

  testWidgets('What is in a card fits its color', (tester) async {
    for (final color in [blue, yellow, ink]) {
      await tester.pumpWidget(
        app(
          trip(
            log: [],
            style: Style(color: color),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final box = Color.alphaBlend(tester.lookIn(more).color!, color);
      expect(box, isNot(color));
      final text = tester.textStyleOf('More').color!;
      expect(contrast(Color.alphaBlend(text, box), box), greaterThan(4.5));
      expect(
        contrast(tester.textStyleOf('Our trip').color!, color),
        greaterThan(4.5),
      );
    }
  });

  testWidgets('It can stop being a button while a finger is on it', (
    tester,
  ) async {
    final log = <String>[];
    Widget page({required bool isButton}) => app(
      StyledCard(
        onPressed: isButton ? () => log.add('card') : null,
        child: const Text('Our trip'),
      ),
    );
    await tester.pumpWidget(page(isButton: true));
    final size = tester.getSize(card);
    final finger = await tester.startGesture(tester.getCenter(card));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(page(isButton: false));
    await tester.pump(const Duration(milliseconds: 100));
    await finger.up();
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    expect(tester.getSize(card), size);
  });
}
