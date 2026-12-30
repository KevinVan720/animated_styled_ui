import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/confirming.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/in_header.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/said_as.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A button that only needs a style.
///
/// ```dart
/// StyledButton(
///   onPressed: save,
///   style: const Style(color: Color(0xFF16A34A), shape: StadiumBorder()),
///   child: const Text('Save'),
/// )
/// ```
///
/// While it is hovered or pressed, it gets a little darker or lighter, whatever
/// color it has. With [Style.hovered] and [Style.pressed], you decide that
/// yourself.
///
/// Beside an important button, a less important one is a
/// [StyledButton.secondary], and one that deletes something is a
/// [StyledButton.destructive]. A [StyledButton.plain] has no box around it. For
/// other kinds, such as one with only a border, use other styles. They can be
/// constants that the whole app shares.
///
/// The most important thing that somebody can do on a page can be a
/// [StyledButton.floating] in front of it. For a button with only an icon,
/// there is a `StyledIconButton`.
class StyledButton extends StatelessWidget {
  /// Creates a button.
  const StyledButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.busy = false,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.icon,
    required Widget this.child,
  }) : _kind = ButtonKind.normal;

  /// Creates a button that is less important than others, such as "Cancel".
  ///
  /// It has the shape, the size and the font of the other buttons, but not
  /// their colors.
  const StyledButton.secondary({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.busy = false,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.icon,
    required Widget this.child,
  }) : _kind = ButtonKind.secondary;

  /// Creates a button without a box around it, such as "Forgot password?", or
  /// one with only an icon.
  ///
  /// Under a mouse, you can see that it has the form of the other buttons.
  const StyledButton.plain({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.busy = false,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.icon,
    required Widget this.child,
  }) : _kind = ButtonKind.plain;

  /// Creates a button for something that nobody can undo, such as "Delete".
  ///
  /// It has the form of the other buttons, but the color of an error.
  const StyledButton.destructive({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.busy = false,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.icon,
    required Widget this.child,
  }) : _kind = ButtonKind.destructive;

  /// Creates a round button in front of a page, such as the one that writes a
  /// new message. A `StyledScaffold` has a place for it.
  ///
  /// ```dart
  /// StyledButton.floating(
  ///   onPressed: write,
  ///   icon: const Icon(penIcon),
  ///   semanticLabel: 'New message',
  /// )
  /// ```
  ///
  /// With a [child], such as a [Text], it gets wider, and it moves there if the
  /// text appears later.
  const StyledButton.floating({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.busy = false,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required Widget this.icon,
    this.child,
  }) : assert(
         child != null || semanticLabel != null,
         'A button with only an icon needs a semanticLabel.',
       ),
       _kind = ButtonKind.floating;

  final ButtonKind _kind;

  /// Called for a tap, and for the enter key or the space bar. Without it, and
  /// without an [onLongPress], the button is disabled.
  final VoidCallback? onPressed;

  /// Called if somebody holds the button for a while.
  final VoidCallback? onLongPress;

  /// Whether it is still doing what somebody has pressed it for, such as sending
  /// something. Then a line runs around in the place of the [icon].
  ///
  /// Nobody can press it again until it is done. Unlike a disabled button, it
  /// keeps its colors, and also the focus. So a second press of the enter key
  /// doesn't press something else.
  final bool busy;

  /// What it looks like, on top of [StyledThemeData.button],
  /// [StyledThemeData.secondaryButton], [StyledThemeData.plainButton],
  /// [StyledThemeData.destructiveButton] or [StyledThemeData.floatingButton].
  final Style? style;

  /// What a screen reader says instead of the texts in the button. A button
  /// with only an icon needs one.
  final String? semanticLabel;

  /// Lets you give the button the focus.
  final FocusNode? focusNode;

  /// Whether the button has the focus at the start.
  final bool autofocus;

  /// What is before the [child], such as an [Icon].
  final Widget? icon;

  /// What is in the button, usually a [Text].
  final Widget? child;

  @override
  Widget build(BuildContext context) => ButtonBox(
    kind: _kind,
    style: style,
    onPressed: onPressed,
    onLongPress: onLongPress,
    isBusy: busy,
    semanticLabel: semanticLabel,
    around: _kind == ButtonKind.floating
        ? (button) => OptionalTooltip(
            // Its text can come and go.
            message: child == null ? semanticLabel : null,
            child: button,
          )
        : null,
    focusNode: focusNode,
    autofocus: autofocus,
    child: IconAndText(icon: busy ? const BusySign() : icon, child: child),
  );
}

