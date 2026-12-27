import 'dart:math' show max;

import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Something that turns into something else, such as a number that goes up.
///
/// The old one fades out in the same place where the new one fades in, and
/// the place gets as large as the new one. So nothing around it jumps.
///
/// A number can also change in each frame, for example while somebody drags a
/// slider. Then the new one just takes the place of the last one, because
/// nobody could read all of them on top of each other.
class Changing extends StatefulWidget {
  /// Creates something that can turn into something else.
  const Changing({
    super.key,
    required this.value,
    this.order,
    this.alignment = Alignment.center,
    required this.motion,
    required this.child,
  });

  /// What there is to see. If this stays the same, a new [child] just takes the
  /// place of the old one.
  final Object? value;

  /// The number, if it is one. If this gets larger, the new one comes from
  /// below. If it gets smaller, it comes from above. Without this, or if it
  /// isn't [known], it only fades.
  final num? order;

  /// Where both are in the place, while it isn't as large as they are.
  final AlignmentGeometry alignment;

  /// How it changes.
  final StyleMotion? motion;

  /// What shows the [value].
  final Widget child;

  /// A [value] for something that somebody else has made, such as an icon: a
  /// new widget doesn't have to be something else.
  static Object? valueOf(Widget? widget) => switch (widget) {
    null => null,
    Text(:final data?) => data,
    Icon(:final icon) => icon,
    StyledGlyph(:final role) => role,
    _ => (widget.runtimeType, widget.key),
  };

  @override
  State<Changing> createState() => _ChangingState();
}

/// What is there, or still on its way out.
class _Shown {
  _Shown(this.value, this.number, this.child);

  Object? value;
  final int number;
  Widget child;

  /// Where it comes from or goes to: 1 is below, and -1 above.
  double side = 0;
}

class _ChangingState extends State<Changing>
    with SingleTickerProviderStateMixin {
  /// The one that is there is the last one.
  late final _all = [_Shown(widget.value, 0, widget.child)];
  int _changes = 0;

  /// Before this, it is too soon for another number to fade in.
  static const _soon = Duration(milliseconds: 200);
  Duration? _changedAt;

  /// How much is left of the old size, from 1 to 0.
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  @override
  void didUpdateWidget(Changing oldWidget) {
    super.didUpdateWidget(oldWidget);
    final Changing(:value, :order, :child) = widget;
    if (value == _all.last.value) {
      _all.last.child = child;
      return;
    }
    final time = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final isSoon = switch (_changedAt) {
      final last? => time - last < _soon,
      null => false,
    };
    _changedAt = time;
    final step = switch ((known(oldWidget.order), known(order))) {
      (final before?, final now?) => now - before,
      _ => null,
    };
    // It may not be gone yet.
    final before = _all.where((shown) => shown.value == value).firstOrNull;
    if (isSoon && before == null && step != null) {
      _all.last
        ..value = value
        ..child = child;
      return;
    }
    final side = step?.sign.toDouble() ?? 0;
    _all.last.side = -side;
    _all
      ..remove(before)
      ..add(before ?? _Shown(value, _changes + 1, child))
      ..last.child = child
      ..last.side = side;
    // While nobody sees them, they don't go away by themselves.
    if (_all.length > 4) _all.removeAt(0);
    _changes++;
    _rest
      ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
      ..moveTo(const [0], EdgeInsets.zero, slideIn(context, widget.motion));
  }

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = motionIn(context, widget.motion ?? const .spring());
    return _Place(
      changes: _changes,
      rest: _rest,
      alignment: widget.alignment.resolve(Directionality.maybeOf(context)),
      children: [
        for (final shown in _all)
          LazyContainer(
            key: PartKey(shown.number),
            style: Style(
              motion: motion,
              hidden: closedLookIn(
                context,
                Style(opacity: 0, offset: Offset(0, shown.side * 8)),
              ),
            ),
            startsHidden: shown.number > 0,
            hidden: shown != _all.last,
            onEnd: shown == _all.last
                ? null
                : () => setState(() => _all.remove(shown)),
            child: shown.child,
          ),
      ],
    );
  }
}

/// Puts everything on top of each other. It is as large as the last one, or
/// still on the way there.
class _Place extends MultiChildRenderObjectWidget {
  const _Place({
    required this.changes,
    required this.rest,
    required this.alignment,
    required super.children,
  });

  /// How often there has been a new one.
  final int changes;

