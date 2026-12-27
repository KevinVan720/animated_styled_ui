// The keys of a text field, wherever it is.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  void nothing([Object? _]) {}

  /// Something that opens in front of the page, with a field in it.
  Widget opens(void Function(BuildContext context, WidgetBuilder field) open) =>
      Builder(
        builder: (context) => StyledButton(
          onPressed: () => open(context, (_) => const _Field()),
          child: const Text('Open'),
        ),
      );

  final places = <String, Widget Function(Widget field)>{
    'a page': (field) => field,
    'a card': (field) => StyledCard(onPressed: nothing, child: field),
    'a list row': (field) => StyledListTile(
      title: const Text('Name'),
      trailing: SizedBox(width: 200, child: field),
      onPressed: nothing,
    ),
    'a disclosure': (field) =>
        StyledDisclosure(title: 'More', initiallyExpanded: true, child: field),
    'a context menu': (field) => StyledContextMenu(
      items: [StyledMenuItem(label: 'One', onPressed: nothing)],
      child: field,
    ),
    'something with a hover card': (field) => StyledHoverCard(
      builder: (context) => const Text('About it'),
      child: field,
    ),
    'something with a tooltip': (field) =>
        StyledTooltip(message: 'About it', child: field),
    'a popover': (field) => StyledPopover(
      builder: (context, close) => SizedBox(width: 200, child: field),
      child: const Text('Open'),
    ),
    'a dialog': (field) => opens(
      (context, field) => showStyledDialog<void>(
        context: context,
        title: 'Name',
        builder: field,
      ),
    ),
    'a bottom sheet': (field) => opens(
      (context, field) =>
          showStyledBottomSheet<void>(context: context, builder: field),
    ),
    'a side sheet': (field) => opens(
      (context, field) =>
          showStyledSideSheet<void>(context: context, builder: field),
    ),
    'a carousel': (field) =>
        StyledCarousel(itemCount: 3, itemBuilder: (context, i) => field),
    'a scroll area': (field) =>
        StyledScrollArea(child: SizedBox(height: 2000, child: field)),
    'a split view': (field) =>
        StyledSplitView(first: field, second: const Text('Second')),
    'a row with swipe actions': (field) => StyledSwipeActions(
      endActions: [StyledSwipeAction(label: 'Delete', onPressed: nothing)],
      child: field,
    ),
    'a reorderable list': (field) => StyledReorderableList<String>(
      items: const ['A', 'B'],
      labelOf: (item) => item,
      onReorder: (from, to) {},
      itemBuilder: (context, item, grip) => item == 'A' ? field : Text(item),
    ),
    'a table': (field) => StyledTable(
      columns: const [StyledTableColumn(label: 'Name')],
      rows: [
        [field],
      ],
    ),
    'a timeline': (field) => StyledTimeline(
      entries: [StyledTimelineEntry(title: const Text('Now'), child: field)],
    ),
    'a message': (field) => StyledMessageBubble(text: 'Hi', child: field),
    'a toolbar': (field) => StyledToolbar(
      children: [
        StyledButton(onPressed: nothing, child: const Text('Pen')),
        SizedBox(width: 200, child: field),
        StyledButton(onPressed: nothing, child: const Text('Brush')),
      ],
    ),
    'a list that can be pulled': (field) => StyledRefreshIndicator(
      onRefresh: () async {},
      child: ListView(children: [field]),
    ),
    'a tour': (field) => StyledTour(
      steps: const [],
      step: null,
      onStepChanged: nothing,
      child: field,
    ),
    'a drawer': (field) => StyledNavigationDrawer(
      destinations: const [
        StyledDestination(label: 'Home', icon: StyledGlyph(RawGlyph.menu)),
      ],
      selectedIndex: 0,
      onDestinationSelected: nothing,
      header: field,
    ),
    'an app shell': (field) => StyledAppShell(
      destinations: const [
        StyledDestination(label: 'Home', icon: StyledGlyph(RawGlyph.menu)),
        StyledDestination(label: 'More', icon: StyledGlyph(RawGlyph.close)),
      ],
      selectedIndex: 0,
      onDestinationSelected: nothing,
      body: field,
    ),
  };

  for (final MapEntry(key: place, value: around) in places.entries) {
    testWidgets('The arrow keys move the cursor in $place', (tester) async {
      await tester.pumpWidget(app(around(const _Field())));
      await tester.pumpAndSettle();
      if (find.text('Open').evaluate().isNotEmpty) {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
      }
      final field = find.byType(EditableText).first;
      await tester.tap(field);
      await tester.enterText(field, 'one two');
      await tester.pumpAndSettle();
      TextSelection selection() =>
          tester.widget<EditableText>(field).controller.selection;

      for (final (key, offset) in const [
        (LogicalKeyboardKey.arrowLeft, 6),
        (LogicalKeyboardKey.arrowLeft, 5),
        (LogicalKeyboardKey.arrowRight, 6),
        (LogicalKeyboardKey.arrowUp, 0),
        (LogicalKeyboardKey.arrowDown, 7),
        // At an end, it stays there.
        (LogicalKeyboardKey.arrowRight, 7),
      ]) {
        if (await tester.pressKeyInField(key)) {
          expect(selection().baseOffset, offset);
        }
      }
      expect(
        tester.widget<EditableText>(field).focusNode.hasPrimaryFocus,
        isTrue,
      );
    });
  }
}

class _Field extends StatelessWidget {
  const _Field();

  @override
  Widget build(BuildContext context) => const StyledTextField();
}
