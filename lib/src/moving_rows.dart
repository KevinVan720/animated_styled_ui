import 'dart:math' show max;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Rows below each other that move to their new places if their order changes.
/// Those that are gone fade out first, and then the new ones fade in.
///
/// All of that happens while they are drawn, and all of those that fade do it
/// together. So this is also smooth for a hundred rows.
class MovingRows extends StatefulWidget {
  /// Creates a column of [children] with different keys.
  const MovingRows({
    super.key,
    required this.motion,
    this.ground,
    this.front,
    required this.children,
  });

  /// How they move.
  final StyleMotion motion;

  /// What is behind each of them while it moves, so nobody sees the texts of two
  /// rows on top of each other.
  final Color? ground;

  /// The key of the one that is in front of all others.
  final Key? front;

  /// The rows. All of them need a key.
  final List<Widget> children;

  @override
  State<MovingRows> createState() => _MovingRowsState();
}

class _MovingRowsState extends State<MovingRows>
    with SingleTickerProviderStateMixin {
  /// Those that are still on their way out.
  List<Widget> _gone = const [];

  /// How often there has been another order.
  int _changes = 0;

  final _clock = _Clock();
  late final Ticker _ticker = createTicker(_onTick);
  Duration _start = Duration.zero, _end = Duration.zero;

  @override
  void didUpdateWidget(MovingRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = [for (final child in oldWidget.children) child.key!],
        now = [for (final child in widget.children) child.key!];
    if (listEquals(before, now)) return;
    final there = now.toSet();
    assert(there.length == now.length, 'Two rows have the same key.');
    final time = timeOf(motionIn(context, widget.motion));
    if (time == Duration.zero) return;
    _changes++;
    _gone = [
      for (final child in [..._gone, ...oldWidget.children])
        if (!there.contains(child.key) && _canStay(child.key!)) child,
    ];
    _end = _clock.now + time;
    if (!_ticker.isActive) {
      _start = _clock.now;
      _ticker.start();
    }
  }

  /// Whether a row that is gone can stay until it has faded away.
  ///
  /// One with a [GlobalKey] of the app can be somewhere else already. But if
  /// the key itself is one, it is from the list, and only used here.
  static bool _canStay(Key key) => key is GlobalKey || !PartKey.isUnique(key);

  void _onTick(Duration elapsed) {
    _clock.now = laterOf(_clock.now, _start + elapsed);
    if (_clock.now < _end) return;
    _ticker.stop();
    if (_gone.isNotEmpty) setState(() => _gone = const []);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MovingRows(:front, :children) = widget;
    return _Rows(
      clock: _clock,
      changes: _changes,
      gone: _gone.length,
      motion: motionIn(context, widget.motion),
      canMove: canSlide(context),
      ground: widget.ground,
      front: front == null
          ? null
          : children.indexWhere((child) => child.key == front),
      children: [..._gone, ...children],
    );
  }
}

/// The time while something moves. It stands still otherwise.
class _Clock extends ChangeNotifier {
  Duration get now => _now;
  Duration _now = Duration.zero;
  set now(Duration value) {
    _now = value;
    notifyListeners();
  }
}

class _Rows extends MultiChildRenderObjectWidget {
  const _Rows({
    required this.clock,
    required this.changes,
    required this.gone,
    required this.motion,
    required this.canMove,
    required this.ground,
    required this.front,
    required super.children,
  });

  final _Clock clock;
  final int changes;

  /// How many of the first children are not there any more.
  final int gone;

  final StyleMotion motion;
  final bool canMove;
  final Color? ground;

  /// Which one is in front of all others, without those that are gone.
  final int? front;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRows(clock, changes, gone, motion, canMove, ground, front);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderRows)
      ..motion = motion
      ..canMove = canMove
      ..ground = ground
      ..front = front
      ..gone = gone
      ..changes = changes;
  }
}

/// A change of the order, and how far it is.
class _Move {
  _Move(this.start, StyleMotion motion)
    : time = timeOf(motion),
      _curve = curveOf(motion);

  final Duration start, time;
  final Curve _curve;

  /// How far the height of all rows still is from where it belongs.
  double height = 0;

  double _partAt(Duration now) =>
      clampDouble((now - start).inMicroseconds / time.inMicroseconds, 0, 1);

