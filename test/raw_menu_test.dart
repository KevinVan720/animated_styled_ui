// The menus that ui_core opens by itself, while they close.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final menu = find.byType(Surface);

  final kinds = <String, Widget Function(List<StyledMenuItem> items)>{
    'context menu': (items) => StyledContextMenu(
      items: items,
      child: const SizedBox(width: 200, height: 100, child: Text('Open')),
    ),
    'menu bar': (items) => StyledMenuBar(
      menus: [StyledMenu(label: 'Open', items: items)],
    ),
  };

  for (final MapEntry(key: name, value: build) in kinds.entries) {
    late List<String> labels;
    late StateSetter setState;

    /// Choosing "Unpin" takes that out of the menu.
    Future<void> show(WidgetTester tester, List<String> first) async {
      labels = first;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, set) {
              setState = set;
              return build([
                for (final label in labels)
                  StyledMenuItem(
                    label: label,
                    onPressed: () => set(
                      () => labels = [
                        for (final it in labels)
                          if (it != 'Unpin') it,
                      ],
                    ),
                  ),
              ]);
            },
          ),
        ),
      );
    }

    Future<void> open(WidgetTester tester) => name == 'menu bar'
        ? tester.tap(find.text('Open'))
        : tester.longPress(find.text('Open'));

    testWidgets('An item can take itself out of a $name', (tester) async {
      await show(tester, ['Copy', 'Unpin']);
      await open(tester);
      await tester.pumpAndSettle();
      final size = tester.getSize(menu);
      await tester.tap(find.text('Unpin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      // It is still there while the menu goes away.
      expect(labels, ['Copy']);
      expect(find.text('Unpin'), findsOne);
      expect(tester.getSize(menu), size);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);

      await open(tester);
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsOne);
      expect(find.text('Unpin'), findsNothing);
    });

    testWidgets('The only item can take itself out of a $name', (tester) async {
      await show(tester, ['Unpin']);
      await open(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unpin'));
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      // There is nothing left to open.
      await open(tester);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
    });

    testWidgets('A $name can lose an item while it closes', (tester) async {
      await show(tester, ['Copy', 'Cut', 'Paste']);
      await open(tester);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      setState(() => labels = ['Copy']);
      await tester.pump();
      expect(find.text('Paste'), findsOne);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      await open(tester);
      await tester.pumpAndSettle();
      expect(find.text('Paste'), findsNothing);
    });

    testWidgets('A $name that opens again has the new items', (tester) async {
      await show(tester, ['Copy', 'Unpin']);
      await open(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unpin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      await open(tester);
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsOne);
      expect(find.text('Unpin'), findsNothing);
    });
  }
}
