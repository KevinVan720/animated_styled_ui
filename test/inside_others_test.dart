import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// Some components look at what is in them, to tell a screen reader about it.
/// Every other one can be in there.
void main() {
  final others = <String, Widget Function(Widget child)>{
    'StyledField': (child) => StyledField(labelText: 'Label', child: child),
    'StyledSwipeActions': (child) => StyledSwipeActions(
      endActions: [StyledSwipeAction(label: 'Delete', onPressed: () {})],
      child: child,
    ),
    'StyledReorderableList': (child) => StyledReorderableList(
      items: const ['one', 'two'],
      labelOf: (name) => name,
      onReorder: (_, _) {},
      itemBuilder: (context, name, grip) => name == 'one' ? child : grip,
    ),
  };

  // A field tells a screen reader that a list is one thing to fill in. As soon
  // as there is also a button, Flutter stumbles over that, with any list.
  bool isInField(String name) => !name.startsWith('followed list');

  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets('$name can be in other components', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final MapEntry(key: other, value: around) in others.entries) {
        if (other == 'StyledField' && !isInField(name)) continue;
        for (final width in [500.0, 300.0]) {
          await tester.pumpWidget(
            app(SizedBox(width: width, child: around(build()))),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: other);
        }
      }
      semantics.dispose();
    });
  }
}
