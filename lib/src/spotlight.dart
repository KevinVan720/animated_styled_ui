import 'dart:math' show max;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawPopoverAlign, RawPopoverPlacement, RawPopoverSide;

/// Makes a page darker around one thing on it, with a card beside that.
///
/// For the next [step], both move to another [target]. If a target moves by
/// itself, for example because a list scrolls, they stay with it.
class Spotlight extends StatefulWidget {
  /// Creates a spotlight in front of a page. It takes all of the space.
  const Spotlight({
    super.key,
    required this.step,
    required this.target,
    this.shape,
    required this.placement,
    required this.alignment,
    required this.margin,
    required this.color,
    required this.open,
    required this.motion,
    required this.child,
  });

  /// If this changes, everything moves to its new place.
  final Object step;

  /// What there is to see.
  final GlobalKey? target;

  /// The shape of the hole. Without this, it is that of the [target].
  final ShapeBorder? shape;

  /// On which side of the hole the card is, if there is enough space.
  final RawPopoverPlacement placement;

  /// Where the card is if there is no [target].
  final Alignment alignment;

  /// How much space there always is around the card.
  final EdgeInsets margin;

  /// The color around the hole.
  final Color color;

  /// How much of all this there is to see.
  final Animation<double> open;

  /// How everything moves.
  final StyleMotion? motion;

  /// The card.
  final Widget child;

  @override
  State<Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<Spotlight>
    with SingleTickerProviderStateMixin {
  /// How much is left of the way from the old place, from 1 to 0.
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  )..addListener(_onMove);

  /// The lists that scroll to the target, and where each of them will stop.
  final _ends = <ScrollPosition, double>{};

  @override
  void initState() {
    super.initState();
    _revealSoon();
  }

  @override
  void didUpdateWidget(Spotlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.step != oldWidget.step) _revealSoon();
  }

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  void _start() => _rest
    ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
    ..moveTo(
      const [0],
      EdgeInsets.zero,
      motionIn(context, widget.motion ?? const StyleMotion.spring()),
    );

  /// Only at the end, the card is as large as it will be.
  void _onMove() {
    if (!_rest.isMoving) _revealSoon();
  }

  void _revealSoon() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());

  /// Scrolls the lists around the target if it can't be seen, or if there is no
  /// space for the card beside it. Then most of that is below it.
  void _reveal() {
    if (!mounted) return;
    final target = widget.target?.currentContext;
    final all = context.findRenderObject()! as _RenderSpotlight;
    if (target == null || !all.hasHole) return;
    final object = target.findRenderObject()!, place = all.placeOf(object);
    final motion = slideIn(context, widget.motion);
    for (final (position, viewport) in _listsAround(target)) {
      final axis = position.axis, isVertical = axis == Axis.vertical;
      final view = all.placeOf(viewport).inflate(0.5);
      final isInView = _within(view, place, axis) == place;
      if (isInView && (all.hasSpace || !isVertical)) continue;
      final end = viewport
          .getOffsetToReveal(object, isVertical ? 0.2 : 0.5, axis: axis)
          .offset
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      final before = _ends[position] ?? position.pixels;
      if ((end - before).abs() < 0.5) continue;
      if (motion == StyleMotion.none) {
        position.jumpTo(end);
        continue;
      }
      _ends[position] = end;
      position
          .animateTo(end, duration: timeOf(motion), curve: curveOf(motion))
          .whenComplete(() {
            if (_ends[position] == end) _ends.remove(position);
          })
          .ignore();
    }
  }

  @override
  Widget build(BuildContext context) => _Spotlight(
    config: widget,
    usualShape: BaseLook.of(context).corners(),
    direction: Directionality.of(context),
    slides: canSlide(context),
    rest: _rest,
    onStart: _start,
    ends: _ends,
    child: widget.child,
  );
}

/// The lists around a [target], from the inside to the outside: how far each of
/// them has scrolled, and the box that shows a part of it.
Iterable<(ScrollPosition, RenderAbstractViewport)> _listsAround(
  BuildContext target,
) sync* {
  for (
    var list = Scrollable.maybeOf(target);
    list != null;
    list = Scrollable.maybeOf(list.context)
  ) {
    final all = list.context.findRenderObject();
    RenderAbstractViewport? viewport;
    var object = target.findRenderObject()?.parent;
    while (object != null && object != all) {
      if (object is RenderAbstractViewport) viewport = object;
      object = object.parent;
    }
    // Something in front of the page isn't really in a list.
    if (object != null && viewport != null) yield (list.position, viewport);
  }
}

