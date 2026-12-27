import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// The menu that opens beside a text in a field.
void main() {
  // On a Mac, there is no "Select all" in it.
  const computers = TargetPlatformVariant({
    TargetPlatform.windows,
    TargetPlatform.linux,
  });
  const mac = TargetPlatformVariant({TargetPlatform.macOS});
  const phone = TargetPlatformVariant({TargetPlatform.android});
  final field = find.byType(EditableText);

  /// What is in the clipboard. The tests have none of their own.
  String? clipboard;
  setUp(() {
    clipboard = 'Grace';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          switch (call.method) {
            case 'Clipboard.setData':
              clipboard = (call.arguments as Map)['text'] as String?;
            case 'Clipboard.getData':
              return {'text': clipboard};
            case 'Clipboard.hasStrings':
              return {'value': clipboard != null};
          }
          return null;
        });
  });

  // In a browser, there is only this menu if an app doesn't want the other one.
  if (kIsWeb) {
    setUpAll(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.contextMenu, (_) async {
            return null;
          });
      await BrowserContextMenu.disableContextMenu();
    });
  }

  Future<void> show(
    WidgetTester tester, {
    StyledThemeData? theme,
    double width = 800,
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.resize(Size(width, 600));
    await tester.pumpWidget(
      app(
        const StyledTextField(initialValue: 'Ada'),
        theme: theme,
        textScale: textScale,
        direction: direction,
      ),
    );
  }

  /// The middle of the first letter in the field.
  Offset letterIn(WidgetTester tester) {
    final text = tester.state<EditableTextState>(field).renderEditable;
    const first = TextSelection(baseOffset: 0, extentOffset: 1);
    final letter = text.getBoxesForSelection(first).single.toRect();
    return text.localToGlobal(letter.center);
  }

  Future<void> rightClick(WidgetTester tester) async {
    await tester.tapAt(letterIn(tester), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
  }

  Future<void> longPress(WidgetTester tester) async {
    await tester.longPressAt(letterIn(tester));
    await tester.pumpAndSettle();
  }

  testWidgets('A mouse opens it, and its items work', (tester) async {
    await show(tester);
    await rightClick(tester);
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await rightClick(tester);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(clipboard, 'Ada');
    expect(find.text('Copy'), findsNothing);
    // The field still has the focus.
    final state = tester.state<EditableTextState>(field);
    expect(state.widget.focusNode.hasFocus, isTrue);
  }, variant: computers);

  testWidgets('Its items are below each other for a mouse', (tester) async {
    await show(tester);
    await rightClick(tester);
    final paste = tester.getRect(find.text('Paste'));
    final all = tester.getRect(find.text('Select all'));
    expect(all.top, greaterThan(paste.bottom));
    expect(all.left, paste.left);
  }, variant: computers);

  testWidgets('A finger gets them beside each other', (tester) async {
    await show(tester);
    await longPress(tester);
    final cut = tester.getRect(find.text('Cut'));
    final copy = tester.getRect(find.text('Copy'));
    expect(copy.left, greaterThan(cut.right));
    expect(copy.top, cut.top);
    expect(copy.bottom, lessThan(tester.getRect(field).top));
    expect(find.bySemanticsLabel('Next page'), findsNothing);
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(find.text('Grace'), findsOne);
    expect(find.text('Copy'), findsNothing);
  }, variant: phone);

  testWidgets('What a narrow screen has no space for is on the next page', (
    tester,
  ) async {
    final next = find.bySemanticsLabel('Next page');
    await show(tester, width: 280, textScale: 2);
    await longPress(tester);
    expect(tester.takeException(), isNull);
    final cut = find.text('Cut').hitTestable();
    final paste = find.text('Paste').hitTestable();
    expect(cut, findsOne);
    expect(paste, findsNothing);
    while (paste.evaluate().isEmpty) {
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(cut, findsNothing);
    await tester.tap(find.bySemanticsLabel('Previous page'));
    await tester.pumpAndSettle();
    expect(paste, findsNothing);
    expect(tester.takeException(), isNull);
  }, variant: phone);

  testWidgets('It goes the other way from right to left', (tester) async {
    await show(tester, direction: TextDirection.rtl);
    await longPress(tester);
    expect(
      tester.getCenter(find.text('Copy')).dx,
      lessThan(tester.getCenter(find.text('Cut')).dx),
    );
  }, variant: phone);

  testWidgets('It looks like the other menus of the page', (tester) async {
    StyledThemeData theme(Color menu, Color item) => StyledThemeData(
      menu: Style(color: menu),
      menuItem: Style(color: item, textStyle: const TextStyle(fontSize: 19)),
    );
    // Its page has the theme, and not the whole app.
    Widget page(StyledThemeData data) => app(
      StyledTheme(
        data: data,
        child: const StyledTextField(initialValue: 'Ada'),
      ),
    );
    Iterable<Color?> colors() => tester
        .widgetList<StyledContainer>(
          find.ancestor(
            of: find.text('Paste'),
            matching: find.byType(StyledContainer),
          ),
        )
        .map((box) => box.style.color);

    await tester.pumpWidget(page(theme(yellow, red)));
    await rightClick(tester);
    expect(colors(), containsAll([yellow, red]));
    expect(tester.textStyleOf('Paste').fontSize, 19);
    expect(contrast(tester.textStyleOf('Paste').color!, red), greaterThan(4.5));

    // It turns into a new look while it is open.
    await tester.pumpWidget(page(theme(blue, green)));
    await tester.pumpAndSettle();
    expect(colors(), containsAll([blue, green]));
  }, variant: mac);

  testWidgets(
    'A menu of the system wins on an iPhone',
    (tester) async {
      tester.platformDispatcher.supportsShowingSystemContextMenu = true;
      addTearDown(
        tester.platformDispatcher.resetSupportsShowingSystemContextMenu,
      );
      await show(tester);
      await longPress(tester);
      expect(find.byType(SystemContextMenu), findsOne);
      expect(find.text('Copy'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    skip: kIsWeb,
  );
}
