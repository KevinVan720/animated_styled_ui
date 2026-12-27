import 'dart:math' show max;

import 'package:animated_styled_ui/src/held_cursor.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/split_layout.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/turned.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Two parts of a page with a handle between them, so somebody can give one of
/// them more space.
///
/// ```dart
/// StyledSplitView(
///   initialFraction: 0.3,
///   minFirst: 200,
///   minSecond: 320,
///   first: const Projects(),
///   second: const Tasks(),
/// )
/// ```
///
/// It fills all of the space that there is. For three parts, put another one
/// into the first or the second.
///
/// The arrow keys move the handle, too. Enter makes the first part as small as
/// it can be, and then as large as it was.
class StyledSplitView extends StatefulWidget {
  /// Creates two parts with a handle between them.
  const StyledSplitView({
    super.key,
    this.axis = Axis.horizontal,
    this.initialFraction = 0.5,
    this.onFractionChanged,
    this.minFirst = 0,
    this.minSecond = 0,
    this.handleStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.first,
    required this.second,
  }) : assert(
         initialFraction >= 0 && initialFraction <= 1,
         'The initialFraction of a StyledSplitView has to be from 0 to 1.',
       );

  /// Whether both parts are beside each other, or below each other.
  final Axis axis;

  /// How much of the space the [first] part has at the start, from 0 to 1.
  final double initialFraction;

  /// Called with the new fraction while somebody moves the handle.
  final ValueChanged<double>? onFractionChanged;

  /// How wide or high each part is at least.
  final double minFirst, minSecond;

  /// What the handle looks like, on top of [StyledThemeData.splitHandle].
  ///
  /// It is for two parts beside each other: its [Style.width] is how thick the
  /// handle is, also if one part is below the other.
  final Style? handleStyle;

  /// What a screen reader calls the handle, instead of "Resize".
  final String? semanticLabel;

  /// Lets you give the handle the focus.
  final FocusNode? focusNode;

  /// Whether the handle has the focus at the start.
  final bool autofocus;

  /// The part at the start, or at the top.
  final Widget first;

  /// The part at the end, or at the bottom.
  final Widget second;

  @override
  State<StyledSplitView> createState() => _StyledSplitViewState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<Axis>('axis', axis, defaultValue: Axis.horizontal))
      ..add(
        DoubleProperty('initialFraction', initialFraction, defaultValue: 0.5),
      )
      ..add(DoubleProperty('minFirst', minFirst, defaultValue: 0))
      ..add(DoubleProperty('minSecond', minSecond, defaultValue: 0))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

/// A line that gets thicker under a mouse.
Style _plainHandle(BaseLook base) => Style(
  width: 1,
  height: double.infinity,
  color: base.tint(0.14),
  motion: base.motion,
  hovered: Style(width: 3, color: base.tint(0.35)),
  focused: base.focusRing,
  pressed: Style(width: 3, color: base.accentLine),
);

// This isn't RawSplitView: that always needs a height, so it can't be in a page
// that scrolls. And beyond a limit, its handle loses the mouse.
class _StyledSplitViewState extends State<StyledSplitView> {
  final _layout = GlobalKey();
  final _cursor = HeldCursor();

  /// Where somebody has moved the handle to.
  late double _fraction = widget.initialFraction;

  /// Where the handle was before the first part got as small as it can be.
  double? _before;

  /// Where the handle can be, as far as there is space.
  (double, double) _limits = (0, 1);

  /// How far the finger is from the middle of the handle while it moves that.
  double? _held;

  RenderSplit get _split =>
      _layout.currentContext!.findRenderObject()! as RenderSplit;

