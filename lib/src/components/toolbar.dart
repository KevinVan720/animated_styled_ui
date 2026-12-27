import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/separator.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A box for icon buttons and other controls that are about the same thing.
///
/// ```dart
/// StyledToolbar(
///   semanticLabel: 'Format',
///   children: [
///     StyledIconButton(
///       onPressed: undo,
///       semanticLabel: 'Undo',
///       icon: const Icon(undoIcon),
///     ),
///     StyledToggleGroup(
///       options: const {
///         TextStyles.bold: Icon(boldIcon, semanticLabel: 'Bold'),
///         TextStyles.italic: Icon(italicIcon, semanticLabel: 'Italic'),
///       },
///       values: textStyles,
///       onChanged: (values) => setState(() => textStyles = values),
///     ),
///   ],
/// )
/// ```
///
/// The tab key stops at the toolbar once, at the control that was used last.
/// The arrow keys go from one to the next.
///
/// If there is too little space, somebody can scroll to the last ones, or they
/// go into a menu. See [overflowBuilder].
class StyledToolbar extends StatefulWidget {
  /// Creates a toolbar.
  const StyledToolbar({
    super.key,
    required this.children,
    this.direction = Axis.horizontal,
    this.overflowBuilder,
    this.style,
    this.semanticLabel,
  });

  /// The controls, such as a `StyledIconButton`, a `StyledToggleGroup` or a
  /// `StyledMenuButton`. A `StyledSeparator` can be between some of them.
  ///
  /// One that comes and goes needs a [Widget.key]. Then the others make space
  /// for it.
  final List<Widget> children;

  /// Whether they are beside or below each other.
  final Axis direction;

  /// Builds a button for everything that there is no space for. It gets the
  /// indexes of these [children]:
  ///
  /// ```dart
  /// overflowBuilder: (context, hidden) => StyledMenuButton.icon(
  ///   semanticLabel: 'More',
  ///   items: [
  ///     for (final index in hidden)
  ///       StyledMenuItem(label: names[index], onPressed: actions[index]),
  ///   ],
  /// )
  /// ```
  ///
  /// The index of a `StyledSeparator` is not in the list. While there is enough
  /// space for all, the list is empty, and nobody sees the button. Without
  /// this, somebody can scroll to the others.
  final Widget Function(BuildContext context, List<int> hidden)?
  overflowBuilder;

  /// What the box around them looks like, on top of
  /// [StyledThemeData.toolbar].
  final Style? style;

  /// What a screen reader calls the whole toolbar.
  final String? semanticLabel;

  @override
  State<StyledToolbar> createState() => _StyledToolbarState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Widget>('children', children))
      ..add(EnumProperty<Axis>('direction', direction))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledToolbarState extends State<StyledToolbar> {
  /// Whether some tools are out of sight, but can be scrolled there.
  bool _scrolls = false;

  @override
  Widget build(BuildContext context) {
    final StyledToolbar(:direction, :overflowBuilder) = widget;
    final base = BaseLook.of(context);
    Style lookWith({double border = 0}) => lookOf(
      context,
      base: base,
      plain: Style(
        // This is how far the ring around a tool with the focus reaches.
        padding: EdgeInsets.all(4 + border),
        color: base.tint(0.06),
        shape: base.corners(1.5),
        motion: base.motion,
      ),
      part: (theme) => theme.toolbar,
      own: widget.style,
    );
    final look = lookWith(border: BaseLook.coverOf(lookWith()));
    final tools = _Tools(
      direction: direction,
      motion: look.motion,
      overflowBuilder: overflowBuilder,
      children: widget.children,
    );
    return Place(
      look: look,
      child: Part(
        look: lookInside(look).merge(
          _scrolls && overflowBuilder == null
              ? const Style(clipBehavior: Clip.antiAlias)
              : null,
        ),
        ground: base.inside(look).page,
        child: RawToolbar(
          orientation: direction,
          semanticLabel: widget.semanticLabel,
          child: overflowBuilder == null ? _scroll(tools) : tools,
        ),
      ),
    );
  }

  Widget _scroll(Widget tools) => _WithoutBaseline(
    child: NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        final scrolls = notification.metrics.maxScrollExtent > 0;
        if (notification.depth == 0 && scrolls != _scrolls) {
          setState(() => _scrolls = scrolls);
        }
        return false;
      },
      child: ScrollConfiguration(
        // A scrollbar would be in front of the tools.
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: OwnPlaces(
          child: SingleChildScrollView(
            scrollDirection: widget.direction,
            primary: false,
            // They are only cut off at the edge of the box.
            clipBehavior: Clip.none,
            child: tools,
          ),
        ),
      ),
    ),
  );
}

