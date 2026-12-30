import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// What the tab key is for.
void main() {
  /// The name of what has the focus.
  String focused() {
    var name = '';
    FocusManager.instance.primaryFocus!.context!.visitAncestorElements((
      element,
    ) {
      name = switch (element.widget) {
        StyledTextField(:final labelText?) => labelText,
        StyledButton(child: Text(:final data?)) => data,
        StyledIconButton(:final semanticLabel) => semanticLabel,
        Semantics(:final properties) => properties.label ?? '',
        _ => '',
      };
      return name.isEmpty;
    });
    return name;
  }

  /// Where the tab key goes, this many times.
  Future<List<String>> way(
    WidgetTester tester,
    int count, {
    bool isBack = false,
  }) async {
    const shift = LogicalKeyboardKey.shiftLeft;
    final names = <String>[];
    for (var i = 0; i < count; i++) {
      // In a test, a text field forgets that this key is still down.
      if (isBack) await tester.sendKeyDownEvent(shift);
      await tester.pressKey(LogicalKeyboardKey.tab);
      if (isBack) await tester.sendKeyUpEvent(shift);
      names.add(focused());
    }
    return names;
  }

  /// In a browser, the key leaves the app at the end of a page. Then it comes
  /// back to the start.
  const outside = [if (kIsWeb) ''];

  Widget button(String name) =>
      StyledButton(onPressed: () {}, child: Text(name));

  Widget app(Widget home) => StyledApp(
    theme: const StyledThemeData(motion: .none),
    home: home,
  );

  testWidgets('It leaves space around what it goes to', (tester) async {
    await tester.pumpWidget(
      StyledApp(
        home: Align(
          child: SizedBox(
            height: 200,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                spacing: 20,
                children: [
                  for (var i = 0; i < 9; i++)
                    StyledButton(onPressed: () {}, child: Text('Button $i')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final list = tester.getRect(find.byType(SingleChildScrollView));
    Rect button(int index) =>
        tester.getRect(find.widgetWithText(StyledButton, 'Button $index'));
    for (var i = 0; i < 9; i++) {
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(list.bottom - button(i).bottom, greaterThanOrEqualTo(8));
    }
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    for (var i = 7; i >= 0; i--) {
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(button(i).top - list.top, greaterThanOrEqualTo(8));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  });

  final fields = Column(
    spacing: 16,
    children: [
      for (var i = 1; i <= 9; i++) StyledTextField(labelText: 'Field $i'),
      button('Save'),
    ],
  );
  final names = [for (var i = 1; i <= 9; i++) 'Field $i', 'Save'];

  for (final (kind, start, open) in <(String, List<String>, OpenPage)>[
    (
      'side sheet',
      ['Close'],
      (context) => showStyledSideSheet<void>(
        context: context,
        title: 'Edit',
        builder: (context) => fields,
      ),
    ),
    (
      'dialog',
      [],
      (context) => showStyledDialog<void>(
        context: context,
        title: 'Edit',
        builder: (context) => fields,
      ),
    ),
    (
      'bottom sheet',
      ['Dismiss'],
      (context) => showStyledBottomSheet<void>(
        context: context,
        dialogFrom: null,
        title: 'Edit',
        builder: (context) => fields,
      ),
    ),
    (
      'bottom sheet in the middle',
      <String>[],
      (context) => showStyledBottomSheet<void>(
        context: context,
        title: 'Edit',
        builder: (context) => fields,
      ),
    ),
    for (final isLarge in [false, true])
      (
        isLarge ? 'page with a large title' : 'page',
        ['Back', 'Help'],
        (context) => Navigator.push(
          context,
          StyledPageRoute<void>(
            builder: (context) => StyledScaffold(
              appBar: StyledAppBar(
                title: 'Edit',
                isLarge: isLarge,
                actions: [
                  StyledIconButton(
                    onPressed: () {},
                    icon: const StyledGlyph(RawGlyph.search),
                    semanticLabel: 'Help',
                  ),
                ],
              ),
              body: ListView(children: [fields]),
            ),
          ),
        ),
      ),
  ]) {
    testWidgets('It goes through a $kind from the title to the end', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(900, 420)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => StyledButton(
              onPressed: () => open(context),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final all = [...start, ...names, if (kind.startsWith('page')) ...outside];
      expect(await way(tester, all.length + 1), [...all, all.first]);
      expect(await way(tester, all.length, isBack: true), all.reversed);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }

  testWidgets('It goes through each part of a page that scrolls', (
    tester,
  ) async {
    Widget list(String name, {Axis axis = Axis.vertical}) => ListView(
      scrollDirection: axis,
      children: [
        for (var i = 1; i <= 4; i++)
          SizedBox.square(
            dimension: 120,
            child: Center(child: button('$name$i')),
          ),
      ],
    );
    await tester.pumpWidget(
      app(
        Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: Column(
              children: [
                button('Top'),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: list('Left')),
                      Expanded(
                        child: ListView(
                          children: [
                            SizedBox(
                              height: 120,
                              child: list('Row', axis: Axis.horizontal),
                            ),
                            button('Below'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                button('End'),
              ],
            ),
          ),
        ),
      ),
    );
    final all = [
      'Top',
      for (final name in ['Left', 'Row'])
        for (var i = 1; i <= 4; i++) '$name$i',
      'Below',
      'End',
      ...outside,
    ];
    expect(await way(tester, 2 * all.length), [...all, ...all]);
    expect(await way(tester, all.length - 1, isBack: true), [
      ...all.reversed.skip(1),
    ]);
  });

  testWidgets('A bar is before the list that goes below it', (tester) async {
    await tester.pumpWidget(
      app(
        Stack(
          children: [
            // This is how other scaffolds tell it to a page.
            MediaQuery(
              data: const MediaQueryData(padding: EdgeInsets.only(top: 56)),
              child: ListView(
                children: [
                  for (var i = 1; i <= 12; i++)
                    SizedBox(height: 80, child: button('$i')),
                ],
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: SizedBox(height: 56, child: button('Menu')),
            ),
          ],
        ),
      ),
    );
    final all = ['Menu', for (var i = 1; i <= 12; i++) '$i', ...outside];
    expect(await way(tester, all.length + 1), [...all, 'Menu']);
  });

  for (final (where, around) in <(String, Widget Function(Widget button))>[
    ('on a page', (button) => Center(child: button)),
    (
      'in a list',
      (button) => ListView(
        children: [
          button,
          for (var i = 0; i < 9; i++) const SizedBox(height: 90),
        ],
      ),
    ),
    (
      'in a list in another one',
      (button) => ListView(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [button, const SizedBox(width: 2000)]),
          ),
          for (var i = 0; i < 9; i++) const SizedBox(height: 90),
        ],
      ),
    ),
  ]) {
    testWidgets('The arrow keys go through a long menu $where', (tester) async {
      tester.resize(const Size(400, 300));
      await tester.pumpWidget(
        app(
          around(
            StyledMenuButton(
              items: [
                for (var i = 1; i <= 12; i++)
                  StyledMenuItem(label: 'Item $i', onPressed: () {}),
              ],
              child: const Text('More'),
            ),
          ),
        ),
      );
      final button = tester.getRect(find.byType(StyledMenuButton));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      Rect item(int index) => tester.getRect(find.text('Item $index'));
      final window = Offset.zero & const Size(400, 300);
      for (final (key, items) in [
        (LogicalKeyboardKey.arrowDown, [for (var i = 2; i <= 12; i++) i]),
        (LogicalKeyboardKey.arrowUp, [for (var i = 11; i >= 1; i--) i]),
      ]) {
        for (final index in items) {
          await tester.pressKey(key);
          expect(tester.takeException(), isNull);
          expect(window.expandToInclude(item(index)), window);
          expect(
            FocusManager.instance.primaryFocus!.rect.contains(
              item(index).center,
            ),
            isTrue,
          );
        }
      }
      // The page behind it stays where it is.
      expect(tester.getRect(find.byType(StyledMenuButton)), button);
      await tester.pressKey(LogicalKeyboardKey.escape);
      final last = FocusManager.instance.primaryFocus!.rect;
      expect(last.contains(tester.getCenter(find.text('More'))), isTrue);
    });
  }

  testWidgets('An app can have an order of its own', (tester) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: ink,
        pageRouteBuilder: <T>(settings, builder) =>
            StyledPageRoute<T>(settings: settings, builder: builder),
        builder: (context, child) => FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: StyledHost(child: child!),
        ),
        home: Column(
          children: [
            for (final name in ['2', '3', '1'])
              FocusTraversalOrder(
                order: NumericFocusOrder(double.parse(name)),
                child: button(name),
              ),
          ],
        ),
      ),
    );
    final all = ['1', '2', '3', ...outside];
    expect(await way(tester, all.length + 1), [...all, '1']);
  });
}

typedef OpenPage = void Function(BuildContext context);
