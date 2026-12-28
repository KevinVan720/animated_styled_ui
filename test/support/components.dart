import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'group.dart';
import 'groups/actions.dart';
import 'groups/charts.dart';
import 'groups/chats.dart';
import 'groups/containers.dart';
import 'groups/dates.dart';
import 'groups/feedback.dart';
import 'groups/fields.dart';
import 'groups/lists.dart';
import 'groups/marks.dart';
import 'groups/navigation.dart';
import 'groups/overlays.dart';
import 'groups/pickers.dart';
import 'groups/texts.dart';

export 'group.dart';

/// The name of the only group to test, or nothing for all of them:
///
/// ```sh
/// flutter test --dart-define=group=fields
/// ```
const _only = String.fromEnvironment('group');

/// Everything that this package has.
final Map<String, Group> _all = {
  'actions': actions,
  'marks': marks,
  'fields': fields,
  'dates': dates,
  'pickers': pickers,
  'navigation': navigation,
  'containers': containers,
  'lists': lists,
  'overlays': overlays,
  'feedback': feedback,
  'texts': texts,
  'chats': chats,
  'charts': charts,
};

/// Whether there is only one group to test.
const isOnlyOne = _only != '';

/// The groups to test.
final Map<String, Group> groups = isOnlyOne ? {_only: _all[_only]!} : _all;

/// Every component that is on a page, by its name.
final Map<String, Widget Function()> components = {
  for (final group in groups.values) ...group.onPage,
};

/// Everything that appears in front of a page, by its name.
final Map<String, Opening> inFront = {
  for (final group in groups.values) ...group.inFront,
};

/// Every style in a theme, by its name.
final Map<String, ThemePart> parts = {
  for (final group in groups.values) ...group.parts,
};

/// The styles in a theme that are for a whole kind of parts, with all of these.
const Map<String, Set<String>> kinds = {
  'fields': {'textField', 'select', 'searchField', 'otpSlot'},
  'boxes': {
    'card',
    'listSection',
    'table',
    'stat',
    'calendar',
    'uploadFile',
    'boardItem',
  },
  'popups': {
    'menu',
    'popover',
    'hoverCard',
    'dialog',
    'commandPalette',
    'tour',
    'chartReadout',
  },
  'titles': {
    'appBarTitle',
    'sectionHeader',
    'dialogTitle',
    'calendarTitle',
    'disclosureTitle',
    'emptyStateTitle',
    'bannerTitle',
    'tourTitle',
    'boardHeader',
    'imageViewerTitle',
  },
};

/// The same with the ones of the groups that aren't tested.
final Map<String, ThemePart> allParts = {
  for (final group in _all.values) ...group.parts,
};

/// The component with this [name], from any group.
Widget componentNamed(String name) =>
    _all.values.map((group) => group.onPage[name]).nonNulls.single();

/// What is on the page before something of [inFront] appears.
Widget pageFor(Opening opening) => KeyedSubtree(
  key: behind,
  child: switch (opening.opener) {
    final name? => componentNamed(name),
    null => const Text('page'),
  },
);

/// Shows the component with this [name], or a page with it in front. The
/// [around] is what is around the page, such as an app.
Future<void> showComponent(
  WidgetTester tester,
  String name,
  Widget Function(Widget page) around,
) async {
  final opening = _all.values
      .map((group) => group.inFront[name])
      .nonNulls
      .singleOrNull;
  await tester.pumpWidget(
    around(opening == null ? componentNamed(name) : pageFor(opening)),
  );
  await opening?.open(tester);
  await tester.pumpAndSettle();
}

/// A theme with a style for each of these parts, by its name.
StyledThemeData themeOf(
  Map<String, Style> parts, {
  Color? accentColor,
  double? cornerRadius,
  StyleMotion? motion,
}) =>
    StyledThemeData(
      accentColor: accentColor,
      cornerRadius: cornerRadius,
      motion: motion,
    ).merge(
      StyledThemeData.fromJson({
        for (final MapEntry(key: name, value: style) in parts.entries)
          name: style.toJson(),
      }),
    );
