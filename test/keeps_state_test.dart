@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// Something of an app that has a state, such as a video or a field.
class _Inside extends StatefulWidget {
  const _Inside();

  @override
  State<_Inside> createState() => _InsideState();
}

class _InsideState extends State<_Inside> {
  static int created = 0;

  @override
  void initState() {
    super.initState();
    created++;
  }

  @override
  Widget build(BuildContext context) => const Text('x');
}

void _nothing() {}
void _ignore(Object? value) {}

const _green = Style(color: green);
const _icon = Text('i');
const _tile = StyledListTile(title: Text('Row'));

/// Each component around something, and then what can change about it.
final _components = <String, List<Widget Function(Widget inside)>>{
  'button': [
    (inside) => StyledButton(onPressed: _nothing, child: inside),
    (inside) => StyledButton(onPressed: null, child: inside),
    (inside) => StyledButton(onPressed: _nothing, icon: _icon, child: inside),
    (inside) => StyledButton(onPressed: _nothing, style: _green, child: inside),
    (inside) =>
        StyledButton(onPressed: _nothing, semanticLabel: 'Send', child: inside),
  ],
  'icon of a button': [
    (inside) => StyledButton(
      onPressed: _nothing,
      icon: inside,
      child: const Text('Save'),
    ),
    (inside) =>
        StyledButton(onPressed: null, icon: inside, child: const Text('Save')),
    (inside) => StyledButton(
      onPressed: _nothing,
      icon: inside,
      child: const Text('Save all'),
    ),
  ],
  'icon button': [
    (inside) => StyledIconButton(
      onPressed: _nothing,
      semanticLabel: 'Like',
      icon: inside,
    ),
    (inside) =>
        StyledIconButton(onPressed: null, semanticLabel: 'Like', icon: inside),
    (inside) => StyledIconButton(
      onPressed: _nothing,
      semanticLabel: 'Like',
      selected: true,
      icon: inside,
    ),
    (inside) => StyledIconButton(
      onPressed: _nothing,
      semanticLabel: 'Like',
      showTooltip: false,
      icon: inside,
    ),
  ],
  'floating button': [
    (inside) => StyledButton.floating(
      onPressed: _nothing,
      semanticLabel: 'New',
      icon: inside,
    ),
    (inside) => StyledButton.floating(
      onPressed: _nothing,
      icon: inside,
      child: const Text('New'),
    ),
  ],
  'toggle': [
    (inside) =>
        StyledToggle(selected: false, onChanged: _ignore, child: inside),
    (inside) => StyledToggle(selected: true, onChanged: _ignore, child: inside),
    (inside) => StyledToggle(selected: true, onChanged: null, child: inside),
    (inside) => StyledToggle(
      selected: false,
      onChanged: _ignore,
      semanticLabel: 'Bold',
      child: inside,
    ),
  ],
  'link': [
    (inside) => StyledLink(onPressed: _nothing, child: inside),
    (inside) => StyledLink(onPressed: null, child: inside),
    (inside) =>
        StyledLink(onPressed: _nothing, semanticLabel: 'Help', child: inside),
  ],
  'icon of a chip': [
    (inside) => StyledChip(label: 'Garden', icon: inside),
    (inside) => StyledChip(label: 'Garden', icon: inside, onSelected: _ignore),
    (inside) => StyledChip(
      label: 'Garden',
      icon: inside,
      selected: true,
      onSelected: _ignore,
    ),
    (inside) => StyledChip(label: 'Garden', icon: inside, onDeleted: _nothing),
  ],
  'icon of a tag': [
    (inside) => StyledTag(label: 'New', icon: inside),
    (inside) => StyledTag(label: 'Old', icon: inside, tone: StyledTone.success),
  ],
  'badge': [
    (inside) => StyledBadge(count: 3, child: inside),
    (inside) => StyledBadge(count: 0, child: inside),
    (inside) => StyledBadge(child: inside),
    (inside) => StyledBadge(count: 120, child: inside),
    (inside) => StyledBadge(count: 3, semanticLabel: 'New', child: inside),
  ],
  'avatar': [
    (inside) => StyledAvatar(name: 'Ada', child: inside),
    (inside) => StyledAvatar(name: 'Ben', size: 60, child: inside),
  ],
  'card': [
    (inside) => StyledCard(child: inside),
    (inside) => StyledCard(onPressed: _nothing, child: inside),
    (inside) => StyledCard(onPressed: _nothing, selected: true, child: inside),
    (inside) => StyledCard(style: _green, child: inside),
  ],
  for (final MapEntry(key: part, value: put)
      in <String, StyledListTile Function(Widget, {required int turn})>{
        'title': (inside, {required turn}) => _tileWith(turn, title: inside),
        'subtitle': (inside, {required turn}) =>
            _tileWith(turn, subtitle: inside),
        'leading': (inside, {required turn}) =>
            _tileWith(turn, leading: inside),
        'trailing': (inside, {required turn}) =>
            _tileWith(turn, trailing: inside),
      }.entries)
    '$part of a list tile': [
      for (var turn = 0; turn < 7; turn++) (inside) => put(inside, turn: turn),
    ],
  'list section': [
    (inside) => StyledListSection(children: [inside, _tile]),
    (inside) =>
        StyledListSection(headerText: 'Header', children: [inside, _tile]),
    (inside) => StyledListSection(
      footerText: 'Footer',
      children: [inside, _tile, _tile],
    ),
    (inside) => StyledListSection(children: [inside]),
  ],
  'trailing of a section header': [
    (inside) => StyledSectionHeader(title: 'Albums', trailing: inside),
    (inside) => StyledSectionHeader(title: 'All albums', trailing: inside),
  ],
  'disclosure': [
    (inside) => StyledDisclosure(title: 'More', expanded: true, child: inside),
    (inside) => StyledDisclosure(title: 'More', expanded: false, child: inside),
    (inside) => StyledDisclosure(
      title: 'Less',
      expanded: true,
      enabled: false,
      leading: _icon,
      child: inside,
    ),
  ],
  'field': [
    (inside) => StyledField(child: inside),
    (inside) => StyledField(labelText: 'Name', child: inside),
    (inside) =>
        StyledField(labelText: 'Name', errorText: 'Missing', child: inside),
    (inside) =>
        StyledField(helperText: 'Your name', enabled: false, child: inside),
    (inside) => StyledField(semanticLabel: 'Name', child: inside),
  ],
  'label of a checkbox': [
    (inside) => StyledCheckbox(value: false, onChanged: _ignore, label: inside),
    (inside) => StyledCheckbox(value: true, onChanged: _ignore, label: inside),
    (inside) => StyledCheckbox(value: null, onChanged: null, label: inside),
    (inside) => StyledCheckbox(
      value: true,
      isError: true,
      onChanged: _ignore,
      label: inside,
    ),
    (inside) => StyledCheckbox(
      value: false,
      onChanged: _ignore,
      semanticLabel: 'All',
      label: inside,
    ),
  ],
  'label of a radio button': [
    for (final (chosen, semanticLabel) in const [
      (null, null),
      (1, null),
      (null, 'One'),
    ])
      (inside) => RadioGroup<int>(
        groupValue: chosen,
        onChanged: _ignore,
        child: StyledRadio(
          value: 1,
          semanticLabel: semanticLabel,
          label: inside,
        ),
      ),
  ],
  'leading of a select': [
    (inside) => StyledSelect<int>(
      options: const {1: 'One'},
      value: 1,
      onChanged: _ignore,
      leading: inside,
    ),
    (inside) => StyledSelect<int>(
      options: const {1: 'One'},
      value: null,
      onChanged: null,
      labelText: 'Number',
      hintText: 'Choose one',
      errorText: 'Missing',
      leading: inside,
    ),
    (inside) => StyledSelect<int>(
      options: const {1: 'One'},
      value: 1,
      onChanged: _ignore,
      semanticLabel: 'Number',
      leading: inside,
    ),
  ],
  'label of a switch': [
    (inside) => StyledSwitch(value: false, onChanged: _ignore, label: inside),
    (inside) => StyledSwitch(value: true, onChanged: _ignore, label: inside),
    (inside) => StyledSwitch(value: true, onChanged: null, label: inside),
    (inside) => StyledSwitch(
      value: false,
      onChanged: _ignore,
      semanticLabel: 'All',
      label: inside,
    ),
  ],
  'skeleton': [
    (inside) => StyledSkeleton(height: 20, child: inside),
    (inside) => StyledSkeleton(lines: 2, child: inside),
    (inside) =>
        StyledSkeleton(height: 20, semanticLabel: 'Wait', child: inside),
  ],
  'tooltip': [
    (inside) => StyledTooltip(message: 'Hello', child: inside),
    (inside) => StyledTooltip(message: 'Goodbye', child: inside),
  ],
  'hover card': [
    (inside) => StyledHoverCard(
      builder: (context) => const Text('More'),
      child: inside,
    ),
    (inside) => StyledHoverCard(
      builder: (context) => const Text('Less'),
      child: inside,
    ),
  ],
  'button of a popover': [
    (inside) => StyledPopover(
      builder: (context, close) => const Text('More'),
      child: inside,
    ),
    (inside) => StyledPopover(
      builder: (context, close) => const Text('Less'),
      style: _green,
      child: inside,
    ),
  ],
  'menu button': [
    (inside) => StyledMenuButton(items: _items, child: inside),
    (inside) => StyledMenuButton(items: const [], child: inside),
  ],
  'context menu': [
    (inside) => StyledContextMenu(items: _items, child: inside),
    (inside) => StyledContextMenu(items: const [], child: inside),
    (inside) => StyledContextMenu(
      items: _items,
      semanticLabel: 'A picture',
      mergeSemantics: true,
      child: inside,
    ),
  ],
  'split button': [
    (inside) =>
        StyledSplitButton(onPressed: _nothing, items: _items, child: inside),
    (inside) =>
        StyledSplitButton(onPressed: null, items: _items, child: inside),
    (inside) => StyledSplitButton(
      onPressed: _nothing,
      items: _items,
      icon: _icon,
      child: inside,
    ),
    (inside) => StyledSplitButton(
      onPressed: _nothing,
      semanticLabel: 'Save',
      items: _items,
      child: inside,
    ),
  ],
  'split view': [
    for (final axis in Axis.values)
      (inside) => SizedBox(
        height: 300,
        child: StyledSplitView(
          axis: axis,
          first: inside,
          second: const Text('Second'),
        ),
      ),
  ],
  'second part of a split view': [
    for (final axis in Axis.values)
      (inside) => SizedBox(
        height: 300,
        child: StyledSplitView(
          axis: axis,
          first: const Text('First'),
          second: inside,
        ),
      ),
  ],
  'page in a scaffold': [
    (inside) => _sized(StyledScaffold(body: inside)),
    (inside) => _sized(
      StyledScaffold(
        appBar: const StyledAppBar(title: 'Page'),
        body: inside,
      ),
    ),
    (inside) => _sized(
      StyledScaffold(
        body: inside,
        footer: const Text('Footer'),
        floatingButton: StyledButton.floating(
          onPressed: _nothing,
          semanticLabel: 'New',
          icon: _icon,
        ),
      ),
    ),
  ],
  'page in an app shell': [
    (inside) => _sized(_shell(inside)),
    (inside) => _sized(_shell(inside, showNavigation: false)),
    (inside) => _sized(_shell(inside, header: const Text('Header'))),
    (inside) => _sized(_shell(inside, extendBody: true)),
  ],
  'scroll area': [
    (inside) => _sized(
      StyledScrollArea(child: Column(children: [inside, ..._rows(30)])),
    ),
    (inside) => _sized(
      StyledScrollArea(
        thumbVisibility: true,
        child: Column(children: [inside]),
      ),
    ),
    (inside) => _sized(
      StyledScrollArea(
        semanticLabel: 'Names',
        child: Column(children: [inside, ..._rows(30)]),
      ),
    ),
  ],
  'refresh indicator': [
    (inside) => _sized(
      StyledRefreshIndicator(
        onRefresh: () async {},
        child: ListView(children: [inside]),
      ),
    ),
  ],
  'carousel': [
    (inside) => StyledCarousel(
      itemCount: 3,
      itemBuilder: (context, index) => index == 0 ? inside : const Text('y'),
    ),
    (inside) =>
        StyledCarousel(itemCount: 1, itemBuilder: (context, index) => inside),
    (inside) => StyledCarousel(
      itemCount: 3,
      semanticLabel: 'Pictures',
      itemBuilder: (context, index) => index == 0 ? inside : const Text('y'),
    ),
  ],
  'reorderable list': [
    (inside) => StyledReorderableList<int>(
      items: const [1, 2],
      labelOf: (item) => '$item',
      onReorder: (from, to) {},
      itemBuilder: (context, item, grip) =>
          Row(children: [grip, if (item == 1) inside else const Text('y')]),
    ),
    (inside) => StyledReorderableList<int>(
      items: const [2, 1],
      labelOf: (item) => '$item',
      onReorder: (from, to) {},
      itemBuilder: (context, item, grip) =>
          Row(children: [grip, if (item == 1) inside else const Text('y')]),
    ),
  ],
  'swipe actions': [
    (inside) => StyledSwipeActions(endActions: _swipe, child: inside),
    (inside) => StyledSwipeActions(startActions: _swipe, child: inside),
    (inside) => StyledSwipeActions(child: inside),
  ],
  'table': [
    for (final names in const [
      ['A', 'B'],
      ['A', 'C'],
    ])
      (inside) => StyledTable(
        columns: [for (final name in names) StyledTableColumn(label: name)],
        rows: [
          [inside, const Text('1')],
          const [Text('2'), Text('3')],
        ],
      ),
  ],
  'data table': [
    for (final (selected, sort) in const [
      (<int>{}, null),
      ({1}, null),
      ({1}, StyledDataSort(0)),
    ])
      (inside) => _sized(
        StyledDataTable<int>(
          rows: const [1, 2],
          rowId: (row) => row,
          selected: selected,
          onSelectedChanged: _ignore,
          sort: sort,
          onSortChanged: _ignore,
          columns: [
            StyledDataColumn(
              label: 'A',
              textOf: (row) => '$row',
              sortKey: (row) => row,
              cellBuilder: (context, row) =>
                  row == 1 ? inside : const Text('y'),
            ),
            StyledDataColumn(label: 'B', textOf: (row) => '$row'),
          ],
        ),
      ),
  ],
  'description list': [
    (inside) => StyledDescriptionList(
      items: [
        StyledDescription(
          key: const ValueKey('name'),
          term: 'Names (1)',
          description: inside,
        ),
      ],
    ),
    (inside) => StyledDescriptionList(
      items: [
        StyledDescription(
          key: const ValueKey('name'),
          term: 'Names (2)',
          description: inside,
        ),
        const StyledDescription(term: 'Age', description: Text('3')),
      ],
    ),
  ],
  'timeline': [
    (inside) => StyledTimeline(entries: [StyledTimelineEntry(title: inside)]),
    (inside) => StyledTimeline(
      entries: [
        StyledTimelineEntry(
          title: inside,
          timeText: 'Today',
          icon: _icon,
          child: const Text('More'),
        ),
        const StyledTimelineEntry(title: Text('Start')),
      ],
    ),
  ],
  'message bubble': [
    (inside) => StyledMessageBubble(text: 'Hi', child: inside),
    (inside) => StyledMessageBubble(
      text: 'Hi',
      outgoing: true,
      sender: 'Ada',
      child: inside,
    ),
    (inside) => StyledMessageBubble(text: 'Hello', child: inside),
  ],
  'action of a status view': [
    (inside) => StyledStatusView(title: 'Sent', actions: [inside]),
    (inside) => StyledStatusView(
      title: 'Sent again',
      icon: _icon,
      message: 'Thank you',
      actions: [inside],
    ),
  ],
  'action of a banner': [
    (inside) => StyledBanner(message: 'Offline', actions: [inside]),
    (inside) => StyledBanner(
      title: 'Oh',
      message: 'Still offline',
      tone: StyledTone.error,
      icon: _icon,
      onDismissed: _nothing,
      actions: [inside],
    ),
  ],
  'leading of a text field': [
    (inside) => StyledTextField(leading: inside),
    (inside) => StyledTextField(
      leading: inside,
      labelText: 'Name',
      errorText: 'Missing',
      hintText: 'Ada',
      trailing: _icon,
    ),
    (inside) => StyledTextField(leading: inside, enabled: false),
    (inside) => StyledTextField(leading: inside, semanticLabel: 'Name'),
  ],
  'trailing of a text field': [
    (inside) => StyledTextField(trailing: inside),
    (inside) => StyledTextField(
      trailing: inside,
      labelText: 'Name',
      errorText: 'Missing',
      leading: _icon,
      suffixText: 'kg',
    ),
    (inside) => StyledTextField(trailing: inside, maxLines: 3),
  ],
  'option of a segmented button': [
    for (final value in const [1, 2])
      (inside) => StyledSegmentedButton<int>(
        options: {1: inside, 2: const Text('Two')},
        value: value,
        onChanged: _ignore,
      ),
    (inside) => StyledSegmentedButton<int>(
      options: {1: inside, 2: const Text('Two'), 3: const Text('Three')},
      value: 1,
      onChanged: null,
    ),
    (inside) => StyledSegmentedButton<int>(
      options: {1: inside, 2: const Text('Two')},
      value: 1,
      onChanged: _ignore,
      semanticLabel: 'Number',
    ),
  ],
  'option of a toggle group': [
    for (final values in const [
      <int>{},
      {1},
    ])
      (inside) => StyledToggleGroup<int>(
        options: {1: inside, 2: const Text('Two')},
        values: values,
        onChanged: _ignore,
      ),
    (inside) => StyledToggleGroup<int>(
      options: {1: inside, 2: const Text('Two')},
      values: const {},
      onChanged: _ignore,
      semanticLabel: 'Numbers',
    ),
  ],
  'tab': [
    for (final index in const [0, 1])
      (inside) => StyledTabBar(
        tabs: [
          StyledTab(label: 'A', child: inside),
          const StyledTab(label: 'B'),
        ],
        selectedIndex: index,
        onChanged: _ignore,
      ),
  ],
  'icon of a tab': [
    for (final index in const [0, 1])
      (inside) => StyledTabBar(
        tabs: [
          StyledTab(label: 'A', icon: inside),
          const StyledTab(label: 'B'),
        ],
        selectedIndex: index,
        onChanged: _ignore,
      ),
  ],
  'toolbar': [
    (inside) => StyledToolbar(children: [inside, const Text('B')]),
    (inside) => StyledToolbar(children: [inside]),
    (inside) => StyledToolbar(
      semanticLabel: 'Tools',
      children: [inside, const Text('B')],
    ),
  ],
  'progress ring': [
    (inside) => StyledProgressRing(value: 0.3, child: inside),
    (inside) => StyledProgressRing(value: null, child: inside),
    (inside) => StyledProgressRing(value: 1, child: inside),
    (inside) =>
        StyledProgressRing(value: 1, semanticLabel: 'Upload', child: inside),
  ],
  'button in an app bar': [
    (inside) => StyledAppBar(title: 'Page', actions: [inside]),
    (inside) => StyledAppBar(
      title: 'Page',
      subtitle: 'More',
      isLarge: true,
      actions: [inside],
    ),
  ],
  'label of a separator': [
    (inside) => StyledSeparator(label: inside),
    (inside) => StyledSeparator(label: inside, indent: 20),
  ],
  'caption of a picture': [
    (inside) => StyledMedia(image: null, semanticLabel: 'A', caption: inside),
    (inside) => StyledMedia(
      image: null,
      semanticLabel: 'A',
      aspectRatio: 1,
      caption: inside,
    ),
  ],
  'swap': [
    _swapOf,
    (inside) => _swapOf(inside, alignment: Alignment.topLeft),
    (inside) => _swapOf(inside, style: _green),
    (inside) => _swapOf(inside, style: const Style(margin: EdgeInsets.all(9))),
    (inside) =>
        _swapOf(inside, style: const Style(clipBehavior: Clip.hardEdge)),
  ],
  'animated row': [
    (inside) => _rowsWith(inside, const [1, 2]),
    (inside) => _rowsWith(inside, const [1]),
    (inside) => _rowsWith(inside, const [2, 1]),
    (inside) => _rowsWith(inside, const [3, 2, 1, 4], spacing: 8),
    (inside) => _rowsWith(inside, const [1, 2], style: _green),
  ],
  'followed list': [
    _followed,
    (inside) => _followed(inside, newCount: 3),
    (inside) => _followed(inside, style: _green),
    (inside) => _followed(inside, alignment: Alignment.topRight),
  ],
  'page with a tour': [
    for (final step in const [null, 0, 1])
      (inside) => StyledTour(
        steps: const [
          StyledTourStep(title: 'One'),
          StyledTourStep(title: 'Two'),
        ],
        step: step,
        onStepChanged: _ignore,
        child: inside,
      ),
  ],
};

