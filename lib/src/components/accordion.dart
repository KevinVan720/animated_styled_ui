import 'package:animated_styled_ui/src/components/disclosure.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Titles that open what is below them, such as questions with their answers.
///
/// ```dart
/// StyledAccordion(
///   children: const [
///     StyledDisclosure(
///       title: 'What does it cost?',
///       child: Text('Nothing.'),
///     ),
///     StyledDisclosure(title: 'Who made it?', child: Text('We did.')),
///   ],
/// )
/// ```
///
/// It keeps track of what is open. If you want to do that yourself, set
/// [expanded], and change it in [onExpansionChanged].
///
/// With an [itemStyle], each of them becomes a card:
///
/// ```dart
/// itemStyle: const Style(
///   margin: EdgeInsets.only(bottom: 8),
///   color: Color(0xFFF4F4F5),
///   shape: RoundedRectangleBorder(
///     borderRadius: BorderRadius.all(Radius.circular(12)),
///   ),
///   selected: Style(color: Color(0xFFE0E7FF)),
/// )
/// ```
class StyledAccordion extends StatelessWidget {
  /// Creates a list of titles.
  const StyledAccordion({
    super.key,
    required this.children,
    this.multiple = false,
    this.collapsible = true,
    this.expanded,
    this.initiallyExpanded = const {},
    this.onExpansionChanged,
    this.trailing,
    this.headingLevel,
    this.style,
    this.itemStyle,
    this.titleStyle,
    this.bodyStyle,
  });

  /// The titles with what is below them.
  final List<StyledDisclosure> children;

  /// Whether several of them can be open at once. Otherwise, opening one closes
  /// the other one.
  final bool multiple;

  /// Whether somebody can close the last one that is open.
  final bool collapsible;

  /// What is open: the [StyledDisclosure.value] of each. If it has none, this
  /// is its key, or else its place from 0. Without this, the accordion keeps
  /// track of that.
  final Set<Object>? expanded;

  /// What is open at the start, if there is no [expanded].
  final Set<Object> initiallyExpanded;

  /// Called with everything that is open after somebody has opened or closed
  /// something.
  final ValueChanged<Set<Object>>? onExpansionChanged;

  /// What is at the end of each title. Without it, this is an arrow. While
  /// something is open, it is upside down.
  final Widget? trailing;

  /// Which level the titles have in the outline of a page, from 1 to 6. A
  /// screen reader in a browser says it.
  final int? headingLevel;

  /// What the box around all of them looks like, on top of
  /// [StyledThemeData.accordion].
  final Style? style;

  /// What the box around each title and its content looks like, on top of
  /// [StyledThemeData.disclosure]. While it is open, this and the [titleStyle]
  /// are in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What the titles look like, on top of [StyledThemeData.disclosureTitle].
  final Style? titleStyle;

  /// What the box around each content looks like, on top of
  /// [StyledThemeData.disclosureBody].
  final Style? bodyStyle;

  @override
  Widget build(BuildContext context) {
    assert(
      multiple || (expanded ?? initiallyExpanded).length <= 1,
      'Only one of them can be open, unless `multiple` is true.',
    );
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(width: double.infinity, motion: base.slowMotion),
      part: (theme) => theme.accordion,
      own: style,
    );
    return RawAccordion<Object>(
      multiple: multiple,
      collapsible: collapsible,
      expanded: expanded,
      initiallyExpanded: initiallyExpanded,
      onExpansionChanged: onExpansionChanged,
      child: LimitedBox(
        maxWidth: Place.fieldWidth,
        child: Part(
          look: look,
          ground: base.inside(look).page,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed)
                AccordionItem(
                  key: PartKey(child.value ?? child.key ?? index),
                  value: child.value ?? child.key ?? index,
                  headingLevel: headingLevel,
                  trailing: trailing,
                  itemStyle: itemStyle,
                  titleStyle: titleStyle,
                  bodyStyle: bodyStyle,
                  child: child,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Object>('expanded', expanded, defaultValue: null))
      ..add(FlagProperty('multiple', value: multiple, ifTrue: 'multiple'));
  }
}

/// Tells a [StyledDisclosure] what it has from the accordion around it.
class AccordionItem extends InheritedWidget {
  /// Creates the surroundings of one of them.
  const AccordionItem({
    super.key,
    required this.value,
    required this.headingLevel,
    required this.trailing,
    required this.itemStyle,
    required this.titleStyle,
    required this.bodyStyle,
    required super.child,
  });

  /// What the accordion calls it.
  final Object value;

  /// See the same names in a [StyledAccordion].
  final int? headingLevel;

  /// See [StyledAccordion.trailing].
  final Widget? trailing;

  /// See the same names in a [StyledAccordion].
  final Style? itemStyle, titleStyle, bodyStyle;

  /// What is around this [context], or null outside of an accordion.
  static AccordionItem? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccordionItem>();

  @override
  bool updateShouldNotify(AccordionItem oldWidget) =>
      value != oldWidget.value ||
      headingLevel != oldWidget.headingLevel ||
      trailing != oldWidget.trailing ||
      itemStyle != oldWidget.itemStyle ||
      titleStyle != oldWidget.titleStyle ||
      bodyStyle != oldWidget.bodyStyle;
}
