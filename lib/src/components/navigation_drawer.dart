import 'package:animated_styled_ui/src/bar_strip.dart';
import 'package:animated_styled_ui/src/bars.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/navigation_bar.dart';
import 'package:animated_styled_ui/src/drawer_column.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/navigation_looks.dart';
import 'package:animated_styled_ui/src/numbers.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawTabGroup, RawTabGroupTab, RawWidgetsLocalizations;

/// Some of the destinations in a [StyledNavigationDrawer] that belong together.
@immutable
class StyledNavigationSection with Diagnosticable {
  /// Creates a part of a drawer.
  const StyledNavigationSection({this.title, required this.destinations});

  /// What they have in common. It is above them.
  final String? title;

  /// The parts of the app.
  final List<StyledDestination> destinations;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(IterableProperty('destinations', destinations));
  }
}

/// The main parts of an app, in a column along the side of a wide window.
///
/// ```dart
/// StyledNavigationDrawer(
///   header: const Logo(),
///   sections: const [
///     StyledNavigationSection(
///       destinations: [
///         StyledDestination(icon: Icon(inboxIcon), label: 'Inbox'),
///         StyledDestination(icon: Icon(sentIcon), label: 'Sent'),
///       ],
///     ),
///     StyledNavigationSection(
///       title: 'Labels',
///       destinations: [
///         StyledDestination(icon: Icon(labelIcon), label: 'Family'),
///       ],
///     ),
///   ],
///   selectedIndex: index,
///   onDestinationSelected: (index) => setState(() => this.index = index),
/// )
/// ```
///
/// It is as high as the window, and its destinations scroll if there are too
/// many. If some come or go, the others make space for them.
///
/// Where there is less space, a [StyledNavigationRail] is better. A
/// `StyledAppShell` has the right one for every window.
class StyledNavigationDrawer extends StatefulWidget {
  /// Creates a drawer with some [destinations], or with [sections] of them.
  const StyledNavigationDrawer({
    super.key,
    this.destinations,
    this.sections,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.header,
    this.footer,
    this.style,
    this.itemStyle,
    this.indicatorStyle,
    this.titleStyle,
    this.semanticLabel,
  }) : assert(
         (destinations == null) != (sections == null),
         'A drawer has either destinations or sections.',
       );

  /// The parts of the app.
  final List<StyledDestination>? destinations;

  /// The parts of the app, in groups with a title.
  final List<StyledNavigationSection>? sections;

  /// Which one is open. The first one is 0, and all [sections] count.
  final int selectedIndex;

  /// Called when somebody chooses one, also if it is the same one again. Then
  /// you could scroll back to the top, for example.
  final ValueChanged<int> onDestinationSelected;

  /// What stays above and below the destinations while they scroll, such as a
  /// logo or an account. Both are as wide as the destinations.
  final Widget? header, footer;

  /// What the drawer looks like, on top of [StyledThemeData.navigationDrawer].
  final Style? style;

  /// What each item looks like, on top of [StyledThemeData.navigationItem]. The
  /// chosen one is in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What moves behind the chosen item, on top of
  /// [StyledThemeData.navigationIndicator].
  final Style? indicatorStyle;

  /// What the titles of the [sections] look like, on top of
  /// [StyledThemeData.sectionHeader].
  final Style? titleStyle;

  /// What a screen reader calls all destinations.
  final String? semanticLabel;

  @override
  State<StyledNavigationDrawer> createState() => _StyledNavigationDrawerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty('destinations', destinations, defaultValue: null))
      ..add(IterableProperty('sections', sections, defaultValue: null))
      ..add(IntProperty('selectedIndex', selectedIndex));
  }
}

class _StyledNavigationDrawerState extends State<StyledNavigationDrawer> {
  final _numbers = Numbers();