  bool isDoneAt(Duration now) => now - start >= time;

  /// How much of the way is left, from 1 to 0.
  double restAt(Duration now) => 1 - _curve.transform(_partAt(now));

  /// How visible something is that [goes] away, or comes.
  double opacityAt(Duration now, {required bool goes}) {
    final part = _partAt(now);
    return goes
        ? clampDouble(1 - part / 0.35, 0, 1)
        : clampDouble((part - 0.3) / 0.5, 0, 1);
  }
}

class _RowData extends ContainerBoxParentData<RenderBox> {
  /// Where it belongs. A new one hasn't got that yet.
  double? goal;

  /// How far it was from there when each of these moves started.
  final shifts = <_Move, double>{};

  /// What makes it fade, whether it goes away, and how visible it was before.
  _Move? fade;
  bool goes = false;
  double before = 1;

  double opacityAt(Duration now) {
    final fade = this.fade;
    if (fade == null) return goes ? 0 : 1;
    final part = fade.opacityAt(now, goes: goes);
    return goes ? before * part : lerpDouble(before, 1, part)!;
  }

  /// How far it goes. What goes the longest way is in front of the others.
  double get way => shifts.values.fold(0, (sum, shift) => sum + shift.abs());

  double placeAt(Duration now) => shifts.entries.fold(
    goal!,
    (place, shift) => place + shift.value * shift.key.restAt(now),
  );
}

