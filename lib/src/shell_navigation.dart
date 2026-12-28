import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/bar_strip.dart';
import 'package:animated_styled_ui/src/bars.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/app_shell.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/components/navigation_bar.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/drawer_column.dart';
import 'package:animated_styled_ui/src/keep_toasts_above.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/navigation_looks.dart';
import 'package:animated_styled_ui/src/numbers.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/turning_label.dart';
import 'package:animated_styled_ui/src/with_mark.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawPopoverAlign, RawPopoverPlacement, RawPopoverSide;

/// The bar of a `StyledAppShell` on a phone. It looks like a
/// [StyledNavigationBar].
class ShellBar extends StatelessWidget {
  /// Creates a bar.
  const ShellBar({
    super.key,
    required this.looks,
    required this.selectedIndex,
    required this.action,
    required this.items,
    required this.group,
  });

  /// What it looks like.
  final BarLooks looks;

  /// Which item is chosen.
  final int selectedIndex;

  /// What is at the end of the bar.
  final StyledShellAction? action;

  /// Each part of the app, with a [ShellItem].
  final List<Widget> items;

  /// Is around the [items] for a screen reader. The [action] isn't one of them.
  final Widget Function(Widget child) group;

  @override
  Widget build(BuildContext context) => KeepToastsAbove(
    child: BarFrame(
      looks: looks,
      direction: Axis.horizontal,
      trailing: ComeAndGo(
        direction: Axis.horizontal,
        children: [
          if (action case final action?)
            Padding(
              key: const PartKey('action'),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _Action(action: action, isInBar: true),
            ),
        ],
      ),
      child: group(
        BarStrip(
          looks: looks,
          chosen: selectedIndex.toDouble(),
          direction: Axis.horizontal,
          children: items,
        ),
      ),
    ),
  );
}

/// How wide a rail with these [destinations] is when nothing moves any more.
///
/// After it was a drawer, its items still have the letters and the padding of
/// that for a while. So they can't say how much space they need in the end.
double railWidthOf(
  BuildContext context, {
  required BarLooks looks,
  required List<StyledDestination> destinations,
  required int selectedIndex,
}) {
  final inBar = Style(textStyle: looks.bar.textStyle);
  var width = 0.0;
  for (final (index, destination) in destinations.indexed) {
    final look = looks.tabIn(context, {
      if (index == selectedIndex) WidgetState.selected,
    });
    width = max(
      width,
      TurningLabel.widthBelow(context, destination.label, inBar.merge(look)),
    );
  }
  return _limitsIn(context, looks).constrainWidth(width) +
      _notchBeside(context) +
      (looks.bar.padding ?? EdgeInsets.zero).horizontal +
      (looks.bar.margin ?? EdgeInsets.zero).horizontal;
}

/// How wide the look of a rail lets the column in it be.
BoxConstraints _limitsIn(BuildContext context, BarLooks looks) {
  final Style(:width, :minWidth, :maxWidth, :padding) = looks.bar;
  final isInside = looks.safeArea == BarSafeArea.inside;
  return BoxConstraints(
    minWidth: width ?? minWidth ?? 0,
    maxWidth: width ?? maxWidth ?? double.infinity,
  ).deflate(
    EdgeInsets.only(
      left:
          (padding ?? EdgeInsets.zero).horizontal +
          (isInside ? _notchBeside(context) : 0),
    ),
  );
}

/// How much space there is for a notch at the side of a rail.
double _notchBeside(BuildContext context) {
  final EdgeInsets(:left, :right) = MediaQuery.paddingOf(context);
  return Directionality.of(context) == TextDirection.rtl ? right : left;
}

