import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'demo.dart';

/// A plant, how many days it can wait for water, and where it is.
typedef _Plant = ({String name, int days, String room});

const _plants = <_Plant>[
  (name: 'Monstera', days: 7, room: 'Hall'),
  (name: 'Snake plant', days: 21, room: 'Bedroom'),
  (name: 'Fern', days: 3, room: 'Bathroom'),
  (name: 'Cactus', days: 30, room: 'Kitchen'),
  (name: 'Ivy', days: 5, room: 'Hall'),
  (name: 'Orchid', days: 10, room: 'Kitchen'),
  (name: 'Aloe', days: 14, room: 'Kitchen'),
  (name: 'Calathea', days: 4, room: 'Bathroom'),
  (name: 'Palm', days: 8, room: 'Bedroom'),
  (name: 'Basil', days: 1, room: 'Kitchen'),
  (name: 'Peace lily', days: 6, room: 'Hall'),
];

const _notes = {
  'Monstera': 'It wants light, but no sun. Wipe the dust off its leaves.',
  'Snake plant': 'It can wait for a long time. Too much water is worse.',
  'Fern': 'It likes the steam of the shower.',
};

const _messages = {
  'Ana Costa': 'The tickets for Friday are here.',
  'Ben Okafor': 'Do you have the keys?',
  'Cleo Ito': 'It was good to see you!',
};

const _folders = {
  'Work': ['Plans', 'Budget', 'Team'],
  'Team': ['Holidays', 'New people'],
  'Home': ['Garden', 'Insurance'],
};

