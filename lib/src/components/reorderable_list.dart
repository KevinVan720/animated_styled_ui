import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/cancelable_drag.dart';
import 'package:animated_styled_ui/src/carried.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/held_cursor.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_rows.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/row_actions.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A list that somebody can put in another order.
///
/// ```dart
/// StyledReorderableList<Stop>(
///   items: stops,
///   labelOf: (stop) => stop.name,
///   onReorder: (from, to) =>
///       setState(() => stops.insert(to, stops.removeAt(from))),
///   itemBuilder: (context, stop, grip) => Row(
///     children: [Expanded(child: Text(stop.name)), grip],
///   ),
/// )
/// ```
///
/// A finger or a mouse moves an item by its `grip`. If there is none in an
/// item, a mouse can take it anywhere. A finger can do that, too, after a long
/// press. For the keyboard, it is the alt key and an arrow, while something in
/// the item has the focus.
///
/// All of it is as high as its items. If it is in something that scrolls, then
/// that goes along with an item that somebody moves to its edge.
///
/// An item can be another object than before, for example because its task is
/// done now. It is still the same one if it has the same label, or if it is in
/// the same place.
class StyledReorderableList<T> extends StatefulWidget {
  /// Creates a list whose [items] can be moved.
  const StyledReorderableList({
    super.key,
    this.itemStyle,
    required this.items,
    required this.labelOf,
    required this.onReorder,
    required this.itemBuilder,
  });

  /// What each item looks like, on top of [StyledThemeData.reorderableItem].
  /// While somebody moves it, it is in the state [WidgetState.dragged].
  ///
  /// Its [Style.margin] is the space between the items.
  final Style? itemStyle;

  /// What is in the list.
  final List<T> items;

  /// What a screen reader calls an item.
  final String Function(T item) labelOf;

  /// Called with the old and the new place of an item that somebody has moved.
  /// The first place is 0, and the new one is that without the item itself. If
  /// this is null, nobody can move anything, and there are no grips.
  final void Function(int from, int to)? onReorder;

  /// Builds what is in an item. The `grip` belongs somewhere in there, usually
  /// at the end.
  final Widget Function(BuildContext context, T item, Widget grip) itemBuilder;

  @override
  State<StyledReorderableList<T>> createState() =>
      _StyledReorderableListState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<T>('items', items))
      ..add(
        FlagProperty('canMove', value: onReorder != null, ifFalse: 'fixed'),
      );
  }
}

/// What somebody moves is a little larger, and in front of the others.
Style _plainItem(BaseLook base) => Style(
  width: double.infinity,
  color: base.raised.withValues(alpha: 0),
  shape: base.corners(1.5),
  motion: base.slowMotion,
  focused: base.focusLine(),
  dragged: Style(color: base.raised, shadows: BaseLook.shadows, scale: 1.02),
);

/// An item. It stays the same if the app has another object for it.
class _Entry<T> {
  _Entry(this.item, this.label);

  final key = GlobalKey<_ItemState<T>>();
  T item;
  String label;

  /// Whether it is on its way out, because the app doesn't have it any more.
  bool isGone = false;

  _ItemState<T>? get state => key.currentState;
}

/// An item that somebody moves.
class _Drag<T> {
  _Drag(this.entry, this.holder, this.finger, {required this.to});

  final _Entry<T> entry;

  /// What has noticed that, and where the finger or the mouse is now.
  final Object holder;
  Offset finger;

  /// Where the item belongs now.
  int to;

  /// What scrolls around it.
  final areas = <ScrollPosition>[];
  EdgeDraggingAutoScroller? scroller;
}