/// The rail or the drawer of a `StyledAppShell`, along the side of a window. It
/// looks like a [StyledNavigationRail] or a `StyledNavigationDrawer`, and each
/// of them can turn into the other one.
class ShellSide extends StatefulWidget {
  /// Creates a rail or a drawer.
  const ShellSide({
    super.key,
    required this.looks,
    required this.maxWidth,
    required this.column,
    required this.isDrawer,
    required this.startsHidden,
    required this.isHidden,
    required this.header,
    required this.action,
    required this.destinations,
    required this.selectedIndex,
    required this.items,
    required this.footer,
  });

  /// What it looks like.
  final BarLooks looks;

  /// How wide the window is.
  final double maxWidth;

  /// Tells the [items] how wide this is.
  final ColumnWidth column;

  /// Whether it is a drawer, and not a rail.
  final bool isDrawer;

  /// Whether it comes in from the side, and whether it goes away there.
  final bool startsHidden, isHidden;

  /// What is above and below everything else in a drawer.
  final Widget? header, footer;

  /// What is above the [items].
  final StyledShellAction? action;

  /// The parts of the app.
  final List<StyledDestination> destinations;

  /// Which one is chosen.
  final int selectedIndex;

  /// The button for each of the [destinations], with a [ShellItem].
  final List<Widget> items;

  @override
  State<ShellSide> createState() => _ShellSideState();
}

class _ShellSideState extends State<ShellSide> {
  final _numbers = Numbers();