/// What there is to see of something at this [place] in a list that shows it in
/// its [view] and scrolls along this [axis].
Rect _within(Rect view, Rect place, Axis axis) => switch (axis) {
  Axis.horizontal => Rect.fromLTRB(
    place.left.clamp(view.left, view.right),
    place.top,
    place.right.clamp(view.left, view.right),
    place.bottom,
  ),
  Axis.vertical => Rect.fromLTRB(
    place.left,
    place.top.clamp(view.top, view.bottom),
    place.right,
    place.bottom.clamp(view.top, view.bottom),
  ),
};

/// The widget in a [component] that has a shape. The component itself can be
/// larger, because a finger needs more space.
///
/// If there are several boxes in it, or none, this is all of it.
Element _boxOf(Element component) {
  Element? element = component;
  while (element != null) {
    if (_shapeOf(element.widget) != null) return element;
    Element? child;
    var count = 0;
    element.visitChildren((element) {
      child = element;
      count++;
    });
    element = count == 1 ? child : null;
  }
  return component;
}

ShapeBorder? _shapeOf(Widget widget) => switch (widget) {
  StyledContainer(:final style, :final states) => switch (style.resolve(
    states,
  )) {
    Style(:final shape?) => shape,
    Style(color: _?) ||
    Style(gradient: _?) ||
    Style(side: _?) => const RoundedRectangleBorder(),
    _ => null,
  },
  ColoredBox() => const RoundedRectangleBorder(),
  DecoratedBox(decoration: ShapeDecoration(:final shape)) ||
  PhysicalShape(clipper: ShapeBorderClipper(:final shape)) ||
  ClipPath(clipper: ShapeBorderClipper(:final shape)) => shape,
  DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle)) ||
  PhysicalModel(shape: BoxShape.circle) => const CircleBorder(),
  ClipOval(clipper: null) => const OvalBorder(),
  DecoratedBox(
    decoration: BoxDecoration(:final BorderRadiusGeometry? borderRadius),
  ) ||
  PhysicalModel(:final BorderRadiusGeometry? borderRadius) ||
  ClipRRect(
    :final BorderRadiusGeometry? borderRadius,
    clipper: null,
  ) => RoundedRectangleBorder(borderRadius: borderRadius ?? BorderRadius.zero),
  _ => null,
};

/// A hole that somebody can look through.
@immutable
class _Hole {
  const _Hole(this.place, this.shape);

  /// Where the target is.
  final Rect place;
  final ShapeBorder shape;

  @override
  bool operator ==(Object other) =>
      other is _Hole && other.place == place && other.shape == shape;

  @override
  int get hashCode => Object.hash(place, shape);
}

/// What there is to see.
class _View {
  const _View(
    this.hole,
    this.card, {
    this.holeOpacity = 1,
    this.cardOpacity = 1,
  });

  /// What there is to see on the way from one to the other.
  factory _View.between(_View a, _View b, double t, {required bool slides}) {
    if (!slides) {
      // It fades out at the old place, and in at the new one.
      final near = t < 0.5 ? a : b, part = (2 * t - 1).abs().clamp(0.0, 1.0);
      return _View(
        near.hole,
        near.card,
        holeOpacity: near.holeOpacity * part,
        cardOpacity: near.cardOpacity * part,
      );
    }
    double opacity(double a, double b) => (a + (b - a) * t).clamp(0.0, 1.0);
    // If there is only one hole, that opens or closes at its place.
    final from = a.hole ?? b.hole, to = b.hole ?? a.hole;
    return _View(
      from == null
          ? null
          : _Hole(
              Rect.lerp(from.place, to!.place, t)!,
              Style.lerp(
                Style(shape: from.shape),
                Style(shape: to.shape),
                t,
              ).shape!,
            ),
      Offset.lerp(a.card, b.card, t)!,
      holeOpacity: opacity(
        a.hole == null ? 0 : a.holeOpacity,
        b.hole == null ? 0 : b.holeOpacity,
      ),
      cardOpacity: opacity(a.cardOpacity, b.cardOpacity),
    );
  }

  final _Hole? hole;

  /// Where the card is.
  final Offset card;
  final double holeOpacity, cardOpacity;
}

