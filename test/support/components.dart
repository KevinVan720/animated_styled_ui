import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app.dart';

/// Every component that is on a page, with everything that it can have. Their
/// names say what is special about them.
final Map<String, Widget Function()> components = {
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
  'checkbox': () => Keeper<bool?>(
    true,
    builder: (value, onChanged) => StyledCheckbox(
      value: value,
      onChanged: onChanged,
      label: const Text('News'),
    ),
  ),
  'checkbox without a label': () => Keeper<bool?>(
    false,
    builder: (value, onChanged) => StyledCheckbox(
      value: value,
      onChanged: onChanged,
      semanticLabel: 'News',
    ),
  ),
  'radios': () => Keeper<int?>(
    1,
    builder: (value, onChanged) => StyledRadioGroup<int>(
      value: value,
      onChanged: onChanged,
      semanticLabel: 'Size',
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StyledRadio(value: 1, label: Text('Small')),
          StyledRadio(value: 2, label: Text('Large')),
        ],
      ),
    ),
  ),
  'switch': () => Keeper(
    true,
    builder: (value, onChanged) => StyledSwitch(
      value: value,
      onChanged: onChanged,
      label: const Text('WiFi'),
    ),
  ),
  'switch without a label': () => Keeper(
    false,
    builder: (value, onChanged) =>
        StyledSwitch(value: value, onChanged: onChanged, semanticLabel: 'WiFi'),
  ),
  'slider': () => Keeper(
    0.4,
    builder: (value, onChanged) => StyledSlider(
      value: value,
      onChanged: onChanged,
      semanticLabel: 'Volume',
    ),
  ),
  'range slider': () => Keeper(
    const RawRangeValues(0.2, 0.7),
    builder: (value, onChanged) => StyledRangeSlider(
      values: value,
      onChanged: onChanged,
      startSemanticLabel: 'From',
      endSemanticLabel: 'To',
    ),
  ),
  'progress bar': () =>
      const StyledProgressBar(value: 0.3, semanticLabel: 'Upload'),
  'segmented button': () => Keeper(
    'day',
    builder: (value, onChanged) => StyledSegmentedButton(
      options: const {'day': Text('Day'), 'week': Text('Week')},
      value: value,
      onChanged: onChanged,
      semanticLabel: 'View',
    ),
  ),
  'segmented button for several': () => Keeper(
    const {'day'},
    builder: (value, onChanged) => StyledSegmentedButton.multiple(
      options: const {'day': Text('Day'), 'week': Text('Week')},
      values: value,
      onChanged: onChanged,
      semanticLabel: 'View',
    ),
  ),
  'tabs': () => Keeper(
    0,
    builder: (value, onChanged) => StyledTabBar(
      tabs: const [StyledTab('Songs'), StyledTab('Albums')],
      index: value,
      onChanged: onChanged,
      semanticLabel: 'Music',
    ),
  ),
  'vertical tabs': () => Keeper(
    0,
    builder: (value, onChanged) => StyledTabBar(
      direction: Axis.vertical,
      tabs: const [StyledTab('Songs'), StyledTab('Albums')],
      index: value,
      onChanged: onChanged,
      semanticLabel: 'Music',
    ),
  ),
  'navigation bar': () => Keeper(
    0,
    builder: (value, onChanged) => StyledNavigationBar(
      items: const [
        StyledTab('Home', icon: Icon(IconData(0x2302))),
        StyledTab('Search', icon: Icon(IconData(0x2315))),
      ],
      index: value,
      onChanged: onChanged,
    ),
  ),
  'navigation rail': () => Keeper(
    0,
    builder: (value, onChanged) => StyledNavigationBar(
      direction: Axis.vertical,
      items: const [
        StyledTab('Home', icon: Icon(IconData(0x2302))),
        StyledTab('Search', icon: Icon(IconData(0x2315))),
      ],
      index: value,
      onChanged: onChanged,
    ),
  ),
  'text field': () => const StyledTextField(
    labelText: 'Email',
    hintText: 'you@example.com',
    helperText: 'Only for receipts.',
  ),
  'text field with an error': () => const StyledTextField(
    labelText: 'Email',
    initialValue: 'ada',
    errorText: 'This has no @.',
  ),
  'text field for several lines': () =>
      const StyledTextField(labelText: 'About you', minLines: 2, maxLines: 4),
  'select': () => Keeper<String?>(
    's',
    builder: (value, onChanged) => StyledSelect<String>(
      labelText: 'Size',
      options: const {'s': 'Small', 'l': 'Large'},
      value: value,
      onChanged: onChanged,
    ),
  ),
  'empty select': () => Keeper<String?>(
    null,
    builder: (value, onChanged) => StyledSelect<String>(
      labelText: 'Size',
      hintText: 'Choose one',
      helperText: 'It can be changed.',
      options: const {'s': 'Small', 'l': 'Large'},
      value: value,
      onChanged: onChanged,
    ),
  ),
  'field': () => StyledField(
    labelText: 'Terms',
    helperText: 'You have to accept them.',
    child: Keeper<bool?>(
      false,
      builder: (value, onChanged) => StyledCheckbox(
        value: value,
        onChanged: onChanged,
        label: const Text('I accept them'),
      ),
    ),
  ),
  'menu button': () => StyledMenuButton(
    items: [
      StyledMenuItem('Rename', onPressed: () {}),
      StyledMenuItem('Delete', onPressed: () {}, startsGroup: true),
    ],
    child: const Text('More'),
  ),
  'secondary menu button': () => StyledMenuButton.secondary(
    items: [
      StyledMenuItem('By name', onPressed: () {}, selected: true),
      StyledMenuItem('By date', onPressed: () {}),
    ],
    child: const Text('Sort'),
  ),
  'plain menu button': () => StyledMenuButton.plain(
    semanticLabel: 'Actions',
    items: [StyledMenuItem('Share', onPressed: () {})],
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
  'accordion': () => const StyledAccordion(
    initiallyOpen: {0},
    items: [
      StyledAccordionItem('What does it cost?', child: Text('Nothing.')),
      StyledAccordionItem('Who made it?', child: Text('We did.')),
    ],
  ),
};

