import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Small things beside each other, such as chips, in as many lines as they
/// need.
///
/// The key of each one says what is still the same after a change. A new one
/// appears, one that is gone fades away, and all others glide to their new
/// places, also into another line. If one that is gone had the focus, the next
/// one gets it.
///
/// The `RawChipGroup` of ui_core has the same space between them, but there,
/// everything is in its new place at once.
class InLines extends StatefulWidget {
  /// Creates lines of [children] with different keys.
  const InLines({
    super.key,
    this.spacing = 8,
    this.around,
    this.fillsLine = false,
    this.passesFocusOn = true,
    this.motion,
    required this.children,
  });

  /// How much space is between two of them, and between two lines. A finger can
  /// need some of it, so this counts from what can be seen of them.
  final double spacing;

  /// Has the space around all of them, such as the padding of a box, and moves
  /// along with it. What only a finger needs above the first line and below the
  /// last one can be there, so that this isn't higher than it looks.
  final Glide? around;

  /// Whether the last one gets all that is left of its line, such as a field to
  /// type in. This must not make it higher.
  final bool fillsLine;

  /// Whether the next one gets the focus of one that is gone. Otherwise,
  /// something else has to do that.
  final bool passesFocusOn;

  /// How they get to other places. Without this, it is the motion of what
  /// opens.
  final StyleMotion? motion;

  /// What there is now. All of them need a key.
  final List<Widget> children;

  @override
  State<InLines> createState() => _InLinesState();
}

class _InLinesState extends State<InLines> with SingleTickerProviderStateMixin {
  /// What is still on its way out, and after that what is there.
  late List<Widget> _shown = widget.children;
  final _gone = <Key>{};
  final _nodes = <Key, FocusNode>{};
  bool _isFirst = true;
  int _changes = 0;

  /// How much of the way is left, from 1 to 0.
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  @override
  void didUpdateWidget(InLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isFirst = false;
    final before = [for (final child in oldWidget.children) child.key!];
    final now = [for (final child in widget.children) child.key!];
    if (!listEquals(before, now)) _changes++;
    final there = now.toSet();
    assert(there.length == now.length, 'Two of them have the same key.');
    _passFocusOn(before, there);
    _gone
      ..addAll(before)
      ..removeAll(there);
    // Whoever wants less motion doesn't see anything over something else.
    if (!canSlide(context)) _gone.clear();
    _gone.removeWhere(PartKey.isUnique);
    _shown = [
      for (final child in _shown)
        if (_gone.contains(child.key)) child,
      ...widget.children,
    ];
    _forget();
  }

  /// Without this, the keys would have to start from the beginning of the page.
  void _passFocusOn(List<Key> before, Set<Key> there) {
    if (!widget.passesFocusOn) return;
    final from = before.indexWhere(
      (key) => !there.contains(key) && (_nodes[key]?.hasFocus ?? false),
    );
    if (from < 0) return;
    final next = [
      ...before.skip(from + 1),
      ...before.take(from).toList().reversed,
    ].where(there.contains);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final key in next) {
        final focusable = _nodes[key]?.traversalDescendants.firstOrNull;
        if (focusable != null) return focusable.requestFocus();
      }
    });
  }

  void _remove(Key key) => setState(() {
    if (!_gone.remove(key)) return;
    _shown = [..._shown]..removeWhere((child) => child.key == key);
    _forget();
  });

  /// Nobody needs the nodes of what isn't there anymore.
  void _forget() {
    final there = {for (final child in _shown) child.key};
    final gone = _nodes.keys.where((key) => !there.contains(key)).toList();
    if (gone.isEmpty) return;
    final nodes = [for (final key in gone) _nodes.remove(key)!];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final node in nodes) {
        node.dispose();
      }
    });
  }

  @override
  void dispose() {
    _rest.dispose();
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = widget.motion ?? BaseLook.of(context).slowMotion;
    final style = Style(
      motion: motionIn(context, motion),
      hidden: closedLookIn(context, const Style(opacity: 0, scale: 0.9)),
    );
    return _Lines(
      spacing: widget.spacing,
      around: widget.around,
      fillsLine: widget.fillsLine,
      gone: _gone.length,
      changes: _changes,
      rest: _rest,
      motion: slideIn(context, motion),
      children: [
        for (final child in _shown)
          MovingBox(
            key: child.key,
            style: style,
            startsHidden: !_isFirst,
            hidden: _gone.contains(child.key),
            onEnd: () => _remove(child.key!),
            child: Focus(
              focusNode: _nodes.putIfAbsent(child.key!, FocusNode.new),
              canRequestFocus: false,
              descendantsAreFocusable: !_gone.contains(child.key),
              skipTraversal: true,
              includeSemantics: false,
              // While it fades, the container doesn't let it get smaller.
              child: widget.fillsLine && child == _shown.last
                  ? child
                  : Hug(child: child),
            ),
          ),
      ],
    );
  }
}

