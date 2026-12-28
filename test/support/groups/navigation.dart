import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../group.dart';

/// Changes the number that a component shows, as an app does.
Doing _show(int value) =>
    (tester) async =>
        tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(value);

Widget _crumbs({int first = 2}) => Keeper(
  first,
  builder: (value, onChanged) => StyledBreadcrumb(
    crumbs: [
      for (final (index, label) in ['Files', 'Pictures', 'Summer'].indexed)
        if (index <= value)
          StyledCrumb(label: label, onPressed: () => onChanged(index)),
    ],
    semanticLabel: 'Folders',
  ),
);

Widget _pages({int count = 12}) => Keeper(
  0,
  builder: (value, onChanged) => StyledPagination(
    page: value,
    pageCount: count,
    onPageChanged: onChanged,
    semanticLabel: 'Results',
  ),
);

Widget _steps({Axis direction = Axis.horizontal}) => Keeper(
  1,
  builder: (value, onChanged) => StyledStepProgress(
    steps: const [
      StyledStep(label: 'Cart'),
      StyledStep(label: 'Address'),
      StyledStep(label: 'Payment'),
    ],
    currentStep: value,
    onStepPressed: onChanged,
    direction: direction,
    semanticLabel: 'Your order',
  ),
);

Widget _drawer() => Keeper(
  0,
  builder: (value, onChanged) => StyledNavigationDrawer(
    header: const Text('Letters'),
    footer: const Text('Ada'),
    sections: const [
      StyledNavigationSection(
        destinations: [
          StyledDestination(label: 'Inbox', icon: Icon(IconData(0x2302))),
          StyledDestination(label: 'Sent', icon: Icon(IconData(0x2315))),
        ],
      ),
      StyledNavigationSection(
        title: 'Labels',
        destinations: [
          StyledDestination(label: 'Family', icon: Icon(IconData(0x2316))),
        ],
      ),
    ],
    selectedIndex: value,
    onDestinationSelected: onChanged,
  ),
);

Widget _button(IconData icon, String label) => StyledIconButton(
  key: ValueKey(label),
  onPressed: () {},
  semanticLabel: label,
  icon: Icon(icon),
);

/// It gets other texts and one more button, or the title gets small.
Widget _appBar({bool isLarge = false}) => Keeper(
  0,
  builder: (value, onChanged) => StyledAppBar(
    title: isLarge || value == 0 ? 'Notes' : 'Three notes',
    subtitle: isLarge || value == 1 ? 'From today' : null,
    isLarge: isLarge && value == 0,
    leading: _button(const IconData(0x2261), 'Menu'),
    actions: [
      _button(const IconData(0x2315), 'Search'),
      if (!isLarge && value == 1) _button(const IconData(0x2b), 'Write'),
    ],
  ),
);

/// Something comes below it, and the button goes away.
Widget _page({bool isLarge = false}) => SizedBox(
  width: 260,
  height: 240,
  child: Keeper(
    0,
    builder: (value, onChanged) => StyledScaffold(
      appBar: StyledAppBar(title: 'Notes', isLarge: isLarge),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final text in ['Milk', 'Bread', 'Apples', 'Tea', 'Coffee'])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(text),
            ),
        ],
      ),
      footer: value == 0
          ? null
          : const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Everything is there'),
            ),
      floatingButton: value == 0
          ? StyledButton.floating(
              onPressed: () {},
              semanticLabel: 'Write',
              icon: const Icon(IconData(0x2b)),
            )
          : null,
    ),
  ),
);

