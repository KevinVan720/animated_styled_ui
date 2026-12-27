import 'dart:math' show max, min;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawMotionPolicy;

/// The two sides of a row that can have something behind them.
enum SwipeSide {
  /// Where a line of text starts.
  start,

  /// Where it ends.
  end,
}

/// Where a row can come to a rest.
enum SwipeGoal {
  /// Nobody sees what is behind it.
  closed,

  /// All of the actions have enough space.
  open,

  /// Nobody sees the row any more.
  away,
}

/// Knows how far a row is open that somebody swipes to the side.
class Swipe extends ChangeNotifier {
  /// Creates that for a row that is closed.
  Swipe({required TickerProvider vsync}) {
    _rest = AnimationController.unbounded(vsync: vsync)..addListener(_onTick);
    _spread = AnimationController.unbounded(vsync: vsync)
      ..addListener(notifyListeners);
    _opening = AnimationController.unbounded(vsync: vsync, value: 1);
  }

  /// How far it is from its goal.
  late final AnimationController _rest;

  /// How much space the first action takes from the others, from 0 to 1.
  late final AnimationController _spread;

  late final AnimationController _opening;

  /// The widths of all actions, and of the row. A [SwipeStrip] finds them out.
  double _openWidth = 0, _fullWidth = 0;

  /// How far it is from its goal because that is suddenly somewhere else.
  double _jump = 0;

  StyleMotion _motion = StyleMotion.none;
  VoidCallback? _onThere;

  /// Where it goes, or where it already is.
  SwipeGoal get goal => _goal;
  SwipeGoal _goal = SwipeGoal.closed;

  double _placeOf(SwipeGoal goal) => switch (goal) {
    SwipeGoal.closed => 0,
    SwipeGoal.open => _openWidth,
    SwipeGoal.away => _fullWidth,
  };

  /// How far the row is from where it belongs without any swipe.
  double get shift => max(0, _placeOf(_goal) + _rest.value + _jump);

  /// How open the actions look. At 1, they have all of the space that they
  /// need.
  Animation<double> get opening => _opening;

  /// How much of the actions somebody can see.
  double get openness => shift / max(1, _openWidth);

  /// Whether the actions know how large they are. Before that, nobody sees
  /// them.
  bool get isReady => _isReady;
  bool _isReady = false;

  /// There are other actions now. The next frame finds out how large they are,
  /// and then calls [onReady].
  void prepare(VoidCallback onReady) {
    _isReady = false;
    // Their size is that of the open ones.
    _opening.value = 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed) return;
      _isReady = true;
      onReady();
      notifyListeners();
    });
  }

  /// The actions have changed while nobody could see all of them.
  void _changeTo(double openWidth) {
    if (_isReady && _goal == SwipeGoal.open && openWidth != _openWidth) {
      _jump += _openWidth - openWidth;
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          if (_isDisposed || _goal != SwipeGoal.open || _jump == 0) return;
          go(_goal, _motion, onThere: _onThere);
        })
        ..scheduleFrame();
    }
    _openWidth = openWidth;
  }

  /// Whether the row is so far away that it doesn't only open.
  bool get isFar =>
      _isReady &&
      shift >=
          max(
            _fullWidth * 0.6,
            _openWidth + min(40, (_fullWidth - _openWidth) / 2),
          );

  /// A finger takes the row.
  void hold() {
    final now = shift;
    _onThere = null;
    _goal = SwipeGoal.closed;
    _jump = 0;
    _rest.value = now;
  }

  /// The finger has moved the row that far from its place. If it can't go
  /// further than the actions need, that gets harder and harder.
  void follow(double shift, {required bool canGoFurther}) {
    final over = _isReady ? max(0.0, shift - _openWidth) : 0.0;
    _rest.value = canGoFurther ? shift : shift - over + over / (1 + over / 60);
  }

  /// The row goes to a [goal]. The [speed] is that of a finger, and more than 0
  /// if it opens the row.
  void go(
    SwipeGoal goal,
    StyleMotion motion, {
    double speed = 0,
    required VoidCallback? onThere,
  }) {
    final now = shift;
    _goal = goal;
    _motion = motion;
    _onThere = onThere;
    _jump = 0;
    _rest.value = now - _placeOf(goal);
    if (motion == StyleMotion.none) {
      _rest.value = 0;
      _arrive();
      return;
    }
    _rest
        .animateWith(
          SpringSimulation(
            const RawMotionPolicy().springOf(rawMotionOf(motion)),
            _rest.value,
            0,
            speed,
            snapToEnd: true,
            tolerance: const Tolerance(distance: 0.5, velocity: 10),
          ),
        )
        .then((_) => _arrive());
  }

  void _onTick() {
    notifyListeners();
    // Nobody sees the rest of the way.
    if (_goal == SwipeGoal.away && _rest.isAnimating && _rest.value > -8) {
      _arrive();
    }
  }

  void _arrive() {
    final onThere = _onThere;
    _onThere = null;
    onThere?.call();
  }

  /// The first action takes the space of the others, or it gives that back.
  void spread(StyleMotion motion, {required bool isWide}) {
    if (motion == StyleMotion.none) {
      _spread.value = isWide ? 1 : 0;
    } else if (isWide != _isWide) {
      _spread.animateTo(
        isWide ? 1 : 0,
        duration: timeOf(motion),
        curve: curveOf(motion),
      );
    }
    _isWide = isWide;
  }

  bool _isWide = false;

  @override
  void notifyListeners() {
    if (_isReady) _opening.value = openness;
    super.notifyListeners();
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    _rest.dispose();
    _spread.dispose();
    _opening.dispose();
    super.dispose();
  }
}