class _Lines extends MultiChildRenderObjectWidget {
  const _Lines({
    required this.spacing,
    required this.around,
    required this.fillsLine,
    required this.gone,
    required this.changes,
    required this.rest,
    required this.motion,
    required super.children,
  });

  final double spacing;
  final Glide? around;
  final bool fillsLine;

  /// How many of the first ones are still on their way out.
  final int gone;

  /// How often there have been others, or in another order.
  final int changes;

  final Glide rest;
  final StyleMotion motion;

  @override
  _RenderLines createRenderObject(BuildContext context) =>
      _RenderLines(rest).._update(this, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderLines renderObject) =>
      renderObject._update(this, Directionality.of(context));
}

class _LineParentData extends ContainerBoxParentData<RenderBox> {
  /// Where it belongs, seen from the start of the line, and the number of that
  /// line.
  Offset? goal;
  int line = 0;

  /// How far away from there it was when all of them started to move.
  Offset way = Offset.zero;
}

/// Something in a line: how large it is, and the part of that which can be
/// seen.
typedef _Box = (Size, Rect);

class _RenderLines extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _LineParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _LineParentData>,
        SortedForReader {
  _RenderLines(this._rest);

  final Glide _rest;
  Glide? _around;
  late double _spacing;
  late bool _fillsLine;
  late int _gone, _changes;
  late StyleMotion _motion;
  late TextDirection _direction;

  void _update(_Lines widget, TextDirection direction) {
    if (widget.around != _around) {
      if (attached) _around?.removeListener(markNeedsLayout);
      _around = widget.around;
      if (attached) _around?.addListener(markNeedsLayout);
    }
    _spacing = widget.spacing;
    _fillsLine = widget.fillsLine;
    _gone = widget.gone;
    _changes = widget.changes;
    _motion = widget.motion;
    _direction = direction;
    markNeedsLayout();
  }

  /// What it was laid out for the last time.
  int? _changesBefore;
  double? _widthBefore;

  /// How much larger it was when all of them started to move.
  Offset _more = Offset.zero;

  double get _share => max(0, _rest.values.first);

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _LineParentData) {
      child.parentData = _LineParentData();
    }
  }

  static _LineParentData _dataOf(RenderBox child) =>
      child.parentData! as _LineParentData;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _rest.addListener(markNeedsLayout);
    _around?.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _rest.removeListener(markNeedsLayout);
    _around?.removeListener(markNeedsLayout);
    super.detach();
  }

  /// The part of a [box] that can be seen, if there is more of it for a finger.
  static Rect _visibleIn(RenderBox box, Size size, {BoxConstraints? dry}) {
    RenderObject? inner = box;
    var offset = Offset.zero;
    while (inner != null) {
      if (inner is RenderTapTargetPadding) {
        if (dry == null) return inner.visibleRect!.shift(offset);
        // A text field would take all of the space.
        final most = min(dry.maxWidth, size.width);
        return Alignment.center.inscribe(
          inner.child!.getDryLayout(dry.copyWith(maxWidth: most)),
          Offset.zero & size,
        );
      }
      final children = <RenderObject>[];
      inner.visitChildren(children.add);
      inner = children.length == 1 ? children.single : null;
      if (inner?.parentData case BoxParentData(offset: final more)) {
        offset += more;
      }
    }
    return Offset.zero & size;
  }

  _Box _dryBox(RenderBox child, BoxConstraints constraints) {
    final size = child.getDryLayout(constraints);
    return (size, _visibleIn(child, size, dry: constraints));
  }

  /// Finds the place of each box, and the number of its line.
  (List<(Offset, int)>, Size) _arrange(double width, List<_Box> boxes) {
    final places = <(Offset, int)>[];
    var starts = <double>[], number = 0, left = 0.0, top = 0.0, widest = 0.0;
    // What a finger needs at the end of the last box, and below the last line.
    var after = 0.0, below = 0.0;
    final around = _around?.padding ?? EdgeInsets.zero;

    void endLine() {
      final line = boxes.sublist(places.length, places.length + starts.length);
      final height = line.map((box) => box.$1.height).fold(0.0, max);
      double above((Size, Rect) box) => (height - box.$1.height) / 2;
      final free = line.map((box) => above(box) + box.$2.top).reduce(min);
      top += number > 0
          ? max(0, _spacing - below - free)
          : -min(free, around.top);
      for (final (index, box) in line.indexed) {
        places.add((Offset(starts[index], top + above(box)), number));
      }
      below = line
          .map((box) => height - above(box) - box.$2.bottom)
          .reduce(min);
      top += height;
      widest = max(widest, left);
      starts = [];
      left = 0;
      number++;
    }

    for (final (size, visible) in boxes) {
      final (before, end) = switch (_direction) {
        TextDirection.ltr => (visible.left, size.width - visible.right),
        TextDirection.rtl => (size.width - visible.right, visible.left),
      };
      final gap = max(0.0, _spacing - after - before);
      if (starts.isNotEmpty) {
        if (left + gap + size.width > width + precisionErrorTolerance) {
          endLine();
        } else {
          left += gap;
        }
      }
      starts.add(left);
      left += size.width;
      after = end;
    }
    if (starts.isNotEmpty) endLine();
    if (_fillsLine && width.isFinite) widest = width;
    return (places, Size(widest, top - min(below, around.bottom)));
  }

  /// All that are there, and not on their way out.
  Iterable<RenderBox> get _present => getChildrenAsList().skip(_gone);

  Size _dry(double width) {
    final constraints = BoxConstraints(maxWidth: width);
    final (_, size) = _arrange(width, [
      for (final child in _present) _dryBox(child, constraints),
    ]);
    return size + _more * _share;
  }

  @override
  double computeMinIntrinsicWidth(double height) => _present
      .map((child) => child.getMinIntrinsicWidth(double.infinity))
      .fold(0, max);

  @override
  double computeMaxIntrinsicWidth(double height) => _dry(double.infinity).width;

  @override
  double computeMinIntrinsicHeight(double width) => _dry(width).height;

  @override
  double computeMaxIntrinsicHeight(double width) => _dry(width).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_dry(constraints.maxWidth));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final inner = BoxConstraints(maxWidth: constraints.maxWidth);
    final (places, _) = _arrange(constraints.maxWidth, [
      for (final child in _present) _dryBox(child, inner),
    ]);
    return _firstOf([
      for (final (index, child) in _present.indexed)
        if (places[index] case (final place, 0))
          if (child.getDryBaseline(inner, baseline) case final line?)
            line + place.dy,
    ]);
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _firstOf([
    for (final child in _present)
      if (_dataOf(child) case _LineParentData(line: 0, :final goal?))
        if (child.getDistanceToActualBaseline(baseline) case final line?)
          line + goal.dy,
  ]);

  static double? _firstOf(List<double> lines) =>
      lines.isEmpty ? null : lines.reduce(min);

  @override
  void performLayout() {
    final width = constraints.maxWidth, inner = BoxConstraints(maxWidth: width);
    final all = getChildrenAsList(), present = all.skip(_gone).toList();
    for (final child in all) {
      child.layout(inner, parentUsesSize: true);
    }
    final (places, goalSize) = _arrange(width, [
      for (final child in present) (child.size, _visibleIn(child, child.size)),
    ]);
    if (_fillsLine && width.isFinite && present.isNotEmpty) {
      present.last.layout(
        BoxConstraints.tightFor(width: width - places.last.$1.dx),
        parentUsesSize: true,
      );
    }

    // If it is only the space that changes, nobody can see where they were.
    final isNew = _changesBefore == null, sameWidth = width == _widthBefore;
    final isOther =
        _changes != _changesBefore ||
        sameWidth &&
            present.indexed.any(
              (box) =>
                  _dataOf(box.$2).goal != null &&
                  _dataOf(box.$2).line != places[box.$1].$2,
            );
    if (!isNew && isOther) {
      final share = _share;
      for (final (index, child) in all.indexed) {
        final data = _dataOf(child), goal = data.goal;
        if (goal == null) continue;
        final next = index < _gone ? goal : places[index - _gone].$1;
        data.way = goal + data.way * share - next;
      }
      _more = size - goalSize as Offset;
      _rest
        ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
        ..moveTo(const [0], EdgeInsets.zero, _motion);
    }
    _changesBefore = _changes;
    _widthBefore = width;

    final share = _share;
    for (final (index, child) in present.indexed) {
      final (place, line) = places[index];
      _dataOf(child)
        ..goal = place
        ..line = line;
    }
    size = constraints.constrain(goalSize + _more * share);
    for (final child in all) {
      final data = _dataOf(child), place = data.goal! + data.way * share;
      data.offset = switch (_direction) {
        TextDirection.ltr => place,
        TextDirection.rtl => Offset(
          size.width - place.dx - child.size.width,
          place.dy,
        ),
      };
    }
    sortAfter(_rest.isMoving ? Offset.zero & size : null);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // Some of what a finger needs can be outside.
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitForReader(getChildrenAsList(), visitor);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