  @override
  void didUpdateWidget(StyledSplitView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.axis == oldWidget.axis || _held == null) return;
    // The finger loses the handle, and Flutter doesn't say so.
    _held = null;
    _cursor.letGo();
  }

  double _inLimits(double fraction) =>
      clampDouble(fraction, _limits.$1, _limits.$2);

  void _moveTo(double fraction) {
    _before = null;
    if (fraction == _fraction) return;
    setState(() => _fraction = fraction);
    widget.onFractionChanged?.call(fraction);
  }

  void _onDragStart(DragStartDetails details) {
    final split = _split;
    setState(() {
      _held = split.distanceTo(split.globalToLocal(details.globalPosition));
    });
    _cursor.hold(context);
  }

  void _onDrag(DragUpdateDetails details) {
    final held = _held, split = _split;
    if (held == null) return;
    final point = split.globalToLocal(details.globalPosition);
    _moveTo(split.fractionAfter(split.distanceTo(point) - held));
  }

  void _onDragEnd() {
    if (_held == null) return;
    setState(() => _held = null);
    _cursor.letGo();
  }

  /// The enter key closes the first part, and opens it again.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!enterKeys.contains(event.logicalKey) || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final now = _inLimits(_fraction);
    if (_before case final before?) {
      _moveTo(_inLimits(before));
    } else if (now > _limits.$1) {
      _moveTo(_limits.$1);
      _before = now;
    }
    return KeyEventResult.handled;
  }

  Style _lookOf(BaseLook base, Set<WidgetState> states) {
    final look = lookOf(
      context,
      base: base,
      plain: _plainHandle(base),
      part: (theme) => theme.splitHandle,
      own: widget.handleStyle,
      states: states,
      answersTo: answersToAll,
    );
    return _isRow ? look : turned(context, look);
  }

  bool get _isRow => widget.axis == Axis.horizontal;

  /// How much space something with this [look] takes between both parts.
  double _extentOf(Style look) {
    final margin = marginOf(context, look);
    return _isRow
        ? (look.width ?? look.minWidth ?? 0) + margin.horizontal
        : (look.height ?? look.minHeight ?? 0) + margin.vertical;
  }

  Widget _part(Widget child, {required bool isClosed}) => FocusTraversalGroup(
    policy: FocusTraversalGroup.maybeOf(context),
    child: ExcludeFocus(
      excluding: isClosed,
      child: Semantics(container: true, explicitChildNodes: true, child: child),
    ),
  );

  Widget _draggable({
    required Set<PointerDeviceKind> devices,
    required HitTestBehavior behavior,
    required Widget child,
  }) => GestureDetector(
    behavior: behavior,
    supportedDevices: devices,
    excludeFromSemantics: true,
    onHorizontalDragStart: _isRow ? _onDragStart : null,
    onHorizontalDragUpdate: _isRow ? _onDrag : null,
    onHorizontalDragEnd: _isRow ? (_) => _onDragEnd() : null,
    onHorizontalDragCancel: _isRow ? _onDragEnd : null,
    onVerticalDragStart: _isRow ? null : _onDragStart,
    onVerticalDragUpdate: _isRow ? null : _onDrag,
    onVerticalDragEnd: _isRow ? null : (_) => _onDragEnd(),
    onVerticalDragCancel: _isRow ? null : _onDragEnd,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final StyledSplitView(:minFirst, :minSecond) = widget;
    final base = BaseLook.of(context), isRow = _isRow;
    final look = _lookOf(base, const {}), gap = _extentOf(look);
    final value = _inLimits(_fraction);
    final cursor = isRow
        ? SystemMouseCursors.resizeLeftRight
        : SystemMouseCursors.resizeUpDown;

    // A mouse hits a thin line. A finger can also be beside it, but there it
    // only moves the handle: a tap is for what is below it.
    final thickness = [
      gap,
      _extentOf(_lookOf(base, const {WidgetState.hovered})),
      12.0,
    ].reduce(max);
    final handle = _draggable(
      devices: const {
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.unknown,
      },
      behavior: HitTestBehavior.translucent,
      child: Center(
        child: SizedBox(
          width: isRow ? thickness : null,
          height: isRow ? null : thickness,
          child: _draggable(
            devices: const {PointerDeviceKind.mouse},
            behavior: HitTestBehavior.opaque,
            child: RawValueHandle(
              value: value,
              onChanged: _moveTo,
              step: 0.02,
              clampValue: _inLimits,
              axis: widget.axis,
              growsToward: VerticalDirection.down,
              dragging: _held != null,
              minimumSize: Size.zero,
              mouseCursor: cursor,
              semanticLabel:
                  widget.semanticLabel ??
                  RawWidgetsLocalizations.of(context).splitViewHandleLabel,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              onKeyEvent: _onKey,
              builder: (context, states) => SizedBox.expand(
                child: OverflowBox(
                  minWidth: 0,
                  minHeight: 0,
                  maxWidth: isRow ? double.infinity : null,
                  maxHeight: isRow ? null : double.infinity,
                  child: Part(look: _lookOf(base, states), states: states),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return _cursor.around(
      cursor: cursor,
      child: Gliding(
        places: [value, gap, minFirst, minSecond],
        motion: look.motion,
        isHeld: _held != null,
        builder: (context, places) => SplitLayout(
          key: _layout,
          places: places,
          axis: widget.axis,
          usualFraction: widget.initialFraction,
          handleExtent: max(thickness, base.target),
          onLimits: (limits) {
            if (mounted) setState(() => _limits = limits);
          },
          first: _part(widget.first, isClosed: value == 0),
          second: _part(widget.second, isClosed: value == 1),
          handle: handle,
        ),
      ),
    );
  }
}