class _RenderRows extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowData>,
        SortedForReader {
  _RenderRows(
    this._clock,
    this._changes,
    this._gone,
    this.motion,
    this.canMove,
    this.ground,
    this._front,
  );

  final _Clock _clock;

  // The next change looks at these, so nothing has to happen before that.
  StyleMotion motion;
  bool canMove;
  Color? ground;

  int? _front;
  set front(int? value) {
    if (value == _front) return;
    _front = value;
    markNeedsPaint();
  }

  int _changes;
  set changes(int value) {
    if (value == _changes) return;
    _changes = value;
    _isNew = true;
    markNeedsLayout();
  }

  /// Whether there is another order since the last layout.
  bool _isNew = false;

  int _gone;
  set gone(int value) {
    if (value == _gone) return;
    _gone = value;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  /// Everything that still moves.
  final _moves = <_Move>[];

  /// How high all rows are together, without anything that still moves.
  double? _height;

  _RowData _dataOf(RenderBox child) => child.parentData! as _RowData;

  List<RenderBox> get _rows => getChildrenAsList().sublist(_gone);

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _RowData) child.parentData = _RowData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _clock.addListener(_onTick);
  }

  @override
  void detach() {
    _clock.removeListener(_onTick);
    super.detach();
  }

  void _onTick() {
    if (_moves.isEmpty) return;
    final now = _clock.now;
    final done = _moves.where((move) => move.isDoneAt(now)).toSet();
    if (_moves.any((move) => move.height != 0)) markNeedsLayout();
    for (final child in getChildrenAsList()) {
      final data = _dataOf(child);
      if (done.contains(data.fade)) data.fade = null;
      data.shifts.removeWhere((move, _) => done.contains(move));
      data.offset = Offset(0, data.placeAt(now));
    }
    _moves.removeWhere(done.contains);
    _checkFades();
    sortAfter(_wayOfRows);
    markNeedsPaint();
    if (_moves.isEmpty) markNeedsSemanticsUpdate();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _rows.fold(
    0,
    (most, child) => max(most, child.getMinIntrinsicWidth(double.infinity)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => _rows.fold(
    0,
    (most, child) => max(most, child.getMaxIntrinsicWidth(double.infinity)),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightNow(
    _rows.fold(0, (sum, child) => sum + child.getMaxIntrinsicHeight(width)),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final inner = constraints.widthConstraints();
    var width = 0.0, height = 0.0;
    for (final child in _rows) {
      final size = child.getDryLayout(inner);
      width = max(width, size.width);
      height += size.height;
    }
    return constraints.constrain(Size(width, _heightNow(height)));
  }

  /// The first line of text is where it will be when nothing moves any more.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final inner = constraints.widthConstraints();
    var top = 0.0;
    for (final child in _rows) {
      final line = child.getDryBaseline(inner, baseline);
      if (line != null) return top + line;
      top += child.getDryLayout(inner).height;
    }
    return null;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    for (final child in _rows) {
      final line = child.getDistanceToActualBaseline(baseline);
      if (line != null) return _dataOf(child).goal! + line;
    }
    return null;
  }

  /// The height on the way to this one. With another order, it doesn't change
  /// at once.
  double _heightNow(double height) => _moves.fold(
    _isNew && canMove ? _height ?? height : height,
    (sum, move) => sum + move.height * move.restAt(_clock.now),
  );

  @override
  void performLayout() {
    final now = _clock.now, inner = constraints.widthConstraints();
    final children = getChildrenAsList();
    final move = _isNew ? _Move(now, motion) : null;
    _isNew = false;
    var width = 0.0, height = 0.0;
    for (final (index, child) in children.indexed) {
      child.layout(inner, parentUsesSize: true);
      width = max(width, child.size.width);
      final data = _dataOf(child), goal = data.goal;
      final isGone = index < _gone;
      if (!isGone) {
        data.goal = height;
        height += child.size.height;
      }
      if (move != null) {
        final hasMoved = !isGone && goal != null && goal != data.goal;
        if (goal == null || isGone != data.goes || hasMoved && !canMove) {
          data
            ..before = goal == null || hasMoved && !canMove
                ? 0
                : data.opacityAt(now)
            ..fade = move
            ..goes = isGone;
        }
        if (hasMoved && canMove) data.shifts[move] = goal - data.goal!;
      }
    }
    if (move != null) {
      if (canMove && _height != null) move.height = _height! - height;
      _moves.add(move);
    }
    _height = height;
    size = constraints.constrain(Size(width, _heightNow(height)));
    for (final child in children) {
      final data = _dataOf(child);
      data.offset = Offset(0, data.placeAt(now));
    }
    _checkFades();
    sortAfter(_wayOfRows);
  }

  /// Whether some of them are translucent, so they need a layer.
  bool _hasFades = false;
  void _checkFades() {
    final hasFades = getChildrenAsList().any(
      (child) => _dataOf(child).fade != null,
    );
    if (hasFades == _hasFades) return;
    _hasFades = hasFades;
    markNeedsCompositingBitsUpdate();
  }

  @override
  bool get alwaysNeedsCompositing => _hasFades;

  @override
  void paint(PaintingContext context, Offset offset) {
    final byOpacity = <int, List<RenderBox>>{};
    for (final child in getChildrenAsList()) {
      final opacity = (_dataOf(child).opacityAt(_clock.now) * 255).round();
      if (opacity > 0) (byOpacity[opacity] ??= []).add(child);
    }
    final ground = this.ground;
    void paint(List<RenderBox> children, PaintingContext context) {
      for (final child in children) {
        final _RowData(offset: place, :way) = _dataOf(child);
        if (way > 0 && ground != null) {
          context.canvas.drawRect(
            place + offset & child.size,
            Paint()..color = ground,
          );
        }
        context.paintChild(child, place + offset);
      }
    }

    // Those that are really there cover the others.
    final all = byOpacity.remove(255);
    for (final MapEntry(key: opacity, value: children) in byOpacity.entries) {
      context.pushOpacity(
        Offset.zero,
        opacity,
        (context, _) => paint(children, context),
      );
    }
    if (all == null) return;
    if (_moves.isNotEmpty) {
      mergeSort(
        all,
        compare: (a, b) => _dataOf(a).way.compareTo(_dataOf(b).way),
      );
    }
    if (_front case final front? when front >= 0 && front < _rows.length) {
      final child = _rows[front];
      if (all.remove(child)) all.add(child);
    }
    paint(all, context);
  }

  /// Nobody can use what is gone.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _rows.reversed) {
      final isHit = result.addWithPaintOffset(
        offset: _dataOf(child).offset,
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      );
      if (isHit) return true;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitForReader(_rows, visitor);

  /// Where some rows still move, or null if none of them does.
  Rect? get _wayOfRows {
    Rect? all;
    for (final child in _rows) {
      final _RowData(:offset, :shifts, :goal) = _dataOf(child);
      if (shifts.isEmpty) continue;
      final way = (offset & child.size).expandToInclude(
        Offset(0, goal!) & child.size,
      );
      all = all?.expandToInclude(way) ?? way;
    }
    return all;
  }
}
