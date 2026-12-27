import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const phone = Size(390, 700), window = Size(1000, 700);

  final sheet = find.byWidgetPredicate(
    (widget) => widget is StyledContainer && widget.style.color == blue,
  );

  const actions = [
    StyledAlertAction(label: 'Share', value: 1),
    StyledAlertAction(label: 'Rename', value: 2),
    StyledAlertAction(label: 'Delete', value: 3, isDestructiveAction: true),
  ];

  /// A page with a button that opens a sheet.
  Widget page({
    String? title = 'Lake.jpg',
    String? message = 'What should happen?',
    List<StyledAlertAction<int>> actions = actions,
    String? cancelLabel,
    Style style = const Style(),
    Style? itemStyle,
    bool barrierDismissible = true,
    ValueChanged<int?>? onClosed,
    StyledThemeData? theme,
    double textScale = 1,
  }) => app(
    theme: theme,
    textScale: textScale,
    Builder(
      builder: (context) => StyledButton(
        onPressed: () async {
          final result = await showStyledActionSheet(
            context: context,
            title: title,
            message: message,
            actions: actions,
            cancelLabel: cancelLabel,
            style: const Style(
              color: blue,
              textStyle: TextStyle(color: paper),
            ).merge(style),
            itemStyle: itemStyle,
            barrierDismissible: barrierDismissible,
          );
          onClosed?.call(result);
        },
        child: const Text('Open'),
      ),
    ),
  );

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  /// The box around the text of an action.
  Finder item(String label) => find
      .ancestor(of: find.text(label), matching: find.byType(StyledContainer))
      .first;
  Style lookOf(WidgetTester tester, String label) =>
      tester.widget<StyledContainer>(item(label)).style;

  for (final (name, size) in [('a phone', phone), ('a computer', window)]) {
    testWidgets('gives back what somebody has chosen, on $name', (
      tester,
    ) async {
      tester.resize(size);
      final results = <int?>[];
      await tester.pumpWidget(page(onClosed: results.add));
      for (final (index, label) in ['Share', 'Rename', 'Delete'].indexed) {
        await open(tester);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(results.last, index + 1);
        expect(sheet, findsNothing);
      }
      for (final close in <Future<void> Function()>[
        () => tester.tap(find.text('Cancel')),
        () => tester.tapAt(const Offset(30, 30)),
        () => tester.pressKey(LogicalKeyboardKey.escape),
      ]) {
        results.clear();
        await open(tester);
        await close();
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(results, [null]);
      }
    });

    testWidgets('can insist on an answer, on $name', (tester) async {
      tester.resize(size);
      await tester.pumpWidget(page(barrierDismissible: false));
      await open(tester);
      await tester.tapAt(const Offset(30, 30));
      await tester.fling(find.text('Lake.jpg'), const Offset(0, 200), 1500);
      await tester.pumpAndSettle();
      expect(sheet, findsOne);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
    });

    testWidgets('does not delete anything by accident, on $name', (
      tester,
    ) async {
      tester.resize(size);
      final results = <int?>[];
      Widget view(List<StyledAlertAction<int>> actions) =>
          page(onClosed: results.add, actions: actions);
      Future<int?> openAndPress(LogicalKeyboardKey key) async {
        await tester.pressKey(LogicalKeyboardKey.enter);
        await tester.pressKey(key);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        return results.last;
      }

      await tester.pumpWidget(view(actions.reversed.toList()));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(await openAndPress(LogicalKeyboardKey.enter), 2);
      await tester.pumpWidget(view([actions.last]));
      expect(await openAndPress(LogicalKeyboardKey.enter), isNull);
    });
  }

  testWidgets('is at the bottom of a phone', (tester) async {
    tester.resize(phone);
    await tester.pumpWidget(page());
    await open(tester);
    var place = tester.getRect(sheet);
    expect((place.left, place.right), (8, phone.width - 8));
    expect(place.bottom, phone.height - 8);
    final cancel = tester.getRect(item('Cancel'));
    expect(cancel.bottom, place.bottom - 12);

    // The line at the bottom of a phone isn't in the way, and there isn't more
    // space inside because of it.
    await tester.pressKey(LogicalKeyboardKey.escape);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    await open(tester);
    place = tester.getRect(sheet);
    expect(place.bottom, phone.height - 34);
    expect(tester.getRect(item('Cancel')).bottom, place.bottom - 12);

    // A finger pulls it down.
    await tester.fling(find.text('Lake.jpg'), const Offset(0, 100), 1500);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('is in the middle of a window, and not too wide', (tester) async {
    tester.resize(window);
    await tester.pumpWidget(page());
    await open(tester);
    final place = tester.getRect(sheet);
    expect(place.width, 360);
    expect(place.center, const Offset(500, 350));
    // It still fits if the window gets small.
    tester.view.physicalSize = const Size(300, 400);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      const Rect.fromLTWH(
        0,
        0,
        300,
        400,
      ).expandToInclude(tester.getRect(sheet)),
      const Rect.fromLTWH(0, 0, 300, 400),
    );
  });

  testWidgets('can look different, but the last button stays quiet', (
    tester,
  ) async {
    tester.resize(phone);
    await tester.pumpWidget(
      page(
        cancelLabel: 'Not now',
        actions: const [
          StyledAlertAction(label: 'Share'),
          StyledAlertAction(
            label: 'Copy',
            style: Style(color: green, minHeight: 70),
          ),
        ],
        itemStyle: const Style(shape: StadiumBorder()),
        theme: const StyledThemeData(
          actionSheet: Style(padding: EdgeInsets.all(20)),
          actionSheetItem: Style(color: yellow, minHeight: 60),
        ),
      ),
    );
    await open(tester);
    expect(lookOf(tester, 'Share').color, yellow);
    expect(lookOf(tester, 'Copy').color, green);
    expect(tester.getSize(item('Share')).height, 60);
    expect(tester.getSize(item('Copy')).height, 70);
    expect(tester.getSize(item('Not now')).height, 60);
    expect(lookOf(tester, 'Not now').color!.a, 0);
    expect(tester.textStyleOf('Not now').color, paper);
    for (final label in ['Share', 'Copy', 'Not now']) {
      expect(lookOf(tester, label).shape, const StadiumBorder());
    }
    expect(
      tester.getTopLeft(item('Share')).dx - tester.getTopLeft(sheet).dx,
      20,
    );
  });

  testWidgets('has a red text for something destructive', (tester) async {
    for (final color in [null, paper, ink, const Color(0xFF808080), yellow]) {
      await tester.pumpWidget(
        page(itemStyle: color == null ? null : Style(color: color)),
      );
      await open(tester);
      final fill = Color.alphaBlend(lookOf(tester, 'Delete').color!, blue);
      final text = tester.textStyleOf('Delete').color!;
      expect(contrast(text, fill), greaterThanOrEqualTo(4.5), reason: '$color');
      expect(text, isNot(tester.textStyleOf('Share').color));
      await tester.pressKey(LogicalKeyboardKey.escape);
    }
  });

  testWidgets('always shows the last button, whatever there is above it', (
    tester,
  ) async {
    tester.resize(const Size(320, 480));
    for (final textScale in [1.0, 2.0]) {
      await tester.pumpWidget(
        page(
          textScale: textScale,
          actions: [
            for (var i = 1; i <= 20; i++)
              StyledAlertAction(label: 'Move to album $i', value: i),
          ],
        ),
      );
      await open(tester);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(sheet).top, greaterThanOrEqualTo(0));
      expect(find.text('Cancel').hitTestable(), findsOne);
      await tester.scrollUntilVisible(
        find.text('Move to album 20'),
        200,
        scrollable: find
            .ancestor(
              of: find.text('Move to album 1'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Cancel').hitTestable(), findsOne);
      await tester.tap(find.text('Move to album 20'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
    }
  });

  testWidgets('can be used with the keys, which stay in it', (tester) async {
    int? result;
    await tester.pumpWidget(page(onClosed: (value) => result = value));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    final button = find.widgetWithText(StyledButton, 'Open');
    String focused() => [
      for (final label in ['Share', 'Rename', 'Delete', 'Cancel'])
        if (lookOf(tester, label).outline != null) label,
    ].single;
    final seen = [focused()];
    for (var i = 0; i < 4; i++) {
      await tester.pressKey(LogicalKeyboardKey.tab);
      seen.add(focused());
    }
    expect(seen, ['Share', 'Rename', 'Delete', 'Cancel', 'Share']);
    // In a browser, an arrow key only scrolls.
    await tester.pressKey(
      kIsWeb ? LogicalKeyboardKey.tab : LogicalKeyboardKey.arrowDown,
    );
    expect(focused(), 'Rename');
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(result, 2);
    expect(tester.lookIn(button).outline, isNotNull);
  });

  for (final (name, size) in [('a phone', phone), ('a computer', window)]) {
    testWidgets('has a name and buttons for a screen reader, on $name', (
      tester,
    ) async {
      tester.resize(size);
      final semantics = tester.ensureSemantics();
      Future<Map<String, bool>> heard() async {
        await open(tester);
        final all = <String, bool>{};
        for (final node
            in find.semantics.byPredicate((node) => true).evaluate()) {
          final data = node.getSemanticsData();
          if (node.isMergedIntoParent || data.label.isEmpty) continue;
          if (data.flagsCollection.scopesRoute) {
            all['route: ${data.label}'] = false;
          } else {
            all[data.label] = data.hasAction(SemanticsAction.tap);
          }
        }
        await tester.pressKey(LogicalKeyboardKey.escape);
        return all;
      }

      await tester.pumpWidget(page());
      final all = await heard();
      expect(all.keys, contains('route: Lake.jpg'));
      expect({...all}..removeWhere((label, _) => label.startsWith('route')), {
        'Lake.jpg': false,
        'What should happen?': false,
        'Share': true,
        'Rename': true,
        'Delete': true,
        'Cancel': true,
        // This is what ui_core has around every dialog.
        if (size == window) 'Dismiss': true,
      });
      await tester.pumpWidget(page(title: null));
      expect((await heard()).keys, contains('route: What should happen?'));
      semantics.dispose();
    });
  }
}