/// What a [Swiped] has in it.
enum SwipePart {
  /// The row itself.
  row,

  /// What is behind it.
  actions,
}

/// A row that the [swipe] moves to the side, and what is behind it there.
class Swiped extends SlottedMultiChildRenderObjectWidget<SwipePart, RenderBox> {
  /// Creates a row.
  const Swiped({
    super.key,
    required this.swipe,
    required this.side,
    required this.actions,
    required this.child,
  });

  /// Knows how far it is open.
  final Swipe swipe;

  /// Where the [actions] are.
  final SwipeSide? side;

  /// A [SwipeStrip], if anybody can see that.
  final Widget? actions;

  /// The row.
  final Widget child;

  @override
  Iterable<SwipePart> get slots => SwipePart.values;

  @override
  Widget? childForSlot(SwipePart slot) => switch (slot) {
    SwipePart.row => child,
    SwipePart.actions => actions,
  };

  @override
  SlottedContainerRenderObjectMixin<SwipePart, RenderBox> createRenderObject(
    BuildContext context,
  ) => _RenderSwiped(swipe, _isLeft(context));

  @override
  void updateRenderObject(
    BuildContext context,
    SlottedContainerRenderObjectMixin<SwipePart, RenderBox> renderObject,
  ) => (renderObject as _RenderSwiped).isLeft = _isLeft(context);

  /// Whether the actions are at the left.
  bool _isLeft(BuildContext context) =>
      (side == SwipeSide.start) ==
      (Directionality.of(context) == TextDirection.ltr);
}

class _RenderSwiped extends RenderBox
    with SlottedContainerRenderObjectMixin<SwipePart, RenderBox> {
  _RenderSwiped(this._swipe, this._isLeft);

  final Swipe _swipe;

  bool _isLeft;
  set isLeft(bool value) {
    if (value == _isLeft) return;
    _isLeft = value;
    markNeedsLayout();
  }

  RenderBox get _row => childForSlot(SwipePart.row)!;
  RenderBox? get _actions => childForSlot(SwipePart.actions);

  /// How far the row is from its place, and whether that is the end of its way.
  double _shift = 0;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _swipe.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _swipe.removeListener(markNeedsLayout);
    super.detach();
  }

  // The row says how large all of it is.

  @override
  double computeMinIntrinsicWidth(double height) =>
      _row.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _row.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _row.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _row.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _row.getDryLayout(constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _row.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _row.getDistanceToActualBaseline(baseline);

  BoxParentData _dataOf(RenderBox child) => child.parentData! as BoxParentData;

  @override
  void performLayout() {
    final row = _row..layout(constraints, parentUsesSize: true);
    final Size(:width, :height) = size = row.size;
    final actions = _actions
      ?..layout(
        BoxConstraints(maxWidth: width, minHeight: height, maxHeight: height),
        parentUsesSize: true,
      );
    // They know how large they are now.
    final shift = min(_swipe.shift, width);
    if ((shift == 0) != (_shift == 0)) markNeedsCompositingBitsUpdate();
    _shift = shift;
    _dataOf(row).offset = Offset(_isLeft ? shift : -shift, 0);
    if (actions == null) return;
    _dataOf(actions).offset = Offset(_isLeft ? 0 : width - shift, 0);
  }

  /// Everything that is beside the row now. Above and below, there can be a
  /// shadow, or a line around something with the focus.
  Rect get _area => Rect.fromLTRB(0, -size.height, size.width, 2 * size.height);

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    void paint(PaintingContext context, Offset offset) {
      for (final child in [?_actions, _row]) {
        context.paintChild(child, _dataOf(child).offset + offset);
      }
    }

    if (_shift == 0) {
      _clip.layer = null;
      context.paintChild(_row, offset);
    } else {
      _clip.layer = context.pushClipRect(
        needsCompositing,
        offset,
        _area,
        paint,
        oldLayer: _clip.layer,
      );
    }
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _shift == 0 ? null : _area;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    // A tap on an open row closes it.
    final isClosed = _swipe.goal == SwipeGoal.closed;
    return [if (isClosed) _row, ?_actions].any(
      (child) => result.addWithPaintOffset(
        offset: _dataOf(child).offset,
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      ),
    );
  }
}