/// The frame of an app, in a window that is small for a test. It says itself
/// what there is enough space for.
Widget _shell(
  int value,
  ValueChanged<int> onChanged, {
  bool hasRail = false,
  bool hasDrawer = false,
  bool hasMenu = false,
  bool hasBadge = false,
}) => SizedBox(
  width: 340,
  height: 240,
  child: StyledAppShell(
    minWidthForRail: hasRail ? 0 : double.infinity,
    minWidthForDrawer: hasDrawer ? 0 : double.infinity,
    header: const Text('Letters'),
    action: hasMenu
        ? StyledShellAction.menu(
            icon: const Icon(IconData(0x2b)),
            label: 'New',
            items: [
              StyledMenuItem(label: 'Letter', onPressed: () {}),
              StyledMenuItem(label: 'List', onPressed: () {}),
            ],
          )
        : StyledShellAction(
            icon: const Icon(IconData(0x2b)),
            label: 'Write',
            onPressed: () {},
          ),
    destinations: [
      const StyledDestination(label: 'Home', icon: Icon(IconData(0x2302))),
      StyledDestination(
        label: 'Search',
        icon: const Icon(IconData(0x2315)),
        badge: hasBadge ? const StyledBadge(count: 3) : null,
      ),
    ],
    selectedIndex: value,
    onDestinationSelected: onChanged,
    footer: const Text('Ada'),
    body: Center(child: Text(value == 0 ? 'Milk' : 'Tea')),
  ),
);

