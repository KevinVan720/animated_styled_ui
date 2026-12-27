import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  Widget photo(
    List<String> log, {
    TextDirection direction = TextDirection.ltr,
    List<StyledMenuItem>? items,
    Style? style,
    Style? menuStyle,
    Style? itemStyle,
    String? semanticLabel,
    String? regionLabel,
    bool mergeSemantics = false,
    Widget child = const Text('Lake'),
  }) => app(
    direction: direction,
    Column(
      children: [
        StyledButton(
          onPressed: () => log.add('before'),
          child: const Text('a'),
        ),
        StyledContextMenu(
          items:
              items ??
              [
                StyledMenuItem(
                  label: 'Rename',
                  onPressed: () => log.add('rename'),
                ),
                const StyledMenuItem(label: 'Move', onPressed: null),
                StyledMenuItem(
                  label: 'Pinned',
                  onPressed: () => log.add('pin'),
                  selected: true,
                ),
                StyledMenuItem(
                  label: 'Delete',
                  onPressed: () => log.add('delete'),
                  startsGroup: true,
                  isDestructiveAction: true,
                ),
              ],
          style: style,
          menuStyle: menuStyle,
          itemStyle: itemStyle,
          semanticLabel: semanticLabel,
          regionLabel: regionLabel,
          mergeSemantics: mergeSemantics,
          child: SizedBox(width: 200, height: 100, child: Center(child: child)),
        ),
      ],
    ),
  );

  final area = find.byType(StyledContextMenu);

  Future<void> rightClick(WidgetTester tester, Offset place) async {
    await tester.tapAt(
      place,
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
  }

  BorderSide? ring(WidgetTester tester) => tester.lookIn(area).outline;

  testWidgets('A right click opens it there, and it does something', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(photo(log));
    final place = tester.getTopLeft(area) + const Offset(30, 20);
    await rightClick(tester, place);
    final menu = tester.getRect(find.byType(Surface));
    expect((menu.topLeft - place).distance, lessThan(6));
    await tester.tap(find.text('Move'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(log, ['rename']);
    expect(find.byType(Surface), findsNothing);
  });

  testWidgets('It opens to the other side, right to left', (tester) async {
    await tester.pumpWidget(photo([], direction: TextDirection.rtl));
    final place = tester.getTopRight(area) + const Offset(-30, 20);
    await rightClick(tester, place);
    final menu = tester.getRect(find.byType(Surface));
    expect((menu.topRight - place).distance, lessThan(6));
  });

  testWidgets('A long press opens it, and a tap goes to what is in it', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      photo(
        log,
        child: StyledButton(
          onPressed: () => log.add('open'),
          child: const Text('Lake'),
        ),
      ),
    );
    await tester.tap(find.text('Lake'));
    await tester.pumpAndSettle();
    expect(log, ['open']);
    expect(find.byType(Surface), findsNothing);
    await tester.longPress(find.text('Lake'));
    await tester.pumpAndSettle();
    expect(log, ['open']);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(log, ['open', 'delete']);
  });

  testWidgets('A tap beside it or the escape key closes it', (tester) async {
    await tester.pumpWidget(photo([]));
    for (final close in [
      () => tester.tapAt(const Offset(5, 5)),
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    ]) {
      await tester.longPress(find.text('Lake'));
      await tester.pumpAndSettle();
      expect(find.byType(Surface), findsOne);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(Surface), findsNothing);
    }
  });

  for (final (name, press) in [
    (
      'the menu key',
      (WidgetTester tester) =>
          tester.sendKeyEvent(LogicalKeyboardKey.contextMenu),
    ),
    (
      'Shift and F10',
      (WidgetTester tester) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.f10);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      },
    ),
    (
      'the enter key',
      (WidgetTester tester) => tester.sendKeyEvent(LogicalKeyboardKey.enter),
    ),
    (
      'the enter key beside the numbers',
      (WidgetTester tester) =>
          tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter),
    ),
  ]) {
    testWidgets('The keyboard opens it with $name', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(photo(log));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(ring(tester), isNull);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(ring(tester), isNotNull);
      await press(tester);
      await tester.pumpAndSettle();
      expect(ring(tester), isNull);
      // The first item has the focus, and the second one is disabled.
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['pin']);
      expect(find.byType(Surface), findsNothing);
      expect(ring(tester), isNotNull);

      // A letter goes to the item that starts with it.
      await press(tester);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD, character: 'd');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['pin', 'delete']);
    });
  }

  testWidgets('The keyboard opens it below, where people start to read', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(photo([], direction: direction));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      final photo_ = tester.getRect(area);
      final menu = tester.getRect(find.byType(Surface));
      final (from, to) = switch (direction) {
        TextDirection.ltr => (photo_.bottomLeft, menu.topLeft),
        TextDirection.rtl => (photo_.bottomRight, menu.topRight),
      };
      expect((from - to).distance, lessThan(9), reason: '$direction');
    }
  });

  testWidgets('The keyboard only stops at a button in it, if there is one', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      photo(
        log,
        child: StyledButton(
          onPressed: () => log.add('open'),
          child: const Text('Lake'),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(ring(tester), isNull);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['open']);
    await tester.pressKey(LogicalKeyboardKey.contextMenu);
    expect(find.byType(Surface), findsOne);
    await tester.pressKey(LogicalKeyboardKey.escape);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['open', 'open']);
    // The next one is the first button again.
    await tester.pressTabAtTheEnd();
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log.last, 'before');
  });

  testWidgets('The enter key still belongs to a text field in it', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      photo(
        log,
        child: StyledTextField(labelText: 'Name', onSubmitted: log.add),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'Lake');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['Lake']);
    expect(find.byType(Surface), findsNothing);
  });

  testWidgets('A mouse does not show where the focus is', (tester) async {
    await tester.pumpWidget(photo([]));
    await rightClick(tester, tester.getCenter(area));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(ring(tester), isNull);
  });

  testWidgets('It has a style of its own', (tester) async {
    await tester.pumpWidget(
      photo(
        [],
        style: const Style(
          margin: EdgeInsets.all(30),
          color: yellow,
          selected: Style(color: green),
          focused: Style(outline: BorderSide(color: red)),
        ),
        menuStyle: const Style(color: blue),
        itemStyle: const Style(minHeight: 60),
      ),
    );
    expect(tester.lookIn(area).color, yellow);
    // Nobody can click on the margin.
    await rightClick(tester, tester.getTopLeft(area) + const Offset(15, 15));
    expect(find.byType(Surface), findsNothing);

    await rightClick(tester, tester.getCenter(area));
    expect(tester.lookIn(area).color, green);
    expect(tester.widget<Surface>(find.byType(Surface)).look.color, blue);
    final row = find.ancestor(
      of: find.text('Rename'),
      matching: find.byType(Part),
    );
    expect(tester.getSize(row.first).height, 60);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(tester.lookIn(area).color, yellow);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(ring(tester)!.color, red);
  });

  testWidgets('Something that nobody can undo has another color', (
    tester,
  ) async {
    await tester.pumpWidget(photo([]));
    await rightClick(tester, tester.getCenter(area));
    final color = tester.textStyleOf('Delete').color!;
    expect(color, isNot(tester.textStyleOf('Rename').color));
    expect(color.r, greaterThan(color.g * 2));
  });

  testWidgets('It can change while it is open', (tester) async {
    StyledMenuItem item(String label) =>
        StyledMenuItem(label: label, onPressed: () {});
    await tester.pumpWidget(photo([], items: [item('One')]));
    await rightClick(tester, tester.getCenter(area));
    await tester.pumpWidget(photo([], items: [item('One'), item('Two')]));
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsOne);
    await tester.pumpWidget(photo([], items: []));
    await tester.pumpAndSettle();
    expect(find.byType(Surface), findsNothing);

    // Without items, there is nothing to open, and nothing to go to.
    await rightClick(tester, tester.getCenter(area));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.contextMenu);
    expect(find.byType(Surface), findsNothing);
    expect(ring(tester), isNull);

    await tester.pumpWidget(photo([], items: [item('One')]));
    await rightClick(tester, tester.getCenter(area));
    expect(find.byType(Surface), findsOne);
    await tester.pumpWidget(app(const Text('gone')));
    await tester.pumpAndSettle();
    expect(find.byType(Surface), findsNothing);
  });

  testWidgets('A screen reader finds the menu, and what is in it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    await tester.pumpWidget(
      photo(log, semanticLabel: 'Photo', regionLabel: 'Photo'),
    );
    expect(
      tester.heard(RegExp('^Photo')),
      isSemantics(label: 'Photo\nLake', hasLongPressAction: true),
    );
    tester.semantics.customAction(
      find.semantics.byLabel(RegExp('^Photo')),
      const CustomSemanticsAction(label: 'Show menu'),
    );
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Photo'), findsOne);
    expect(
      tester.heard('Rename'),
      isSemantics(isButton: true, isEnabled: true),
    );
    expect(tester.heard('Move'), isSemantics(isEnabled: false));
    expect(
      tester.heard('Pinned'),
      isSemantics(hasCheckedState: true, isChecked: true),
    );
    // The page behind it is out of reach.
    expect(find.semantics.byLabel('a'), findsNothing);
    tester.semantics.tap(find.semantics.byLabel('Rename'));
    await tester.pumpAndSettle();
    expect(log, ['rename']);
    semantics.dispose();
  });

  testWidgets(
    'TalkBack goes to the buttons of a row right away',
    (tester) async {
      final semantics = tester.ensureSemantics();
      Widget row({String? regionLabel}) => photo(
        const [],
        semanticLabel: 'Actions',
        regionLabel: regionLabel,
        child: StyledListTile(
          title: const Text('Lake'),
          trailing: StyledIconButton(
            icon: const StyledGlyph(RawGlyph.more),
            semanticLabel: 'More',
            onPressed: () {},
          ),
          onPressed: () {},
        ),
      );
      await tester.pumpWidget(row());
      SemanticsNode place() =>
          find.semantics.byAction(SemanticsAction.longPress).evaluate().single;
      // It doesn't stop at something without a name if there are buttons in it.
      // An iPhone does.
      final isNamed = defaultTargetPlatform != TargetPlatform.android;
      expect(place().label, isNamed ? 'Actions' : isEmpty);
      await tester.pumpWidget(row(regionLabel: 'Picture'));
      expect(place().label, 'Picture');
      semantics.dispose();
    },
    variant: TargetPlatformVariant.all(),
    skip: kIsWeb,
  );

  testWidgets('A field that a command shows has the focus at once', (
    tester,
  ) async {
    final other = FocusNode();
    addTearDown(other.dispose);
    for (final hasOther in [false, true]) {
      await tester.pumpWidget(
        app(
          Keeper<bool>(
            key: ValueKey(hasOther),
            false,
            builder: (isRenaming, onChanged) => Column(
              children: [
                StyledButton(
                  focusNode: other,
                  onPressed: () {},
                  child: const Text('Save'),
                ),
                StyledContextMenu(
                  items: [
                    StyledMenuItem(
                      label: 'Rename',
                      onPressed: () => onChanged(true),
                    ),
                  ],
                  child: const SizedBox(width: 200, height: 100),
                ),
                if (isRenaming)
                  const StyledTextField(semanticLabel: 'Name', autofocus: true),
              ],
            ),
          ),
        ),
      );
      if (hasOther) other.requestFocus();
      await rightClick(tester, tester.getCenter(area));
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      // If something else has had the focus, it still does, as everywhere in
      // Flutter.
      expect(field.widget.focusNode.hasFocus, !hasOther);
      expect(other.hasFocus, hasOther);
    }
  });

  testWidgets('It can belong to the button in it', (tester) async {
    final semantics = tester.ensureSemantics();
    Widget lake({required bool isOne}) => photo(
      [],
      mergeSemantics: isOne,
      child: StyledButton(onPressed: () {}, child: const Text('Lake')),
    );
    await tester.pumpWidget(lake(isOne: true));
    expect(
      tester.heard('Lake'),
      isSemantics(isButton: true, hasTapAction: true, hasLongPressAction: true),
    );
    await tester.pumpWidget(lake(isOne: false));
    expect(
      tester.heard('Lake'),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasLongPressAction: false,
      ),
    );
    semantics.dispose();
  });

  testWidgets('A screen reader on a computer goes along with the keyboard', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(photo([]));
    expect(tester.heard('Lake'), isSemantics(isFocusable: false));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(
      tester.heard('Lake'),
      isSemantics(isFocusable: true, isFocused: true),
    );
    semantics.dispose();
  });
}
