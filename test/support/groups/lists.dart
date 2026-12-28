import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../group.dart';

/// A task: a number, a name, and how many hours it takes.
typedef _Task = (int, String, int);

const _tasks = [
  (1, 'Write the text', 12),
  (2, 'Draw a map', 5),
  (3, 'Print it', 2),
];

const _columns = ['To do', 'Done'];

/// Everything that shows many things, or lets somebody move them.
final lists = Group(
  onPage: {
    'table': () => const StyledTable(
      semanticLabel: 'Shopping list',
      columns: [
        StyledTableColumn(label: 'Item', flex: 2),
        StyledTableColumn(label: 'Amount', isNumeric: true),
      ],
      rows: [
        [Text('Oats'), Text('2')],
        [Text('Milk'), Text('12')],
      ],
    ),
    'data table': () => Keeper(
      const <Object>{2},
      builder: (value, onChanged) => StyledDataTable<_Task>(
        semanticLabel: 'Tasks',
        rows: _tasks,
        rowId: (task) => task.$1,
        pageSize: 2,
        selected: value,
        onSelectedChanged: onChanged,
        onRowPressed: (task) {},
        columns: [
          StyledDataColumn(
            label: 'Task',
            flex: 2,
            textOf: (task) => task.$2,
            sortKey: (task) => task.$2,
          ),
          StyledDataColumn(
            label: 'Hours',
            isNumeric: true,
            textOf: (task) => '${task.$3}',
            sortKey: (task) => task.$3,
          ),
        ],
      ),
    ),
    'opening data table': () => StyledDataTable<_Task>(
      semanticLabel: 'Tasks',
      rows: _tasks,
      rowId: (task) => task.$1,
      selected: const {2},
      onSelectedChanged: (_) {},
      detailBuilder: (context, task) => task.$1 == 3
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('It takes ${task.$3} hours.'),
                StyledButton.secondary(
                  onPressed: () {},
                  child: const Text('Start'),
                ),
              ],
            ),
      columns: [StyledDataColumn(label: 'Task', textOf: (task) => task.$2)],
    ),
    'board': () => Keeper(
      const {
        'To do': ['Book a hotel', 'Pack'],
        'Done': ['Buy tickets'],
      },
      builder: (cards, onChanged) => SizedBox(
        height: 230,
        child: StyledBoard<String>(
          semanticLabel: 'Our trip',
          columns: [
            for (final column in _columns)
              RawBoardColumn(
                id: column,
                label: column,
                items: cards[column]!,
                trailing: StyledIconButton(
                  onPressed: () {},
                  semanticLabel: 'Add to $column',
                  icon: const StyledGlyph(RawGlyph.add),
                ),
              ),
          ],
          labelOf: (card) => card,
          itemBuilder: (context, card) => Text(card),
          columnWidth: 160,
          onMove: (move) {
            final now = {
              for (final column in _columns) column: [...cards[column]!],
            };
            now[move.from.column]!.removeAt(move.from.index);
            now[move.to.column]!.insert(move.to.index, move.item);
            onChanged(now);
          },
        ),
      ),
    ),
    'scroll area': () => SizedBox(
      height: 96,
      child: StyledScrollArea(
        thumbVisibility: true,
        semanticLabel: 'Stops',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final stop in const [
              'Harbour',
              'Market',
              'Castle',
              'Station',
              'Museum',
              'Bridge',
              'Park',
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(stop),
              ),
          ],
        ),
      ),
    ),
    'split view': () => const SizedBox(
      height: 120,
      child: StyledSplitView(
        initialFraction: 0.4,
        minFirst: 60,
        minSecond: 80,
        first: Padding(
          padding: EdgeInsets.only(right: 8),
          child: Text('Projects'),
        ),
        second: Padding(
          padding: EdgeInsets.only(left: 8),
          child: Text('Tasks'),
        ),
      ),
    ),
    'split view, below each other': () => const StyledSplitView(
      axis: Axis.vertical,
      first: Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text('Editor'),
      ),
      second: Padding(padding: EdgeInsets.only(top: 12), child: Text('Output')),
    ),
    'carousel': () => SizedBox(
      height: 200,
      child: StyledCarousel(
        semanticLabel: 'Rooms',
        itemCount: 3,
        itemBuilder: (context, index) => ColoredBox(
          color: const [blue, green, red][index],
          child: Center(
            child: Text(
              const ['Hall', 'Studio', 'Attic'][index],
              style: const TextStyle(color: paper),
            ),
          ),
        ),
      ),
    ),
    'reorderable list': () => Keeper(
      const ['Water the plants', 'Call Ada', 'Pay the rent'],
      builder: (tasks, onChanged) => StyledReorderableList<String>(
        items: tasks,
        labelOf: (task) => task,
        onReorder: (from, to) {
          final task = tasks[from];
          onChanged(
            [...tasks]
              ..removeAt(from)
              ..insert(to, task),
          );
        },
        itemBuilder: (context, task, grip) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 12),
          child: Row(
            children: [
              Expanded(child: Text(task)),
              grip,
            ],
          ),
        ),
      ),
    ),
    'swipe actions': () => StyledSwipeActions(
      startActions: [
        StyledSwipeAction(
          label: 'Done',
          icon: const StyledGlyph(RawGlyph.check),
          onPressed: () {},
        ),
      ],
      endActions: [
        StyledSwipeAction(
          label: 'Delete',
          icon: const StyledGlyph(RawGlyph.close),
          isDestructiveAction: true,
          onPressed: () {},
        ),
        StyledSwipeAction(
          label: 'Tomorrow',
          icon: const StyledGlyph(RawGlyph.calendar),
          onPressed: () {},
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            const Expanded(child: Text('Water the plants')),
            StyledButton.plain(onPressed: () {}, child: const Text('Open')),
          ],
        ),
      ),
    ),
    'refresh indicator': () => const _Pulled(),
    'tree': () => StyledTree<String>(
      semanticLabel: 'Folders',
      roots: const ['Files', 'Shared'],
      childrenOf: (folder) =>
          folder == 'Files' ? const ['Notes', 'Maps'] : const [],
      labelOf: (folder) => folder,
      iconOf: (_) => const StyledGlyph(StyledGlyph.file),
      selected: 'Notes',
      onActivate: (_) {},
    ),
  },
  inFront: {
    'swiped row': const Opening(
      _swipe,
      opener: 'swipe actions',
      part: 'swipeAction',
      text: 'Delete',
    ),
  },
  parts: const {
    'refreshIndicator': ThemePart(
      'refresh indicator',
      kind: PartKind.mark,
      usual: Style(width: 40, height: 40, padding: EdgeInsets.all(10)),
    ),
    'table': ThemePart(
      'table',
      texts: ['Item', 'Oats'],
      textsIn: {
        'data table': ['Task', 'Write the text'],
      },
      hasMargin: true,
    ),
    'tableHeader': ThemePart(
      'table',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 12),
      ),
      texts: ['Item', 'Amount'],
      textsIn: {
        'data table': ['Task', 'Hours'],
      },
    ),
    'tableRow': ThemePart(
      'table',
      usual: Style(
        minHeight: 44,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      texts: ['Oats', '12'],
      textsIn: {
        'data table': ['Write the text', '12'],
      },
    ),
    // See board_test.dart for the spaces between and around them.
    'boardColumn': ThemePart('board'),
    'boardHeader': ThemePart(
      'board',
      usual: Style(textStyle: TextStyle(fontSize: 14)),
      texts: ['To do', 'Done'],
    ),
    'boardItem': ThemePart(
      'board',
      usual: Style(padding: EdgeInsets.all(12)),
      texts: ['Book a hotel', 'Pack', 'Buy tickets'],
    ),
    // See board_test.dart, because it is only there for somebody with a card.
    'boardSlot': ThemePart('board', kind: PartKind.color, isBox: false),
    'scrollbar': ThemePart(
      'scroll area',
      kind: PartKind.mark,
      usual: Style(width: 12),
    ),
    'scrollbarThumb': ThemePart(
      'scroll area',
      kind: PartKind.mark,
      usual: Style(
        width: 6,
        margin: EdgeInsets.symmetric(horizontal: 2, vertical: 3),
      ),
    ),
    'splitHandle': ThemePart(
      'split view',
      kind: PartKind.mark,
      usual: Style(width: 1),
    ),
    'reorderableItem': ThemePart(
      'reorderable list',
      texts: ['Call Ada'],
      hasMargin: true,
    ),
    'swipeAction': ThemePart(
      'swiped row',
      usual: Style(
        minWidth: 72,
        margin: EdgeInsets.all(4),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      texts: ['Tomorrow'],
    ),
    'treeItem': ThemePart(
      'tree',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      // The one that is chosen has a color of its own.
      texts: ['Files', 'Maps', 'Shared'],
      hasMargin: true,
    ),
  },
  scales: const {'board'},
  moves: {
    'data table': (tapOn('Hours'), tapOn('Task')),
    'opening data table': (tapOn('Draw a map'), tapOn('Draw a map')),
    'board': (_send('Pack', 'Done'), _send('Pack', 'To do')),
    'carousel': (tapAt(230, 290), tapAt(190, 290)),
    'reorderable list': (_moveIt('Move down'), _moveIt('Move up')),
    'tree': (tapOn('Files'), tapOn('Files')),
  },
  size: const Size(360, 250),
);