StyledSwap<int> _swapOf(
  Widget inside, {
  AlignmentGeometry? alignment,
  Style? style,
}) => StyledSwap(
  value: 1,
  alignment: alignment,
  style: style,
  builder: (context, value) => inside,
);

/// Some rows, with something else in the first one.
StyledAnimatedRows<int> _rowsWith(
  Widget inside,
  List<int> items, {
  double spacing = 0,
  Style? style,
}) => StyledAnimatedRows(
  items: items,
  spacing: spacing,
  style: style,
  itemBuilder: (context, item) => item == 1 ? inside : Text('Row $item'),
);

/// A list with something at its end.
Widget _followed(
  Widget inside, {
  int newCount = 0,
  Alignment alignment = Alignment.bottomCenter,
  Style? style,
}) => _sized(
  Builder(
    builder: (context) {
      final controller = PrimaryScrollController.of(context);
      return StyledFollowEnd(
        controller: controller,
        newCount: newCount,
        alignment: alignment,
        style: style,
        child: SingleChildScrollView(
          controller: controller,
          child: Column(children: [..._rows(30), inside]),
        ),
      );
    },
  ),
);

const _items = [StyledMenuItem(label: 'Copy', onPressed: _nothing)];
const _swipe = [StyledSwipeAction(label: 'Delete', onPressed: _nothing)];

