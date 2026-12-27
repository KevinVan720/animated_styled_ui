@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/told.dart';

/// Flutter only tells a screen reader what has changed, and it can miss
/// something: it doesn't sort again what has only moved. So all of that has to
/// be the same as if somebody had just opened the page.
void main() {
  ToldBinding();
  late SemanticsHandle handle;

  Future<void> show(
    WidgetTester tester,
    Widget component, {
    bool isPage = false,
  }) async {
    told.clear();
    handle = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        Column(
          children: [
            if (!isPage) const Text('before'),
            Flexible(child: component),
            if (!isPage) const Text('after'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> expectAllIsTold(WidgetTester tester) async {
    await tester.pumpAndSettle();
    final was = toldStops();
    handle.dispose();
    await tester.pump();
    told.clear();
    handle = tester.ensureSemantics();
    await tester.pump();
    final now = toldStops();
    expect(was.map((stop) => stop.$1), now.map((stop) => stop.$1));
    for (final (index, (name, place)) in now.indexed) {
      expect(
        was[index].$2,
        rectMoreOrLessEquals(place, epsilon: 1),
        reason: name,
      );
    }
  }

  void test(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) => testWidgets(description, semanticsEnabled: false, (tester) async {
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
  });

  final moves = {for (final group in groups.values) ...group.moves};
  for (final MapEntry(key: name, value: (there, back)) in moves.entries) {
    test('A screen reader knows what has changed: $name', (tester) async {
      await show(
        tester,
        componentNamed(name),
        isPage: name.startsWith('app shell'),
      );
      await there(tester);
      await expectAllIsTold(tester);
      await back(tester);
      await expectAllIsTold(tester);
    });
  }

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    test('A screen reader knows what is open: $name', (tester) async {
      await show(tester, pageFor(opening));
      await opening.open(tester);
      await expectAllIsTold(tester);
      await opening.close(tester);
      await expectAllIsTold(tester);
    });
  }

  test('A screen reader knows which chips are left', (tester) async {
    const names = ['Ada', 'Barbara', 'Donald', 'Edsger', 'Grace', 'Radia'];
    await show(
      tester,
      Keeper(
        names,
        builder: (left, onChanged) => SizedBox(
          width: 260,
          child: StyledChipGroup(
            children: [
              for (final name in left)
                StyledChip(
                  label: name,
                  onDeleted: () => onChanged([...left]..remove(name)),
                ),
              if (left.length < names.length)
                StyledButton(
                  onPressed: () => onChanged(names),
                  child: const Text('All again'),
                ),
            ],
          ),
        ),
      ),
    );
    for (final name in ['Ada', 'Donald', 'Grace', 'Barbara', 'Edsger']) {
      await tester.tap(find.bySemanticsLabel('Remove $name'));
      await expectAllIsTold(tester);
    }
    await tester.tap(find.text('All again'));
    await expectAllIsTold(tester);
  });

  test('A screen reader knows what is in another line', (tester) async {
    await show(
      tester,
      Keeper(
        const ['one', 'three'],
        builder: (names, _) => SizedBox(
          width: 250,
          child: Flowing(
            motion: const .spring(),
            children: [
              for (final name in names)
                SizedBox(
                  key: ValueKey(name),
                  width: name == 'two' ? 200 : 100,
                  child: Text(name),
                ),
            ],
          ),
        ),
      ),
    );
    final keeper = tester.state<KeeperState<List<String>>>(
      find.byType(Keeper<List<String>>),
    );
    for (final names in const [
      ['one', 'two', 'three'],
      ['one', 'three'],
    ]) {
      keeper.set(names);
      await expectAllIsTold(tester);
    }
  });
}
