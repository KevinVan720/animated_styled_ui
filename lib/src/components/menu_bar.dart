import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/raw_menu.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One of the menus of a [StyledMenuBar].
@immutable
class StyledMenu with Diagnosticable {
  /// Creates a menu.
  const StyledMenu({required this.label, required this.items});

  /// Its name in the bar.
  final String label;

  /// What is in it. Without any, it is disabled.
  final List<StyledMenuItem> items;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(IterableProperty<StyledMenuItem>('items', items));
  }
}

/// All commands of an app in some menus beside each other, as on a computer.
///
/// ```dart
/// StyledMenuBar(
///   menus: [
///     StyledMenu(
///       label: 'File',
///       items: [
///         StyledMenuItem(label: 'New', onPressed: create),
///         StyledMenuItem(label: 'Open…', onPressed: open),
///       ],
///     ),
///     StyledMenu(label: 'Edit', items: editItems),
///   ],
/// )
/// ```
///
/// While one of them is open, a mouse over the name of another one opens that,
/// and so do the arrow keys. If there is too little space, the last ones are in
/// another line.
///
/// On a Mac, most apps have their menus at the top of the screen. For that,
/// there is Flutter's [PlatformMenuBar].
class StyledMenuBar extends StatefulWidget {
  /// Creates a bar with some menus.
  const StyledMenuBar({
    super.key,
    required this.menus,
    this.style,
    this.barItemStyle,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
  });

  /// The menus, in their order.
  final List<StyledMenu> menus;

  /// What the box around the names looks like, on top of
  /// [StyledThemeData.menuBar].
  final Style? style;

  /// What each name looks like, on top of [StyledThemeData.menuBarItem]. While
  /// its menu is open, it is in the state [WidgetState.selected].
  final Style? barItemStyle;

  /// What the box around the items of a menu looks like, on top of
  /// [StyledThemeData.menu].
  final Style? menuStyle;

  /// What each item of a menu looks like, on top of
  /// [StyledThemeData.menuItem].
  final Style? itemStyle;

  /// What a screen reader calls the bar. Without this, it is "Menu bar" in the
  /// language of the app.
  final String? semanticLabel;

  @override
  State<StyledMenuBar> createState() => _StyledMenuBarState();
}

class _StyledMenuBarState extends State<StyledMenuBar> with KeepsMenus {
  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(shape: base.corners(1.25), motion: base.motion),
      part: (theme) => theme.menuBar,
      own: widget.style,
    );
    final inside = base.inside(look);
    final menuLook = RawMenuLook(
      this,
      menuStyle: widget.menuStyle,
      itemStyle: widget.itemStyle,
    );
    return Place(
      look: look,
      child: Part(
        look: lookInside(look),
        ground: inside.page,
        child: Hug(
          alignment: AlignmentDirectional.centerStart,
          child: AroundPopup(
            child: RawMenuBar(
              semanticLabel: widget.semanticLabel,
              menus: [
                for (final menu in kept.menus)
                  RawMenuEntry(
                    label: menu.label,
                    children: entriesOf(menu.items),
                  ),
              ],
              barBuilder: (context, names) => Wrap(children: names),
              itemBuilder: (context, entry, level, states) => switch (level) {
                RawMenuLevel.bar => _name(context, inside, entry.label, states),
                RawMenuLevel.menu => menuLook.item(entry, states),
              },
              dividerBuilder: menuLook.line,
              surfaceBuilder: menuLook.boxWithMotion,
            ),
          ),
        ),
      ),
    );
  }

  Widget _name(
    BuildContext context,
    BaseLook base,
    String label,
    Set<WidgetState> touches,
  ) {
    final states = {
      ...touches,
      // For ui_core, it isn't selected any more when the mouse leaves it.
      if (context.widget case RawButton(expanded: true)) WidgetState.selected,
    };
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        minHeight: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: base.tint(0),
        shape: base.corners(0.75),
        motion: base.motion,
        selected: Style(color: base.tint(0.1)),
        focused: base.focusLine(),
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.menuBarItem,
      own: widget.barItemStyle,
      states: states,
      answersTo: answersToPress,
    );
    return ConstrainedBox(
      // It isn't as high as what a finger needs, but all of that can be tapped.
      constraints: BoxConstraints(
        minWidth: base.target,
        minHeight: base.target,
      ),
      child: Hug(
        child: Place(
          look: look,
          child: Part(
            look: lookInside(look),
            states: states,
            child: Hug(child: Text(label)),
          ),
        ),
      ),
    );
  }
}