class _Spotlight extends SingleChildRenderObjectWidget {
  const _Spotlight({
    required this.config,
    required this.usualShape,
    required this.direction,
    required this.slides,
    required this.rest,
    required this.onStart,
    required this.ends,
    required super.child,
  });

  final Spotlight config;

  /// The shape of the hole if the target has none.
  final ShapeBorder usualShape;
  final TextDirection direction;

  /// Whether everything can move. Otherwise it fades.
  final bool slides;
  final Glide rest;
  final VoidCallback onStart;

  /// The lists that scroll to the target, and where each of them will stop.
  final Map<ScrollPosition, double> ends;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSpotlight(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSpotlight).look = this;
}

class _RenderSpotlight extends RenderShiftedBox {
  _RenderSpotlight(this._look) : super(null);

  /// What to show. The animations in it always stay the same.
  _Spotlight _look;
  set look(_Spotlight look) {
    if (look.config.step != _look.config.step) _isNew = true;
    _look = look;
    markNeedsLayout();
  }

  /// How far the hole goes around its target.
  static const _space = 6.0;

  /// Whether there is another step than before.
  bool _isNew = false;

  /// The target, and the side of it where the card is.
  _Hole? _hole;
  AxisDirection? _side;

  /// Whether the target is there.
  bool get hasHole => _hole != null;

  /// Whether the card doesn't cover the target.
  bool hasSpace = true;