  /// The button stays the same while it gets or loses its tooltip.
  final _button = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final ShellSide(
      :looks,
      :maxWidth,
      :isDrawer,
      :destinations,
      :selectedIndex,
    ) = widget;
    final numbers = _numbers.of([
      for (final destination in destinations) destination.label,
    ]);
    final motion = looks.indicatorIn(context).motion;
    // This is how wide the content of a drawer is at least.
    final width =
        min(maxWidth, looks.bar.width ?? 0) -
        paddingOf(context, looks.bar).horizontal -
        MediaQuery.paddingOf(context).horizontal;
    Widget? inDrawer(Widget? child) => child == null || !isDrawer
        ? null
        : Gliding(
            places: [width],
            motion: looks.bar.motion,
            builder: (context, width) => ListenableBuilder(
              listenable: width,
              builder: (context, _) =>
                  _OnlyInDrawer(width: width.values.first, child: child),
            ),
          );
    return MovingBox(
      // It comes out of the side, and goes back in there.
      style: const Style(childAlignment: AlignmentDirectional.centerEnd)
          .merge(ComeAndGo.styleIn(context, direction: Axis.horizontal)),
      startsHidden: widget.startsHidden,
      hidden: widget.isHidden,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: BarFrame(
          looks: looks,
          direction: Axis.vertical,
          child: _Column(
            rail: isDrawer ? null : _limitsIn(context, looks),
            width: widget.column,
            child: DrawerColumn(
              look: looks.bar,
              header: inDrawer(widget.header),
              action: switch (widget.action) {
                final action? => _Action(
                  buttonKey: _button,
                  action: action,
                  hasLabel: isDrawer,
                  column: widget.column,
                  motion: looks.bar.motion,
                ),
                null => null,
              },
              footer: inDrawer(widget.footer),
              // In a bar, ui_core does this.
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                role: SemanticsRole.tabBar,
                child: _Present(
                  numbers: {...numbers},
                  child: ComeAndGo(
                    builder: (context, children) => BarStrip(
                      looks: looks,
                      chosen: numbers[selectedIndex],
                      direction: Axis.vertical,
                      children: children,
                    ),
                    children: [
                      for (final (index, item) in widget.items.indexed)
                        InView(
                          key: PartKey(numbers[index]),
                          isChosen: index == selectedIndex,
                          motion: motion,
                          child: _ButtonOrPicture(
                            number: numbers[index],
                            button: item,
                            picture: ShellItem(
                              destination: destinations[index],
                              place: isDrawer
                                  ? NavigationPlace.drawer
                                  : NavigationPlace.rail,
                              column: widget.column,
                              looks: looks,
                              states: const {},
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Knows the [numbers] of the items that are still there. The others are on
/// their way out.
class _Present extends InheritedWidget {
  const _Present({required this.numbers, required super.child});

  final Set<num> numbers;

  @override
  bool updateShouldNotify(_Present oldWidget) =>
      !setEquals(numbers, oldWidget.numbers);
}

/// The [button] of an item, or only a [picture] of it while it goes away.
///
/// ui_core knows its buttons by their place in the list. If one of them isn't
/// there any more, its button would get the name of the next one, or fail.
class _ButtonOrPicture extends StatelessWidget {
  const _ButtonOrPicture({
    required this.number,
    required this.button,
    required this.picture,
  });

  final num number;
  final Widget button, picture;

  @override
  Widget build(BuildContext context) {
    final present = context.dependOnInheritedWidgetOfExactType<_Present>()!;
    return present.numbers.contains(number)
        ? button
        : ExcludeSemantics(child: picture);
  }
}

/// One of the parts of the app, in any of the three.
class ShellItem extends StatelessWidget {
  /// Creates an item.
  const ShellItem({
    super.key,
    required this.destination,
    required this.place,
    required this.column,
    required this.looks,
    required this.states,
  });

  /// What it leads to.
  final StyledDestination destination;

  /// Where it is.
  final NavigationPlace place;

  /// The one of the [ShellSide].
  final ColumnWidth column;

  /// What it looks like.
  final BarLooks looks;

  /// The states that it is in.
  final Set<WidgetState> states;

  @override
  Widget build(BuildContext context) {
    final StyledDestination(:icon, :selectedIcon, :label, :badge) = destination;
    if (place == NavigationPlace.bar) {
      return BarTab(looks: looks, tab: destination.item, states: states);
    }
    final isChosen = states.contains(WidgetState.selected);
    if (isChosen) BarStrip.tell(context, states);
    final look = looks.tabIn(context, states);
    return Part(
      look: look,
      states: states,
      child: TurningLabel(
        isBeside: place == NavigationPlace.drawer,
        column: column,
        alignment: look.childAlignment ?? AlignmentDirectional.centerStart,
        motion: looks.base.slowMotion,
        icon: isChosen ? selectedIcon ?? icon : icon,
        label: label,
        badge: badge == null
            ? null
            : OnIcon(isTrue: place == NavigationPlace.rail, child: badge),
      ),
    );
  }
}

/// The button for what somebody can do everywhere.
class _Action extends StatelessWidget {
  const _Action({
    this.buttonKey,
    required this.action,
    this.isInBar = false,
    this.hasLabel = false,
    this.column,
    this.motion,
  });

  final Key? buttonKey;
  final StyledShellAction action;

  /// Whether it is at the bottom of a phone, and not at the side of a window.
  final bool isInBar;

  /// Whether there is space for the label. Otherwise, it is in a tooltip.
  final bool hasLabel;

  /// What this is in, if that can get wider, and how it does that.
  final ColumnWidth? column;
  final StyleMotion? motion;

  @override
  Widget build(BuildContext context) {
    final StyledShellAction(
      :icon,
      :label,
      :onPressed,
      :items,
      :style,
      :menuStyle,
    ) = action;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        if (column != null)
          Flexible(
            child: _OnlyInDrawer(
              column: column,
              // It moves together with the drawer, so that the icon goes
              // straight to its new place.
              child: ComeAndGo(
                direction: Axis.horizontal,
                motion: motion,
                // Beside something else, it would have no limit.
                builder: (context, children) =>
                    children.firstOrNull ?? const SizedBox.shrink(),
                children: [
                  if (hasLabel)
                    Padding(
                      key: const PartKey('label'),
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
    final button = items == null
        ? StyledButton(
            key: buttonKey,
            onPressed: onPressed,
            style: style,
            semanticLabel: label,
            child: content,
          )
        : StyledMenuButton(
            key: buttonKey,
            items: items,
            morphs: true,
            // It grows away from the edge of the window that it is at.
            placement: isInBar
                ? const RawPopoverPlacement(
                    side: RawPopoverSide.above,
                    align: RawPopoverAlign.end,
                  )
                : const RawPopoverPlacement(align: RawPopoverAlign.start),
            style: style,
            menuStyle: menuStyle,
            semanticLabel: label,
            child: content,
          );
    if (hasLabel) return button;
    return OptionalTooltip(
      message: label,
      placement: RawPopoverPlacement(
        side: isInBar ? RawPopoverSide.above : RawPopoverSide.end,
        align: RawPopoverAlign.center,
        preferredExtent: 48,
        matchAnchorWidth: false,
      ),
      child: button,
    );
  }
}

/// Makes a [rail] only as wide as it has to be within these limits. Without
/// them, it is a drawer, which has a width of its own.
///
/// An [IntrinsicWidth] would also ask what is in a drawer how wide it wants to
/// be. A moving box takes that for its own width, so a drawer with a header
/// would close in another way than it opens.
class _Column extends SingleChildRenderObjectWidget {
  const _Column({
    required this.rail,
    required this.width,
    required super.child,
  });

  final BoxConstraints? rail;
  final ColumnWidth width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderColumn(rail, width);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderColumn)
        ..rail = rail
        ..width = width;
}

class _RenderColumn extends RenderIntrinsicWidth {
  _RenderColumn(this._rail, this.width);

  ColumnWidth width;

  /// How wide it was as a rail, or will be.
  double? _railWidth;

  BoxConstraints? _rail;
  set rail(BoxConstraints? value) {
    if (value == _rail) return;
    _rail = value;
    markNeedsLayout();
  }

  /// On its way, a drawer says how wide it is now, and how wide it will be.
  static BoxConstraints _now(BoxConstraints limits) =>
      limits.tighten(width: limits.minWidth);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _rail == null
      ? child!.getDryLayout(_now(constraints))
      : super.computeDryLayout(constraints);

  @override
  void performLayout() {
    final child = this.child!;
    final BoxConstraints limits;
    if (_rail case final rail?) {
      final needed = child.getMaxIntrinsicWidth(constraints.maxHeight);
      _railWidth = rail.constrainWidth(needed);
      limits = constraints.tighten(width: _railWidth);
    } else {
      limits = _now(constraints);
    }
    width
      ..spare = max(0, limits.maxWidth - (_railWidth ?? limits.maxWidth))
      ..missing = _rail == null ? constraints.maxWidth - limits.maxWidth : 0
      ..isGiven = constraints.hasTightWidth;
    child.layout(limits, parentUsesSize: true);
    size = child.size;
  }
}

/// Something that is only in a drawer. A rail has no space for it, so it never
/// asks for any, also not while it still goes away.
///
/// If it has a [width] in the drawer, it already has that while the drawer
/// opens. So its texts don't move from line to line. In a [column], it can
/// already be as wide as it can be when that is open.
class _OnlyInDrawer extends SingleChildRenderObjectWidget {
  const _OnlyInDrawer({this.width = 0, this.column, required super.child});

  final double width;
  final ColumnWidth? column;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOnlyInDrawer(_limits, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderOnlyInDrawer)
        ..constraintsTransform = _limits
        ..textDirection = Directionality.of(context);

  BoxConstraints _limits(BoxConstraints limits) => limits.copyWith(
    minWidth: max(width, limits.minWidth),
    maxWidth: max(width, limits.maxWidth + (column?.missing ?? 0)),
  );
}

class _RenderOnlyInDrawer extends RenderConstraintsTransformBox {
  _RenderOnlyInDrawer(BoxConstraintsTransform limits, TextDirection direction)
    : super(
        alignment: AlignmentDirectional.topStart,
        textDirection: direction,
        constraintsTransform: limits,
        clipBehavior: Clip.hardEdge,
      );

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}