// This isn't RawReorderableList: that is a scroll view of its own. So nothing
// can measure it, such as an IntrinsicHeight, and the page around it doesn't
// scroll along with a finger.
class _StyledReorderableListState<T> extends State<StyledReorderableList<T>>
    with Announcer {
  /// The items as the app has them, and as it should have them by now.
  List<_Entry<T>> _given = const [], _entries = const [];

  _Drag<T>? _drag;

  /// The last one that somebody has moved.
  Key? _front;

  final _cursor = HeldCursor();

  @override
  void initState() {
    super.initState();
    _findEntries();
  }

  @override
  void didUpdateWidget(StyledReorderableList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _findEntries();
    final drag = _drag;
    if (drag == null) return;
    if (drag.entry.isGone || widget.onReorder == null) {
      _stopDrag(drag);
    } else {
      drag.to = min(drag.to, _entries.length - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) => _findPlace());
    }
  }

  @override
  void dispose() {
    if (_drag case final drag?) _leaveAreas(drag);
    super.dispose();
  }

  /// Finds out which of the items were there before.
  void _findEntries() {
    final StyledReorderableList(:items, :labelOf) = widget;
    final before = _entries, left = {...before};
    final labels = [for (final item in items) labelOf(item)];
    final now = List<_Entry<T>?>.filled(items.length, null);
    void find(
      Object? Function(_Entry<T> entry) keyOf,
      Object? Function(int index) wanted,
    ) {
      final known = <Object?, List<_Entry<T>>>{};
      for (final entry in left) {
        (known[keyOf(entry)] ??= []).add(entry);
      }
      for (var index = 0; index < items.length; index++) {
        if (now[index] != null) continue;
        final same = known[wanted(index)];
        if (same == null || same.isEmpty) continue;
        left.remove(now[index] = same.removeAt(0));
      }
    }

    find((entry) => entry.item, (index) => items[index]);
    if (left.isNotEmpty) {
      find((entry) => entry.label, (index) => labels[index]);
      find(before.indexOf, (index) => index);
    }
    for (final entry in left) {
      entry.isGone = true;
    }
    _given = _entries = [
      for (final (index, entry) in now.indexed)
        (entry ?? _Entry(items[index], labels[index]))
          ..item = items[index]
          ..label = labels[index],
    ];
  }

  /// The items as somebody sees them.
  List<_Entry<T>> get _shown => switch (_drag) {
    _Drag(:final entry, :final to) =>
      [..._entries]
        ..remove(entry)
        ..insert(to, entry),
    null => _entries,
  };

  Style _lookOf(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      lookOf(
        context,
        base: base,
        plain: _plainItem(base),
        part: (theme) => theme.reorderableItem,
        own: widget.itemStyle,
        states: states,
      );

  StyleMotion get _motion {
    final base = BaseLook.of(context);
    return _lookOf(context, base, const {}).motion ?? base.slowMotion;
  }

  void _reorder(int from, int to) {
    final entry = _entries[from];
    setState(() {
      _entries = [..._entries]
        ..removeAt(from)
        ..insert(to, entry);
    });
    widget.onReorder!(from, to);
    say(
      RawWidgetsLocalizations.of(context)
          .reorderableListMovedMessage(entry.label, to + 1, _entries.length),
    );
    // If the app doesn't want that, everything goes back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || identical(_entries, _given)) return;
      setState(() => _entries = _given);
    });
  }

  /// Moves an item without a finger.
  void _moveTo(_Entry<T> entry, int Function(int place, int last) next) {
    if (!mounted) return;
    // The app may not know about the last move yet.
    if (!identical(_entries, _given)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _moveTo(entry, next));
      return;
    }
    final from = _entries.indexOf(entry), last = _entries.length - 1;
    if (from < 0 || _drag != null || widget.onReorder == null) return;
    final to = next(from, last).clamp(0, last);
    if (to == from) return;
    _front = entry.key;
    entry.state?._raise();
    _reorder(from, to);
  }

  /// A finger or a mouse takes an item. The [holder] is what has noticed that.
  void _lift(
    _Entry<T> entry,
    Object holder,
    Offset finger, {
    bool isMouse = false,
  }) {
    if (_drag != null || entry.isGone || widget.onReorder == null) return;
    final drag = _Drag(entry, holder, finger, to: _entries.indexOf(entry));
    setState(() {
      _drag = drag;
      _front = entry.key;
    });
    entry.state!._hold(finger);
    if (isMouse) _cursor.hold(context);
    for (
      var area = Scrollable.maybeOf(context);
      area != null;
      area = Scrollable.maybeOf(area.context)
    ) {
      final position = area.position..addListener(_onScroll);
      drag.areas.add(position);
      if (drag.scroller == null &&
          position.axis == Axis.vertical &&
          position.maxScrollExtent > position.minScrollExtent) {
        drag.scroller = EdgeDraggingAutoScroller(
          area,
          velocityScalar: 50,
          onScrollViewScrolled: _scrollAtEdge,
        );
      }
    }
  }

  void _leaveAreas(_Drag<T> drag) {
    drag.scroller?.stopAutoScroll();
    for (final area in drag.areas) {
      area.removeListener(_onScroll);
    }
  }

  void _onScroll() {
    _drag?.entry.state?._carrier.stay();
    // Only then is it clear where everything is.
    WidgetsBinding.instance.addPostFrameCallback((_) => _findPlace());
  }

  /// The finger that has the item is somewhere else.
  void _carry(Object holder, Offset finger) {
    final drag = _drag;
    if (drag == null || drag.holder != holder) return;
    drag
      ..finger = finger
      ..entry.state?._carrier.follow(finger);
    _findPlace();
    _scrollAtEdge();
  }

  /// Finds the place that is the closest one to where the item is now.
  void _findPlace() {
    final drag = _drag, item = drag?.entry.state;
    if (!mounted || drag == null || item == null) return;
    final top = item._carrier.top;
    var place = 0.0, to = 0, index = 0, least = top.abs();
    for (final entry in _entries) {
      if (entry == drag.entry) continue;
      index++;
      place += entry.state?._box?.size.height ?? 0;
      final distance = (top - place).abs();
      if (distance < least) (to, least) = (index, distance);
    }
    if (to != drag.to) setState(() => drag.to = to);
  }

  /// Scrolls as long as the item is at an edge.
  void _scrollAtEdge() {
    final drag = _drag, scroller = drag?.scroller;
    final area = drag?.entry.state?._carrier.area;
    if (!mounted || scroller == null || area == null) return;
    // Only the part around the finger has to be visible of a high item.
    final Offset(:dx, :dy) = drag!.finger;
    final middle = dy.clamp(area.top, area.bottom);
    final view = scroller.scrollable.context.size!.height;
    final reach = min(40.0, view / 2);
    scroller.startAutoScrollIfNecessary(
      Rect.fromLTRB(
        dx,
        max(area.top, middle - reach),
        dx + 1,
        min(area.bottom, middle + reach),
      ),
    );
  }

  void _stopDrag(_Drag<T> drag) {
    _drag = null;
    _leaveAreas(drag);
    _cursor.letGo();
    drag.entry.state?._letGo(isGone: drag.entry.isGone);
  }

  /// The finger lets the item go.
  void _drop(Object holder, {bool isCanceled = false}) {
    final drag = _drag;
    if (drag == null || drag.holder != holder) return;
    _findPlace();
    final from = _entries.indexOf(drag.entry);
    setState(() => _stopDrag(drag));
    if (!isCanceled && from != drag.to) _reorder(from, drag.to);
  }

  @override
  Widget build(BuildContext context) => heard(
    component: _cursor.around(
      cursor: SystemMouseCursors.grabbing,
      child: MovingRows(
        motion: _motion,
        front: _front,
        children: [
          for (final (index, entry) in _shown.indexed)
            _Item(
              key: entry.key,
              list: this,
              entry: entry,
              isFirst: index == 0,
              isLast: index == _entries.length - 1,
            ),
        ],
      ),
    ),
  );
}

