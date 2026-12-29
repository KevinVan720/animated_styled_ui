import 'package:animated_styled_ui/src/arrow.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/joined.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/said_as.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A button for what most people want, and beside it an arrow that opens a menu
/// with other ways to do that.
///
/// ```dart
/// StyledSplitButton(
///   onPressed: save,
///   items: [
///     StyledMenuItem(label: 'Save as…', onPressed: saveAs),
///     StyledMenuItem(label: 'Save a copy', onPressed: saveCopy),
///   ],
///   child: const Text('Save'),
/// )
/// ```
///
/// The tab key stops at both, and the arrow key that points down opens the menu
/// from each of them.
class StyledSplitButton extends StatelessWidget {
  /// Creates a button that looks like a [StyledButton].
  const StyledSplitButton({
    super.key,
    required this.onPressed,
    required this.items,
    this.placement = const RawPopoverPlacement(align: RawPopoverAlign.end),
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.menuSemanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.icon,
    required this.child,
  }) : _kind = ButtonKind.normal;

  /// Creates a button that looks like a [StyledButton.secondary].
  const StyledSplitButton.secondary({
    super.key,
    required this.onPressed,
    required this.items,
    this.placement = const RawPopoverPlacement(align: RawPopoverAlign.end),
    this.style,
    this.menuStyle,
    this.itemStyle,
    this.semanticLabel,
    this.menuSemanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.icon,
    required this.child,
  }) : _kind = ButtonKind.secondary;

  final ButtonKind _kind;

  /// Called for a tap on the button, and for the enter key or the space bar.
  /// Without it, only the menu can be used.
  final VoidCallback? onPressed;

  /// What is in the menu. Without items, only the button can be used.
  final List<StyledMenuItem> items;

  /// Where the menu opens, if there is enough space. Without this, that is below
  /// the button, and both end at the same place.
  final RawPopoverPlacement placement;

  /// What both parts look like, on top of [StyledThemeData.button] or
  /// [StyledThemeData.secondaryButton]. Its width is that of both together.
  /// While the menu is open, the arrow is in the state [WidgetState.selected].
  final Style? style;

  /// What the box around the items looks like, on top of
  /// [StyledThemeData.menu].
  final Style? menuStyle;

  /// What each item looks like, on top of [StyledThemeData.menuItem].
  final Style? itemStyle;

  /// What a screen reader says instead of the texts in the button.
  final String? semanticLabel;

  /// What a screen reader calls the arrow and the menu. Without this, that is
  /// "More options" in the language of the app.
  final String? menuSemanticLabel;

  /// Lets you give the button the focus.
  final FocusNode? focusNode;

  /// Whether the button has the focus at the start.
  final bool autofocus;

  /// What is before the [child].
  final Widget? icon;

  /// What is in the button, usually a [Text].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = ButtonBox.lookIn(
      context,
      {if (onPressed == null && items.isEmpty) WidgetState.disabled},
      kind: _kind,
      style: style,
    );
    final menuName =
        menuSemanticLabel ??
        RawWidgetsLocalizations.of(context).splitButtonMenuLabel;
    return Place(
      look: look,
      child: MovingBox(
        style: Style(
          width: look.width,
          minWidth: look.minWidth,
          maxWidth: look.maxWidth,
          motion: look.motion,
        ),
        child: StyledMenuButton.custom(
          items: items,
          placement: placement,
          // It belongs to both halves, and only one of them opens it.
          morphs: false,
          menuStyle: menuStyle,
          itemStyle: itemStyle,
          semanticLabel: menuName,
          buttonBuilder: (context, toggle, isOpen) =>
              _Halves(this, menuName: menuName, toggle: toggle, isOpen: isOpen),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
      )
      ..add(IterableProperty<StyledMenuItem>('items', items))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(
        StringProperty(
          'menuSemanticLabel',
          menuSemanticLabel,
          defaultValue: null,
        ),
      );
  }
}

/// The button and the arrow beside each other.
///
/// The `RawSplitButton` of ui_core only knows a [String] for the button and for
/// each item. So a screen reader would not say what else is in them, or which
/// item is selected, and the button could not have a [FocusNode] of the app.
class _Halves extends StatefulWidget {
  const _Halves(
    this.button, {
    required this.menuName,
    required this.toggle,
    required this.isOpen,
  });

  final StyledSplitButton button;
  final String menuName;

  /// Opens and closes the menu, if there is one.
  final VoidCallback? toggle;
  final bool isOpen;

  @override
  State<_Halves> createState() => _HalvesState();
}

class _HalvesState extends State<_Halves> with SingleTickerProviderStateMixin {
  late final _states = [
    for (var half = 0; half < 2; half++)
      WidgetStatesController()..addListener(() => setState(() {})),
  ];
  final _places = [PieceOfAll(), PieceOfAll()];
  final _arrow = FocusNode(debugLabel: 'StyledSplitButton');
  final _opener = Opener();

  /// The space between both, and where they are cut apart: if the line between
  /// them belongs to the arrow, and if it belongs to the button.
  late final _middle = Glide(
    vsync: this,
    places: _findMiddle(),
    padding: EdgeInsets.zero,
  );

  List<double> _findMiddle() {
    final look = _lookOf(0, const {});
    if (look.side
        case BorderSide(
          style: BorderStyle.solid,
          :final width,
          :final strokeAlign,
        )
        when width > 0 && look.painter == null) {
      // Both have a border, and there it is the same line.
      return [
        width * strokeAlign,
        width * (strokeAlign - 1) / 2,
        width * (strokeAlign + 1) / 2,
      ];
    }
    return const [2, 1, 1];
  }

