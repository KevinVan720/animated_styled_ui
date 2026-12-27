import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const items = [
    StyledDisclosure(title: 'Cost', child: Text('It is free.')),
    StyledDisclosure(title: 'Authors', child: Text('We made it.')),
    StyledDisclosure(title: 'Secret', enabled: false, child: Text('Hidden.')),
  ];

  Widget faq({
    bool multiple = false,
    Set<Object> initiallyExpanded = const {},
    ValueChanged<Set<Object>>? onChanged,
  }) => app(
    SizedBox(
      width: 400,
      child: StyledAccordion(
        multiple: multiple,
        initiallyExpanded: initiallyExpanded,
        onExpansionChanged: onChanged,
        children: items,
      ),
    ),
  );

  testWidgets('One item is open at a time', (tester) async {
    final log = <Set<Object>>[];
    await tester.pumpWidget(faq(onChanged: log.add));
    final closed = tester.getSize(find.byType(StyledAccordion)).height;
    expect(find.text('It is free.').hitTestable(), findsNothing);
    await tester.tap(find.text('Cost'));
    await tester.pumpAndSettle();
    expect(find.text('It is free.').hitTestable(), findsOne);
    final open = tester.getSize(find.byType(StyledAccordion)).height;
    expect(open, greaterThan(closed));
    await tester.tap(find.text('Authors'));
    await tester.pumpAndSettle();
    expect(find.text('It is free.').hitTestable(), findsNothing);
    expect(find.text('We made it.').hitTestable(), findsOne);
    await tester.tap(find.text('Authors'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(StyledAccordion)).height, closed);
    expect(log, [
      {0},
      {1},
      <Object>{},
    ]);
    await tester.tap(find.text('Secret'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(log, hasLength(3));
  });

  testWidgets('A title can get the focus', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        StyledDisclosure(
          title: 'Cost',
          focusNode: node,
          autofocus: true,
          child: const Text('It is free.'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('It is free.').hitTestable(), findsOne);
  });

  testWidgets('Two open items are a mistake, unless it is asked for', (
    tester,
  ) async {
    await tester.pumpWidget(faq(initiallyExpanded: {0, 1}));
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => '${error.message}',
        'message',
        contains('`multiple`'),
      ),
    );
  });

  testWidgets('Several can be open', (tester) async {
    await tester.pumpWidget(faq(multiple: true, initiallyExpanded: {0}));
    expect(find.text('It is free.').hitTestable(), findsOne);
    await tester.tap(find.text('Authors'));
    await tester.pumpAndSettle();
    expect(find.text('It is free.').hitTestable(), findsOne);
    expect(find.text('We made it.').hitTestable(), findsOne);
  });

  testWidgets('It opens and closes smoothly', (tester) async {
    await tester.pumpWidget(faq());
    double height() => tester.getSize(find.byType(StyledAccordion)).height;
    final closed = height();
    await tester.tap(find.text('Cost'));
    await tester.pump();
    var last = closed, largest = 0.0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = height();
      largest = [largest, now - last].reduce((a, b) => a > b ? a : b);
      last = now;
    }
    expect(last - closed, greaterThan(20));
    expect(largest, lessThan((last - closed) / 3));
  });

  testWidgets('It works with the keyboard', (tester) async {
    await tester.pumpWidget(faq());
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(find.text('It is free.').hitTestable(), findsOne);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(find.text('We made it.').hitTestable(), findsOne);
    expect(find.text('It is free.').hitTestable(), findsNothing);
  });

  testWidgets('It tells a screen reader what is open', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(faq());
    expect(
      tester.heard('Cost'),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
    );
    expect(find.semantics.byLabel('It is free.'), findsNothing);
    await tester.tap(find.text('Cost'));
    await tester.pumpAndSettle();
    expect(
      tester.heard('Cost'),
      isSemantics(hasExpandedState: true, isExpanded: true),
    );
    expect(find.semantics.byLabel('It is free.'), findsOne);
    semantics.dispose();
  });

  testWidgets('The app can decide what is open', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 400,
          child: Keeper<Set<Object>>(
            const {1},
            builder: (open, onChanged) => StyledAccordion(
              expanded: open,
              // It always leaves the first one open.
              onExpansionChanged: (open) => onChanged({0}),
              children: items,
            ),
          ),
        ),
      ),
    );
    expect(find.text('We made it.').hitTestable(), findsOne);
    await tester.tap(find.text('Authors'));
    await tester.pumpAndSettle();
    expect(find.text('It is free.').hitTestable(), findsOne);
    await tester.tap(find.text('Cost'));
    await tester.pumpAndSettle();
    expect(find.text('It is free.').hitTestable(), findsOne);
  });

  testWidgets('An item is built when it opens for the first time', (
    tester,
  ) async {
    final log = <String>[];
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 400,
          child: StyledAccordion(
            children: [StyledDisclosure(title: 'More', child: _Counter(log))],
          ),
        ),
      ),
    );
    expect(log, isEmpty);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('It is here.'), i.isEven ? findsOne : findsNothing);
    }
    expect(log, ['built']);
  });

  testWidgets('An item with a key can move', (tester) async {
    Widget notes(List<String> names) => app(
      SizedBox(
        width: 400,
        child: StyledAccordion(
          children: [
            for (final name in names)
              StyledDisclosure(
                key: ValueKey(name),
                title: name,
                child: StyledTextField(hintText: 'About $name'),
              ),
          ],
        ),
      ),
    );
    final open = find.byType(EditableText).hitTestable();
    await tester.pumpWidget(notes(['A', 'B', 'C']));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    await tester.enterText(open, 'It is new.');
    for (final names in [
      ['B', 'C'],
      ['D', 'C', 'B'],
      ['A', 'B', 'C'],
    ]) {
      await tester.pumpWidget(notes(names));
      await tester.pumpAndSettle();
      expect(open, findsOne, reason: '$names');
      expect(tester.widget<EditableText>(open).controller.text, 'It is new.');
      expect(
        tester.getRect(open).top,
        greaterThan(tester.getRect(find.text('B')).bottom),
      );
    }
    // If it goes away, nothing else opens.
    await tester.pumpWidget(notes(['A', 'C']));
    await tester.pumpAndSettle();
    expect(open, findsNothing);
  });

  testWidgets('It has a width where nothing gives it one', (tester) async {
    await tester.pumpWidget(
      app(const Row(children: [StyledAccordion(children: items)])),
    );
    expect(tester.getSize(find.byType(StyledAccordion)).width, 240);
  });

  testWidgets('A disclosure has one, too', (tester) async {
    await tester.pumpWidget(
      app(
        const Row(
          children: [
            StyledDisclosure(title: 'More', child: Text('In it')),
            Text('beside it'),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.byType(StyledDisclosure)).width, 240);
  });

  testWidgets('What is in a closed item keeps its state', (tester) async {
    await tester.pumpWidget(
      app(
        const SizedBox(
          width: 400,
          child: StyledAccordion(
            initiallyExpanded: {0},
            children: [
              StyledDisclosure(title: 'Name', child: StyledTextField()),
              StyledDisclosure(title: 'Other', child: Text('Nothing')),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'Ada');
    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'Ada',
    );
    expect(find.byType(StyledTextField).hitTestable(), findsOne);
  });
}

/// Counts how often it was built for the first time.
class _Counter extends StatefulWidget {
  const _Counter(this.log);

  final List<String> log;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  void initState() {
    super.initState();
    widget.log.add('built');
  }

  @override
  Widget build(BuildContext context) => const Text('It is here.');
}
