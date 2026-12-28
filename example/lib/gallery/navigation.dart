import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'demo.dart';

const _places = [
  StyledDestination(label: 'Home', icon: Icon(Icons.home_outlined)),
  StyledDestination(label: 'Search', icon: Icon(Icons.search)),
  StyledDestination(label: 'Library', icon: Icon(Icons.bookmark_outline)),
];

final navigationDemos = [
  Demo(
    'Scaffold',
    'A page of an app, with a place for everything around it.',
    (context) => _Phone(
      child: Kept(
        3,
        builder: (notes, onChanged) => StyledScaffold(
          appBar: StyledAppBar(title: 'Notes', subtitle: '$notes of them'),
          body: ListView(
            children: [for (var i = notes; i > 0; i--) _Row('Note $i')],
          ),
          floatingButton: StyledMenuButton.floating(
            semanticLabel: 'New',
            icon: const Icon(Icons.add),
            items: [
              StyledMenuItem(
                label: 'Note',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => onChanged(notes + 1),
              ),
              StyledMenuItem(
                label: 'Copy of the last one',
                icon: const Icon(Icons.copy),
                onPressed: () => onChanged(notes + 1),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
  Demo(
    'App bar',
    'What a page is about. A large title gets small while the page scrolls.',
    (context) => _Phone(
      child: StyledScaffold(
        appBar: StyledAppBar(
          title: 'Recipes',
          isLarge: true,
          actions: [
            StyledIconButton(
              onPressed: () => say(context, 'This would open your favorites'),
              semanticLabel: 'Favorites',
              icon: const Icon(Icons.favorite_outline),
            ),
          ],
        ),
        body: ListView(
          children: [
            for (final recipe in const [
              'Apple pie',
              'Bean soup',
              'Carrot cake',
              'Dumplings',
              'Egg salad',
              'Fried rice',
              'Garlic bread',
              'Honey nuts',
            ])
              _Row(recipe),
          ],
        ),
      ),
    ),
  ),
  Demo(
    'App shell',
    'The frame of an app. A bar on a phone turns into a rail or a drawer in a '
        'wider window.',
    (context) => _Phone(
      child: Kept(
        0,
        builder: (place, onChanged) => StyledAppShell.branches(
          destinations: _places,
          selectedIndex: place,
          onDestinationSelected: onChanged,
          action: StyledShellAction(
            icon: const Icon(Icons.add),
            label: 'New playlist',
            onPressed: () => say(context, 'This would ask for a name'),
          ),
          branches: [
            for (final (index, songs) in const [
              ['New songs', 'For the evening', 'Heard last week'],
              ['Jazz', 'Classical', 'Songs for children'],
              ['Favorites', 'A long way home', 'Rain'],
            ].indexed)
              (context) => StyledScaffold(
                appBar: StyledAppBar(title: _places[index].label),
                body: ListView(
                  children: [for (final song in songs) _Row(song)],
                ),
              ),
          ],
        ),
      ),
    ),
  ),
  Demo(
    'Tab bar',
    'Several pages about the same thing.',
    (context) => Kept(
      0,
      builder: (tab, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          StyledTabBar(
            tabs: const [
              StyledTab(label: 'Posts'),
              StyledTab(label: 'Photos'),
              StyledTab(label: 'Info'),
            ],
            selectedIndex: tab,
            onChanged: onChanged,
          ),
          Text(const ['Three new ones.', 'None so far.', 'Since 2021.'][tab]),
        ],
      ),
    ),
  ),
  Demo(
    'Navigation bar',
    'The three to five places of an app, on a phone.',
    (context) => Kept(
      0,
      builder: (place, onChanged) => StyledNavigationBar(
        destinations: _places,
        selectedIndex: place,
        onDestinationSelected: onChanged,
        semanticLabel: 'Places, below each other',
      ),
    ),
  ),
  Demo(
    'Navigation rail',
    'The same places in a wide window.',
    (context) => SizedBox(
      height: 240,
      child: Kept(
        1,
        builder: (place, onChanged) => StyledNavigationRail(
          destinations: _places,
          selectedIndex: place,
          onDestinationSelected: onChanged,
          semanticLabel: 'Places, beside a page',
        ),
      ),
    ),
  ),

  // Commands
  Demo(
    'Menu bar',
    'All commands of an app, as on a computer.',
    (context) => Kept(
      false,
      builder: (isLarge, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          StyledMenuBar(
            menus: [
              StyledMenu(
                label: 'File',
                items: [
                  StyledMenuItem(
                    label: 'New',
                    onPressed: () => say(context, 'A new note'),
                  ),
                  StyledMenuItem(
                    label: 'Delete',
                    startsGroup: true,
                    isDestructiveAction: true,
                    onPressed: () => say(context, 'The note is gone'),
                  ),
                ],
              ),
              StyledMenu(
                label: 'View',
                items: [
                  StyledMenuItem(
                    label: 'Large text',
                    selected: isLarge,
                    onPressed: () => onChanged(!isLarge),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Buy milk and bread.',
              style: TextStyle(fontSize: isLarge ? 22 : 14),
            ),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Command palette',
    'Finds one of many commands. Ctrl or Cmd and K open it, too.',
    (context) {
      Future<void> open() => showStyledCommandPalette(
        context: context,
        hintText: 'What do you want to do?',
        commands: [
          StyledCommand(
            label: 'New note',
            icon: const Icon(Icons.add),
            onPressed: () => say(context, 'A new note'),
          ),
          StyledCommand(
            label: 'Print',
            icon: const Icon(Icons.print_outlined),
            keywords: const ['paper'],
            onPressed: () => say(context, 'It is on its way'),
          ),
          for (final (name, day) in const [
            ('Shopping', 'Today'),
            ('Trip to the lake', 'Friday'),
            ('Birthdays', 'May'),
          ])
            StyledCommand(
              label: name,
              icon: const Icon(Icons.description_outlined),
              detail: day,
              group: 'Notes',
              onPressed: () => say(context, name),
            ),
        ],
      );
      return StyledCommandShortcut(
        onOpen: open,
        child: StyledButton.secondary(
          onPressed: open,
          child: const Text('Search'),
        ),
      );
    },
  ),
  Demo(
    'Navigation drawer',
    'More places, in groups, where there is a lot of space.',
    (context) => SizedBox(
      height: 330,
      child: Kept(
        0,
        builder: (place, onChanged) => StyledNavigationDrawer(
          header: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Postbox',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          sections: const [
            StyledNavigationSection(
              destinations: [
                StyledDestination(
                  label: 'Inbox',
                  icon: Icon(Icons.inbox_outlined),
                ),
                StyledDestination(
                  label: 'Sent',
                  icon: Icon(Icons.send_outlined),
                ),
              ],
            ),
            StyledNavigationSection(
              title: 'Labels',
              destinations: [
                StyledDestination(
                  label: 'Family',
                  icon: Icon(Icons.label_outline),
                ),
                StyledDestination(
                  label: 'Travel',
                  icon: Icon(Icons.label_outline),
                ),
              ],
            ),
          ],
          selectedIndex: place,
          onDestinationSelected: onChanged,
          semanticLabel: 'Letters',
        ),
      ),
    ),
  ),
  Demo(
    'Breadcrumb',
    'Where somebody is, such as in a folder in a folder.',
    (context) => Kept(
      4,
      builder: (folder, onChanged) => StyledBreadcrumb(
        crumbs: [
          for (final (index, name) in const [
            'Files',
            'Pictures',
            'Travel',
            'Portugal',
            'Lisbon',
          ].indexed)
            if (index <= folder)
              StyledCrumb(label: name, onPressed: () => onChanged(index)),
        ],
        semanticLabel: 'Folders',
      ),
    ),
  ),
  Demo(
    'Pagination',
    'The pages of a long list.',
    (context) => Kept(
      0,
      builder: (page, onChanged) => StyledPagination(
        page: page,
        pageCount: 24,
        onPageChanged: onChanged,
        semanticLabel: 'Results',
      ),
    ),
  ),
  Demo(
    'Step progress',
    'How far somebody is with something that takes a few steps.',
    (context) => Kept(
      1,
      builder: (step, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledStepProgress(
            steps: const [
              StyledStep(label: 'Cart'),
              StyledStep(label: 'Address'),
              StyledStep(label: 'Payment'),
            ],
            currentStep: step,
            onStepPressed: onChanged,
            semanticLabel: 'Your order',
          ),
          StyledButton(
            onPressed: step < 3 ? () => onChanged(step + 1) : null,
            child: Text(step < 2 ? 'Next' : 'Pay'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Page dots',
    'Which one of a few pictures somebody sees.',
    (context) => Kept(
      0,
      builder: (page, onChanged) => StyledPageDots(
        page: page,
        pageCount: 5,
        onPageChanged: onChanged,
        semanticLabel: 'Pictures',
      ),
    ),
  ),
];

/// A page that is only as large as on a small phone.
class _Phone extends StatelessWidget {
  const _Phone({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => StyledCard(
    style: Style(
      height: 280,
      padding: EdgeInsets.zero,
      color: StyledTheme.of(context).pageColor,
      clipBehavior: Clip.antiAlias,
    ),
    // The notch of a real phone isn't here.
    child: MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: child,
    ),
  );
}

/// A line of a list.
class _Row extends StatelessWidget {
  const _Row(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Text(text),
  );
}