  void _move() => _middle.moveTo(
    _findMiddle(),
    EdgeInsets.zero,
    slideIn(context, _lookOf(0, const {}).motion),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _move();
  }

  @override
  void didUpdateWidget(_Halves oldWidget) {
    super.didUpdateWidget(oldWidget);
    _move();
  }

  @override
  void dispose() {
    _middle.dispose();
    _arrow.dispose();
    for (final states in _states) {
      states.dispose();
    }
    super.dispose();
  }

  void _onArrow() {
    if (!widget.isOpen) {
      // When the menu closes, the focus goes back to what had it before. That
      // is not the button: whoever then presses enter wants the menu again.
      _arrow.requestFocus();
      FocusManager.instance.applyFocusChangesIfNeeded();
    }
    widget.toggle!();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.arrowDown ||
        widget.isOpen ||
        widget.toggle == null) {
      return KeyEventResult.ignored;
    }
    widget.toggle!();
    return KeyEventResult.handled;
  }

  /// What a half looks like in some [states]. It has its own part of the shape
  /// and of a gradient, but the width is that of both.
  Style _lookOf(int half, Set<WidgetState> states) {
    final look = ButtonBox.lookIn(
      context,
      states,
      kind: widget.button._kind,
      style: widget.button.style,
    );
    return lookInside(look, hasWidth: false).merge(
      Style(
        // Neither of them is too narrow for a finger.
        minWidth: BaseLook.of(context).target,
        // An arrow needs less space around it than a text.
        padding: half == 0 ? null : _aroundArrow(look.padding),
        gradient: _places[half].partOf(look.gradient),
        shape: pieceOf(
          look.shape,
          direction: Axis.horizontal,
          textDirection: Directionality.of(context),
          isFirst: half == 0,
          isLast: half == 1,
        ),
        side:
            look.side ??
            switch (look.shape) {
              OutlinedBorder(:final side) => side,
              _ => null,
            },
      ),
    );
  }

  static EdgeInsets _aroundArrow(EdgeInsetsGeometry? padding) {
    final EdgeInsets(:horizontal, :top, :bottom) =
        padding?.resolve(TextDirection.ltr) ?? EdgeInsets.zero;
    final beside = horizontal * 0.3;
    return EdgeInsets.fromLTRB(beside, top, beside, bottom);
  }

  Widget _buildHalf(
    int half, {
    required VoidCallback? onPressed,
    required String? semanticLabel,
    bool? isOpen,
    FocusNode? focusNode,
    bool autofocus = false,
    required Widget child,
  }) => RawTapTargetPadding(
    child: GestureDetector(
      excludeFromSemantics: true,
      // While the menu is open, a tap beside it only closes it, also a tap on
      // something that is disabled.
      onTap: widget.isOpen ? widget.toggle : null,
      child: _reach(
        half,
        RawButton(
          statesController: _states[half],
          onPressed: half == 0 ? _opener.around(onPressed) : onPressed,
          onKeyEvent: _onKey,
          selected: isOpen ?? false,
          expanded: isOpen,
          focusNode: focusNode,
          autofocus: autofocus,
          builder: (context, states, child) => Part(
            look: _lookOf(
              half,
              states,
            ).merge(const Style(outline: BorderSide.none)),
            states: states,
            opener: half == 0 ? _opener : null,
            child: Hug(
              child: SaidAs(semanticLabel, child: IconsLikeText(child: child!)),
            ),
          ),
          child: child,
        ),
      ),
    ),
  );

  /// Only the first half can open something that grows out of it.
  Widget _reach(int half, Widget button) =>
      half == 0 ? ButtonReach(opener: _opener, child: button) : button;

  /// The line around the half that has the focus. It is in front of the other
  /// half, too.
  Widget _buildRing(int half) {
    final look = _lookOf(half, _states[half].value);
    return MovingBox(
      style: Style(
        shape: look.shape,
        outline: look.outline,
        offset: look.offset,
        offsetFraction: look.offsetFraction,
        scale: look.scale,
        turns: look.turns,
        transformAlignment: look.transformAlignment,
        motion: look.motion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final _Halves(:button, :menuName, :toggle, :isOpen) = widget;
    bool isIn(int half, WidgetState state) =>
        _states[half].value.contains(state);
    // The line between them goes with the half under a mouse, but not with one
    // that is disabled, or that moves away under a finger.
    final isLineOfButton =
        isIn(1, WidgetState.pressed) ||
        isIn(1, WidgetState.disabled) && !isIn(0, WidgetState.disabled) ||
        isIn(0, WidgetState.hovered) && !isIn(0, WidgetState.pressed);
    final children = [
      _buildHalf(
        0,
        onPressed: isOpen && button.onPressed != null
            ? toggle
            : button.onPressed,
        semanticLabel: button.semanticLabel,
        focusNode: button.focusNode,
        autofocus: button.autofocus,
        child: IconAndText(icon: button.icon, child: button.child),
      ),
      JoinedChild(
        grows: false,
        child: _buildHalf(
          1,
          onPressed: toggle == null ? null : _onArrow,
          semanticLabel: menuName,
          isOpen: isOpen,
          focusNode: _arrow,
          child: CursorComesBack(
            isOpen: isOpen,
            child: TurningArrow(isOpen: isOpen),
          ),
        ),
      ),
    ];
    final rings = [_buildRing(0), _buildRing(1)];
    return ListenableBuilder(
      listenable: _middle,
      builder: (context, _) {
        final [spacing, cutBefore, cutAfter] = _middle.values;
        return Joined(
          spacing: spacing,
          cut: isLineOfButton ? cutAfter : cutBefore,
          places: _places,
          inFront: rings,
          children: children,
        );
      },
    );
  }
}