  @override
  Widget build(BuildContext context) {
    final looks = navigationLooks(
      context,
      NavigationPlace.drawer,
      style: widget.style,
      itemStyle: widget.itemStyle,
      indicatorStyle: widget.indicatorStyle,
    );
    final sections =
        widget.sections ??
        [StyledNavigationSection(destinations: widget.destinations!)];
    // A title or a destination, from top to bottom.
    final rows = <Object>[
      for (final (index, section) in sections.indexed) ...[
        if (section.title != null || index > 0) section,
        ...section.destinations,
      ],
    ];
    final destinations = rows.whereType<StyledDestination>().toList();
    assert(
      destinations.isEmpty ||
          widget.selectedIndex >= 0 &&
              widget.selectedIndex < destinations.length,
      'There is no destination with the index ${widget.selectedIndex}. The '
      'first one has the index 0, and the last one ${destinations.length - 1}.',
    );
    final numbers = _numbers.of([
      for (final row in rows)
        switch (row) {
          StyledDestination(:final label) => label,
          _ => 'title ${(row as StyledNavigationSection).title}',
        },
    ]);
    var index = 0;
    var chosen = 0.0;
    final children = <Widget>[];
    for (final (place, row) in rows.indexed) {
      final number = numbers[place];
      if (row is! StyledDestination) {
        children.add(
          _Title(
            key: PartKey(('title', number)),
            title: (row as StyledNavigationSection).title,
            isFirst: place == 0,
            looks: looks,
            style: widget.titleStyle,
          ),
        );
        continue;
      }
      if (index == widget.selectedIndex) chosen = number;
      children.add(
        _Item(
          key: PartKey(number),
          destination: row,
          index: index,
          count: destinations.length,
          isChosen: index == widget.selectedIndex,
          looks: looks,
        ),
      );
      index++;
    }
    return BarFrame(
      looks: looks,
      direction: Axis.vertical,
      child: DrawerColumn(
        look: looks.bar,
        header: widget.header,
        footer: widget.footer,
        child: RawTabGroup<int>(
          groupValue: widget.selectedIndex,
          onChanged: widget.onDestinationSelected,
          orientation: Axis.vertical,
          semanticLabel: widget.semanticLabel,
          child: ComeAndGo(
            builder: (context, children) => BarStrip(
              looks: looks,
              chosen: chosen,
              direction: Axis.vertical,
              children: children,
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// What some destinations have in common, or only the space before them.
class _Title extends StatelessWidget {
  const _Title({
    super.key,
    required this.title,
    required this.isFirst,
    required this.looks,
    required this.style,
  });

  final String? title;
  final bool isFirst;
  final BarLooks looks;
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = looks.base.inside(looks.bar);
    if (title == null) return const SizedBox(height: 12);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: Style(
          padding: EdgeInsets.fromLTRB(12, isFirst ? 8 : 20, 12, 6),
          textStyle: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: base.tint(0.7),
          ),
          motion: base.motion,
        ),
        kind: (theme) => theme.titles,
        part: (theme) => theme.sectionHeader,
        own: style,
      ),
      child: Semantics(
        container: true,
        header: true,
        headingLevel: usualHeadingLevel,
        child: Text(title!),
      ),
    );
  }
}

/// One of the destinations.
class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.destination,
    required this.index,
    required this.count,
    required this.isChosen,
    required this.looks,
  });

  final StyledDestination destination;
  final int index, count;
  final bool isChosen;
  final BarLooks looks;

  @override
  Widget build(BuildContext context) {
    final item = destination.item;
    final place = RawWidgetsLocalizations.of(context)
        .tabLabel(tabIndex: index + 1, tabCount: count);
    return InView(
      isChosen: isChosen,
      motion: looks.indicatorIn(context).motion,
      child: RawTabGroupTab<int>(
        value: index,
        enabled: destination.enabled,
        builder: (context, states, _) => Semantics(
          label: '${item.semanticLabel ?? item.label}\n$place',
          child: ExcludeSemantics(
            child: BarTab(looks: looks, tab: item, states: states),
          ),
        ),
      ),
    );
  }
}