/// The focus of an item. The tab key only goes there if nothing in the item can
/// have it.
class _ItemNode extends FocusNode {
  @override
  bool get skipTraversal =>
      super.skipTraversal ||
      descendants.any((node) => node.canRequestFocus && !node.skipTraversal);
}

class _Item<T> extends StatefulWidget {
  const _Item({
    required super.key,
    required this.list,
    required this.entry,
    required this.isFirst,
    required this.isLast,
  });

  final _StyledReorderableListState<T> list;
  final _Entry<T> entry;
  final bool isFirst, isLast;

  @override
  State<_Item<T>> createState() => _ItemState<T>();
}

class _ItemState<T> extends State<_Item<T>> with TickerProviderStateMixin {
  late final _carrier = Carrier(vsync: this);

  /// Runs while the keyboard moves the item.
  late final AnimationController _raised;

  /// How visible the item is after a finger has let it go, if somebody wants
  /// less motion.
  late final _fade = AnimationController(vsync: this, value: 1);

  final _node = _ItemNode();
  late final RawFocusShown _focusShown;

  bool _isHeld = false, _isHovered = false, _showsFocus = false;

  /// How many grips are in it, and the drag of each. This isn't in the grip, so
  /// that it goes on if the app builds the item in another way.
  int _grips = 0;
  final _gripDrag = _GripDrag();

  RenderBox? get _box => context.findRenderObject() as RenderBox?;

  _Entry<T> get _entry => widget.entry;
  bool get _canMove => widget.list.widget.onReorder != null;

  @override
  void initState() {
    super.initState();
    _connect(_gripDrag);
    _raised = AnimationController(vsync: this)
      ..addListener(_showOnScreen)
      ..addStatusListener((status) {
        if (status.isCompleted) setState(() {});
      });
    _focusShown = RawFocusShown((isShown) {
      if (isShown != _showsFocus) setState(() => _showsFocus = isShown);
    });
    _node.addListener(_onFocus);
  }