/// All buttons that are behind one side of a row, beside each other.
///
/// The first one is at the edge. They share the space that the row has left.
class SwipeStrip extends MultiChildRenderObjectWidget {
  /// Creates some buttons.
  const SwipeStrip({
    super.key,
    required this.swipe,
    required this.side,
    required super.children,
  });

  /// Knows how much space the first one takes from the others.
  final Swipe swipe;

  /// Where the edge is.
  final SwipeSide side;

  bool _isLeft(BuildContext context) =>
      (side == SwipeSide.start) ==
      (Directionality.of(context) == TextDirection.ltr);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSwipeStrip(swipe, _isLeft(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSwipeStrip).isLeft = _isLeft(context);
}

class _StripData extends ContainerBoxParentData<RenderBox> {
  /// How wide it is if there is enough space.
  double wish = 0;

  /// Whether that is all that it will ever need.
  bool isComplete = false;
}

class _RenderSwipeStrip extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _StripData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _StripData>,
        SortedForReader {
  _RenderSwipeStrip(this._swipe, this._isLeft);

  final Swipe _swipe;

  bool _isLeft;
  set isLeft(bool value) {
    if (value == _isLeft) return;
    _isLeft = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _StripData) child.parentData = _StripData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _swipe.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _swipe.removeListener(markNeedsLayout);
    super.detach();
  }

  _StripData _dataOf(RenderBox child) => child.parentData! as _StripData;

  /// Whether they were open in the last frame.
  bool _wasOpen = false;

  @override
  void performLayout() {
    final BoxConstraints(maxWidth: most, maxHeight: height) = constraints;
    final children = getChildrenAsList();
    // While they aren't open, their style can make them smaller.
    final isOpen = _swipe.opening.value >= 1;
    if (isOpen) {
      for (final child in children) {
        final data = _dataOf(child);
        final wish = data.wish = child.getMaxIntrinsicWidth(height);
        if (data.isComplete) continue;
        // A box that has just come says how large it will be. It only starts
        // small if it really gets some space.
        child.layout(
          BoxConstraints(minHeight: height, maxHeight: height),
          parentUsesSize: true,
        );
        data
          ..wish = child.size.width
          ..isComplete = child.size.width >= wish;
      }
    }
    final all = children.fold(0.0, (sum, child) => sum + _dataOf(child).wish);
    final openWidth = min(all, most * 0.8);
    if (isOpen && !_wasOpen) {
      _swipe._changeTo(openWidth);
    } else {
      _swipe._openWidth = openWidth;
    }
    _wasOpen = isOpen;
    _swipe._fullWidth = most;
    final width = min(_swipe.shift, most);
    size = Size(width, height);
    final spread = clampDouble(_swipe._spread.value, 0, 1);
    var edge = 0.0;
    for (final (index, child) in children.indexed) {
      final data = _dataOf(child);
      final share = all == 0 ? 0.0 : data.wish / all;
      // The first one gets everything if somebody only has to let go for it.
      final space = width * lerpDouble(share, index == 0 ? 1 : 0, spread)!;
      // Without any space, none of them could have the focus.
      child.layout(BoxConstraints.tight(Size(max(1, space), height)));
      data.offset = Offset(_isLeft ? edge : width - edge - space, 0);
      edge += space;
    }
    sortAfter(_swipe.openness < 1 ? Offset.zero & size : null);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_swipe.isReady) defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitForReader(getChildrenAsList(), visitor);
}