Iterable<Widget> _rows(int count) => [
  for (var number = 1; number <= count; number++) Text('Row $number'),
];

Widget _sized(Widget child) => SizedBox(height: 300, child: child);

Widget _shell(
  Widget body, {
  bool showNavigation = true,
  bool extendBody = false,
  Widget? header,
}) => StyledAppShell(
  destinations: const [
    StyledDestination(label: 'Home', icon: _icon),
    StyledDestination(label: 'Saved', icon: _icon),
  ],
  selectedIndex: 0,
  onDestinationSelected: _ignore,
  showNavigation: showNavigation,
  extendBody: extendBody,
  header: header,
  body: body,
);

StyledListTile _tileWith(
  int turn, {
  Widget title = const Text('Garden'),
  Widget? subtitle,
  Widget? leading,
  Widget? trailing,
}) => StyledListTile(
  title: title,
  subtitle: subtitle ?? (turn == 1 ? const Text('12 pictures') : null),
  leading: leading ?? (turn == 2 ? _icon : null),
  trailing: trailing ?? (turn == 3 ? _icon : null),
  onPressed: turn >= 4 ? _nothing : null,
  selected: turn == 5,
  enabled: turn != 6,
);

/// What can change around a component.
final _around = <String, Widget Function(Widget child)>{
  'nothing': app,
  'a theme': (child) => app(
    theme: const StyledThemeData(accentColor: blue, cornerRadius: 20),
    child,
  ),
  'other sizes': (child) =>
      app(theme: const StyledThemeData(density: RawDensity.compact), child),
  'the dark': (child) => app(isDark: true, child),
  'large letters': (child) => app(textScale: 2, child),
  'less motion': (child) => app(disableAnimations: true, child),
};