/// The frame of an app, and every way to another page.
final navigation = Group(
  onPage: {
    'page': _page,
    'page with a large title': () => _page(isLarge: true),
    'app bar': _appBar,
    'large app bar': () => _appBar(isLarge: true),
    'app shell with a bar': () => Keeper(0, builder: _shell),
    'app shell with a rail': () => Keeper(
      0,
      builder: (value, onChanged) => _shell(value, onChanged, hasRail: true),
    ),
    'app shell with a drawer': () => Keeper(
      0,
      builder: (value, onChanged) => _shell(value, onChanged, hasDrawer: true),
    ),
    'app shell with a menu, and a badge in its bar': () => Keeper(
      0,
      builder: (value, _) =>
          _shell(0, (_) {}, hasMenu: true, hasBadge: value == 0),
    ),
    'app shell with a menu, and a badge in its rail': () => Keeper(
      0,
      builder: (value, _) =>
          _shell(0, (_) {}, hasRail: true, hasMenu: true, hasBadge: value == 0),
    ),
    'app shell with a menu, and a badge in its drawer': () => Keeper(
      0,
      builder: (value, _) => _shell(
        0,
        (_) {},
        hasDrawer: true,
        hasMenu: true,
        hasBadge: value == 0,
      ),
    ),
    'app shell that gets a rail': () => Keeper(
      0,
      builder: (value, _) => _shell(0, (_) {}, hasRail: value == 1),
    ),
    'app shell that gets a drawer': () => Keeper(
      0,
      builder: (value, _) =>
          _shell(0, (_) {}, hasRail: true, hasDrawer: value == 1),
    ),
    'tabs': () => Keeper(
      0,
      builder: (value, onChanged) => StyledTabBar(
        tabs: const [
          StyledTab(label: 'Songs'),
          StyledTab(label: 'Albums'),
        ],
        selectedIndex: value,
        onChanged: onChanged,
        semanticLabel: 'Music',
      ),
    ),
    'vertical tabs': () => Keeper(
      0,
      builder: (value, onChanged) => StyledTabBar(
        direction: Axis.vertical,
        tabs: const [
          StyledTab(label: 'Songs'),
          StyledTab(label: 'Albums'),
        ],
        selectedIndex: value,
        onChanged: onChanged,
        semanticLabel: 'Music',
      ),
    ),
    'navigation bar': () => Keeper(
      0,
      builder: (value, onChanged) => StyledNavigationBar(
        destinations: const [
          StyledDestination(label: 'Home', icon: Icon(IconData(0x2302))),
          StyledDestination(label: 'Search', icon: Icon(IconData(0x2315))),
        ],
        selectedIndex: value,
        onDestinationSelected: onChanged,
      ),
    ),
    'navigation rail': () => Keeper(
      0,
      builder: (value, onChanged) => StyledNavigationRail(
        destinations: const [
          StyledDestination(label: 'Home', icon: Icon(IconData(0x2302))),
          StyledDestination(label: 'Search', icon: Icon(IconData(0x2315))),
        ],
        selectedIndex: value,
        onDestinationSelected: onChanged,
      ),
    ),

    // Commands
    'menu bar': () => StyledMenuBar(
      menus: [
        StyledMenu(
          label: 'File',
          items: [
            StyledMenuItem(label: 'New', onPressed: () {}),
            const StyledMenuItem(label: 'Revert', onPressed: null),
          ],
        ),
        StyledMenu(
          label: 'Edit',
          items: [StyledMenuItem(label: 'Undo', onPressed: () {})],
        ),
      ],
    ),
    'command palette': () => SizedBox(
      width: 280,
      height: 150,
      child: StyledCommandPalette(
        hintText: 'What now?',
        commands: [
          StyledCommand(label: 'Invite', group: 'Team', onPressed: () {}),
          const StyledCommand(label: 'Leave', group: 'Team', onPressed: null),
        ],
      ),
    ),
    'navigation drawer': _drawer,
    'breadcrumb': _crumbs,
    'breadcrumb in a small space': () => SizedBox(width: 180, child: _crumbs()),
    'pagination': _pages,
    'pagination in a small space': () => SizedBox(width: 180, child: _pages()),
    'page dots': () => Keeper(
      3,
      builder: (value, onChanged) => StyledPageDots(
        page: value,
        pageCount: 20,
        onPageChanged: onChanged,
        semanticLabel: 'Pictures',
      ),
    ),
    'steps': _steps,
    'vertical steps': () => _steps(direction: Axis.vertical),
  },
  inFront: {
    'menu of a menu bar': Opening(
      tapOn('File'),
      opener: 'menu bar',
      part: 'menu',
      text: 'New',
    ),
    'command palette, open': Opening(
      (tester) async => showStyledCommandPalette(
        context: pageIn(tester),
        commands: [
          StyledCommand(
            label: 'Copy',
            icon: const Icon(IconData(0x29C9)),
            shortcut: const SingleActivator(
              LogicalKeyboardKey.keyC,
              control: true,
            ),
            onPressed: () {},
          ),
          StyledCommand(
            label: 'Lake.jpg',
            detail: 'May',
            group: 'Photos',
            onPressed: () {},
          ),
          for (final name in ['Hills', 'River', 'Forest', 'Island', 'Harbour'])
            StyledCommand(label: name, group: 'Photos', onPressed: () {}),
        ],
      ).ignore(),
      part: 'commandPalette',
      text: 'Copy',
      isModal: true,
    ),
  },
  parts: const {
    'page': ThemePart('page', texts: ['Notes', 'Milk']),
    'appBar': ThemePart(
      'app bar',
      usual: Style(minHeight: 56, padding: EdgeInsets.all(8)),
      texts: ['Notes'],
      textsIn: {
        'large app bar': ['Notes', 'From today'],
      },
    ),
    'appBarTitle': ThemePart('app bar', kind: PartKind.text, texts: ['Notes']),
    'tabBar': ThemePart('tabs', texts: ['Songs', 'Albums'], hasMargin: true),
    'tab': ThemePart(
      'tabs',
      usual: Style(
        minHeight: 44,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
    ),
    'tabIndicator': ThemePart(
      'tabs',
      kind: PartKind.color,
      usual: Style(height: 2.5),
      slides: true,
    ),
    'navigationBar': ThemePart(
      'navigation bar',
      usual: Style(padding: EdgeInsets.all(6)),
      texts: ['Search'],
      hasMargin: true,
    ),
    'navigationRail': ThemePart(
      'navigation rail',
      usual: Style(padding: EdgeInsets.all(6)),
      texts: ['Search'],
      hasMargin: true,
    ),
    'navigationDrawer': ThemePart(
      'navigation drawer',
      usual: Style(width: 256, padding: EdgeInsets.all(8)),
      texts: ['Letters', 'Sent', 'Labels', 'Ada'],
      hasMargin: true,
    ),
    'navigationItem': ThemePart(
      'navigation bar',
      usual: Style(
        minHeight: 52,
        padding: EdgeInsets.symmetric(horizontal: 2, vertical: 5),
      ),
    ),
    'navigationIndicator': ThemePart(
      'navigation bar',
      kind: PartKind.indicator,
      textsIn: {
        'navigation rail': ['Home'],
      },
      slides: true,
    ),

    // Commands
    'menuBar': ThemePart('menu bar', texts: ['File', 'Edit'], hasMargin: true),
    'menuBarItem': ThemePart(
      'menu bar',
      usual: Style(
        minHeight: 32,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      texts: ['File'],
    ),
    'commandPalette': ThemePart(
      'command palette, open',
      usual: Style(maxWidth: 560, maxHeight: 440, padding: EdgeInsets.all(4)),
      texts: ['Copy', 'Lake.jpg', 'May', 'Photos'],
    ),
    // As in a text field, the 8 above and below the text scroll with it.
    'commandField': ThemePart(
      'command palette',
      usual: Style(
        minHeight: 44,
        padding: EdgeInsetsDirectional.symmetric(horizontal: 8),
      ),
      texts: ['What now?'],
    ),
    'commandGroup': ThemePart(
      'command palette',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 12)),
      texts: ['Team'],
    ),
    'crumb': ThemePart(
      'breadcrumb',
      usual: Style(padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
      texts: ['Files', 'Pictures', 'Summer'],
    ),
    'pageButton': ThemePart(
      'pagination',
      usual: Style(minWidth: 36, minHeight: 36, padding: EdgeInsets.all(4)),
      texts: ['2', '3'],
    ),
    'pageDot': ThemePart(
      'page dots',
      kind: PartKind.mark,
      usual: Style(width: 8, height: 8),
    ),
    'stepMark': ThemePart(
      'steps',
      kind: PartKind.mark,
      usual: Style(width: 28, height: 28),
      texts: ['2', '3'],
    ),
    'stepLabel': ThemePart(
      'steps',
      kind: PartKind.text,
      texts: ['Cart', 'Address', 'Payment'],
    ),
    'stepLine': ThemePart(
      'steps',
      kind: PartKind.fill,
      usual: Style(height: 2),
    ),
  },
  moves: {
    'page': (_show(1), _show(0)),
    'app bar': (_show(1), _show(0)),
    'large app bar': (_show(1), _show(0)),
    'app shell with a bar': (tapOn('Search'), tapOn('Home')),
    'app shell with a rail': (tapOn('Search'), tapOn('Home')),
    'app shell with a drawer': (tapOn('Search'), tapOn('Home')),
    'app shell with a menu, and a badge in its bar': (_show(1), _show(0)),
    'app shell with a menu, and a badge in its rail': (_show(1), _show(0)),
    'app shell with a menu, and a badge in its drawer': (_show(1), _show(0)),
    'app shell that gets a rail': (_show(1), _show(0)),
    'app shell that gets a drawer': (_show(1), _show(0)),
    'tabs': (tapOn('Albums'), tapOn('Songs')),
    'vertical tabs': (tapOn('Albums'), tapOn('Songs')),
    'navigation bar': (tapOn('Search'), tapOn('Home')),
    'navigation rail': (tapOn('Search'), tapOn('Home')),
    'navigation drawer': (tapOn('Family'), tapOn('Inbox')),
    'breadcrumb': (tapOn('Files'), _show(2)),
    'pagination': (tapOn('3'), tapOn('1')),
    'page dots': (tapAt(260, 210), tapAt(160, 210)),
    'steps': (_show(2), tapOn('Address')),
    'vertical steps': (_show(2), tapOn('Address')),
  },
  size: const Size(360, 280),
);
