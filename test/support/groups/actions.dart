import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app.dart';
import '../group.dart';

/// Buttons, and what belongs to them.
final actions = Group(
  onPage: {
    'button': () => StyledButton(onPressed: () {}, child: const Text('Save')),
    'disabled button': () =>
        const StyledButton(onPressed: null, child: Text('Save')),
    'secondary button': () =>
        StyledButton.secondary(onPressed: () {}, child: const Text('Cancel')),
    'plain button': () =>
        StyledButton.plain(onPressed: () {}, child: const Text('Skip')),
    'destructive button': () =>
        StyledButton.destructive(onPressed: () {}, child: const Text('Delete')),
    'button with an icon': () => StyledButton(
      onPressed: () {},
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [Icon(IconData(0x2713)), Text('Save')],
      ),
    ),
    'toggle': () => Keeper(
      false,
      builder: (value, onChanged) => StyledToggle(
        selected: value,
        onChanged: onChanged,
        child: const Text('Bold'),
      ),
    ),
    'toggle group': () => Keeper(
      const {'day'},
      builder: (value, onChanged) => StyledToggleGroup(
        options: const {'day': Text('Day'), 'week': Text('Week')},
        values: value,
        onChanged: onChanged,
        semanticLabel: 'View',
      ),
    ),
    'icon button': () => StyledIconButton(
      onPressed: () {},
      semanticLabel: 'Search',
      icon: const StyledGlyph(RawGlyph.search),
    ),
    'icon button that stays on': () => Keeper(
      true,
      builder: (value, onChanged) => StyledIconButton(
        onPressed: () => onChanged(!value),
        selected: value,
        semanticLabel: 'Favorite',
        icon: const Icon(IconData(0x2605)),
      ),
    ),
    'floating button': () => StyledButton.floating(
      onPressed: () {},
      semanticLabel: 'New message',
      icon: const StyledGlyph(RawGlyph.add),
    ),
    'floating button with a text': () => StyledButton.floating(
      onPressed: () {},
      icon: const StyledGlyph(RawGlyph.add),
      child: const Text('Write'),
    ),
    // Otherwise, the line in it would never come to rest.
    'busy button': () => RawMotionScope(
      mode: RawMotionMode.reduced,
      child: StyledButton(
        busy: true,
        onPressed: () {},
        icon: const StyledGlyph(RawGlyph.check),
        child: const Text('Saving'),
      ),
    ),
    'busy icon button': () => const RawMotionScope(
      mode: RawMotionMode.reduced,
      child: StyledIconButton(
        busy: true,
        onPressed: null,
        semanticLabel: 'Refresh',
        icon: StyledGlyph(RawGlyph.search),
      ),
    ),
    'button group': () => StyledButtonGroup(
      semanticLabel: 'Zoom',
      items: [
        StyledButtonGroupItem(label: 'Out', onPressed: () {}),
        StyledButtonGroupItem(label: 'In', onPressed: () {}),
        const StyledButtonGroupItem(label: 'Fit', onPressed: null),
      ],
    ),
    'button group with icons': () => StyledButtonGroup(
      items: [
        StyledButtonGroupItem(
          icon: const StyledGlyph(RawGlyph.remove),
          semanticLabel: 'Zoom out',
          onPressed: () {},
        ),
        StyledButtonGroupItem(
          icon: const StyledGlyph(RawGlyph.add),
          semanticLabel: 'Zoom in',
          onPressed: () {},
        ),
      ],
    ),
    'button group in a column': () => StyledButtonGroup(
      direction: Axis.vertical,
      items: [
        StyledButtonGroupItem(
          icon: const StyledGlyph(RawGlyph.add),
          label: 'New',
          onPressed: () {},
        ),
        StyledButtonGroupItem(label: 'Open', onPressed: () {}),
      ],
    ),
    'button group that changes': () => Keeper(
      false,
      builder: (isOn, onChanged) => StyledButtonGroup(
        items: [
          StyledButtonGroupItem(
            label: isOn ? 'Done' : 'Edit',
            onPressed: () => onChanged(!isOn),
          ),
          if (isOn) StyledButtonGroupItem(label: 'Undo', onPressed: () {}),
          StyledButtonGroupItem(label: 'Share', onPressed: () {}),
        ],
      ),
    ),
    'toolbar': () => StyledToolbar(
      semanticLabel: 'Format',
      children: [
        StyledIconButton(
          onPressed: () {},
          semanticLabel: 'Find',
          icon: const StyledGlyph(RawGlyph.search),
        ),
        StyledToggleGroup(
          options: const {'bold': Text('B'), 'italic': Text('I')},
          values: const {'bold'},
          onChanged: (_) {},
        ),
        StyledMenuButton.icon(
          semanticLabel: 'More tools',
          items: [StyledMenuItem(label: 'Print', onPressed: () {})],
        ),
      ],
    ),
    'toolbar in a column': () => StyledToolbar(
      direction: Axis.vertical,
      children: [
        StyledIconButton(
          onPressed: () {},
          semanticLabel: 'Larger',
          icon: const StyledGlyph(RawGlyph.add),
        ),
        const StyledIconButton(
          onPressed: null,
          semanticLabel: 'Smaller',
          icon: StyledGlyph(RawGlyph.remove),
        ),
      ],
    ),
    'toolbar with too little space': () => SizedBox(
      width: 190,
      child: StyledToolbar(
        overflowBuilder: (context, hidden) => StyledMenuButton.icon(
          semanticLabel: 'Other tools',
          items: [
            for (final index in hidden)
              StyledMenuItem(label: 'Tool $index', onPressed: () {}),
          ],
        ),
        children: [
          StyledButton.plain(onPressed: () {}, child: const Text('Pen')),
          StyledButton.plain(onPressed: () {}, child: const Text('Line')),
          StyledButton.plain(onPressed: () {}, child: const Text('Text')),
        ],
      ),
    ),
    'toolbar that changes': () => Keeper(
      false,
      builder: (isOn, onChanged) => StyledToolbar(
        children: [
          StyledButton.plain(
            onPressed: () => onChanged(!isOn),
            child: const Text('Select'),
          ),
          if (isOn)
            StyledIconButton(
              key: const ValueKey('remove'),
              onPressed: () {},
              semanticLabel: 'Remove',
              icon: const StyledGlyph(RawGlyph.remove),
            ),
          StyledIconButton(
            onPressed: () {},
            semanticLabel: 'Insert',
            icon: const StyledGlyph(RawGlyph.add),
          ),
        ],
      ),
    ),
    'split button': () => StyledSplitButton(
      onPressed: () {},
      items: [
        StyledMenuItem(label: 'Send later', onPressed: () {}),
        StyledMenuItem(label: 'Send again', onPressed: () {}),
      ],
      child: const Text('Send'),
    ),
    'secondary split button': () => StyledSplitButton.secondary(
      onPressed: () {},
      items: [StyledMenuItem(label: 'Export', onPressed: () {})],
      icon: const Icon(IconData(0x2193)),
      child: const Text('Load'),
    ),
    'split button that is only a menu': () => StyledSplitButton(
      onPressed: null,
      items: [StyledMenuItem(label: 'Send later', onPressed: () {})],
      child: const Text('Send'),
    ),
    'split button without a menu': () => StyledSplitButton.secondary(
      onPressed: () {},
      items: const [],
      child: const Text('Send'),
    ),
    'split button that changes': () => Keeper(
      false,
      builder: (isOn, onChanged) => StyledSplitButton(
        onPressed: () => onChanged(!isOn),
        items: [StyledMenuItem(label: 'Send later', onPressed: () {})],
        child: Text(isOn ? 'Send it now' : 'Ready'),
      ),
    ),
    'slide to confirm': () =>
        StyledSlideToConfirm(label: 'Slide to pay', onConfirm: () {}),
    'disabled slide to confirm': () =>
        const StyledSlideToConfirm(label: 'Slide to pay', onConfirm: null),
    'slide to confirm that nobody can undo': () => StyledSlideToConfirm(
      label: 'Slide to erase everything',
      onConfirm: () {},
      icon: const StyledGlyph(RawGlyph.close),
      isDestructiveAction: true,
    ),
    'hold to confirm': () =>
        StyledHoldToConfirm(label: 'Hold to publish', onConfirm: () {}),
    'disabled hold to confirm': () =>
        const StyledHoldToConfirm(label: 'Hold to publish', onConfirm: null),
    'hold to confirm that nobody can undo': () => StyledHoldToConfirm(
      label: 'Hold to delete',
      onConfirm: () {},
      icon: const StyledGlyph(RawGlyph.close),
      isDestructiveAction: true,
    ),
    'link': () => StyledLink(onPressed: () {}, child: const Text('Terms')),
    'disabled link': () =>
        const StyledLink(onPressed: null, child: Text('Terms')),
    'link in a text': () => Text.rich(
      TextSpan(
        text: 'Read the ',
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: StyledLink(onPressed: () {}, child: const Text('terms')),
          ),
          const TextSpan(text: ' first.'),
        ],
      ),
    ),
    'key': () => const StyledKbd('Esc'),
    'shortcut': () => const StyledKbd.shortcut(
      SingleActivator(LogicalKeyboardKey.keyS, control: true, shift: true),
    ),
  },
  inFront: {
    'menu of a split button': Opening(
      (tester) {
        final finder = find.byType(StyledSplitButton);
        final button = tester.getRect(finder);
        return tester.tapAt(
          Directionality.of(tester.element(finder)) == TextDirection.rtl
              ? button.centerLeft + const Offset(20, 0)
              : button.centerRight - const Offset(20, 0),
        );
      },
      opener: 'split button',
      part: 'menu',
      text: 'Send later',
    ),
  },
  parts: const {
    'button': ThemePart(
      'button',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      texts: ['Save'],
      textsIn: {
        'split button': ['Send'],
      },
      hasMargin: true,
    ),
    'secondaryButton': ThemePart(
      'secondary button',
      texts: ['Cancel'],
      textsIn: {
        'secondary split button': ['Load'],
      },
      hasMargin: true,
    ),
    'plainButton': ThemePart('plain button', hasMargin: true),
    'destructiveButton': ThemePart(
      'destructive button',
      texts: ['Delete'],
      hasMargin: true,
    ),
    'floatingButton': ThemePart(
      'floating button with a text',
      texts: ['Write'],
      hasMargin: true,
    ),
    'iconButton': ThemePart('icon button', hasMargin: true),
    'toggle': ThemePart(
      'toggle',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      texts: ['Bold'],
      textsIn: {
        'toggle group': ['Week'],
      },
      hasMargin: true,
    ),
    'toggleGroup': ThemePart('toggle group', hasMargin: true),
    'buttonGroup': ThemePart('button group', hasMargin: true),
    'buttonGroupItem': ThemePart(
      'button group',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      texts: ['Out', 'In'],
      textsIn: {
        'button group in a column': ['New', 'Open'],
        'button group that changes': ['Edit', 'Share'],
      },
    ),
    'toolbar': ThemePart(
      'toolbar',
      usual: Style(padding: EdgeInsets.all(4)),
      textsIn: {
        'toolbar with too little space': ['Pen'],
        'toolbar that changes': ['Select'],
      },
      hasMargin: true,
    ),
    'slideToConfirm': ThemePart(
      'slide to confirm',
      usual: Style(minHeight: 52, padding: EdgeInsets.all(4)),
      texts: ['Slide to pay'],
      hasMargin: true,
    ),
    'slideToConfirmFill': ThemePart('slide to confirm', kind: PartKind.color),
    'slideToConfirmThumb': ThemePart(
      'slide to confirm',
      kind: PartKind.mark,
      usual: Style(width: 44),
      least: Size(28, 28),
    ),
    'holdToConfirm': ThemePart(
      'hold to confirm',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      texts: ['Hold to publish'],
      hasMargin: true,
    ),
    'holdToConfirmFill': ThemePart('hold to confirm', kind: PartKind.color),
    'link': ThemePart(
      'link',
      texts: ['Terms'],
      textsIn: {
        'link in a text': ['terms'],
      },
      hasMargin: true,
    ),
    'kbd': ThemePart('key', texts: ['Esc']),
  },
  moves: {
    'toggle': (tapOn('Bold'), tapOn('Bold')),
    'toggle group': (tapOn('Week'), tapOn('Week')),
    'icon button that stays on': (tapAt(210, 210), tapAt(210, 210)),
    'button group that changes': (tapOn('Edit'), tapOn('Done')),
    'split button that changes': (tapOn('Ready'), tapOn('Send it now')),
    'toolbar that changes': (tapOn('Select'), tapOn('Select')),
    // This shows a place at the end of the track, and hides it again.
    'slide to confirm': (tapAt(90, 210), tapAt(90, 210)),
  },
);