/// The page that is behind everything [inFront] of it.
const behind = ValueKey('behind');

/// What opens the one of [inFront] with this [name], or null if a page can do
/// that without any component.
Widget? openerOf(String name) =>
    components[switch (name) {
          'menu' => 'menu button',
          'list of a select' => 'select',
          _ => name,
        }]
        ?.call();

/// Everything that appears in front of a page, and how to open it. The first
/// four need the component that opens them.
final Map<String, Future<void> Function(WidgetTester tester)> inFront = {
  'menu': (tester) => tester.tap(find.text('More')),
  'list of a select': (tester) => tester.tap(find.text('Small')),
  'popover': (tester) => tester.tap(find.text('Filter')),
  'tooltip': (tester) => tester.longPress(find.byType(StyledTooltip)),
  'dialog': (tester) async => showStyledDialog<void>(
    context: tester.element(find.byKey(behind)),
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
  'alert': (tester) async => showStyledAlert<void>(
    context: tester.element(find.byKey(behind)),
    title: 'Delete it?',
    message: 'This cannot be undone.',
    actions: const [
      StyledAlertAction('Cancel'),
      StyledAlertAction('Delete', isDestructive: true),
    ],
  ).ignore(),
  'sheet': (tester) async => showStyledSheet<void>(
    context: tester.element(find.byKey(behind)),
    semanticLabel: 'Sort by',
    builder: (context) => Column(
      children: [
        for (final name in ['Name', 'Date'])
          StyledButton.secondary(onPressed: () {}, child: Text(name)),
      ],
    ),
  ).ignore(),
  'toast': (tester) async => showStyledToast(
    context: tester.element(find.byKey(behind)),
    title: 'Deleted',
    message: 'It is in the bin.',
    actionLabel: 'Undo',
    onAction: () {},
    duration: null,
  ),
};
