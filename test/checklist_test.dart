import 'package:flutter_test/flutter_test.dart';

import 'support/components.dart';

/// Every component that Flutter Design Systems has a page about
/// (https://wenkaifan0720.github.io/flutter_design_systems/), and its name in
/// the tests of this package. Whoever knows one of those packages should find
/// everything in here, too.
const _checklist = {
  // Actions.
  'Button': 'button',
  'Icon button': 'icon button',
  'Floating action button': 'floating button',
  'Button group': 'button group',
  'Toolbar': 'toolbar',
  'Toggle group': 'toggle group',
  'Split button': 'split button',
  'Link': 'link',
  'Keyboard key': 'key',
  // Inputs.
  'Text field': 'text field',
  'Text area': 'text field for several lines',
  'Search field': 'search field',
  'Password field': 'password field',
  'Input group': 'text field with add-ons',
  'One-time code': 'code field',
  'Number field': 'number field',
  'Select': 'select',
  'Combobox': 'combobox',
  'Multi-select': 'multi-select',
  'Checkbox': 'checkbox',
  'Checkbox group': 'checkbox group',
  'Radio group': 'radios',
  'Switch': 'switch',
  'Slider': 'slider',
  'Range slider': 'range slider',
  'Segmented control': 'segmented button',
  'Chips': 'chip',
  'Rating': 'rating',
  'File upload': 'file upload',
  'Date picker': 'date picker',
  'Date range picker': 'date range picker',
  'Time picker': 'time picker',
  'Date-time picker': 'date-time picker',
  'Inline calendar': 'calendar',
  'Wheel picker': 'wheel picker',
  'Ruler picker': 'ruler picker',
  'Dial picker': 'dial picker',
  'Color picker': 'color picker',
  'Form field': 'field',
  // Navigation.
  'App bar': 'app bar',
  'Bottom navigation bar': 'navigation bar',
  'Navigation rail': 'navigation rail',
  'Navigation drawer': 'navigation drawer',
  'Tabs': 'tabs',
  'Breadcrumbs': 'breadcrumb',
  'Pagination': 'pagination',
  'Step progress': 'steps',
  'Page indicator dots': 'page dots',
  'Menu bar': 'menu bar',
  'Command palette': 'command palette',
  'App shell': 'app shell that gets a rail',
  // Containers.
  'Card': 'card',
  'List row': 'list tile',
  'Grouped list': 'list section',
  'Section header': 'section header',
  'Disclosure': 'disclosure',
  'Accordion': 'accordion',
  'Table': 'table',
  'Data table': 'data table',
  'Divider': 'separator',
  'Scroll area': 'scroll area',
  'Resizable panels': 'split view',
  'Carousel': 'carousel',
  'Reorderable list': 'reorderable list',
  'Swipe actions': 'swipe actions',
  'Pull to refresh': 'refresh indicator',
  'Tree view': 'tree',
  'Timeline': 'timeline',
  'Chat bubble': 'message',
  'Avatar': 'avatar',
  'Avatar group': 'avatar group',
  'Count badge': 'badge',
  'Tag': 'tag',
  'Media with fallback': 'media',
  'Empty state': 'empty state',
  'Description list': 'description list',
  // Overlays.
  'Dialog': 'dialog',
  'Bottom sheet': 'sheet',
  'Side sheet': 'side sheet',
  'Action sheet': 'action sheet',
  'Popover': 'popover',
  'Hover card': 'hover card',
  'Tooltip': 'tooltip',
  'Tour': 'tour',
  'Menu': 'menu',
  'Toast or snackbar': 'toast',
  'Banner': 'banner',
  // Feedback.
  'Linear progress': 'progress bar',
  'Circular progress': 'progress ring',
  'Skeleton': 'skeleton',
  'Status view': 'status view',
  'Meter': 'meter',
  // Charts.
  'Line chart': 'line chart',
  'Bar chart': 'bar chart',
  'Area chart': 'area chart',
  'Scatter chart': 'scatter chart',
  'Pie or donut chart': 'pie chart',
  'Heatmap': 'heatmap',
  'Gauge': 'gauge',
  'Sparkline': 'sparkline',
  'Stat tile': 'stat',
  // Chats, and what changes.
  'Swap': 'swap',
  'Counter': 'counter',
  'Arriving text': 'arriving text',
  'Code block': 'code block',
  'Animated rows': 'animated rows',
  'Followed list': 'followed list',
  'Sound bars': 'sound bars',
  'Work mark': 'work mark',
};

void main() {
  test('Everything that a design system needs is there, and is tested', () {
    expect(_checklist, hasLength(109));
    expect(
      {
        for (final MapEntry(:key, :value) in _checklist.entries)
          if (!components.containsKey(value) && !inFront.containsKey(value))
            key: value,
      },
      isEmpty,
      reason: 'These aren\'t in test/support/groups.',
    );
  }, skip: isOnlyOne);
}