/// The tools, which can come and go. If there is a button for what there is no
/// space for, the last ones make place for it.
class _Tools extends StatefulWidget {
  const _Tools({
    required this.direction,
    required this.motion,
    required this.overflowBuilder,
    required this.children,
  });

  final Axis direction;
  final StyleMotion? motion;
  final Widget Function(BuildContext context, List<int> hidden)?
  overflowBuilder;
  final List<Widget> children;

  @override
  State<_Tools> createState() => _ToolsState();
}

class _ToolsState extends State<_Tools> with SingleTickerProviderStateMixin {
  static const _spacing = 4.0;

  /// Which tools there is no space for. Nobody knows that before the first
  /// layout.
  Set<Key>? _hidden;

  /// Which tools are only a line between two others, also on their way out.
  final _lines = <Key>{};

  /// What the last layout has found out.
  Set<Key> _nextHidden = const {};
  bool _isWaiting = false;

  /// How much of each tool has space, and of the button for the others.
  late final _rooms = Glide(
    vsync: this,
    places: const [],
    padding: EdgeInsets.zero,
  );
  final _more = FocusNode(
    debugLabel: 'StyledToolbar',
    canRequestFocus: false,
    skipTraversal: true,
  );

  @override
  void dispose() {
    _rooms.dispose();
    _more.dispose();
    super.dispose();
  }

