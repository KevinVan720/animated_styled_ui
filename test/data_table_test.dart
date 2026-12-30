import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

/// A task: a number, a name, and how many hours it takes, if somebody knows.
typedef _Task = (int id, String title, int? hours);

void main() {
  const tasks = <_Task>[
    (1, 'Paint', 12),
    (2, 'Draw', null),
    (3, 'Print', 2),
    (4, 'Fold', 5),
  ];

  const title = StyledDataColumn<_Task>(
    label: 'Task',
    flex: 2,
    textOf: _titleOf,
    sortKey: _titleOf,
  );
  const hours = StyledDataColumn<_Task>(
    label: 'Hours',
    isNumeric: true,
    textOf: _hoursOf,
    sortKey: _hoursKeyOf,
  );

  final table = find.byType(StyledDataTable<_Task>);

  /// A table that keeps what is selected.
  Widget show({
    List<_Task> rows = tasks,
    List<StyledDataColumn<_Task>> columns = const [title, hours],
    Set<Object>? selected,
    bool canSelect = true,
    ValueChanged<_Task>? onRowPressed,
    StyledDataSort? sort,
    ValueChanged<StyledDataSort?>? onSortChanged,
    int? pageSize,
    int page = 0,
    ValueChanged<int>? onPageChanged,
    String? emptyText,
    TextDirection direction = TextDirection.ltr,
    Widget Function(Widget table)? around,
  }) {
    final child = Keeper<Set<Object>?>(
      selected,
      key: ValueKey(selected),
      builder: (value, onChanged) => StyledDataTable<_Task>(
        semanticLabel: 'Tasks',
        rows: rows,
        rowId: (task) => task.$1,
        columns: columns,
        selected: value,
        onSelectedChanged: canSelect ? onChanged : null,
        onRowPressed: onRowPressed,
        sort: sort,
        onSortChanged: onSortChanged,
        pageSize: pageSize,
        page: page,
        onPageChanged: onPageChanged,
        emptyText: emptyText,
      ),
    );
    return app(
      direction: direction,
      SizedBox(width: 400, child: around?.call(child) ?? child),
    );
  }

  /// The titles from the top to the bottom.
  List<String> order(WidgetTester tester) {
    final all = [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: table, matching: find.byType(Text)),
      ))
        if (const {
          'Paint', 'Draw', 'Print', 'Fold', 'Cut', //
        }.contains(text.data))
          text.data!,
    ];
    return all..sort(
      (a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b)).dy),
    );
  }

  Set<Object>? selectedIn(WidgetTester tester) => tester.kept<Set<Object>?>();

  /// The checkbox of a row, or the one in the header.
  Finder checkbox(String label) => find.byWidgetPredicate(
    (widget) => widget is StyledCheckbox && widget.semanticLabel == label,
  );

  group('It is sorted', () {
    testWidgets('by the column that somebody taps on', (tester) async {
      await tester.pumpWidget(show());
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('Task');
      expect(order(tester), ['Draw', 'Fold', 'Paint', 'Print']);
      await tap('Task');
      expect(order(tester), ['Print', 'Paint', 'Fold', 'Draw']);
      await tap('Task');
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
      // What has no key is always at the end.
      await tap('Hours');
      expect(order(tester), ['Print', 'Fold', 'Paint', 'Draw']);
      await tap('Hours');
      expect(order(tester), ['Paint', 'Fold', 'Print', 'Draw']);
      await tap('Task');
      expect(order(tester), ['Draw', 'Fold', 'Paint', 'Print']);
    });

    testWidgets('and stays like that with other rows', (tester) async {
      await tester.pumpWidget(show());
      await tester.tap(find.text('Task'));
      await tester.pumpWidget(show(rows: const [...tasks, (5, 'Cut', 1)]));
      await tester.pumpAndSettle();
      expect(order(tester), ['Cut', 'Draw', 'Fold', 'Paint', 'Print']);
      // The column is not there any more.
      await tester.pumpWidget(show(columns: const [_plainTitle, hours]));
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
    });

    testWidgets('as the app says, until somebody taps on it', (tester) async {
      const up = StyledDataSort(1),
          down = StyledDataSort(1, isDescending: true);
      final changes = <StyledDataSort?>[];
      Future<void> pump(StyledDataSort? sort) async {
        await tester.pumpWidget(show(sort: sort, onSortChanged: changes.add));
        await tester.pumpAndSettle();
      }

      await pump(down);
      expect(order(tester), ['Paint', 'Fold', 'Print', 'Draw']);
      await tester.tap(find.text('Hours'));
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
      await tester.tap(find.text('Hours'));
      await tester.pumpAndSettle();
      expect(order(tester), ['Print', 'Fold', 'Paint', 'Draw']);
      expect(changes, [null, up]);
      // It is built again with the same value.
      await pump(down);
      expect(order(tester), ['Print', 'Fold', 'Paint', 'Draw']);
      await pump(const StyledDataSort(0));
      expect(order(tester), ['Draw', 'Fold', 'Paint', 'Print']);
      await pump(null);
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
      expect(changes, hasLength(2));
      // There is no such column.
      await pump(const StyledDataSort(7));
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
    });

    testWidgets('by the same column if others come and go', (tester) async {
      const number = StyledDataColumn<_Task>(
        label: 'Number',
        textOf: _numberOf,
        sortKey: _numberOf,
      );
      const byHours = ['Paint', 'Fold', 'Print', 'Draw'];
      // An app can keep how they are sorted, or not.
      for (final keepsIt in [false, true]) {
        final changes = <StyledDataSort?>[];
        Future<void> pump(List<StyledDataColumn<_Task>> columns) async {
          await tester.pumpWidget(
            show(
              columns: columns,
              sort: keepsIt ? changes.lastOrNull : null,
              onSortChanged: changes.add,
            ),
          );
          await tester.pumpAndSettle();
        }

        await pump(const [title, hours]);
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.text('Hours'));
          await pump(const [title, hours]);
        }
        expect(order(tester), byHours);
        await pump(const [number, title, hours]);
        expect(order(tester), byHours);
        expect(tester.heard('Hours'), isSemantics(value: 'sorted descending'));
        expect(tester.heard('Task'), isSemantics(value: ''));
        // The one with that number is a different column now.
        await pump(const [hours, title]);
        expect(order(tester), byHours);
        await pump(const [title, hours]);
        expect(order(tester), byHours);
        await tester.tap(find.text('Hours'));
        await pump(const [title, hours]);
        expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
        expect(changes, [
          const StyledDataSort(1),
          const StyledDataSort(1, isDescending: true),
          null,
        ]);
        // If the column itself goes, nothing is sorted any more.
        await tester.tap(find.text('Hours'));
        await pump(const [title, hours]);
        expect(order(tester), ['Print', 'Fold', 'Paint', 'Draw']);
        await pump(const [number, title]);
        expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
      }
    });

    testWidgets('by the same column in another language', (tester) async {
      const titel = StyledDataColumn<_Task>(
            label: 'Aufgabe',
            textOf: _titleOf,
            sortKey: _titleOf,
          ),
          stunden = StyledDataColumn<_Task>(
            label: 'Stunden',
            textOf: _hoursOf,
            sortKey: _hoursKeyOf,
          );
      await tester.pumpWidget(show(sort: const StyledDataSort(1)));
      expect(order(tester), ['Print', 'Fold', 'Paint', 'Draw']);
      await tester.pumpWidget(
        show(columns: const [titel, stunden], sort: const StyledDataSort(1)),
      );
      await tester.pumpAndSettle();
      expect(order(tester), ['Print', 'Fold', 'Paint', 'Draw']);
    });

    testWidgets('only by a column with a key', (tester) async {
      await tester.pumpWidget(show(columns: const [_plainTitle, hours]));
      await tester.tap(find.text('Task'));
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
      expect(
        tester.heard('Task'),
        isSemantics(isHeader: true, isButton: false),
      );
    });

    testWidgets('while its rows move to their places', (tester) async {
      await tester.pumpWidget(show());
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final height = tester.getSize(table).height;
      final before = {for (final text in order(tester)) text: top(text)};
      await tester.tap(find.text('Task'));
      await tester.pump();
      for (final MapEntry(key: text, value: place) in before.entries) {
        expect(top(text), place, reason: 'nothing jumps');
      }
      final last = {...before};
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        for (final text in before.keys) {
          expect((top(text) - last[text]!).abs(), lessThan(30));
          last[text] = top(text);
        }
      }
      // In the middle of the way, somebody wants something else.
      await tester.tap(find.text('Task'));
      await tester.pump();
      for (final text in before.keys) {
        expect(top(text), moreOrLessEquals(last[text]!, epsilon: 4));
      }
      await tester.pumpAndSettle();
      expect(order(tester), ['Print', 'Paint', 'Fold', 'Draw']);
      expect(tester.getSize(table).height, height);
    });

    testWidgets('and one row covers the other on the way', (tester) async {
      Widget mark(int row) => Padding(
        padding: EdgeInsets.only(left: 40.0 * row),
        child: SizedBox(
          key: ValueKey(row),
          width: 20,
          height: 20,
          child: ColoredBox(color: row == 0 ? blue : yellow),
        ),
      );
      await tester.pumpWidget(
        pictured(
          app(
            SizedBox(
              width: 300,
              child: StyledDataTable<int>(
                rows: const [0, 1],
                rowId: (row) => row,
                columns: [
                  StyledDataColumn(
                    label: 'Number',
                    textOf: (row) => '$row',
                    sortKey: (row) => row,
                    cellBuilder: (context, row) => mark(row),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      Rect place(int row) => tester.getRect(find.byKey(ValueKey(row)));
      Future<bool> isSeen(int row) async =>
          (await picture(tester)).at(place(row).center) ==
          (row == 0 ? blue : yellow);

      await tester.tap(find.text('Number'));
      await tester.pumpAndSettle();
      expect((await isSeen(0), await isSeen(1)), (true, true));
      await tester.tap(find.text('Number'));
      await tester.pump();
      while (place(0).top < place(1).top) {
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(place(0).top, moreOrLessEquals(place(1).top, epsilon: 10));
      expect(await isSeen(0), isNot(await isSeen(1)));
      await tester.pumpAndSettle();
      expect((await isSeen(0), await isSeen(1)), (true, true));
    });
  });

  testWidgets('A row that is gone fades out, and the others close the gap', (
    tester,
  ) async {
    final pressed = <int>[];
    void press(_Task task) => pressed.add(task.$1);
    await tester.pumpWidget(show(onRowPressed: press));
    final height = tester.getSize(table).height;
    final place = tester.getCenter(find.text('Draw'));
    await tester.pumpWidget(
      show(
        rows: [
          for (final task in tasks)
            if (task.$1 != 2) task,
        ],
        onRowPressed: press,
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getSize(table).height, greaterThan(height - 20));
    expect(find.text('Draw'), findsOne);
    expect(find.semantics.byLabel(RegExp('Draw')), findsNothing);
    // Nobody can tap on it any more.
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    expect(pressed, isNot(contains(2)));
    expect(find.text('Draw'), findsNothing);
    expect(tester.getSize(table).height, height - 44);
    // It comes back while it is on its way out.
    await tester.pumpWidget(show(onRowPressed: press));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(show(rows: const [], onRowPressed: press));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(show(onRowPressed: press));
    await tester.pumpAndSettle();
    expect(order(tester), ['Paint', 'Draw', 'Print', 'Fold']);
    pressed.clear();
    await tester.tap(find.text('Draw'));
    await tester.pumpAndSettle();
    expect(pressed, [2]);
  });

  testWidgets('With less motion, everything is there at once', (tester) async {
    tester.wantLessMotion();
    await tester.pumpWidget(show());
    await tester.tap(find.text('Task'));
    await tester.pump();
    expect(order(tester), ['Draw', 'Fold', 'Paint', 'Print']);
    await tester.pumpAndSettle();
    await tester.pumpWidget(show(selected: const {}));
    await tester.pump();
    final left = tester.getTopLeft(find.text('Paint')).dx;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Paint')).dx, left);
  });

  group('With pages', () {
    testWidgets('it says where it is', (tester) async {
      await tester.pumpWidget(show(pageSize: 3));
      final back = find.byType(StyledIconButton).first;
      final next = find.byType(StyledIconButton).last;
      expect(order(tester), ['Paint', 'Draw', 'Print']);
      expect(find.text('1–3 of 4'), findsOne);
      expect(tester.widget<StyledIconButton>(back).onPressed, null);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(order(tester), ['Fold']);
      expect(tester.heard('4 of 4'), isSemantics(isLiveRegion: true));
      expect(tester.widget<StyledIconButton>(next).onPressed, null);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint', 'Draw', 'Print']);
      // Another order starts at the first page.
      await tester.tap(next);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Task'));
      await tester.pumpAndSettle();
      expect(order(tester), ['Draw', 'Fold', 'Paint']);
    });

    testWidgets('it starts where the app says', (tester) async {
      final pages = <int>[];
      Future<void> pump(int page, {StyledDataSort? sort}) async {
        await tester.pumpWidget(
          show(pageSize: 1, page: page, sort: sort, onPageChanged: pages.add),
        );
        await tester.pumpAndSettle();
      }

      await pump(2);
      expect(order(tester), ['Print']);
      await tester.tap(find.byType(StyledIconButton).last);
      await tester.pumpAndSettle();
      expect(order(tester), ['Fold']);
      expect(pages, [3]);
      await pump(2);
      expect(order(tester), ['Fold'], reason: 'nothing is new');
      await pump(1);
      expect(order(tester), ['Draw']);
      // If the app sorts, it also says which page there is.
      await pump(1, sort: const StyledDataSort(0));
      expect(order(tester), ['Fold']);
      expect(pages, [3]);
      // Whoever sorts is on the first page again.
      await tester.tap(find.text('Task'));
      await tester.pumpAndSettle();
      expect(order(tester), ['Print']);
      expect(pages, [3, 0]);
      await pump(99);
      expect(order(tester), ['Fold'], reason: 'it is the last one');
    });

    testWidgets('it stays there if a column goes', (tester) async {
      final pages = <int>[];
      Widget page(List<StyledDataColumn<_Task>> columns) => show(
        columns: columns,
        sort: const StyledDataSort(1),
        pageSize: 1,
        page: 1,
        onPageChanged: pages.add,
      );
      await tester.pumpWidget(page(const [hours, title]));
      expect(order(tester), ['Fold']);
      await tester.tap(find.byType(StyledIconButton).last);
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint']);
      await tester.pumpWidget(page(const [title]));
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint']);
      expect(find.text('3 of 4'), findsOne);
      expect(pages, [2]);
    });

    testWidgets('it stays on the last one if there are fewer', (tester) async {
      await tester.pumpWidget(show(pageSize: 3));
      await tester.tap(find.byType(StyledIconButton).last);
      await tester.pumpAndSettle();
      await tester.pumpWidget(show(pageSize: 3, rows: tasks.sublist(0, 2)));
      await tester.pumpAndSettle();
      expect(order(tester), ['Paint', 'Draw']);
      expect(find.byType(StyledIconButton), findsNothing);
      await tester.pumpWidget(show(pageSize: 1));
      await tester.pumpAndSettle();
      expect(find.text('1 of 4'), findsOne);
      await tester.pumpWidget(show());
      await tester.pumpAndSettle();
      expect(order(tester), hasLength(4));
      expect(find.byType(StyledIconButton), findsNothing);
    });

    testWidgets('a button at the end gives its focus to the other one', (
      tester,
    ) async {
      await tester.pumpWidget(show(pageSize: 3));
      for (var i = 0; i < 3; i++) {
        await tester.pressKey(LogicalKeyboardKey.tab);
      }
      expect(
        tester.heard('Next page'),
        isSemantics(isFocused: true, isEnabled: true),
      );
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(
        tester.heard('Previous page'),
        isSemantics(isFocused: true, isEnabled: true),
      );
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.heard('Next page'), isSemantics(isFocused: true));
    });

    testWidgets('the new rows start at the top', (tester) async {
      await tester.pumpWidget(
        show(
          pageSize: 50,
          rows: [for (var i = 0; i < 100; i++) (i, 'Task $i', i)],
          around: (table) => SingleChildScrollView(
            child: Column(children: [const SizedBox(height: 100), table]),
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.byType(StyledIconButton).last,
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(StyledIconButton).last);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(table).dy, 0);
      expect(find.text('Task 50').hitTestable(), findsOne);
      // In a low box, it is the table that scrolls.
      Widget low({int page = 0}) => show(
        pageSize: 50,
        page: page,
        rows: [for (var i = 0; i < 100; i++) (i, 'Task $i', i)],
        around: (table) => SizedBox(height: 300, child: table),
      );
      for (final goOn in [
        () => tester.tap(find.byType(StyledIconButton).last),
        // The app does it.
        () => tester.pumpWidget(low(page: 1)),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(low());
        await tester.pumpAndSettle();
        await tester.drag(find.text('Task 3'), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('Task 0').hitTestable(), findsNothing);
        await goOn();
        await tester.pumpAndSettle();
        expect(find.text('Task 50').hitTestable(), findsOne);
      }
    });
  });

  group('With checkboxes', () {
    testWidgets('a tap on one selects, and one beside it opens', (
      tester,
    ) async {
      final pressed = <int>[];
      await tester.pumpWidget(
        show(
          selected: const {3},
          pageSize: 3,
          onRowPressed: (task) => pressed.add(task.$1),
        ),
      );
      await tester.tap(checkbox('Paint'));
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1, 3});
      expect(pressed, isEmpty);
      await tester.tap(find.text('Paint'));
      await tester.pumpAndSettle();
      expect(pressed, [1]);
      expect(selectedIn(tester), {1, 3});
      await tester.tap(checkbox('Print'));
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1});
    });

    testWidgets('the one in the header is for the whole page', (tester) async {
      await tester.pumpWidget(show(selected: const {4}, pageSize: 3));
      bool? value() =>
          tester.widget<StyledCheckbox>(checkbox('Select all')).value;
      expect(value(), false);
      await tester.tap(checkbox('Select all'));
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1, 2, 3, 4});
      expect(value(), true);
      await tester.tap(find.text('Draw'));
      await tester.pumpAndSettle();
      expect(value(), null);
      await tester.tap(checkbox('Select all'));
      await tester.pumpAndSettle();
      expect(value(), true);
      await tester.tap(checkbox('Select all'));
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {4});
    });

    testWidgets('a tap on a row that does nothing else selects it', (
      tester,
    ) async {
      await tester.pumpWidget(show(selected: const {}));
      await tester.tap(find.text('Paint'));
      await tester.pumpAndSettle();
      await tester.tap(checkbox('Fold'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1, 4});
      expect(
        tester.heard('Paint\n12'),
        isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
      );
      expect(find.semantics.byLabel('Paint'), findsNothing);
    });

    testWidgets('nobody can change them without a callback', (tester) async {
      await tester.pumpWidget(show(selected: const {1}, canSelect: false));
      await tester.tap(checkbox('Fold'), warnIfMissed: false);
      await tester.tap(checkbox('Select all'), warnIfMissed: false);
      await tester.tap(find.text('Fold'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1});
      expect(tester.heard('Paint'), isSemantics(isChecked: true));
    });

    testWidgets('a mouse and Shift select a range', (tester) async {
      await tester.pumpWidget(
        show(selected: const {}, onRowPressed: (task) {}),
      );
      await tester.tap(checkbox('Paint'), kind: PointerDeviceKind.mouse);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(checkbox('Print'), kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(selectedIn(tester), {1, 2, 3});
      await tester.tap(checkbox('Draw'), kind: PointerDeviceKind.mouse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1});
    });

    testWidgets('they come and go smoothly', (tester) async {
      await tester.pumpWidget(show());
      await tester.pumpAndSettle();
      final left = tester.getTopLeft(find.text('Paint')).dx;
      final height = tester.getSize(table).height;
      expect(find.byType(StyledCheckbox), findsNothing);
      for (final (selected, goal) in [
        (const <Object>{}, left + 38),
        (null, left),
      ]) {
        // The same table, so it isn't a new one.
        await tester.pumpWidget(
          app(
            SizedBox(
              width: 400,
              child: Keeper<Set<Object>?>(
                null,
                key: const ValueKey(null),
                builder: (_, _) => StyledDataTable<_Task>(
                  semanticLabel: 'Tasks',
                  rows: tasks,
                  rowId: (task) => task.$1,
                  columns: const [title, hours],
                  selected: selected,
                ),
              ),
            ),
          ),
        );
        var last = tester.getTopLeft(find.text('Paint')).dx;
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final now = tester.getTopLeft(find.text('Paint')).dx;
          expect((now - last).abs(), lessThan(8));
          last = now;
        }
        await tester.pumpAndSettle();
        expect(last, goal);
      }
      expect(find.byType(StyledCheckbox), findsNothing);
      expect(tester.getSize(table).height, height);
    });

    testWidgets('a narrow one can still be scrolled to its end', (
      tester,
    ) async {
      final numbers = find.byType(StyledDataTable<int>);
      Widget narrow(Set<Object>? selected, StyledThemeData? theme) => app(
        theme: theme,
        SizedBox(
          width: 260,
          child: StyledDataTable<int>(
            rows: const [1, 2],
            selected: selected,
            onSelectedChanged: (_) {},
            columns: [
              for (final name in ['First', 'Second', 'Third', 'Fourth'])
                StyledDataColumn(label: name, textOf: (row) => '$name $row'),
            ],
          ),
        ),
      );
      for (final theme in [
        null,
        const StyledThemeData(checkbox: Style(width: 70)),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(narrow(null, theme));
        await tester.pumpAndSettle();
        await tester.drag(numbers, const Offset(-600, 0));
        await tester.pumpAndSettle();
        // There are 12 at the end of each row.
        double end() =>
            tester.getRect(find.text('Fourth')).left -
            tester.getRect(numbers).right;
        final before = end();
        expect(before, lessThan(-12));
        for (final selected in [const <Object>{}, null]) {
          await tester.pumpWidget(narrow(selected, theme));
          // The columns keep their width all the time.
          final widths = <String>{};
          for (var i = 0; i < 40; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            final width =
                tester.getRect(find.text('Second 1')).left -
                tester.getRect(find.text('First 1')).left;
            widths.add(width.toStringAsFixed(1));
          }
          expect(widths, hasLength(1));
          await tester.pumpAndSettle();
          await tester.drag(numbers, const Offset(-600, 0));
          await tester.pumpAndSettle();
          expect(end(), moreOrLessEquals(before, epsilon: 0.01));
        }
      }
    });
  });

  testWidgets('On a phone with large letters, a wide column leaves space for '
      'another one', (tester) async {
    for (final textScale in [1.0, 1.6, 2.0]) {
      await tester.pumpWidget(
        app(
          textScale: textScale,
          SizedBox(
            width: 288,
            child: StyledDataTable<_Task>(
              rows: tasks,
              columns: [
                title,
                StyledDataColumn(label: 'Who', textOf: (_) => 'Mia'),
                hours,
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final edge = tester.getRect(find.byType(StyledDataTable<_Task>)).right;
      expect(tester.getRect(find.text('Who')).left, lessThan(edge - 40));
    }
  });

  group('With the keyboard,', () {
    testWidgets('all rows are one stop', (tester) async {
      final pressed = <int>[];
      await tester.pumpWidget(
        show(
          selected: const {},
          pageSize: 3,
          onRowPressed: (task) => pressed.add(task.$1),
        ),
      );
      Matcher hasFocus() => isSemantics(isFocused: true);
      Future<void> press(LogicalKeyboardKey key) => tester.pressKey(key);
      await press(LogicalKeyboardKey.tab);
      expect(tester.heard('Select all'), hasFocus());
      await press(LogicalKeyboardKey.tab);
      expect(tester.heard('Task'), hasFocus());
      await press(LogicalKeyboardKey.tab);
      expect(tester.heard('Hours'), hasFocus());
      await press(LogicalKeyboardKey.enter);
      expect(order(tester), ['Print', 'Fold', 'Paint']);
      await press(LogicalKeyboardKey.tab);
      expect(tester.heard('Print\n2'), hasFocus());
      await press(LogicalKeyboardKey.arrowDown);
      expect(tester.heard('Fold\n5'), hasFocus());
      await press(LogicalKeyboardKey.space);
      expect(selectedIn(tester), {4});
      expect(pressed, isEmpty);
      await press(LogicalKeyboardKey.enter);
      expect(pressed, [4]);
      await press(LogicalKeyboardKey.end);
      await press(LogicalKeyboardKey.arrowDown);
      expect(tester.heard('Paint\n12'), hasFocus());
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(selectedIn(tester), {4, 1});
      await press(LogicalKeyboardKey.home);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await press(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(selectedIn(tester), {4, 1, 3});
      // The next stop is after all rows, and then it comes back to this one.
      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.tab);
      expect(tester.heard('Next page'), hasFocus());
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(tester.heard('Fold\n5'), hasFocus());
    });

    testWidgets('a long press on the space key does not open a row', (
      tester,
    ) async {
      final pressed = <int>[];
      await tester.pumpWidget(
        show(
          selected: const {},
          columns: const [_plainTitle],
          onRowPressed: (task) => pressed.add(task.$1),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(selectedIn(tester), {1});
      expect(pressed, isEmpty);
    });

    testWidgets('the next row gets the focus of one that is gone', (
      tester,
    ) async {
      Widget without(Set<int> ids) => show(
        rows: [
          for (final task in tasks)
            if (!ids.contains(task.$1)) task,
        ],
        columns: const [_plainTitle],
        onRowPressed: (task) {},
      );
      await tester.pumpWidget(without({}));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pumpWidget(without({2}));
      await tester.pumpAndSettle();
      expect(tester.heard('Print'), isSemantics(isFocused: true));
      await tester.pumpWidget(without({2, 3, 4}));
      await tester.pumpAndSettle();
      expect(tester.heard('Paint'), isSemantics(isFocused: true));
      await tester.pumpWidget(without({1, 2, 3, 4}));
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOne);
    });
  });

  testWidgets('Its styles can change', (tester) async {
    Widget styled(Style row) => app(
      SizedBox(
        width: 400,
        child: StyledDataTable<_Task>(
          semanticLabel: 'Tasks',
          rows: tasks,
          rowId: (task) => task.$1,
          columns: const [title, hours],
          rowStyle: row,
        ),
      ),
    );
    await tester.pumpWidget(styled(const Style(minHeight: 40)));
    final before = tester.getSize(table).height;
    await tester.pumpWidget(styled(const Style(minHeight: 60)));
    await tester.pump();
    expect(tester.getSize(table).height, moreOrLessEquals(before, epsilon: 1));
    await tester.pumpAndSettle();
    final rows = tasks.length;
    expect(
      tester.getSize(table).height,
      moreOrLessEquals(before + rows * 20, epsilon: 1),
    );
  });

  testWidgets('It says that there is nothing', (tester) async {
    await tester.pumpWidget(show(rows: const [], selected: const {}));
    expect(find.text('No results'), findsOne);
    expect(tester.heard('Select all'), isSemantics(isEnabled: false));
    await tester.pumpWidget(show(rows: const [], emptyText: 'All done'));
    await tester.pumpAndSettle();
    expect(find.text('All done'), findsOne);
    expect(
      tester.getCenter(find.text('All done')).dx,
      tester.getCenter(table).dx,
    );
  });

  testWidgets('A cell can be anything', (tester) async {
    final pressed = <String>[];
    await tester.pumpWidget(
      show(
        onRowPressed: (task) => pressed.add('open ${task.$1}'),
        columns: [
          title,
          StyledDataColumn(
            label: 'Hours',
            textOf: _hoursOf,
            cellBuilder: (context, task) => StyledButton(
              onPressed: () => pressed.add('plan ${task.$1}'),
              child: Text('Plan ${task.$2}'),
            ),
          ),
        ],
      ),
    );
    await tester.tap(find.text('Plan Print'));
    await tester.tap(find.text('Print'));
    await tester.pumpAndSettle();
    expect(pressed, ['plan 3', 'open 3']);
    expect(tester.heard('Print'), isSemantics(isButton: true));
    expect(tester.heard('Plan Print'), isSemantics(isButton: true));
  });
  testWidgets('A choice in a cell has the arrow keys, and so do the rows', (
    tester,
  ) async {
    const sizes = ['S', 'M', 'L'];
    final choices = <String, Widget Function(int value, ValueChanged<int>)>{
      'StyledSegmentedButton': (value, onChanged) => StyledSegmentedButton<int>(
        options: {for (final (index, size) in sizes.indexed) index: Text(size)},
        value: value,
        onChanged: onChanged,
      ),
      'StyledToggleGroup': (value, onChanged) => StyledToggleGroup<int>(
        multiple: false,
        options: {for (final (index, size) in sizes.indexed) index: Text(size)},
        values: {value},
        onChanged: (values) => onChanged(values.single),
      ),
      'StyledTabBar': (value, onChanged) => StyledTabBar(
        tabs: [for (final size in sizes) StyledTab(label: size)],
        selectedIndex: value,
        onChanged: onChanged,
      ),
    };
    for (final MapEntry(key: name, value: build) in choices.entries) {
      final opened = <int>[];
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey(name),
          child: show(
            onRowPressed: (task) => opened.add(task.$1),
            columns: [
              title,
              StyledDataColumn(
                label: 'Size',
                flex: 4,
                textOf: _titleOf,
                cellBuilder: (context, task) => task.$1 == 1
                    ? Keeper<int>(0, builder: build)
                    : Text(task.$2),
              ),
            ],
          ),
        ),
      );
      // The headers can be sorted by one column. Then there is the first row.
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      for (final (key, value) in const [
        (LogicalKeyboardKey.arrowRight, 1),
        (LogicalKeyboardKey.end, 2),
        (LogicalKeyboardKey.home, 0),
      ]) {
        await tester.pressKey(key);
        expect(tester.kept<int>(), value, reason: name);
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(opened, [2], reason: name);
    }
  });

  testWidgets('A screen reader hears how it is sorted, and each row at once', (
    tester,
  ) async {
    await tester.pumpWidget(show(selected: const {3}, onRowPressed: (task) {}));
    expect(tester.heard('Hours').value, '');
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();
    expect(
      tester.heard('Hours'),
      isSemantics(
        // In a browser, nothing can be both, so the header is around it.
        isHeader: !kIsWeb,
        isButton: true,
        hasTapAction: true,
        value: 'sorted ascending',
      ),
    );
    expect(
      tester.heard('Print\n2'),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );
    expect(
      tester.heard('Print'),
      isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
    expect(find.semantics.byLabel('Tasks'), findsOne);
  });

  testWidgets('All names of columns are on one line', (tester) async {
    addTearDown(tester.view.reset);
    const more = StyledDataColumn<_Task>(label: 'More', textOf: _titleOf);
    for (final pixels in [1.0, 2.0, 2.625, 3.0]) {
      tester.view.devicePixelRatio = pixels;
      tester.view.physicalSize = const Size(800, 600) * pixels;
      for (final size in [11.0, 12.5, 14.0, 17.0]) {
        await tester.pumpWidget(
          app(
            StyledTheme(
              data: StyledThemeData(
                tableHeader: Style(textStyle: TextStyle(fontSize: size)),
              ),
              child: show(columns: [title, more, hours]),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final places = [
          for (final name in ['Task', 'More', 'Hours'])
            tester.getTopLeft(find.text(name)).dy,
        ];
        expect(
          places,
          everyElement(moreOrLessEquals(places.first, epsilon: 0.001)),
          reason: '$size at $pixels',
        );
      }
    }
  });

  testWidgets('It starts where people start to read', (tester) async {
    await tester.pumpWidget(
      show(direction: TextDirection.rtl, selected: const {}, pageSize: 3),
    );
    final edge = tester.getRect(table);
    expect(
      tester.getRect(find.text('Paint')).right,
      moreOrLessEquals(edge.right - 12 - 38),
    );
    expect(
      tester.getRect(find.text('12')).left,
      moreOrLessEquals(edge.left + 12),
    );
    expect(tester.getCenter(checkbox('Paint')).dx, edge.right - 12 - 10);
    expect(
      tester.getCenter(find.byType(StyledIconButton).last).dx,
      lessThan(tester.getCenter(find.byType(StyledIconButton).first).dx),
    );
  });
}

const _plainTitle = StyledDataColumn<_Task>(label: 'Task', textOf: _titleOf);

String _titleOf(_Task task) => task.$2;
String _hoursOf(_Task task) => '${task.$3 ?? ''}';
String _numberOf(_Task task) => '${task.$1}';
int? _hoursKeyOf(_Task task) => task.$3;