  /// How much is left of the size from before that.
  final Glide rest;

  final Alignment alignment;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPlace(changes, rest, alignment);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderPlace)
      ..changes = changes
      ..alignment = alignment;
  }
}

class _PlaceParentData extends ContainerBoxParentData<RenderBox> {
  /// How much space it had when it was the last one. So nothing in it moves
  /// while it goes away.
  BoxConstraints? space;
}

class _RenderPlace extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PlaceParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PlaceParentData> {
  _RenderPlace(this._changes, this._rest, this._alignment);

  final Glide _rest;

  Alignment _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  int _changes;
  set changes(int value) {
    if (value == _changes) return;
    _changes = value;
    _before = _shown;
    markNeedsLayout();
  }

  /// The size that everybody has seen last, and the one to start from.
  Size? _shown, _before;

  /// The space that there was in the last layout.
  BoxConstraints? _spaceBefore;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _PlaceParentData) {
      child.parentData = _PlaceParentData();
    }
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

  /// How large it is now, on its way to this [size].
  ///
  /// Whatever is around it can also ask how large it would be in another space.
  /// So it isn't enough to know how much larger it was before.
  Size _onTheWayTo(Size size) =>
      Size.lerp(size, _before ?? size, max(0, _rest.values.first))!;

  Size _on(BoxConstraints constraints, Size size) =>
      constraints.constrain(_onTheWayTo(size));

  double _width(double width) => _onTheWayTo(Size(width, 0)).width;
  double _height(double height) => _onTheWayTo(Size(0, height)).height;

  /// How wide this wants to be now, if something around it has asked, and how
  /// wide it will want to be at the end.
  ({double now, double end})? _wanted;

  @override
  void markNeedsLayout() {
    _wanted = null;
    super.markNeedsLayout();
  }

  /// The width for the last one, if there is this [width] for all of it.
  ///
  /// Something around it can be exactly as wide as this wants to be, such as an
  /// [IntrinsicWidth]. That gets wider, too, so a text has as many lines as it
  /// will have at the end.
  double _widthIn(double width) => switch (_wanted) {
    (:final now, :final end) when now < end && (width - now).abs() <= 1 => end,
    _ => width,
  };

  BoxConstraints _spaceIn(BoxConstraints constraints) {
    final width = _widthIn(constraints.maxWidth);
    return width == constraints.maxWidth
        ? constraints
        : constraints.copyWith(maxWidth: width);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _width(lastChild!.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) {
    final end = lastChild!.getMaxIntrinsicWidth(height), now = _width(end);
    _wanted = (now: now, end: end);
    return now;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(lastChild!.getMinIntrinsicHeight(_widthIn(width)));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(lastChild!.getMaxIntrinsicHeight(_widthIn(width)));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _on(constraints, lastChild!.getDryLayout(_spaceIn(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final child = lastChild!, space = _spaceIn(constraints);
    final size = child.getDryLayout(space);
    final line = child.getDryBaseline(space, baseline);
    if (line == null) return null;
    final more = _on(constraints, size) - size as Offset;
    return line + _alignment.alongOffset(more).dy;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = lastChild!.getDistanceToActualBaseline(baseline);
    if (line == null) return null;
    return line + (lastChild!.parentData! as _PlaceParentData).offset.dy;
  }

  @override
  void performLayout() {
    final children = getChildrenAsList();
    _PlaceParentData dataOf(RenderBox child) =>
        child.parentData! as _PlaceParentData;
    final space = dataOf(children.last).space = _spaceIn(constraints);
    for (final child in children) {
      // One that has just got a container is a new child, so it doesn't know.
      child.layout(
        dataOf(child).space ??= _spaceBefore ?? space,
        parentUsesSize: true,
      );
    }
    _spaceBefore = space;
    _shown = size = _on(constraints, children.last.size);
    for (final child in children) {
      dataOf(child).offset = _alignment.alongOffset(
        size - child.size as Offset,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  /// While it changes, one of them can be larger than the place. That doesn't
  /// cover what is around it.
  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_rest.isMoving) {
      _clip.layer = null;
      return defaultPaint(context, offset);
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      // Some letters are a little wider than the place that they take.
      (Offset.zero & size).inflate(2),
      defaultPaint,
      oldLayer: _clip.layer,
    );
  }

  /// For a screen reader, it would cover what is around it, too, and come
  /// before or after that in the wrong order.
  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _rest.isMoving ? Offset.zero & size : null;

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