void main() {
  Future<void> wait(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(seconds: 2));
  }

  for (final MapEntry(key: name, value: turns) in _components.entries) {
    testWidgets('What an app puts into a $name keeps its state', (
      tester,
    ) async {
      tester.resize(const Size(700, 700));
      final lost = <String>[];
      Future<void> step(String change, Future<void> Function() change_) async {
        _InsideState.created = 0;
        await change_();
        await wait(tester);
        if (_InsideState.created != 0) lost.add(change);
      }

      Widget build(int turn) => turns[turn](const _Inside());
      await tester.pumpWidget(app(build(0)));
      await wait(tester);
      final inside = find.byType(_Inside, skipOffstage: false);
      expect(inside, findsOne);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await step('the mouse', () => mouse.moveTo(tester.getCenter(inside)));
      await step('a press', () => mouse.down(tester.getCenter(inside)));
      await step('the end of a press', () async {
        await mouse.up();
        await mouse.moveTo(Offset.zero);
      });
      await step('the focus', () async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      });
      await step('escape', () async {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      });
      for (final MapEntry(key: change, value: around) in _around.entries) {
        await step(change, () => tester.pumpWidget(around(build(0))));
      }
      for (final width in [300.0, 1000.0, 1400.0, 700.0]) {
        await step('a width of $width', () async {
          tester.resize(Size(width, 700));
        });
      }
      for (var turn = 1; turn < turns.length; turn++) {
        await step('change $turn', () => tester.pumpWidget(app(build(turn))));
        await step('the way back from $turn', () {
          return tester.pumpWidget(app(build(0)));
        });
      }
      expect(tester.takeException(), isNull);
      expect(lost, isEmpty);
    });
  }
}