  void _onFocus() {
    _focusShown.onFocusChange(_node.hasPrimaryFocus);
    setState(() {});
  }

  @override
  void didUpdateWidget(_Item<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _content = _build();
  }

  @override
  void dispose() {
    _gripDrag.dispose();
    _focusShown.dispose();
    _node.dispose();
    _fade.dispose();
    _raised.dispose();
    _carrier.dispose();
    super.dispose();
  }

  /// What the app has built for it. Something that is gone looks like it did at
  /// last.
  Widget? _last;
  late Widget _content = _build();
  Widget _build() => Builder(
    builder: (context) {
      final list = widget.list.widget;
      return _last = _entry.isGone
          ? _last!
          : list.itemBuilder(
              context,
              _entry.item,
              _Grip(item: this, isShown: _canMove),
            );
    },
  );

  void _hold(Offset finger) {
    _carrier.hold(finger);
    setState(() => _isHeld = true);
  }

  void _letGo({required bool isGone}) {
    if (isGone) return _carrier.stop();
    final motion = motionIn(context, widget.list._motion),
        time = timeOf(motion);
    if (canSlide(context)) {
      _carrier.letGo(time: time, curve: curveOf(motion));
    } else {
      _carrier.letGo(time: Duration.zero, curve: Curves.linear);
      if (time > Duration.zero) {
        _fade
          ..duration = time
          ..forward(from: 0);
      }
    }
    setState(() => _isHeld = false);
  }

