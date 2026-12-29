import 'dart:math' show min;

import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/choice.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/checkbox.dart';
import 'package:animated_styled_ui/src/components/list_section.dart';
import 'package:animated_styled_ui/src/components/radio.dart';
import 'package:animated_styled_ui/src/components/switch.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/outer_button.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/same_content.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph;

/// One row of a list, such as a message or a setting.
///
/// ```dart
/// StyledListTile(
///   leading: const Icon(languageIcon),
///   title: const Text('Language'),
///   trailing: const Text('English'),
///   showArrow: true,
///   onPressed: chooseLanguage,
/// )
/// ```
///
/// If there is a [StyledSwitch], a [StyledCheckbox] or a [StyledRadio] in it
/// and no [onPressed], then the whole row is that control. A tap on the title
/// changes it, and a screen reader reads the texts as its name:
///
/// ```dart
/// StyledListTile(
///   title: const Text('Dark mode'),
///   trailing: StyledSwitch(
///     value: isDark,
///     onChanged: (isDark) => setState(() => this.isDark = isDark),
///   ),
/// )
/// ```
///
/// With an [onPressed], both do something else, so the control needs a
/// `semanticLabel`.
///
/// What is added to it opens, and what is gone closes, such as a checkbox while
/// somebody chooses some of the rows. Several rows belong in a
/// [StyledListSection].
class StyledListTile extends StatelessWidget {
  /// Creates a row.
  const StyledListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onPressed,
    this.selected,
    this.showArrow = false,
    this.enabled = true,
    this.style,
    this.subtitleStyle,
    this.focusNode,
    this.autofocus = false,
  });

  /// What it is about, usually a [Text].
  final Widget title;

  /// What else there is to say. It is below the [title].
  final Widget? subtitle;

  /// What is at the start, such as an [Icon] or a picture.
  final Widget? leading;

  /// What is at the end, such as a control. A [Text] looks like the [subtitle].
  /// If there is too little space, it is below the [title].
  final Widget? trailing;

  /// Called for a tap, and for the enter key or the space bar. Without it, the
  /// row is only there to be read, or it belongs to the control in it.
  final VoidCallback? onPressed;

  /// Whether it is the chosen one, such as the message that is open. With null,
  /// nobody can choose it.
  final bool? selected;

  /// Whether there is an arrow at the end, because it opens another page.
  final bool showArrow;

  /// Whether it can be used. A control in it has to know that by itself.
  final bool enabled;

  /// What it looks like, on top of [StyledThemeData.listTile]. While it is
  /// chosen, it is in the state [WidgetState.selected].
  final Style? style;

  /// What the [subtitle] looks like, on top of
  /// [StyledThemeData.listTileSubtitle]. It has the same states.
  final Style? subtitleStyle;

  /// Lets you give the row the focus, if it has an [onPressed].
  final FocusNode? focusNode;

  /// Whether the row has the focus at the start.
  final bool autofocus;

  static bool _isChoice(Widget? child) =>
      child is StyledSwitch || child is StyledCheckbox || child is StyledRadio;

  @override
  Widget build(BuildContext context) {
    final facts = {
      if (selected ?? false) WidgetState.selected,
      if (!enabled) WidgetState.disabled,
    };
    return Place(
      look: _look(context, facts),
      usualWidth: Place.fieldWidth,
      child: SameContent(
        builder: (context, content, opener) => switch (onPressed) {
          final onPressed? => OuterButton(
            onPressed: onPressed,
            enabled: enabled,
            selected: selected,
            focusNode: focusNode,
            autofocus: autofocus,
            opener: opener,
            builder: (context, states) =>
                _box(context, content, opener, states),
          ),
          null when _isChoice(trailing) => _around(
            trailing!,
            content,
            opener,
            facts,
          ),
          null when _isChoice(leading) => _around(
            leading!,
            content,
            opener,
            facts,
          ),
          null => Semantics(
            container: true,
            selected: selected,
            enabled: enabled ? null : false,
            child: _box(context, content, opener, facts),
          ),
        },
      ),
    );
  }

  /// The row as a part of the [control] in it.
  Widget _around(
    Widget control,
    Key content,
    Opener opener,
    Set<WidgetState> facts,
  ) => ChoiceSurroundings(
    builder: (context, states, face) => _box(context, content, opener, {
      ...facts,
      // It shows by itself whether it is on, or has the focus.
      ...states.difference({WidgetState.selected, WidgetState.focused}),
    }, face),
    child: control,
  );

  Style _look(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainTile(base).merge(SectionItem.lookOf(context)),
      part: (theme) => theme.listTile,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
  }

  /// The row in these [states]. If it belongs to a control, [face] is what
  /// that looks like.
  Widget _box(
    BuildContext context,
    Key content,
    Opener opener,
    Set<WidgetState> states, [
    Widget? face,
  ]) {
    final base = BaseLook.of(context);
    final look = lookInside(_look(context, states), isWide: true);
    final EdgeInsets(:left, :top, :right, :bottom) = paddingOf(context, look);
    // A control can be almost as high as the row. So only the texts have all of
    // the space above and below.
    final (above, below) = (min(top, 4.0), min(bottom, 4.0));
    final inside = base.inside(look);
    final subtitleLook = lookOf(
      context,
      base: inside,
      plain: Style(
        textStyle: TextStyle(fontSize: 12.5, color: inside.tint(0.7)),
        motion: base.motion,
      ),
      part: (theme) => theme.listTileSubtitle,
      own: subtitleStyle,
      states: states,
    );
    Widget quiet(Widget child) => Part(
      look: subtitleLook,
      states: states,
      child: IconsLikeText(child: child),
    );

    // A control takes care of its opacity by itself, but not of that of the
    // row that belongs to it.
    Widget part(Widget child, {bool isFace = false}) => LazyContainer(
      style: Style(
        opacity: face == null || isFace ? null : look.opacity,
        motion: look.motion,
      ),
      child: child,
    );
    final isFaceLast = _isChoice(trailing);
    final isFaceFirst = !isFaceLast && _isChoice(leading);
    final first = isFaceFirst ? face ?? leading : leading;
    final last = isFaceLast ? face ?? trailing : trailing;

    return Part(
      key: content,
      look: look.merge(
        Style(
          padding: EdgeInsets.fromLTRB(left, above, right, below),
          opacity: face == null ? null : 1,
        ),
      ),
      states: states,
      ground: inside.page,
      opener: opener,
      child: IconsLikeText(
        child: Row(
          children: [
            ComeAndGo(
              direction: Axis.horizontal,
              children: [
                if (first != null)
                  Padding(
                    key: const PartKey('leading'),
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: part(
                      isFace: isFaceFirst,
                      ChangingChild(given: leading, child: first),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Gliding(
                places: const [],
                padding: EdgeInsets.only(
                  top: top - above,
                  bottom: bottom - below,
                ),
                motion: look.motion,
                builder: (context, space) => ListenableBuilder(
                  listenable: space,
                  builder: (context, button) => Beside(
                    spaceBelow: space.padding.bottom,
                    texts: part(
                      Padding(
                        padding: space.padding,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            title,
                            ComeAndGo(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (subtitle case final subtitle?)
                                  KeyedSubtree(
                                    key: const PartKey('subtitle'),
                                    child: quiet(subtitle),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    button: button!,
                  ),
                  child: ComeAndGo(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (last != null)
                        KeyedSubtree(
                          key: const PartKey('trailing'),
                          child: part(
                            isFace: isFaceLast,
                            ChangingChild(
                              given: trailing,
                              child: last is Text ? quiet(last) : last,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            ComeAndGo(
              direction: Axis.horizontal,
              children: [
                if (showArrow)
                  Padding(
                    key: const PartKey('arrow'),
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: part(quiet(const StyledGlyph(RawGlyph.chevronEnd))),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('button', value: onPressed != null, ifTrue: 'button'))
      ..add(DiagnosticsProperty<bool>('selected', selected, defaultValue: null))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'));
  }
}

/// The look of a row in a list.
Style plainTile(BaseLook base) => Style(
  width: double.infinity,
  minHeight: 48,
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  color: base.tint(0),
  shape: base.corners(),
  motion: base.motion,
  focused: base.focusLine(),
  selected: Style(
    color: base.accent.withValues(alpha: 0.12),
    side: base.wantsContrast
        ? BorderSide(color: base.accentLine, width: 1.5)
        : null,
  ),
  disabled: BaseLook.disabled,
);
