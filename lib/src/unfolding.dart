import 'dart:math' show max;

import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Rows that something else puts below each other, such as those of a tree.
///
/// New ones unfold below the one before them, those that are gone fold away,
/// and all others move to their places. Only what somebody sees does that: a
/// finger, the keyboard and a screen reader find everything where it belongs at
/// once, and nothing of what is gone.
///
/// There has to be an [UnfoldingRow] in each row.
class Unfolding extends StatefulWidget {
  /// Creates the surroundings of some rows.
  const Unfolding({
    super.key,
    required this.motion,
    required this.usualWidth,
    required this.rows,
    required this.child,
  });

  /// How they move.
  final StyleMotion motion;

  /// How wide all of it is where nothing limits that.
  final double usualWidth;

  /// Which rows there are, from top to bottom. The same one is equal to itself
  /// before a change.
  final List<Object> rows;

  /// What puts the rows below each other.
  final Widget child;

  @override
  State<Unfolding> createState() => _UnfoldingState();
}

/// One of the rows, and where somebody sees it.
class _Fold {
  _Fold(this.id, {this.appears = true});

  final Object id;
  final key = GlobalKey();

  /// Whether it fades in, because it wasn't there from the start.
  final bool appears;

  /// What is in it, or was there at last.
  Widget? content;

  /// Whether it is only on its way here.
  bool isNew = false;

  /// Whether it is only on its way out.
  bool isGone = false;

  /// Its size without anything around it, and where it belongs in the list.
  Size size = Size.zero;
  Offset goal = Offset.zero;

  /// Where its top is now. This isn't known until somebody has seen it.
  double? now;

  /// How far its goal is away from where it was before the last change.
  double way = 0;

  /// Below this, there is another row in front of it.
  double end = double.infinity;

  /// If it is gone, it stays below this row, or else the top of the list, and
  /// is this far away from there.
  _Fold? host;
  double distance = 0;

  double get bottom => (now ?? goal.dy) + size.height;
}

class _UnfoldingState extends State<Unfolding>
    with SingleTickerProviderStateMixin {
  late Map<Object, _Fold> _rows = {
    for (final id in widget.rows) id: _Fold(id, appears: false),
  };
  List<_Fold> _gone = const [];

  /// How much is left of the way to the new places, from 1 to 0.
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  )..addListener(_onMove);

  _RenderUnfolding? get _box => context.findRenderObject() as _RenderUnfolding?;

  @override
  void didUpdateWidget(Unfolding oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(widget.rows, [..._rows.keys])) _change();
  }

  void _change() {
    final before = _rows.values, gone = _gone;
    final known = {..._rows, for (final fold in gone) fold.id: fold};
    _rows = {
      for (final id in widget.rows)
        id: switch (known.remove(id)) {
          final fold? when !fold.isGone => fold,
          final fold? =>
            fold
              ..isGone = false
              ..isNew = true,
          null => _Fold(id)..isNew = true,
        },
    };
    assert(_rows.length == widget.rows.length, 'A row is there twice.');
    final motion = slideIn(context, widget.motion);
    if (motion == StyleMotion.none) {
      // Whoever wants less motion only sees the new ones appear.
      _finish();
      _rest.moveTo(const [0], EdgeInsets.zero, motion);
      return;
    }
    for (final fold in known.values) {
      fold
        ..isGone = true
        ..isNew = false;
    }
    // Each one that is gone stays below the row that it was below.
    _Fold? host;
    for (final fold in before) {
      if (fold.isGone) {
        fold.host = host;
      } else if (!fold.isNew) {
        host = fold;
      }
    }
    // That can be gone now, too.
    for (final fold in gone) {
      while (fold.host?.isGone ?? false) {
        fold.host = fold.host!.host;
      }
    }
    _gone = [...known.values];
    for (final fold in _gone) {
      fold.distance = (fold.now ?? 0) - (fold.host?.bottom ?? 0);
    }
    _box?.remember();
    _rest
      ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
      ..moveTo(const [0], EdgeInsets.zero, motion);
  }

  /// Now everything is where it belongs.
  void _finish() {
    _gone = const [];
    for (final fold in _rows.values) {
      fold
        ..isNew = false
        ..way = 0;
    }
  }

  void _onMove() {
    if (!_rest.isMoving) setState(_finish);
  }

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Unfolding(
    state: this,
    rows: [..._rows.values],
    gone: _gone,
    usualWidth: widget.usualWidth,
    children: [widget.child, for (final fold in _gone) _rowOf(fold)],
  );

  Widget _rowOf(_Fold fold) => _Row(
    key: fold.key,
    fold: fold,
    child: LazyContainer(
      style: Style(
        motion: motionIn(context, widget.motion),
        hidden: const Style(opacity: 0),
      ),
      startsHidden: fold.appears,
      hidden: fold.isGone,
      child: fold.content,
    ),
  );
}

/// One of the rows in some [Unfolding].
class UnfoldingRow extends StatelessWidget {
  /// Creates the row with this [id].
  const UnfoldingRow({super.key, required this.id, required this.child});

  /// Which one of [Unfolding.rows] it is.
  final Object id;

  /// What is in it. If the row is gone, this is what somebody still sees. So it
  /// must not need anything that is gone as well.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final list = context.findAncestorStateOfType<_UnfoldingState>()!;
    return list._rowOf(list._rows[id]!..content = child);
  }
}

class _Row extends SingleChildRenderObjectWidget {
  const _Row({required super.key, required this.fold, required super.child});

  final _Fold fold;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRow(fold);
}

/// A row that somebody sees somewhere else than where it is.
class _RenderRow extends RenderProxyBox {
  _RenderRow(this.fold);

  final _Fold fold;