  /// It is too late to build something else while it is laid out.
  void _onLaidOut(Set<Key> hidden) {
    _nextHidden = hidden;
    if (_isWaiting || setEquals(hidden, _hidden)) return;
    _isWaiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isWaiting = false;
      if (!mounted || setEquals(_nextHidden, _hidden)) return;
      final losesFocus = _nextHidden.contains(_focusedTool);
      setState(() => _hidden = _nextHidden);
      if (losesFocus) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _focusMore());
      }
    });
  }

  Key? get _focusedTool {
    final focused = FocusManager.instance.primaryFocus?.context;
    Key? key;
    focused?.visitAncestorElements((element) {
      if (element.widget is _ToolLine) return false;
      key = element.widget.key;
      return true;
    });
    return key;
  }

  /// This is where the tool is now that had the focus.
  void _focusMore() {
    if (!mounted) return;
    for (final node in _more.descendants) {
      if (node.canRequestFocus && !node.skipTraversal) {
        return node.requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final _Tools(:direction, :children, :overflowBuilder) = widget;
    // Only what comes and goes needs a key. So these numbers stay the same.
    var number = 0;
    final keys = [
      for (final child in children)
        switch (child.key) {
          null => PartKey(number++),
          final key => PartKey(key),
        },
    ];
    for (final (index, child) in children.indexed) {
      final isLine = child is StyledSeparator;
      isLine ? _lines.add(keys[index]) : _lines.remove(keys[index]);
    }
    final hidden = overflowBuilder == null ? const <Key>{} : _hidden;
    final more = overflowBuilder == null
        ? null
        : _build(
            // It is there from the start, and doesn't have to come in.
            key: PartKey(hidden == null),
            isHidden: hidden?.isEmpty ?? true,
            Focus(
              focusNode: _more,
              includeSemantics: false,
              child: Builder(
                builder: (context) => overflowBuilder(context, [
                  for (final (index, key) in keys.indexed)
                    if (hidden != null &&
                        hidden.contains(key) &&
                        !_lines.contains(key))
                      index,
                ]),
              ),
            ),
          );
    return ComeAndGo(
      direction: direction,
      motion: widget.motion,
      builder: (context, tools) {
        _lines.retainAll([for (final tool in tools) tool.key]);
        return _ToolLine(
          direction: direction,
          rooms: _rooms,
          motion: slideIn(context, widget.motion),
          separators: [
            for (final (index, tool) in tools.indexed)
              if (_lines.contains(tool.key)) index,
          ],
          onLaidOut: (count) =>
              _onLaidOut({for (final tool in tools.skip(count)) tool.key!}),
          tools: tools,
          more: more,
        );
      },
      children: [
        for (final (index, child) in children.indexed)
          _build(
            key: keys[index],
            isFirst: index == 0,
            isHidden: hidden?.contains(keys[index]) ?? false,
            child,
          ),
      ],
    );
  }

  /// A tool with the space before it. So that comes and goes, too.
  Widget _build(
    Widget tool, {
    required Key key,
    bool isFirst = false,
    required bool isHidden,
  }) => MovingBox(
    key: key,
    style: Style(
      padding: isFirst
          ? EdgeInsets.zero
          : widget.direction == Axis.horizontal
          ? const EdgeInsetsDirectional.only(start: _spacing)
          : const EdgeInsets.only(top: _spacing),
      motion: slideIn(context, widget.motion),
      hidden: const Style(opacity: 0),
    ),
    startsHidden: false,
    hidden: isHidden,
    // A small button can have more space around it than there is to see. It must
    // not grow into that when something moves.
    child: Hug(child: tool),
  );
}

/// Some tools beside or below each other, and [more] behind those that there is
/// space for.
///
/// In the `RawToolbarOverflow` of ui_core, a tool is there or gone from one frame
/// to the next, and it loses its state if another one comes before it.
class _ToolLine extends MultiChildRenderObjectWidget {
  _ToolLine({
    required this.direction,
    required this.rooms,
    required this.motion,
    required this.separators,
    required this.onLaidOut,
    required List<Widget> tools,
    Widget? more,
  }) : hasMore = more != null,
       super(children: [...tools, ?more]);

  final Axis direction;

  /// How much of each child has space, from 0 to 1.
  final Glide rooms;

  /// How that changes.
  final StyleMotion motion;

  /// Which tools are only a line between two others.
  final List<int> separators;

  /// Gets the number of tools that there is space for.
  final ValueChanged<int> onLaidOut;

  /// Whether the last child is the button for all others.
  final bool hasMore;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderToolLine(this, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderToolLine).update(
        this,
        Directionality.of(context),
      );
}

class _ToolParentData extends ContainerBoxParentData<RenderBox> {
  double room = 1;
}

class _RenderToolLine extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ToolParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ToolParentData> {
  _RenderToolLine(this._widget, this._textDirection);

  _ToolLine _widget;
  TextDirection _textDirection;

  void update(_ToolLine widget, TextDirection textDirection) {
    _widget = widget;
    _textDirection = textDirection;
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _widget.rooms.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _widget.rooms.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _ToolParentData) {
      child.parentData = _ToolParentData();
    }
  }

  static _ToolParentData _dataOf(RenderBox child) =>
      child.parentData! as _ToolParentData;

  bool get _isRow => _widget.direction == Axis.horizontal;
  double _along(Size size) => _isRow ? size.width : size.height;
  double _across(Size size) => _isRow ? size.height : size.width;

  /// How large each child is. If there is enough space, that doesn't change how
  /// high a row is, or how wide a column is.
  List<Size> _sizesIn(BoxConstraints constraints, ChildLayouter layout) {
    final space = constraints.loosen(), separators = _widget.separators;
    BoxConstraints upTo(double across) => _isRow
        ? space.copyWith(maxHeight: across)
        : space.copyWith(maxWidth: across);
    var limit = _across(space.biggest);
    Size sizeOf(RenderBox child) {
      final size = layout(child, upTo(double.infinity));
      return _across(size) <= limit ? size : layout(child, upTo(limit));
    }

    final children = getChildrenAsList();
    final sizes = [
      for (final (index, child) in children.indexed)
        separators.contains(index) ? Size.zero : sizeOf(child),
    ];
    // A line takes all the space that it gets, but it is never longer than what
    // is beside it.
    limit = min(limit, sizes.map(_across).fold(0, max));
    for (final index in separators) {
      sizes[index] = sizeOf(children[index]);
    }
    return sizes;
  }

  /// How many tools there is space for.
  int _countIn(BoxConstraints constraints, List<Size> sizes) {
    final lengths = sizes.map(_along).toList();
    if (!_widget.hasMore) return lengths.length;
    final more = lengths.removeLast();
    final space = _along(constraints.biggest) + precisionErrorTolerance;
    if (lengths.fold(0.0, (sum, length) => sum + length) <= space) {
      return lengths.length;
    }
    var count = 0;
    for (var end = more; count < lengths.length; count++) {
      end += lengths[count];
      if (end > space) break;
    }
    // Nothing is behind a line at the end.
    while (_widget.separators.contains(count - 1)) {
      count--;
    }
    return count;
  }

  /// How much of each child should have space, if there is enough for this many
  /// tools.
  List<double> _roomsFor(int count) {
    final tools = childCount - (_widget.hasMore ? 1 : 0);
    return [
      for (var index = 0; index < tools; index++) index < count ? 1 : 0,
      if (_widget.hasMore) count < tools ? 1 : 0,
    ];
  }

  Size _sizeOf(List<Size> sizes, List<double> rooms) {
    var length = 0.0, across = 0.0;
    for (final (index, size) in sizes.indexed) {
      length += _along(size) * rooms[index];
      if (rooms[index] > 0) across = max(across, _across(size));
    }
    return _isRow ? Size(length, across) : Size(across, length);
  }

  @override
  void performLayout() {
    final sizes = _sizesIn(constraints, ChildLayoutHelper.layoutChild);
    final count = _countIn(constraints, sizes);
    final glide = _widget.rooms
      ..moveTo(_roomsFor(count), EdgeInsets.zero, _widget.motion);
    final rooms = [for (final room in glide.values) room.clamp(0.0, 1.0)];
    size = constraints.constrain(_sizeOf(sizes, rooms));
    var start = 0.0;
    for (final (index, child) in getChildrenAsList().indexed) {
      final length = _along(sizes[index]), room = rooms[index];
      final across = (_across(size) - _across(sizes[index])) / 2;
      _dataOf(child)
        ..room = room
        ..offset = !_isRow
            ? Offset(across, start)
            : _textDirection == TextDirection.ltr
            ? Offset(start, across)
            : Offset(size.width - start - length, across);
      start += length * room;
    }
    _widget.onLaidOut(count);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final sizes = _sizesIn(constraints, ChildLayoutHelper.dryLayoutChild);
    final goal = _roomsFor(_countIn(constraints, sizes));
    final _ToolLine(rooms: Glide(:values), :motion) = _widget;
    final isThere = motion == StyleMotion.none || values.length != goal.length;
    return constraints.constrain(_sizeOf(sizes, isThere ? goal : values));
  }

  // See _WithoutBaseline.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  double _largest(double Function(RenderBox child) of) =>
      getChildrenAsList().map(of).fold(0, max);

  double _all(double Function(RenderBox child) of) {
    final children = getChildrenAsList();
    // It is only there in place of others.
    if (_widget.hasMore) children.removeLast();
    return children.map(of).fold(0, (sum, length) => sum + length);
  }

  @override
  double computeMinIntrinsicWidth(double height) => (!_isRow || _widget.hasMore
      ? _largest
      : _all)((child) => child.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) => (_isRow ? _all : _largest)(
    (child) => child.getMaxIntrinsicWidth(double.infinity),
  );

  @override
  double computeMinIntrinsicHeight(double width) => (_isRow || _widget.hasMore
      ? _largest
      : _all)((child) => child.getMinIntrinsicHeight(double.infinity));

  @override
  double computeMaxIntrinsicHeight(double width) => (_isRow ? _largest : _all)(
    (child) => child.getMaxIntrinsicHeight(double.infinity),
  );

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  bool paintsChild(RenderBox child) => _dataOf(child).room > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_widget.rooms.isMoving) return _paintTools(context, offset);
    // On the way, it can be more than what there is space for.
    context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      _paintTools,
    );
  }

  void _paintTools(PaintingContext context, Offset offset) {
    for (final child in getChildrenAsList()) {
      final _ToolParentData(offset: place, :room) = _dataOf(child);
      if (room == 1) context.paintChild(child, offset + place);
      if (room == 0 || room == 1) continue;
      final Size(:width, :height) = child.size;
      context.pushClipRect(
        needsCompositing,
        offset + place,
        !_isRow
            ? Rect.fromLTWH(0, 0, width, height * room)
            : _textDirection == TextDirection.ltr
            ? Rect.fromLTWH(0, 0, width * room, height)
            : Rect.fromLTWH(width * (1 - room), 0, width * room, height),
        (context, offset) => context.paintChild(child, offset),
      );
    }
  }
}

/// Nothing beside a toolbar should move if somebody scrolls the tools. So there
/// is no line of text in it that others could be aligned to.
class _WithoutBaseline extends SingleChildRenderObjectWidget {
  const _WithoutBaseline({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWithoutBaseline();
}

class _RenderWithoutBaseline extends RenderProxyBox {
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;
}
