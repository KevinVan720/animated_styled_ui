import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/marks.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One item of a [StyledAccordion]: a title, and what is below it while it is
/// open.
@immutable
class StyledAccordionItem with Diagnosticable {
  /// Creates an item.
  const StyledAccordionItem(
    this.title, {
    this.key,
    this.leading,
    this.enabled = true,
    required this.child,
  });

  /// Its title.
  final String title;

  /// What tells it from the others if they can change their places, or come and
  /// go, as in every list of widgets. Without one, its place does that.
  final Key? key;

  /// What is before the title, such as an [Icon].
  final Widget? leading;

  /// Whether somebody can open and close it.
  final bool enabled;

  /// What is below the title.
  ///
  /// It is built when the item opens for the first time. After that, it keeps
  /// its state while the item is closed, such as the text in a field.
  final Widget child;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'));
  }
}

/// Titles that open what is below them, such as questions with their answers.
///
/// ```dart
/// StyledAccordion(
///   items: const [
///     StyledAccordionItem('What does it cost?', child: Text('Nothing.')),
///     StyledAccordionItem('Who made it?', child: Text('We did.')),
///   ],
/// )
/// ```
///
/// It keeps track of what is open. If you want to do that yourself, pass the
/// [open] items, and change them in [onChanged].
///
/// With an [itemStyle], every item becomes a card:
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
    required this.items,
    this.multiple = false,
    this.open,
    this.initiallyOpen = const {},
    this.onChanged,
    this.trailing,
    this.style,
    this.itemStyle,
    this.titleStyle,
    this.bodyStyle,
  });

  /// The items.
  final List<StyledAccordionItem> items;

  /// Whether several items can be open at once. Otherwise, opening one closes
  /// the other one.
  final bool multiple;

  /// The numbers of the items that are open, from 0. Without them, the
  /// accordion keeps track of that.
  final Set<int>? open;

  /// The numbers of the items that are open at the start, if there is no
  /// [open].
  final Set<int> initiallyOpen;

  /// Called with the numbers of all open items after somebody has opened or
  /// closed one.
  final ValueChanged<Set<int>>? onChanged;

  /// What is at the end of each title. Without it, this is an arrow. While an
  /// item is open, it is upside down.
  final Widget? trailing;

  /// What the box around all items looks like, on top of
  /// [StyledThemeData.accordion].
  final Style? style;

  /// What the box around each title and its content looks like, on top of
  /// [StyledThemeData.accordionItem]. While the item is open, this and the
  /// [titleStyle] are in the state [WidgetState.selected].
  final Style? itemStyle;

  /// What the titles look like, on top of [StyledThemeData.accordionTitle].
  final Style? titleStyle;

  /// What the box around the content of an item looks like, on top of
  /// [StyledThemeData.accordionBody]. Its [Style.hidden] says how it opens and
  /// closes.
  final Style? bodyStyle;

  /// What stays the same if an item moves.
  Object _idOf(int index) => items[index].key ?? index;

  Set<Object>? _idsOf(Set<int>? numbers) => numbers == null
      ? null
      : {
          for (final (index, _) in items.indexed)
            if (numbers.contains(index)) _idOf(index),
        };

  @override
  Widget build(BuildContext context) {
    assert(
      multiple || (open ?? initiallyOpen).length <= 1,
      'Only one item can be open, unless `multiple` is true.',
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
      expanded: _idsOf(open),
      initiallyExpanded: _idsOf(initiallyOpen)!,
      onExpansionChanged: (ids) => onChanged?.call({
        for (final (index, _) in items.indexed)
          if (ids.contains(_idOf(index))) index,
      }),
      child: LimitedBox(
        maxWidth: Place.fieldWidth,
        child: Part(
          look: look,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, item) in items.indexed)
                _Item(
                  key: ValueKey(_idOf(index)),
                  id: _idOf(index),
                  item: item,
                  trailing: trailing ?? const DownArrow(),
                  style: itemStyle,
                  titleStyle: titleStyle,
                  bodyStyle: bodyStyle,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatefulWidget {
  const _Item({
    super.key,
    required this.id,
    required this.item,
    required this.trailing,
    required this.style,
    required this.titleStyle,
    required this.bodyStyle,
  });

  final Object id;
  final StyledAccordionItem item;
  final Widget trailing;
  final Style? style, titleStyle, bodyStyle;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  bool _isOpen = false;

  /// Whether its content has been built, and keeps its state from now on.
  bool _wasOpen = false;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final _Item(:item, :id) = widget;
    final body = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        clipBehavior: Clip.hardEdge,
        motion: base.slowMotion,
        hidden: const Style(height: 0, opacity: 0),
      ),
      part: (theme) => theme.accordionBody,
      own: widget.bodyStyle,
    );
    return RawDisclosure(
      value: id,
      enabled: item.enabled,
      heading: true,
      // Elsewhere, this would be read like a second title.
      regionLabel: kIsWeb ? item.title : null,
      maintainState: true,
      motion: rawMotionOf(body.motion),
      headerBuilder: (context, details) {
        _isOpen = details.isExpanded;
        if (_isOpen) _wasOpen = true;
        return _Title(
          item: item,
          isOpen: _isOpen,
          onPressed: details.toggle,
          style: widget.titleStyle,
          trailing: widget.trailing,
        );
      },
      bodyBuilder: (context, details) => Part.opening(
        look: body,
        open: details.animation,
        child: _wasOpen ? item.child : null,
      ),
      layoutBuilder: (context, header, body) {
        final states = {
          if (_isOpen) WidgetState.selected,
          if (!item.enabled) WidgetState.disabled,
        };
        return Part(
          look: lookOf(
            context,
            base: base,
            plain: Style(motion: base.slowMotion),
            part: (theme) => theme.accordionItem,
            own: widget.style,
            states: states,
          ),
          states: states,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [header, ?body],
          ),
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.item,
    required this.isOpen,
    required this.onPressed,
    required this.style,
    required this.trailing,
  });

  final StyledAccordionItem item;
  final bool isOpen;
  final VoidCallback? onPressed;
  final Style? style;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final button = RawButton(
      onPressed: onPressed,
      selected: isOpen,
      semanticLabel: item.title,
      excludeSemantics: true,
      builder: (context, states, _) {
        final look = lookOf(
          context,
          base: base,
          plain: Style(
            minHeight: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: base.tint(0),
            shape: base.corners(),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
            motion: base.motion,
            focused: base.focusLine,
            disabled: BaseLook.disabled,
          ),
          part: (theme) => theme.accordionTitle,
          own: style,
          states: states,
          answersTo: answersToPress,
        );
        return Part(
          look: look,
          states: states,
          child: IconsLikeText(
            child: Row(
              spacing: 12,
              children: [
                ?item.leading,
                Expanded(child: Text(item.title)),
                StyledContainer.controlled(
                  states: const {},
                  style: Style(
                    turns: isOpen ? 0.5 : 0,
                    motion: motionIn(context, base.slowMotion),
                  ),
                  child: trailing,
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!isOnIPhone || onPressed == null) return button;
    return Semantics(
      hint: isOpen ? words.expandedIconTapHint : words.collapsedIconTapHint,
      child: button,
    );
  }
}