  /// It looks for a moment as if somebody moves it with a finger.
  void _raise() {
    if (canSlide(context)) {
      _raised
        ..duration = timeOf(widget.list._motion)
        ..forward(from: 0);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showOnScreen());
    }
  }

  void _showOnScreen() {
    final box = mounted ? _box : null;
    if (box != null && box.hasSize) {
      box.showOnScreen(rect: box.paintBounds.inflate(8));
    }
  }

  void _moveBy(int places) =>
      widget.list._moveTo(_entry, (place, _) => place + places);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_canMove) return KeyEventResult.ignored;
    bool isFor(LogicalKeyboardKey key) => SingleActivator(
      key,
      alt: true,
    ).accepts(event, HardwareKeyboard.instance);
    final places = isFor(LogicalKeyboardKey.arrowUp)
        ? -1
        : isFor(LogicalKeyboardKey.arrowDown)
        ? 1
        : 0;
    if (places == 0 || needsKeys(context)) return KeyEventResult.ignored;
    _moveBy(places);
    return KeyEventResult.handled;
  }

  void _onStart(_ItemDrag drag, DragStartDetails details) => widget.list._lift(
    _entry,
    drag,
    details.globalPosition,
    isMouse: details.kind == PointerDeviceKind.mouse,
  );

  /// What a [drag] does with the item.
  void _connect(_ItemDrag drag) => drag
    ..onStart = ((details) => _onStart(drag, details))
    ..onUpdate = ((details) => widget.list._carry(drag, details.globalPosition))
    ..onEnd = ((_) => widget.list._drop(drag, isCanceled: drag.wasCanceled))
    ..onCancel = (() => widget.list._drop(drag, isCanceled: true));

  Map<Type, GestureRecognizerFactory> get _gestures => {
    if (_canMove) ...{
      LongPressGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
            () => LongPressGestureRecognizer(supportedDevices: _fingers),
            (press) => press
              ..onLongPressStart = (details) {
                RawHaptics.of(context).longPress?.call();
                widget.list._lift(_entry, press, details.globalPosition);
              }
              ..onLongPressMoveUpdate = (details) {
                widget.list._carry(press, details.globalPosition);
              }
              ..onLongPressEnd = (_) {
                widget.list._drop(press);
              }
              ..onLongPressCancel = () {
                widget.list._drop(press, isCanceled: true);
              },
          ),
      _MouseDrag: GestureRecognizerFactoryWithHandlers<_MouseDrag>(
        () => _MouseDrag(isAllowed: () => _grips == 0),
        _connect,
      ),
    },
  };

  @override
  Widget build(BuildContext context) {
    final _Item(:list, :isFirst, :isLast) = widget;
    final base = BaseLook.of(context);
    final words = WidgetsLocalizations.of(context);
    final states = {
      if (_isHovered) WidgetState.hovered,
      if (_showsFocus) WidgetState.focused,
      if (_isHeld || _raised.isAnimating) WidgetState.dragged,
    };
    final look = list._lookOf(context, base, states);
    final up = CustomSemanticsAction(label: words.reorderItemUp);
    final down = CustomSemanticsAction(label: words.reorderItemDown);
    final actions = {
      if (_canMove && !isFirst) ...{
        up: () => _moveBy(-1),
        CustomSemanticsAction(label: words.reorderItemToStart): () =>
            list._moveTo(_entry, (_, _) => 0),
      },
      if (_canMove && !isLast) ...{
        down: () => _moveBy(1),
        CustomSemanticsAction(label: words.reorderItemToEnd): () =>
            list._moveTo(_entry, (_, last) => last),
      },
    };
    return Carried(
      carrier: _carrier,
      child: Place(
        look: look,
        usualWidth: Place.fieldWidth,
        // In a browser, each action is one more button for a screen reader. So
        // there are only the two that can do everything.
        child: RawWebSemanticsActions(
          actions: {
            for (final action in [up, down]) action: ?actions[action],
          },
          child: RowActions(
            label: _entry.label,
            actions: actions,
            isFocused: _node.hasPrimaryFocus,
            onFocus: _node.requestFocus,
            child: Focus(
              focusNode: _node,
              canRequestFocus: _canMove,
              includeSemantics: false,
              onKeyEvent: _onKey,
              child: RawGestureDetector(
                gestures: _gestures,
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                child: _Area(
                  isGrip: () => _canMove && _grips == 0,
                  onEnter: (_) => setState(() => _isHovered = true),
                  onExit: (_) => setState(() => _isHovered = false),
                  child: FadeTransition(
                    opacity: _fade,
                    child: Part(
                      look: lookInside(look, isWide: true),
                      states: states,
                      appears: false,
                      ground: base.inside(look).page,
                      child: _content,
                    ),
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

/// Where the mouse shows that it can take an item, if there is no grip in it.
class _Area extends MouseRegion {
  const _Area({
    required this.isGrip,
    required super.onEnter,
    required super.onExit,
    required super.child,
  }) : super(cursor: SystemMouseCursors.grab);

  final ValueGetter<bool> isGrip;

  @override
  RenderMouseRegion createRenderObject(BuildContext context) =>
      _RenderArea(isGrip, onEnter: onEnter, onExit: onExit, cursor: cursor);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderArea renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    renderObject.isGrip = isGrip;
  }
}

class _RenderArea extends RenderMouseRegion {
  _RenderArea(this.isGrip, {super.onEnter, super.onExit, super.cursor});

  ValueGetter<bool> isGrip;

  @override
  MouseCursor get cursor => isGrip() ? super.cursor : MouseCursor.defer;
}

/// What a finger or a mouse takes to move an item.
class _Grip extends StatefulWidget {
  const _Grip({required this.item, required this.isShown});

  final _ItemState<Object?> item;
  final bool isShown;

  @override
  State<_Grip> createState() => _GripState();
}

class _GripState extends State<_Grip> {
  @override
  void initState() {
    super.initState();
    widget.item._grips++;
  }

  @override
  void didUpdateWidget(_Grip oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.item._grips--;
    widget.item._grips++;
  }

  @override
  void dispose() {
    widget.item._grips--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = BaseLook.of(context).target;
    return ComeAndGo(
      direction: Axis.horizontal,
      children: [
        if (widget.isShown)
          // A button around it has to notice that a finger here isn't for the
          // button, so it looks for something that somebody can tap.
          ExcludeSemantics(
            key: const PartKey('grip'),
            child: Semantics(
              onTap: () {},
              child: MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: Listener(
                  onPointerDown: widget.item._gripDrag.addPointer,
                  behavior: HitTestBehavior.opaque,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: target,
                      minHeight: target,
                    ),
                    child: const Hug(
                      child: IconsLikeText(
                        child: StyledGlyph(RawGlyph.dragHandle),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

const _fingers = {
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.unknown,
};

/// Notices that something moves an item.
class _ItemDrag extends VerticalDragGestureRecognizer with CancelableDrag {
  _ItemDrag({super.supportedDevices}) {
    dragStartBehavior = DragStartBehavior.down;
  }
}

/// A mouse anywhere on an item. It also has to be able to click there, and
/// moves a little then.
class _MouseDrag extends _ItemDrag {
  _MouseDrag({required this.isAllowed})
    : super(supportedDevices: const {PointerDeviceKind.mouse});

  final ValueGetter<bool> isAllowed;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      isAllowed() && super.isPointerAllowed(event);

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) => globalDistanceMoved.abs() > 4;
}

/// Anything on a grip. It takes the item at once, and nothing else happens.
class _GripDrag extends _ItemDrag {
  _GripDrag()
    : super(supportedDevices: const {..._fingers, PointerDeviceKind.mouse});

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
