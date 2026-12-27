import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/told.dart';

/// A screen reader finds what has moved where it is now. But a browser takes the
/// focus away from something that gets another place in its page. So the order
/// stays as it is there if one of them has it.
void main() {
  ToldBinding();

  final focus = FocusNode();
  tearDownAll(focus.dispose);

  /// Something in the row of Ben that can have the focus.
  Widget button(String name) => name == 'Ben'
      ? StyledButton(
          focusNode: focus,
          onPressed: () {},
          child: const Text('Call'),
        )
      : const SizedBox();

  const before = ['Cleo', 'Ben', 'Ada', 'Dan'];
  const after = ['Ada', 'Ben', 'Cleo', 'Dan'];
  final components = <String, Widget Function(bool isSorted)>{
    'a table': (isSorted) => StyledDataTable<String>(
      rows: before,
      sort: isSorted ? const StyledDataSort(0) : null,
      columns: [
        StyledDataColumn(
          label: 'Name',
          textOf: (name) => name,
          sortKey: (name) => name,
        ),
        StyledDataColumn(
          label: 'Phone',
          textOf: (_) => '',
          cellBuilder: (context, name) => button(name),
        ),
      ],
    ),
    'a list': (isSorted) => StyledReorderableList<String>(
      items: isSorted ? after : before,
      labelOf: (name) => name,
      onReorder: (from, to) {},
      itemBuilder: (context, name, grip) =>
          Row(children: [Text(name), button(name)]),
    ),
  };

  for (final MapEntry(key: name, value: build) in components.entries) {
    for (final isFocused in [false, true]) {
      testWidgets(
        'The rows of $name are read in their new order'
        '${isFocused ? ', and one of them keeps the focus' : ''}',
        semanticsEnabled: false,
        (tester) async {
          told.clear();
          final semantics = tester.ensureSemantics();
          Future<void> show({required bool isSorted}) async {
            await tester.pumpWidget(
              app(SizedBox(width: 400, child: build(isSorted))),
            );
            await tester.pumpAndSettle();
          }

          List<String> names() => [
            for (final label in toldLabels())
              for (final name in before)
                if (label.split('\n').contains(name)) name,
          ];

          await show(isSorted: false);
          expect(names(), before);
          if (isFocused) focus.requestFocus();
          await show(isSorted: true);
          expect(names(), isFocused && kIsWeb ? before : after);
          expect(focus.hasFocus, isFocused);

          // The next time, nothing has it.
          focus.unfocus();
          await show(isSorted: false);
          expect(names(), before);
          semantics.dispose();
        },
      );
    }
  }
}