/// A button that stays on until somebody taps it again, such as a filter, a
/// favorite, or a card to choose. Several of them can be in a
/// `StyledToggleGroup`.
///
/// ```dart
/// StyledToggle(
///   selected: isBold,
///   onChanged: (isBold) => setState(() => this.isBold = isBold),
///   style: const Style(selected: Style(color: Color(0xFFF59E0B))),
///   child: const Text('Bold'),
/// )
/// ```
class StyledToggle extends StatelessWidget {
  /// Creates a toggle.
  const StyledToggle({
    super.key,
    required this.selected,
    required this.onChanged,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// Whether it is on.
  final bool selected;

  /// Called with the new value. Without it, the toggle is disabled.
  final ValueChanged<bool>? onChanged;

  /// What it looks like, on top of [StyledThemeData.toggle]. While it is on, it
  /// is in the state [WidgetState.selected].
  final Style? style;

  /// What a screen reader says instead of the texts in the toggle. One with
  /// only an icon needs it.
  final String? semanticLabel;

  /// Lets you give the toggle the focus.
  final FocusNode? focusNode;

  /// Whether the toggle has the focus at the start.
  final bool autofocus;

  /// What is in the toggle, such as a [Text] or an [Icon].
  final Widget child;

  @override
  Widget build(BuildContext context) => ButtonBox(
    kind: ButtonKind.toggle,
    isToggle: true,
    style: style,
    onPressed: switch (onChanged) {
      final onChanged? => () => onChanged(!selected),
      null => null,
    },
    selected: selected,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
    child: IconAndText(child: child),
  );
}

/// What kind of button something is.
enum ButtonKind {
  /// One that does something important.
  normal,

  /// One that does something less important.
  secondary,

  /// One without a box.
  plain,

  /// One that does something that nobody can undo.
  destructive,

  /// One that is on or off.
  toggle,

  /// One with only an icon.
  icon,

  /// One in front of the page.
  floating;

  /// What a theme says about it.
  Style? of(StyledThemeData theme) => switch (this) {
    normal => theme.button,
    secondary => theme.secondaryButton,
    plain => theme.plainButton,
    destructive => theme.destructiveButton,
    toggle => theme.toggle,
    icon => theme.iconButton,
    floating => theme.floatingButton,
  };

  /// What a theme says about something that has the same form.
  Style? formOf(StyledThemeData theme) => switch (this) {
    secondary || plain || destructive => theme.button,
    // It is much smaller, so only the shape and the way it moves can be the
    // same.
    icon => switch (theme.button) {
      final button? => Style(
        shape: button.shape,
        motion: button.motion,
        pressed: Style(scale: button.pressed?.scale),
      ),
      null => null,
    },
    normal || toggle || floating => null,
  };

  /// Its look without any styles.
  Style builtIn(BaseLook base, {required bool isOn}) => switch (this) {
    normal => _plainButton(base),
    secondary => _plainSecondary(base),
    plain => _plainWithoutBox(base),
    destructive => _plainDestructive(base),
    toggle => _plainToggle(base, isOn: isOn),
    icon => _plainIcon(base),
    floating => _plainFloating(base),
  };
}

Style _plainButton(BaseLook base) => Style(
  minHeight: 40,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  color: base.accent,
  shape: base.corners(),
  textStyle: TextStyle(color: base.onAccent, fontWeight: FontWeight.w600),
  textAlign: TextAlign.center,
  motion: base.motion,
  focused: base.focusRing,
  pressed: const Style(scale: 0.97),
  disabled: BaseLook.disabled,
);

Style _plainSecondary(BaseLook base) => _plainButton(base).merge(
  Style(
    color: base.tint(0.09),
    textStyle: TextStyle(color: base.ink),
  ),
);

Style _plainWithoutBox(BaseLook base) => _plainButton(base).merge(
  Style(
    color: base.tint(0),
    textStyle: TextStyle(color: base.accentText),
  ),
);

Style _plainDestructive(BaseLook base) => _plainButton(base).merge(
  Style(
    color: base.error,
    textStyle: TextStyle(color: base.textOn(base.error, BaseLook.white)),
  ),
);

Style _plainToggle(BaseLook base, {required bool isOn}) =>
    _plainButton(base).merge(
      Style(
        color: base.tint(0),
        side: BorderSide(color: isOn ? base.accentLine : base.tint(0.35)),
        textStyle: TextStyle(color: base.ink),
        selected: Style(
          color: base.accent,
          textStyle: TextStyle(color: base.onAccent),
        ),
      ),
    );

Style _plainIcon(BaseLook base) => Style(
  minWidth: 36,
  minHeight: 36,
  padding: const EdgeInsets.all(6),
  color: base.tint(0),
  shape: base.corners(),
  textStyle: TextStyle(color: base.ink, fontSize: 15),
  motion: base.motion,
  focused: base.focusRing,
  pressed: const Style(scale: 0.94),
  selected: Style(
    color: base.accent.withValues(alpha: 0.12),
    textStyle: TextStyle(color: base.accentText),
  ),
  disabled: BaseLook.disabled,
);

Style _plainFloating(BaseLook base) => _plainButton(base).merge(
  Style(
    minWidth: 56,
    minHeight: 56,
    padding: const EdgeInsets.all(16),
    shape: base.corners(2),
    shadows: BaseLook.shadows,
    textStyle: const TextStyle(fontSize: 16),
  ),
);

/// An icon and a text beside each other, or only one of them.
///
/// If one of them comes or goes, the other one glides to its new place. If
/// there is another one instead, that fades in.
class IconAndText extends StatelessWidget {
  /// Creates the content of something that can have an [icon].
  const IconAndText({
    super.key,
    this.icon,
    this.spacing = 8,
    this.motion,
    this.child,
  });

  /// What is at the start.
  final Widget? icon;

  /// How much space is between both.
  final double spacing;

  /// How it changes. Without this, it is the motion of what opens.
  final StyleMotion? motion;

  /// What is after the [icon].
  final Widget? child;

  /// Numbers just go on, see [ChangingText].
  static Object? _valueOf(Widget? widget) => switch (widget) {
    Text(:final data?) => ChangingText.wordsIn(data),
    _ => Changing.valueOf(widget),
  };

  @override
  Widget build(BuildContext context) {
    final motion = this.motion ?? BaseLook.of(context).slowMotion;
    const text = PartKey('text');
    Widget changing(Key key, Widget child) => Changing(
      key: key,
      value: _valueOf(child),
      motion: motion,
      child: child,
    );
    return ComeAndGo(
      direction: Axis.horizontal,
      motion: motion,
      builder: (context, children) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final child in children)
            child.key == text ? Flexible(child: child) : child,
        ],
      ),
      children: [
        if (icon case final icon?) changing(const PartKey('icon'), icon),
        if (icon != null && child != null)
          SizedBox(key: const PartKey('space'), width: spacing),
        if (child case final child?) changing(text, child),
      ],
    );
  }
}