  /// What everybody has seen last, and what there was to see before the last
  /// change.
  _View? _seen, _before;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _look.rest.addListener(markNeedsPaint);
    _look.config.open.addListener(markNeedsPaint);
    _lookSoon();
  }

  @override
  void detach() {
    _look.rest.removeListener(markNeedsPaint);
    _look.config.open.removeListener(markNeedsPaint);
    super.detach();
  }

  /// The page can move by itself. So this looks at it after each frame that
  /// there is, without asking for more of them.
  void _lookSoon() {
    if (_isLooking) return;
    _isLooking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isLooking = false;
      if (!attached) return;
      if (_findHole() != _hole) markNeedsPaint();
      _lookSoon();
    });
  }

  bool _isLooking = false;

  /// Where something is in here, without its [margin].
  Rect placeOf(RenderObject object, [EdgeInsets margin = EdgeInsets.zero]) =>
      MatrixUtils.inverseTransformRect(
        getTransformTo(null),
        MatrixUtils.transformRect(
          object.getTransformTo(null),
          margin.deflateRect(switch (object) {
            RenderBox(:final size) => Offset.zero & size,
            _ => object.paintBounds,
          }),
        ),
      );

  /// What there is to see of the target. If a list is on its way to it, this is
  /// where it will be at the end. So nothing has to make a detour.
  _Hole? _findHole() {
    final target = _look.config.target?.currentContext;
    if (target == null) return null;
    final Element(:widget, :renderObject) = _boxOf(target as Element);
    if (renderObject == null ||
        !renderObject.attached ||
        renderObject is RenderBox && !renderObject.hasSize) {
      return null;
    }
    final margin = switch (widget) {
      StyledContainer(:final style, :final states) =>
        style.resolve(states).margin?.resolve(_look.direction),
      _ => null,
    };
    var place = placeOf(renderObject, margin ?? EdgeInsets.zero);
    // A list keeps some of its rows without showing them anywhere.
    if (!place.isFinite) return null;
    for (final (position, viewport) in _listsAround(target)) {
      final way = position.pixels - (_look.ends[position] ?? position.pixels);
      place = _within(
        placeOf(viewport),
        place.shift(switch (position.axisDirection) {
          AxisDirection.up => Offset(0, -way),
          AxisDirection.down => Offset(0, way),
          AxisDirection.left => Offset(-way, 0),
          AxisDirection.right => Offset(way, 0),
        }),
        position.axis,
      );
    }
    return _Hole(
      place,
      _look.config.shape ?? _shapeOf(widget) ?? _look.usualShape,
    );
  }

  /// Where the card is beside a [hole] with all of its space.
  (AxisDirection?, Offset) _placeBeside(Rect? hole) {
    final Spotlight(:placement, :alignment, :margin) = _look.config;
    final area = margin.deflateRect(Offset.zero & size), card = child!.size;
    if (hole == null) {
      hasSpace = true;
      return (null, alignment.inscribe(card, area).topLeft);
    }
    final isMirrored = _look.direction == TextDirection.rtl;
    final start = isMirrored ? AxisDirection.right : AxisDirection.left;
    final first = switch (placement.side) {
      RawPopoverSide.above => AxisDirection.up,
      RawPopoverSide.below => AxisDirection.down,
      RawPopoverSide.start => start,
      RawPopoverSide.end => flipAxisDirection(start),
    };
    bool isVertical(AxisDirection side) =>
        axisDirectionToAxis(side) == Axis.vertical;
    double restAt(AxisDirection side) =>
        switch (side) {
          AxisDirection.up => hole.top - area.top,
          AxisDirection.right => area.right - hole.right,
          AxisDirection.down => area.bottom - hole.bottom,
          AxisDirection.left => hole.left - area.left,
        } -
        placement.gap -
        (isVertical(side) ? card.height : card.width);
    final others = isVertical(first)
        ? [flipAxisDirection(start), start]
        : const [AxisDirection.down, AxisDirection.up];
    final sides = [
      first,
      if (placement.flip) ...[flipAxisDirection(first), ...others],
    ];
    final side = sides.firstWhere(
      (side) => restAt(side) >= 0,
      orElse: () => sides.reduce((a, b) => restAt(b) > restAt(a) ? b : a),
    );
    hasSpace = restAt(side) >= 0;

    double along(double start, double end, double length) =>
        switch (placement.align) {
          RawPopoverAlign.center => (start + end - length) / 2,
          RawPopoverAlign.start => start,
          RawPopoverAlign.end => end - length,
        };
    final across = along(hole.left, hole.right, card.width);
    final place = Offset(
      switch (side) {
        AxisDirection.left => hole.left - placement.gap - card.width,
        AxisDirection.right => hole.right + placement.gap,
        _ when isMirrored => hole.left + hole.right - card.width - across,
        _ => across,
      },
      switch (side) {
        AxisDirection.up => hole.top - placement.gap - card.height,
        AxisDirection.down => hole.bottom + placement.gap,
        _ => along(hole.top, hole.bottom, card.height),
      },
    );
    return (
      side,
      Offset(
        place.dx.clamp(area.left, max(area.left, area.right - card.width)),
        place.dy.clamp(area.top, max(area.top, area.bottom - card.height)),
      ),
    );
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() => child!.layout(
    constraints.loosen().deflate(_look.config.margin),
    parentUsesSize: true,
  );

  /// Only here, everything on the page is at its place, so this also finds the
  /// place of the card.
  @override
  void paint(PaintingContext context, Offset offset) {
    final hole = _findHole();
    final (side, card) = _placeBeside(hole?.place.inflate(_space));
    final hasMoved =
        _isNew || side != _side || (hole == null) != (_hole == null);
    if (hasMoved && _seen != null) {
      _before = _seen;
      _look.onStart();
    }
    _isNew = false;
    _hole = hole;
    _side = side;

    final now = _View(hole, card), rest = _look.rest.values.first;
    final view = _seen = switch (_before) {
      final before? when rest != 0 => _View.between(
        now,
        before,
        rest,
        slides: _look.slides,
      ),
      _ => now,
    };
    _paintAround(context.canvas, offset, view);
    final place = child!.parentData! as BoxParentData;
    if (view.card != place.offset) {
      place.offset = view.card;
      markNeedsSemanticsUpdate();
    }
    if (view.cardOpacity == 1) return super.paint(context, offset);
    context.pushOpacity(offset, (view.cardOpacity * 255).round(), super.paint);
  }

  void _paintAround(Canvas canvas, Offset offset, _View view) {
    final all = offset & size;
    Paint only(double opacity) => Paint()
      ..color = Color.from(
        alpha: opacity.clamp(0, 1),
        red: 0,
        green: 0,
        blue: 0,
      );
    canvas
      ..saveLayer(all, only(_look.config.open.value))
      ..drawRect(all, Paint()..color = _look.config.color);
    if (view.hole case _Hole(:final place, :final shape)) {
      final outline = shape.getOuterPath(
        place.shift(offset),
        textDirection: _look.direction,
      );
      canvas
        ..saveLayer(all, only(view.holeOpacity)..blendMode = BlendMode.dstOut)
        ..drawPath(outline, Paint())
        // The space around it follows any shape.
        ..drawPath(
          outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * _space
            ..strokeJoin = StrokeJoin.round,
        )
        ..restore();
    }
    canvas.restore();
  }
}
