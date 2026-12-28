import 'package:animated_styled_ui/src/typing.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// These get their keys from ui_core. In version 3.13, that only looks at the
/// arrow, also if somebody presses it together with Alt.
const _fromUiCore = {
  'slider',
  'range slider',
  'rating',
  'calendar',
  'color picker',
  'dial picker',
  'ruler picker',
  'wheel picker',
  'app shell',
  'menu bar',
  'scroll area',
  'split view',
  'bar chart',
  'line chart',
  'area chart',
  'scatter chart',
  'pie chart',
  'donut chart',
  'heatmap',
  'sound bars',
};

/// The keys that go somewhere alone. Together with Alt or Control, a browser or
/// an app does something else with them, for example go back.
void main() {
  final commands = <String, (LogicalKeyboardKey, LogicalKeyboardKey)>{
    'Alt and the left arrow': (
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowLeft,
    ),
    'Alt and the up arrow': (
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowUp,
    ),
    'Control and Home': (
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.home,
    ),
    'Control and K': (LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyK),
  };

  // With Alt, the arrow keys open a list, and move a row.
  const others = {'select', 'empty select', 'reorderable list'};

  for (final MapEntry(key: name, value: build) in components.entries) {
    if (others.contains(name)) continue;
    testWidgets('Commands are for the app around $name', (tester) async {
      final heard = <String>{};
      await tester.pumpWidget(
        app(
          Focus(
            canRequestFocus: false,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent) heard.add(event.logicalKey.keyLabel);
              return KeyEventResult.ignored;
            },
            child: build(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final seen = <FocusNode>{};
      final lost = <String>[];
      while (true) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        final focused = FocusManager.instance.primaryFocus!;
        if (seen.length > 12 || focused is FocusScopeNode) break;
        if (!seen.add(focused)) break;
        if (isTyping) continue;
        for (final MapEntry(key: command, value: (first, key))
            in commands.entries) {
          heard.clear();
          await tester.sendKeyDownEvent(first);
          await tester.sendKeyEvent(key);
          await tester.sendKeyUpEvent(first);
          await tester.pumpAndSettle();
          if (!heard.contains(key.keyLabel)) {
            lost.add('$command at stop ${seen.length}');
          }
          focused.requestFocus();
          await tester.pumpAndSettle();
        }
      }
      expect(lost, isEmpty);
    }, skip: _fromUiCore.any(name.contains));
  }
}
