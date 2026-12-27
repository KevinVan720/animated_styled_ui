import 'package:animated_styled_ui/src/arrow.dart';
import 'package:animated_styled_ui/src/components/accordion.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A title that opens what is below it, such as a question with its answer.
///
/// ```dart
/// StyledDisclosure(
///   title: 'How do I get there?',
///   child: const Text('Take the bus to the market.'),
/// )
/// ```
///
/// It keeps track of whether it is open. If you want to do that yourself, set
/// [expanded], and change it in [onExpansionChanged].
///
/// Several of them belong into a [StyledAccordion].
///
/// With a [style], it becomes a card:
///
/// ```dart
/// style: const Style(
///   color: Color(0xFFF4F4F5),
///   shape: RoundedRectangleBorder(
///     borderRadius: BorderRadius.all(Radius.circular(12)),
///   ),
///   selected: Style(color: Color(0xFFE0E7FF)),
/// )
/// ```
class StyledDisclosure extends StatefulWidget {
  /// Creates a title with something below it.
  const StyledDisclosure({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.value,
    this.enabled = true,
    this.expanded,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
    this.headingLevel,
    this.style,
    this.titleStyle,
    this.bodyStyle,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// The title.
  final String title;

  /// What is before the title, such as an [Icon].
  final Widget? leading;

  /// What is at the end of the title. Without it, this is an arrow. While it is
  /// open, it is upside down.
  final Widget? trailing;

  /// What a [StyledAccordion] calls it in [StyledAccordion.expanded]. Without
  /// one, this is its [key], or else its place in there, from 0.
  final Object? value;

  /// Whether somebody can open and close it.
  final bool enabled;

  /// Whether it is open. Without this, it keeps track of that. In a
  /// [StyledAccordion], that one does.
  final bool? expanded;

  /// Whether it is open at the start, if there is no [expanded].
  final bool initiallyExpanded;

  /// Called after somebody has opened or closed it.
  final ValueChanged<bool>? onExpansionChanged;

  /// Which level the title has in the outline of a page, from 1 to 6. A screen
  /// reader in a browser says it.
  final int? headingLevel;

  /// What the box around the title and the content looks like, on top of
  /// [StyledThemeData.disclosure]. While it is open, this and the [titleStyle]
  /// are in the state [WidgetState.selected].
  final Style? style;

  /// What the title looks like, on top of [StyledThemeData.disclosureTitle].
  final Style? titleStyle;

  /// What the box around the content looks like, on top of
  /// [StyledThemeData.disclosureBody]. Its [Style.hidden] says how it opens and
  /// closes.
  final Style? bodyStyle;

  /// Lets you give the title the focus.
  final FocusNode? focusNode;

  /// Whether the title has the focus at the start.
  final bool autofocus;

  /// What is below the title.
  ///
  /// It is built when it opens for the first time. After that, it keeps its
  /// state while it is closed, such as the text in a field.
  final Widget child;

  @override
  State<StyledDisclosure> createState() => _StyledDisclosureState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(DiagnosticsProperty<Object>('value', value, defaultValue: null))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(
        DiagnosticsProperty<bool>('expanded', expanded, defaultValue: null),
      );
  }
}

class _StyledDisclosureState extends State<StyledDisclosure> {
  bool _isOpen = false;

  /// Whether its content has been built, and keeps its state from now on.
  bool _wasOpen = false;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context), around = AccordionItem.of(context);
    final StyledDisclosure(:title, :enabled) = widget;
    final body = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        clipBehavior: Clip.hardEdge,
        motion: base.slowMotion,
        hidden: const Style(height: 0, opacity: 0),
      ),
      part: (theme) => theme.disclosureBody,
      own: around?.bodyStyle?.merge(widget.bodyStyle) ?? widget.bodyStyle,
    );
    Set<WidgetState> states() => {
      if (_isOpen) WidgetState.selected,
      if (!enabled) WidgetState.disabled,
    };
    Style look() => lookOf(
      context,
      base: base,
      plain: Style(motion: base.slowMotion),
      part: (theme) => theme.disclosure,
      own: around?.itemStyle?.merge(widget.style) ?? widget.style,
      states: states(),
    );
    final disclosure = PressOnce(
      child: RawDisclosure(
        value: around?.value,
        expanded: widget.expanded,
        initiallyExpanded: widget.initiallyExpanded,
        onExpansionChanged: widget.onExpansionChanged,
        enabled: enabled,
        heading: true,
        headingLevel:
            widget.headingLevel ?? around?.headingLevel ?? usualHeadingLevel,
        // Elsewhere, this would be read like a second title.
        regionLabel: kIsWeb ? title : null,
        maintainState: true,
        motion: rawMotionOf(body.motion),
        headerBuilder: (context, details) {
          _isOpen = details.isExpanded;
          if (_isOpen) _wasOpen = true;
          final box = look();
          return _Title(
            edge: paddingOf(context, box) == EdgeInsets.zero ? box : null,
            title: title,
            leading: widget.leading,
            trailing:
                widget.trailing ??
                around?.trailing ??
                const StyledGlyph(RawGlyph.expand),
            isOpen: _isOpen,
            onPressed: details.toggle,
            style:
                around?.titleStyle?.merge(widget.titleStyle) ??
                widget.titleStyle,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
          );
        },
        bodyBuilder: (context, details) => Part.opening(
          look: body,
          open: details.animation,
          child: _wasOpen ? widget.child : null,
        ),
        layoutBuilder: (context, header, body) {
          final box = look();
          return Part(
            look: box,
            states: states(),
            ground: base.inside(box).page,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [header, ?body],
            ),
          );
        },
      ),
    );
    return around != null
        ? disclosure
        : LimitedBox(maxWidth: Place.fieldWidth, child: disclosure);
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.edge,
    required this.title,
    required this.leading,
    required this.trailing,
    required this.isOpen,
    required this.onPressed,
    required this.style,
    required this.focusNode,
    required this.autofocus,
  });

  /// The look of the box that it is at the edge of.
  final Style? edge;
  final String title;
  final Widget? leading;
  final Widget trailing;
  final bool isOpen;
  final VoidCallback? onPressed;
  final Style? style;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final button = RawButton(
      onPressed: onPressed,
      focusNode: focusNode,
      autofocus: autofocus,
      selected: isOpen,
      semanticLabel: title,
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
            focused: base.focusLine(edge),
            disabled: BaseLook.disabled,
          ),
          kind: (theme) => theme.titles,
          part: (theme) => theme.disclosureTitle,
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
                ?leading,
                Expanded(child: Text(title)),
                TurningArrow(isOpen: isOpen, child: trailing),
              ],
            ),
          ),
        );
      },
    );
    if (isOnAndroid) {
      return SaysIfOpen(isOpen, toggle: onPressed, child: button);
    }
    if (!isOnIPhone || onPressed == null) return button;
    return Semantics(
      hint: isOpen ? words.expandedIconTapHint : words.collapsedIconTapHint,
      child: button,
    );
  }
}
