import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../drawn.dart';
import '../group.dart';

/// Everything in front of a page.
final overlays = Group(
  onPage: {
    'menu button': () => StyledMenuButton(
      items: [
        StyledMenuItem(label: 'Rename', onPressed: () {}),
        StyledMenuItem(label: 'Delete', onPressed: () {}, startsGroup: true),
      ],
      child: const Text('More'),
    ),
    'secondary menu button': () => StyledMenuButton.secondary(
      items: [
        StyledMenuItem(label: 'By name', onPressed: () {}, selected: true),
        StyledMenuItem(label: 'By date', onPressed: () {}),
      ],
      child: const Text('Sort'),
    ),
    'plain menu button': () => StyledMenuButton.plain(
      semanticLabel: 'Actions',
      items: [StyledMenuItem(label: 'Share', onPressed: () {})],
      child: const Icon(IconData(0x22EE)),
    ),
    'disabled menu button': () =>
        const StyledMenuButton(items: [], child: Text('Empty')),
    'secondary popover': () => StyledPopover.secondary(
      builder: (context, close) => const Text('It is on its way.'),
      child: const Text('Where is it?'),
    ),
    'popover': () => StyledPopover(
      builder: (context, close) =>
          StyledButton(onPressed: close, child: const Text('Done')),
      child: const Text('Filter'),
    ),
    'tooltip': () => StyledTooltip(
      message: 'Undo the last change',
      child: StyledButton(
        onPressed: () {},
        semanticLabel: 'Undo',
        child: const Icon(IconData(0x21B6)),
      ),
    ),
    'menu button with an icon': () => StyledMenuButton.icon(
      semanticLabel: 'More',
      items: [
        StyledMenuItem(
          label: 'Save',
          onPressed: () {},
          icon: const StyledGlyph(RawGlyph.check),
          shortcut: const SingleActivator(
            LogicalKeyboardKey.keyS,
            control: true,
          ),
        ),
      ],
    ),
    'floating menu button': () => StyledMenuButton.floating(
      icon: const StyledGlyph(RawGlyph.add),
      semanticLabel: 'Add',
      items: [
        StyledMenuItem(label: 'New note', onPressed: () {}),
        StyledMenuItem(label: 'New photo', onPressed: () {}),
      ],
    ),
    'floating popover': () => StyledPopover.floating(
      icon: const StyledGlyph(RawGlyph.add),
      builder: (context, close) =>
          StyledButton(onPressed: close, child: const Text('Send')),
      child: const Text('Compose'),
    ),
    'hover card': () => StyledHoverCard(
      builder: (context) => const Text('Designer in Toronto'),
      child: StyledButton.plain(onPressed: () {}, child: const Text('Mara')),
    ),
    'context menu': () => StyledContextMenu(
      items: [
        StyledMenuItem(
          label: 'Copy',
          onPressed: () {},
          shortcut: const SingleActivator(
            LogicalKeyboardKey.keyC,
            control: true,
          ),
        ),
        StyledMenuItem(label: 'Pinned', onPressed: () {}, selected: true),
        StyledMenuItem(
          label: 'Remove',
          onPressed: () {},
          startsGroup: true,
          isDestructiveAction: true,
        ),
      ],
      style: const Style(padding: EdgeInsets.all(16), color: Color(0x33808080)),
      child: const Text('A long press'),
    ),
    'context menu of a button': () => StyledContextMenu(
      items: [StyledMenuItem(label: 'Share', onPressed: () {})],
      mergeSemantics: true,
      child: StyledButton.secondary(
        onPressed: () {},
        child: const Text('Lake.jpg'),
      ),
    ),
    'tour': () => Keeper<(GlobalKey, int?)>(
      (GlobalKey(), null),
      builder: (value, onChanged) {
        final (button, step) = value;
        return StyledTour(
          step: step,
          onStepChanged: (step) => onChanged((button, step)),
          steps: [
            StyledTourStep(
              target: button,
              title: 'Your first trip',
              message: 'It starts here.',
            ),
            const StyledTourStep(title: 'All set'),
          ],
          child: StyledButton(
            key: button,
            onPressed: () => onChanged((button, 0)),
            child: const Text('Show me'),
          ),
        );
      },
    ),
  },
  inFront: {
    'menu': Opening(
      tapOn('More'),
      opener: 'menu button',
      part: 'menu',
      text: 'Rename',
    ),
    'context menu, open': Opening(
      (tester) => tester.longPress(find.text('A long press')),
      opener: 'context menu',
      part: 'menu',
      text: 'Copy',
    ),
    'popover': Opening(
      tapOn('Filter'),
      opener: 'popover',
      part: 'popover',
      text: 'Done',
    ),
    'secondary popover, open': Opening(
      tapOn('Where is it?'),
      opener: 'secondary popover',
      part: 'popover',
      text: 'It is on its way.',
    ),
    'menu that was a button': Opening(
      (tester) => tester.tap(find.byType(StyledMenuButton)),
      opener: 'floating menu button',
      part: 'menu',
      text: 'New note',
    ),
    'popover that was a button': Opening(
      tapOn('Compose'),
      opener: 'floating popover',
      part: 'popover',
      text: 'Send',
    ),
    'hover card, open': Opening(
      (tester) => tester.longPress(find.text('Mara')),
      opener: 'hover card',
      part: 'hoverCard',
      text: 'Designer in Toronto',
      close: tapAt(5, 5),
    ),
    'tooltip': Opening(
      (tester) => tester.longPress(find.byType(StyledTooltip)),
      opener: 'tooltip',
      part: 'tooltip',
      text: 'Undo the last change',
    ),
    'dialog': Opening(
      (tester) async => showStyledDialog<void>(
        context: pageIn(tester),
        semanticLabel: 'Rename',
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            const StyledTextField(labelText: 'Name', hintText: 'Any name'),
            StyledButton(onPressed: () {}, child: const Text('Save')),
          ],
        ),
      ).ignore(),
      part: 'dialog',
      text: 'Save',
      isModal: true,
    ),
    'dialog with a title': Opening(
      (tester) async => showStyledDialog<void>(
        context: pageIn(tester),
        title: 'A new name',
        builder: (context) => const StyledTextField(labelText: 'Name'),
      ).ignore(),
      part: 'dialog',
      text: 'A new name',
      isModal: true,
    ),
    'alert': Opening(
      (tester) async => showStyledAlert<void>(
        context: pageIn(tester),
        title: 'Delete it?',
        message: 'This cannot be undone.',
        actions: const [
          StyledAlertAction(label: 'Cancel'),
          StyledAlertAction(label: 'Delete', isDestructiveAction: true),
        ],
      ).ignore(),
      part: 'dialog',
      text: 'Delete',
      isModal: true,
    ),
    'sheet': Opening(
      (tester) async => showStyledBottomSheet<void>(
        context: pageIn(tester),
        dialogFrom: null,
        semanticLabel: 'Sort by',
        builder: (context) => Column(
          children: [
            const Text('The first one is on top.'),
            for (final name in ['Name', 'Date'])
              StyledButton.secondary(onPressed: () {}, child: Text(name)),
          ],
        ),
      ).ignore(),
      part: 'sheet',
      text: 'Name',
      isModal: true,
    ),
    'sheet with a title': Opening(
      (tester) async => showStyledBottomSheet<void>(
        context: pageIn(tester),
        dialogFrom: null,
        title: 'Sort by',
        builder: (context) =>
            StyledButton.secondary(onPressed: () {}, child: const Text('Name')),
      ).ignore(),
      part: 'sheet',
      text: 'Sort by',
      isModal: true,
    ),
    'sheet in the middle': Opening(
      (tester) async => showStyledBottomSheet<void>(
        context: pageIn(tester),
        dialogFrom: 0,
        title: 'Sort by',
        builder: (context) => Column(
          children: [
            const Text('The first one is on top.'),
            StyledButton.secondary(onPressed: () {}, child: const Text('Name')),
          ],
        ),
      ).ignore(),
      part: 'dialog',
      text: 'Name',
      isModal: true,
    ),
    'image viewer': Opening(
      (tester) async => showStyledImageViewer(
        context: pageIn(tester),
        images: hills,
        actionsBuilder: (context, index) => [
          StyledIconButton(
            onPressed: () {},
            semanticLabel: 'Copy',
            icon: const StyledGlyph(StyledGlyph.copy),
          ),
        ],
      ).ignore(),
      part: 'imageViewer',
      text: 'Blue hill',
      isModal: true,
    ),
    'side sheet': Opening(
      (tester) async => showStyledSideSheet<void>(
        context: pageIn(tester),
        title: 'Size',
        builder: (context) => Column(
          spacing: 16,
          children: [
            const Text('Only what is in stock.'),
            StyledButton(onPressed: () {}, child: const Text('Apply')),
          ],
        ),
      ).ignore(),
      part: 'sideSheet',
      text: 'Apply',
      isModal: true,
    ),
    'action sheet': Opening(
      (tester) async => showStyledActionSheet<void>(
        context: pageIn(tester),
        title: 'Lake.jpg',
        message: 'You took it in May.',
        actions: const [
          StyledAlertAction(label: 'Share'),
          StyledAlertAction(label: 'Delete', isDestructiveAction: true),
        ],
      ).ignore(),
      part: 'actionSheet',
      text: 'Share',
      isModal: true,
    ),
    'toast': Opening(
      (tester) async => showStyledToast(
        context: pageIn(tester),
        title: 'Deleted',
        message: 'It is in the bin.',
        actionLabel: 'Undo',
        onAction: () {},
        duration: null,
      ),
      part: 'toast',
      text: 'Deleted',
      close: tapOn('Undo'),
    ),
    'tour, open': Opening(
      tapOn('Show me'),
      opener: 'tour',
      part: 'tour',
      text: 'It starts here.',
      isModal: true,
    ),
  },
  parts: const {
    'menu': ThemePart(
      'menu',
      usual: Style(padding: EdgeInsets.all(4)),
      texts: ['Rename', 'Delete'],
      textsIn: {
        'context menu, open': ['Copy', 'Pinned', 'Remove'],
      },
    ),
    'menuItem': ThemePart(
      'menu',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
    ),
    'popover': ThemePart(
      'popover',
      usual: Style(padding: EdgeInsets.all(16)),
      textsIn: {
        'secondary popover, open': ['It is on its way.'],
      },
    ),
    'hoverCard': ThemePart(
      'hover card, open',
      usual: Style(maxWidth: 280, padding: EdgeInsets.all(16)),
      texts: ['Designer in Toronto'],
    ),
    'tooltip': ThemePart(
      'tooltip',
      usual: Style(
        maxWidth: 260,
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        textStyle: TextStyle(fontSize: 13),
      ),
      texts: ['Undo the last change'],
    ),
    'dialog': ThemePart(
      'alert',
      usual: Style(minWidth: 280, maxWidth: 440, padding: EdgeInsets.all(24)),
      texts: ['Delete it?', 'This cannot be undone.'],
    ),
    'dialogTitle': ThemePart(
      'alert',
      usual: Style(textStyle: TextStyle(fontSize: 18)),
    ),
    'sheet': ThemePart(
      'sheet',
      usual: Style(maxWidth: 640, padding: EdgeInsets.fromLTRB(24, 8, 24, 24)),
      texts: ['The first one is on top.'],
    ),
    'sheetHandle': ThemePart(
      'sheet',
      kind: PartKind.mark,
      usual: Style(width: 36, height: 4),
    ),
    'sideSheet': ThemePart(
      'side sheet',
      usual: Style(width: 360, padding: EdgeInsets.all(24)),
      texts: ['Only what is in stock.'],
    ),
    'imageViewer': ThemePart('image viewer', kind: PartKind.color),
    'imageViewerBar': ThemePart(
      'image viewer',
      usual: Style(minHeight: 56, padding: EdgeInsets.all(8)),
      texts: ['Blue hill'],
    ),
    'imageViewerTitle': ThemePart(
      'image viewer',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 14)),
      texts: ['Blue hill'],
    ),
    // All of them get their size together, see image_viewer_test.dart.
    'imageViewerItem': ThemePart('image viewer', kind: PartKind.mark),
    'actionSheet': ThemePart(
      'action sheet',
      usual: Style(padding: EdgeInsets.all(12)),
      texts: ['Lake.jpg', 'You took it in May.', 'Cancel'],
    ),
    'actionSheetItem': ThemePart(
      'action sheet',
      usual: Style(
        minHeight: 48,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      texts: ['Share', 'Delete'],
    ),
    'toast': ThemePart(
      'toast',
      usual: Style(minHeight: 48, maxWidth: 480),
      texts: ['Deleted', 'It is in the bin.'],
    ),
    'tour': ThemePart(
      'tour, open',
      usual: Style(maxWidth: 320, padding: EdgeInsets.all(16)),
      texts: ['Your first trip', 'It starts here.', 'Step 1 of 2'],
    ),
    'tourTitle': ThemePart(
      'tour, open',
      usual: Style(textStyle: TextStyle(fontSize: 16)),
    ),
  },
  moves: {
    'menu button': (tapOn('More'), tapAt(5, 5)),
    'popover': (tapOn('Filter'), tapAt(5, 5)),
  },
);