/// Moves the first task like somebody who uses a screen reader.
Doing _moveIt(String action) =>
    (tester) async => tester.semantics.customAction(
      find.semantics.byLabel('Call Ada'),
      CustomSemanticsAction(label: action),
    );

/// Moves a card to another column like somebody who uses a screen reader.
Doing _send(String card, String column) =>
    (tester) async => tester.semantics.customAction(
      find.semantics.byLabel(card),
      CustomSemanticsAction(label: 'Move to $column'),
    );

/// Opens a row with the keyboard.
Future<void> _swipe(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.sendKeyEvent(
    Directionality.of(pageIn(tester)) == TextDirection.rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft,
  );
}

/// A list with a finger that has pulled it nearly far enough. Later, the ring
/// would turn, and never come to rest.
class _Pulled extends StatefulWidget {
  const _Pulled();

  @override
  State<_Pulled> createState() => _PulledState();
}

class _PulledState extends State<_Pulled> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.position
          .drag(DragStartDetails(), () {})
          .update(
            DragUpdateDetails(
              globalPosition: Offset.zero,
              delta: const Offset(0, 99.9),
              primaryDelta: 99.9,
            ),
          );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    height: 96,
    child: StyledRefreshIndicator(
      onRefresh: () async {},
      child: StyledScrollArea(
        controller: _controller,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('Ada'), Text('Ben'), Text('Cleo'), Text('Dan')],
        ),
      ),
    ),
  );
}