/// Everything that is a button: with a look, and with nothing around it that
/// can be tapped by accident.
class ButtonBox extends StatelessWidget {
  /// Creates a button.
  const ButtonBox({
    super.key,
    required this.kind,
    required this.style,
    required this.onPressed,
    this.onLongPress,
    this.isBusy = false,
    this.selected = false,
    this.isToggle = false,
    this.isOpen,
    this.isPlaced = false,
    this.opener,
    this.morphs = false,
    this.around,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// What a button looks like in some [states].
  static Style lookIn(
    BuildContext context,
    Set<WidgetState> states, {
    BaseLook? base,
    required ButtonKind kind,
    Style? plain,
    required Style? style,
  }) {
    base ??= BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: kind
          .builtIn(base, isOn: states.contains(WidgetState.selected))
          .merge(kind == ButtonKind.plain ? InHeader.buttonAt(context) : null)
          .merge(plain),
      formOf: kind.formOf,
      part: kind.of,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
  }

  /// Whose look it has, before its [style].
  final ButtonKind kind;

  /// Its own style.
  final Style? style;

  /// What it does.
  final VoidCallback? onPressed, onLongPress;

  /// Whether it is still doing that.
  final bool isBusy;

  /// Whether it is on.
  final bool selected;

  /// Whether a screen reader says that it is on or off.
  final bool isToggle;

  /// Whether something is open that belongs to it. Null if there is nothing.
  final bool? isOpen;

  /// Whether something around it has its margin already.
  final bool isPlaced;

  /// What its popup finds it with.
  final Opener? opener;

  /// Whether it turns into that.
  final bool morphs;

  /// Puts something around the button, but not around its margin.
  final Widget Function(Widget button)? around;

  /// What a screen reader says instead of its texts.
  final String? semanticLabel;

  /// How it gets the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  /// What is in it.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style look(Set<WidgetState> states) =>
        lookIn(context, states, base: base, kind: kind, style: style);
    final box = RawTapTargetPadding(
      child: CanOpen(
        opener: opener,
        builder: (context, opener) => RawButton(
          // This way, it can still have the focus.
          enabled: isBusy ? true : null,
          onPressed: isBusy ? null : opener.around(onPressed),
          onLongPress: isBusy ? null : opener.around(onLongPress),
          semanticValue: isBusy ? SaysBusy.wordOf(context) : null,
          selected: selected,
          semanticSelected: isToggle ? selected : null,
          expanded: isOpen,
          focusNode: focusNode,
          autofocus: autofocus,
          builder: (context, states, child) {
            // If it turns into something, that is the answer to a press. In
            // another color, nobody would believe that it is the same box.
            if (morphs && isOpen!) {
              states = states.difference(const {WidgetState.pressed});
            }
            // A mouse can't do anything with it now.
            if (isBusy) states = states.difference(answersToPress);
            final now = look(states);
            final part = Part(
              look: lookInside(now),
              states: states,
              ground: base.inside(now).page,
              opener: opener,
              child: SaysBusy(
                isBusy: isBusy,
                child: Hug(
                  child: SaidAs(
                    semanticLabel,
                    child: IconsLikeText(
                      canGrow: kind != ButtonKind.icon,
                      child: child!,
                    ),
                  ),
                ),
              ),
            );
            return isOpen == null
                ? part
                : CursorComesBack(isOpen: isOpen!, child: part);
          },
          child: child,
        ),
      ),
    );
    final button = around?.call(box) ?? box;
    if (isPlaced) return button;
    return Place(
      look: look({
        if (selected) WidgetState.selected,
        if (onPressed == null && onLongPress == null && !isBusy)
          WidgetState.disabled,
      }),
      child: button,
    );
  }
}