  /// How far it is away from there.
  double get _way => fold.isGone ? 0 : (fold.now ?? 0) - fold.goal.dy;

  /// Finds out where it belongs in this [list].
  void find(RenderBox list) =>
      fold.goal = MatrixUtils.transformPoint(getTransformTo(list), Offset.zero);

  @override
  void performLayout() {
    super.performLayout();
    fold.size = size;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final place = offset + Offset(0, _way);
    final height = fold.end - fold.now!;
    if (height >= size.height) return super.paint(context, place);
    if (height <= 0) return;
    context.pushClipRect(
      needsCompositing,
      place,
      // Only the row below it can be in front of it.
      Rect.fromLTRB(-size.width, -size.height, 2 * size.width, height),
      super.paint,
    );
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.translateByDouble(0, _way, 0, 1);
}

class _Unfolding extends MultiChildRenderObjectWidget {
  const _Unfolding({
    required this.state,
    required this.rows,
    required this.gone,
    required this.usualWidth,
    required super.children,
  });

  final _UnfoldingState state;
  final List<_Fold> rows, gone;
  final double usualWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderUnfolding(state._rest, rows, gone, usualWidth);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderUnfolding)
        ..rows = rows
        ..gone = gone
        ..usualWidth = usualWidth;
}

class _GoneData extends ContainerBoxParentData<RenderBox> {}

/// The list, and behind that in the [ContainerRenderObjectMixin] everything
/// that is gone.
class _RenderUnfolding extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _GoneData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _GoneData> {
  _RenderUnfolding(this._rest, this._rows, this._gone, this._usualWidth);

  final Glide _rest;

  List<_Fold> _rows;
  set rows(List<_Fold> value) {
    if (listEquals(value, _rows)) return;
    _rows = value;
    markNeedsLayout();
  }

  List<_Fold> _gone;
  set gone(List<_Fold> value) {
    if (identical(value, _gone)) return;
    _gone = value;
    markNeedsLayout();
  }

  double _usualWidth;
  set usualWidth(double value) {
    if (value == _usualWidth) return;
    _usualWidth = value;
    markNeedsLayout();
  }

  /// How high it was before the last change, and how much higher than now.
  double? _before;
  double _more = 0;

  /// Whether the rows still have to find out how far they have to go.
  bool _hasChanged = false;

  /// The next layout is one with other rows. They start from where they are.
  void remember() {
    if (hasSize) _before = size.height;
    _hasChanged = true;
    markNeedsLayout();
  }

  double get _part => _rest.values.first;

  RenderBox get _list => firstChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _GoneData) child.parentData = _GoneData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _rest.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _rest.removeListener(markNeedsLayout);
    super.detach();
  }

  BoxConstraints _inside(BoxConstraints constraints) => BoxConstraints(
    minWidth: constraints.minWidth,
    maxWidth: constraints.hasBoundedWidth
        ? constraints.maxWidth
        : max(_usualWidth, constraints.minWidth),
    maxHeight: constraints.maxHeight,
  );

  Size _sizeFor(Size list) =>
      Size(list.width, list.height + _more * max(0, _part));

  @override
  void performLayout() {
    final list = _list..layout(_inside(constraints), parentUsesSize: true);
    final all = list.size;
    if (_before case final before?) _more = before - all.height;
    _before = null;
    size = constraints.constrain(_sizeFor(all));
    for (final fold in _gone) {
      _boxOf(fold)!.layout(BoxConstraints.tightFor(width: fold.size.width));
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_sizeFor(_list.getDryLayout(_inside(constraints))));

  @override
  double computeMinIntrinsicWidth(double height) =>
      _list.getMinIntrinsicWidth(double.infinity);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _list.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _sizeFor(Size(0, _list.getMaxIntrinsicHeight(width))).height;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _list.getDryBaseline(_inside(constraints), baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _list.getDistanceToActualBaseline(baseline);

  static _RenderRow? _boxOf(_Fold fold) =>
      fold.key.currentContext?.findRenderObject() as _RenderRow?;

  /// Finds out where somebody sees each row now.
  void _find() {
    // A new one comes along with the row above it.
    var way = 0.0;
    for (final fold in _rows) {
      _boxOf(fold)?.find(this);
      final goal = fold.goal.dy;
      if (_hasChanged) {
        if (fold.now case final now?) way = now - goal;
        fold.way = way;
      }
      fold.now = goal + fold.way * _part;
    }
    _hasChanged = false;
    // Whatever comes or goes is only there as far as the next row that stays.
    final ends = <_Fold?, double>{};
    var end = size.height;
    for (final fold in _rows.reversed) {
      ends[fold] = end;
      fold.end = fold.isNew ? end : double.infinity;
      if (!fold.isNew) end = fold.now!;
    }
    ends[null] = end;
    for (final fold in _gone) {
      fold
        ..now = (fold.host?.bottom ?? 0) + fold.distance
        ..end = ends[fold.host]!;
      (_boxOf(fold)!.parentData! as _GoneData).offset = Offset(
        fold.goal.dx,
        fold.now!,
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _find();
    defaultPaint(context, offset);
  }

  /// A finger gets the row that somebody sees there. There is nothing between
  /// two of them.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final fold in _rows.reversed) {
      final now = fold.now;
      if (now == null || position.dy >= fold.end) continue;
      final place = Offset(fold.goal.dx, now) & fold.size;
      if (!place.contains(position)) continue;
      return result.addWithPaintOffset(
        offset: Offset(0, now - fold.goal.dy),
        position: position,
        hitTest: (result, position) =>
            _list.hitTest(result, position: position),
      );
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    // A field around it can ask for them before the list is there.
    if (firstChild case final list?) visitor(list);
  }
}