final listDemos = [
  Demo(
    'Table',
    'A few facts in rows and columns.',
    (context) => const StyledTable(
      semanticLabel: 'Trains to the coast',
      columns: [
        StyledTableColumn(label: 'Train', flex: 2),
        StyledTableColumn(label: 'Leaves', isNumeric: true),
        StyledTableColumn(label: 'Platform', isNumeric: true),
      ],
      rows: [
        [Text('Coast Express'), Text('8:05'), Text('3')],
        [Text('Sandpiper'), Text('9:40'), Text('11')],
        [Text('Night Owl'), Text('22:15'), Text('3')],
      ],
    ),
  ),
  Demo(
    'Data table',
    'Many rows that somebody can sort and select.',
    (context) => Kept(
      const <Object>{'Fern'},
      builder: (selected, onChanged) => StyledDataTable<_Plant>(
        semanticLabel: 'Plants',
        rows: _plants,
        rowId: (plant) => plant.name,
        selected: selected,
        onSelectedChanged: onChanged,
        pageSize: 5,
        columns: [
          StyledDataColumn(
            label: 'Plant',
            textOf: (plant) => plant.name,
            sortKey: (plant) => plant.name,
          ),
          StyledDataColumn(
            label: 'Room',
            textOf: (plant) => plant.room,
            sortKey: (plant) => plant.room,
          ),
          StyledDataColumn(
            label: 'Days',
            isNumeric: true,
            textOf: (plant) => '${plant.days}',
            sortKey: (plant) => plant.days,
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Data table with more in its rows',
    'A row opens, and shows what has no column of its own.',
    (context) => StyledDataTable<_Plant>(
      semanticLabel: 'Plants with notes',
      rows: _plants.sublist(0, 4),
      rowId: (plant) => plant.name,
      detailBuilder: (context, plant) =>
          _notes[plant.name] == null ? null : Text(_notes[plant.name]!),
      columns: [
        StyledDataColumn(label: 'Plant', textOf: (plant) => plant.name),
        StyledDataColumn(label: 'Room', textOf: (plant) => plant.room),
      ],
    ),
  ),
  Demo(
    'Board',
    'Cards in columns. A finger holds one of them to move it.',
    (context) => const SizedBox(height: 300, child: _Board()),
  ),
  Demo(
    'Scroll area',
    'A small place for something long, with a scrollbar.',
    (context) => const SizedBox(
      height: 120,
      child: StyledScrollArea(
        thumbVisibility: true,
        semanticLabel: 'House rules',
        child: Text(
          'Welcome! The key is under the blue pot. Please take off your shoes '
          'at the door, the floor is old. The heating needs a while, so turn '
          'it on early. There is wood behind the house, and the matches are '
          'in the kitchen. If you see a cat, it lives next door. It says that '
          'nobody feeds it, but that is not true. On your last day, put the '
          'key back under the pot, and leave the windows closed.',
        ),
      ),
    ),
  ),
  Demo(
    'Split view',
    'Two parts of a page, with a line between them that moves.',
    (context) => const SizedBox(
      height: 150,
      child: StyledSplitView(
        semanticLabel: 'Size of the list',
        initialFraction: 0.4,
        minFirst: 90,
        minSecond: 120,
        first: StyledScrollArea(
          child: Padding(
            padding: EdgeInsetsDirectional.only(end: 12),
            child: Text('The harbor\nOver the bridge\nA quiet street'),
          ),
        ),
        second: StyledScrollArea(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: 12),
            child: Text(
              'We start where the fishing boats come in. At seven in the '
              'morning, you can buy what they have caught.',
            ),
          ),
        ),
      ),
    ),
  ),
  Demo(
    'Carousel',
    'A few pictures or cards, one at a time.',
    (context) => SizedBox(
      height: 180,
      child: StyledCarousel(
        semanticLabel: 'Days',
        itemCount: 3,
        itemBuilder: (context, day) => StyledCard(
          // In a sketch, the lines aren't quite straight.
          style: const Style(margin: EdgeInsets.all(2)),
          child: Center(
            child: Text(
              const [
                'Along the river to the old mill',
                'Over the pass, with enough water',
                'Down to the lake, and into it',
              ][day],
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  ),
  Demo(
    'Reorderable list',
    'Somebody puts these in order.',
    (context) => Kept(
      const ['Bakery', 'Post office', 'Pharmacy', 'Library'],
      builder: (stops, onChanged) => StyledReorderableList<String>(
        items: stops,
        labelOf: (stop) => stop,
        onReorder: (from, to) => onChanged(
          [...stops]
            ..removeAt(from)
            ..insert(to, stops[from]),
        ),
        itemBuilder: (context, stop, grip) => StyledListTile(
          title: Text(stop),
          trailing: grip,
          onPressed: () => say(context, '$stop: open until six'),
        ),
      ),
    ),
  ),
  Demo(
    'Swipe actions',
    'Buttons behind a row, for a finger that swipes to the side.',
    (context) => Kept(
      _messages.keys.toList(),
      builder: (names, onChanged) => StyledListSection(
        footerText: names.isEmpty ? 'Nothing left to read.' : null,
        children: [
          for (final name in names)
            StyledSwipeActions(
              key: ValueKey(name),
              startActions: [
                StyledSwipeAction(
                  label: 'Pin',
                  icon: const Icon(Icons.push_pin_outlined),
                  onPressed: () =>
                      onChanged([name, ...names.where((it) => it != name)]),
                ),
              ],
              endActions: [
                StyledSwipeAction(
                  label: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  isDestructiveAction: true,
                  onPressed: () => onChanged([...names]..remove(name)),
                ),
                StyledSwipeAction(
                  label: 'Later',
                  icon: const Icon(Icons.schedule),
                  onPressed: () => say(context, 'It comes back tomorrow.'),
                ),
              ],
              child: StyledListTile(
                title: Text(name),
                subtitle: Text(_messages[name]!),
              ),
            ),
        ],
      ),
    ),
  ),
  Demo(
    'Refresh indicator',
    'Loads a list again when somebody pulls it down.',
    (context) => SizedBox(
      height: 180,
      child: Kept(
        2,
        builder: (days, onChanged) => StyledRefreshIndicator(
          onRefresh: () async {
            await Future<void>.delayed(const Duration(seconds: 1));
            if (context.mounted) onChanged(days + 1);
          },
          child: ListView(
            children: [
              for (var day = days; day > 0; day--)
                StyledListTile(
                  key: ValueKey(day),
                  title: Text('Day $day at the lake'),
                  subtitle: Text('${day * 7 % 5 + 2} photos'),
                ),
            ],
          ),
        ),
      ),
    ),
  ),
  Demo(
    'Tree',
    'What is in what, such as folders.',
    (context) => Kept<String?>(
      'Budget',
      builder: (chosen, onChanged) => StyledTree<String>(
        semanticLabel: 'Folders',
        roots: const ['Work', 'Home', 'Ideas'],
        childrenOf: (folder) => _folders[folder] ?? const [],
        labelOf: (folder) => folder,
        iconOf: (_) => const Icon(Icons.folder_outlined),
        selected: chosen,
        onActivate: onChanged,
      ),
    ),
  ),
];

/// What has to be done before a trip.
class _Board extends StatefulWidget {
  const _Board();

  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  final _tasks = {
    'To do': ['Book a hut', 'Buy a map', 'Mend the tent'],
    'Doing': ['Find the stove'],
    'Done': ['Ask Grace'],
  };

  @override
  Widget build(BuildContext context) => StyledBoard<String>(
    semanticLabel: 'Tasks for the trip',
    columnWidth: 150,
    columns: [
      for (final MapEntry(key: name, value: tasks) in _tasks.entries)
        RawBoardColumn(id: name, label: name, items: tasks),
    ],
    labelOf: (task) => task,
    itemBuilder: (context, task) => Text(task),
    onActivate: (task) => say(context, '$task: nobody has done it yet.'),
    onMove: (move) => setState(() {
      _tasks[move.from.column]!.removeAt(move.from.index);
      _tasks[move.to.column]!.insert(move.to.index, move.item);
    }),
  );
}
