import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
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
class StyledButton extends StatelessWidget {
  /// Creates a button.
  const StyledButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  }) : _kind = ButtonKind.normal;

  /// Creates a button that is less important than others, such as "Cancel".
  ///
  /// It has the shape, the size and the font of the other buttons, but not
  /// their colors.
  const StyledButton.secondary({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  }) : _kind = ButtonKind.secondary;

  /// Creates a button without a box around it, such as "Forgot password?", or
  /// one with only an icon.
  ///
  /// Under a mouse, you can see that it has the form of the other buttons.
  const StyledButton.plain({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  }) : _kind = ButtonKind.plain;

  /// Creates a button for something that nobody can undo, such as "Delete".
  ///
  /// It has the form of the other buttons, but the color of an error.
  const StyledButton.destructive({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  }) : _kind = ButtonKind.destructive;

  final ButtonKind _kind;

  /// Called for a tap, and for the enter key or the space bar. Without it, and
  /// without an [onLongPress], the button is disabled.
  final VoidCallback? onPressed;

  /// Called if somebody holds the button for a while.
  final VoidCallback? onLongPress;

  /// What it looks like, on top of [StyledThemeData.button],
  /// [StyledThemeData.secondaryButton], [StyledThemeData.plainButton] or
  /// [StyledThemeData.destructiveButton].
  final Style? style;

  /// What a screen reader says instead of the texts in the button. A button
  /// with only an icon needs one.
  final String? semanticLabel;

  /// Lets you give the button the focus.
  final FocusNode? focusNode;

  /// Whether the button has the focus at the start.
  final bool autofocus;

  /// What is in the button, such as a [Text] or an [Icon].
  final Widget child;

  @override
  Widget build(BuildContext context) => ButtonBox(
    kind: _kind,
    style: style,
    onPressed: onPressed,
    onLongPress: onLongPress,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
    child: child,
  );
}

/// A button that stays on until somebody taps it again, such as a filter, a
/// favorite, or a card to choose.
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
    style: style,
    onPressed: switch (onChanged) {
      final onChanged? => () => onChanged(!selected),
      null => null,
    },
    selected: selected,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
    child: child,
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
  toggle;

  /// What a theme says about it.
  Style? of(StyledThemeData theme) => switch (this) {
    normal => theme.button,
    secondary => theme.secondaryButton,
    plain => theme.plainButton,
    destructive => theme.destructiveButton,
    toggle => theme.toggle,
  };

  /// What a theme says about something that has the same form.
  Style? formOf(StyledThemeData theme) => switch (this) {
    secondary || plain || destructive => theme.button,
    normal || toggle => null,
  };

  /// Its look without any styles.
  Style builtIn(BaseLook base, {required bool isOn}) => switch (this) {
    normal => _plainButton(base),
    secondary => _plainSecondary(base),
    plain => _plainWithoutBox(base),
    destructive => _plainDestructive(base),
    toggle => _plainToggle(base, isOn: isOn),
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
    textStyle: TextStyle(color: BaseLook.textOn(base.error, BaseLook.white)),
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
    this.selected = false,
    this.isOpen,
    this.isPlaced = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// What a button looks like in some [states].
  static Style lookIn(
    BuildContext context,
    Set<WidgetState> states, {
    required ButtonKind kind,
    required Style? style,
  }) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: kind.builtIn(base, isOn: states.contains(WidgetState.selected)),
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

  /// Whether it is on. Only for a toggle, a screen reader also says that.
  final bool selected;

  /// Whether something is open that belongs to it. Null if there is nothing.
  final bool? isOpen;

  /// Whether something around it has its margin already.
  final bool isPlaced;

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
    Style look(Set<WidgetState> states) =>
        lookIn(context, states, kind: kind, style: style);
    final button = RawTapTargetPadding(
      child: RawButton(
        onPressed: onPressed,
        onLongPress: onLongPress,
        selected: selected,
        semanticSelected: kind == ButtonKind.toggle ? selected : null,
        expanded: isOpen,
        semanticLabel: semanticLabel,
        excludeSemantics: semanticLabel != null,
        focusNode: focusNode,
        autofocus: autofocus,
        builder: (context, states, child) {
          final inside = lookInside(look(states));
          final box = Part(
            look: inside,
            states: states,
            child: Hug(child: IconsLikeText(child: child!)),
          );
          return isOpen == null
              ? box
              : CursorComesBack(isOpen: isOpen!, child: box);
        },
        child: child,
      ),
    );
    if (isPlaced) return button;
    return Place(
      look: look({
        if (selected) WidgetState.selected,
        if (onPressed == null && onLongPress == null) WidgetState.disabled,
      }),
      child: button,
    );
  }
}
