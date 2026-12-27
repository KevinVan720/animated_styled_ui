import 'dart:math' show max;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A list whose rows move to their new places when others come or go, or when
/// they get another order. The list gets higher or lower along with them.
///
/// It can be any list, also one that something else builds. There has to be a
/// [MovingListRow] in each row, and somebody has to call
/// [MovingListState.remember] before a change.
class MovingList extends StatefulWidget {
  /// Creates the surroundings of a list.
  const MovingList({
    super.key,
    required this.motion,
    required this.aboutSize,
    required this.child,
  });

  /// How the rows move, and how new ones appear.
  final StyleMotion? motion;

  /// About how large the list is. It only knows that as soon as it has its
  /// place, but a table or an [IntrinsicWidth] asks before that.
  final Size aboutSize;

  /// The list.
  final Widget child;

  @override
  State<MovingList> createState() => MovingListState();
}

/// Lets some rows move.
class MovingListState extends State<MovingList>
    with SingleTickerProviderStateMixin {
  final _rows = <_RenderRow>{};

  /// How much is left of the way from the old places to the new ones, from 1 to
  /// 0.
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  /// Whether the rows are about to change, so that new ones have to appear.
  bool _isChanging = false;

  /// Remembers where everything is, so that it can start from there. This has
  /// to be called before each change.
  ///
  /// If the list should go back [toTop], it does that together with the change.
  void remember({bool toTop = false}) {
    for (final row in _rows) {
      row.remember();
    }
    if (toTop && _rows.isNotEmpty) {
      final list = RenderAbstractViewport.maybeOf(_rows.first);
      if (list is RenderViewportBase) list.offset.jumpTo(0);
    }
    (context.findRenderObject() as _RenderRows?)?.remember();
    _rest
      ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
      ..moveTo(const [0], EdgeInsets.zero, slideIn(context, widget.motion));
    _isChanging = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _isChanging = false);
  }

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Rows(list: this, aboutSize: widget.aboutSize, child: widget.child);
}

/// One of the rows in some [MovingList].
class MovingListRow extends StatefulWidget {
  /// Creates a row. The key says which one it is.
  const MovingListRow({required GlobalKey super.key, required this.child});

  /// What is in it.
  final Widget child;

  @override
  State<MovingListRow> createState() => _MovingListRowState();
}

class _MovingListRowState extends State<MovingListRow> {
  late final MovingListState _list = context
      .findAncestorStateOfType<MovingListState>()!;
  late final bool _isNew = _list._isChanging;

  @override
  Widget build(BuildContext context) => _Row(
    list: _list,
    child: MovingBox(
      style: Style(
        motion: motionIn(context, _list.widget.motion ?? const .spring()),
        hidden: const Style(opacity: 0),
      ),
      startsHidden: _isNew,
      child: widget.child,
    ),
  );
}

class _Rows extends SingleChildRenderObjectWidget {
  const _Rows({
    required this.list,
    required this.aboutSize,
    required super.child,
  });

  final MovingListState list;
  final Size aboutSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRows(list, aboutSize);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderRows).aboutSize = aboutSize;
}

class _RenderRows extends RenderProxyBox {
  _RenderRows(this._list, this._aboutSize);

  final MovingListState _list;
  Glide get _rest => _list._rest;

  Size _aboutSize;
  set aboutSize(Size value) {
    if (value == _aboutSize) return;
    _aboutSize = value;
    markNeedsLayout();
  }

  /// How high it was before the last change, and how much higher than now.
  double? _before;
  double _more = 0;

  void remember() {
    if (!hasSize) return;
    _before = size.height;
    markNeedsLayout();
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

  @override
  void performLayout() {
    final child = this.child!..layout(constraints, parentUsesSize: true);
    final all = child.size;
    if (_before case final before?) _more = before - all.height;
    _before = null;
    size = constraints.constrain(
      Size(all.width, all.height + _more * max(0, _rest.values.first)),
    );
    // While it gets lower, there are still some rows on their way in the space
    // that is left.
    if (size.height > all.height) {
      child.layout(BoxConstraints.tight(size), parentUsesSize: true);
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => _aboutSize.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _aboutSize.width;

  @override
  double computeMinIntrinsicHeight(double width) => _aboutSize.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _aboutSize.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    assert(
      !RenderObject.debugCheckingIntrinsics ||
          debugCannotComputeDryLayout(reason: 'This is only about right.'),
    );
    return constraints.constrain(_aboutSize);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  /// On the way, a finger gets the row that is below it, and not the one that
  /// will be there.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (!_rest.isMoving) {
      return super.hitTestChildren(result, position: position);
    }
    _RenderRow? found;
    for (final row in _list._rows) {
      final top = row._place + row._rest;
      if (position.dy < top || position.dy >= top + row.size.height) continue;
      // The last one is in front of the others.
      if (found == null || row._place > found._place) found = row;
    }
    return found != null &&
        result.addWithPaintOffset(
          offset: Offset(0, found._rest),
          position: position,
          hitTest: (result, position) =>
              super.hitTestChildren(result, position: position),
        );
  }

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child!.size.height <= size.height) {
      _clip.layer = null;
      return super.paint(context, offset);
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}

class _Row extends SingleChildRenderObjectWidget {
  const _Row({required this.list, required super.child});

  final MovingListState list;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRow(list);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      // It could be somewhere else now.
      renderObject.markNeedsPaint();
}

/// A row that is still on its way. What is around it, such as a button, is
/// there already, also for a screen reader.
class _RenderRow extends RenderProxyBox {
  _RenderRow(this._list);

  final MovingListState _list;

  /// Where it was before the last change, and how far that is from its place.
  double? _before;
  double _way = 0;

  double get _place => MatrixUtils.transformPoint(
    getTransformTo(_list.context.findRenderObject()),
    Offset.zero,
  ).dy;

  double get _rest => _way * _list._rest.values.first;

  void remember() {
    if (hasSize) _before = _place + _rest;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _list._rows.add(this);
    _list._rest.addListener(_onMove);
  }

  @override
  void detach() {
    _list._rows.remove(this);
    _list._rest.removeListener(_onMove);
    super.detach();
  }

  void _onMove() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_before case final before?) _way = before - _place;
    _before = null;
    super.paint(context, offset + Offset(0, _rest));
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.translateByDouble(0, _rest, 0, 1);
}
