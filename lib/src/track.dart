import 'dart:math' show max;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A track with thumbs on it.
///
/// A box has its border on top of what is in it, but a thumb is on top of the
/// border, too. So the thumbs aren't in the box of the track, unless that cuts
/// them off. But they still fade, turn and grow along with it.
class Track extends StatelessWidget {
  /// Creates a track.
  const Track({
    super.key,
    required this.look,
    required this.states,
    required this.places,
    this.layoutKey,
    this.fill,
    this.isFillFree = false,
    this.thumbWidth = 0,
    this.thumbs = const [],
  });

  /// What the track looks like, without what is around it.
  final Style look;

  /// The states of the track.
  final Set<WidgetState> states;

  /// See [TrackLayout.places]. Its padding has to be the one of the [look], see
  /// [paddingOf].
  final Glide places;

  /// Finds the [RenderTrack] with the [thumbs].
  final Key? layoutKey;

  /// What the track looks like up to the thumb, or between two of them.
  final Widget? fill;

  /// See [TrackLayout.isFillFree].
  final bool isFillFree;

  /// How wide a thumb is. The [fill] goes up to its middle.
  final double thumbWidth;

  /// What is on the track.
  final List<Widget> thumbs;

  /// What happens to a track with this [look] and to everything on it.
  static Style movesOf(Style look) => Style(
    opacity: look.opacity,
    offset: look.offset,
    offsetFraction: look.offsetFraction,
    scale: look.scale,
    turns: look.turns,
    transformAlignment: look.transformAlignment,
    motion: look.motion,
  );

  /// The same [look] without its [movesOf].
  static Style withoutMoves(Style look) => look.merge(
    const Style(
      opacity: 1,
      offset: Offset.zero,
      offsetFraction: Offset.zero,
      scale: 1,
      turns: 0,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if ((look.clipBehavior ?? Clip.none) != Clip.none) {
      return Part(
        look: look,
        states: states,
        child: TrackLayout(
          key: layoutKey,
          places: places,
          fill: fill,
          isFillFree: isFillFree,
          thumbs: thumbs,
        ),
      );
    }
    return MovingBox(
      style: movesOf(look),
      states: states,
      child: TrackLayout(
        key: layoutKey,
        places: places,
        box: Part(
          look: withoutMoves(look),
          states: states,
          child: fill == null
              ? null
              : TrackLayout(
                  places: places,
                  fill: fill,
                  isFillFree: isFillFree,
                  thumbs: [
                    for (final _ in places.goal) SizedBox(width: thumbWidth),
                  ],
                ),
        ),
        thumbs: thumbs,
      ),
    );
  }
}

/// Lays out what is in a track: a fill, and thumbs that are somewhere along it.
///
/// Both can be higher than the track. Then they stick out of it.
class TrackLayout extends MultiChildRenderObjectWidget {
  /// Creates the content of a track.
  TrackLayout({
    super.key,
    required this.places,
    Widget? box,
    Widget? fill,
    this.isFillFree = false,
    List<Widget> thumbs = const [],
  }) : assert(box == null || fill == null, 'The fill is in the box.'),
       hasBox = box != null,
       hasFill = fill != null,
       super(children: [?box, ?fill, ...thumbs]);

  /// Whether the first child is the box of the track, which says how large all
  /// of this is. Then the thumbs are inside of its padding.
  final bool hasBox;

  /// How far each thumb is, from 0 at the start to 1 at the end. Without a
  /// thumb, this is how long the fill is.
  final Glide places;

  /// Whether the first child is the fill.
  ///
  /// It starts at the start of the track, or at the first of several thumbs,
  /// and ends at the last one.
  final bool hasFill;

  /// Whether the fill knows its own height. Otherwise, it is as high as the
  /// track.
  final bool isFillFree;

  @override
  RenderTrack createRenderObject(BuildContext context) => RenderTrack(
    places: places,
    hasBox: hasBox,
    hasFill: hasFill,
    isFillFree: isFillFree,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderTrack renderObject) =>
      renderObject
        ..places = places
        ..hasBox = hasBox
        ..hasFill = hasFill
        ..isFillFree = isFillFree
        ..textDirection = Directionality.of(context)
        ..checkPlaces();
}

/// Where something in a track is.
class TrackParentData extends ContainerBoxParentData<RenderBox> {}

/// See [TrackLayout].
class RenderTrack extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, TrackParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, TrackParentData> {
  /// Creates the content of a track.
  RenderTrack({
    required this._places,
    required this._hasBox,
    required this._hasFill,
    required this._isFillFree,
    required this._textDirection,
  });

  /// See [TrackLayout.places].
  Glide get places => _places;
  Glide _places;
  set places(Glide value) {
    if (value == _places) return;
    if (attached) _places.removeListener(markNeedsLayout);
    _places = value;
    if (attached) _places.addListener(markNeedsLayout);
    markNeedsLayout();
  }

  /// See [TrackLayout.hasBox].
  bool get hasBox => _hasBox;
  bool _hasBox;
  set hasBox(bool value) {
    if (value == _hasBox) return;
    _hasBox = value;
    markNeedsLayout();
  }

  /// See [TrackLayout.hasFill].
  bool get hasFill => _hasFill;
  bool _hasFill;
  set hasFill(bool value) {
    if (value == _hasFill) return;
    _hasFill = value;
    markNeedsLayout();
  }

  /// See [TrackLayout.isFillFree].
  bool get isFillFree => _isFillFree;
  bool _isFillFree;
  set isFillFree(bool value) {
    if (value == _isFillFree) return;
    _isFillFree = value;
    markNeedsLayout();
  }

  /// The start is on the left or on the right.
  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  List<double> _shown = const [];
  EdgeInsets _padding = EdgeInsets.zero;

  /// Something else already has a padding around what is in a box.
  EdgeInsets get _paddingNow => hasBox ? places.padding : EdgeInsets.zero;

  /// Notices if the [places] have changed without telling it.
  void checkPlaces() {
    if (!listEquals(_shown, places.values) || _padding != _paddingNow) {
      markNeedsLayout();
    }
  }

  /// How many pixels a thumb moves from one end to the other.
  double get run => _run;
  double _run = 0;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! TrackParentData) {
      child.parentData = TrackParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _places.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _places.removeListener(markNeedsLayout);
    super.detach();
  }

  RenderBox? get _box => hasBox ? firstChild : null;

  RenderBox? get _firstThumb => (hasBox || hasFill) && firstChild != null
      ? childAfter(firstChild!)
      : firstChild;

  Size _thumb(double Function(RenderBox thumb, double limit) width) {
    final thumb = _firstThumb;
    if (thumb == null) return Size.zero;
    final size = width(thumb, double.infinity);
    return Size(size, thumb.getMaxIntrinsicHeight(size));
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _box?.getMinIntrinsicWidth(height) ??
      2 * _thumb((thumb, limit) => thumb.getMinIntrinsicWidth(limit)).width;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _box?.getMaxIntrinsicWidth(height) ??
      2 * _thumb((thumb, limit) => thumb.getMaxIntrinsicWidth(limit)).width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _box?.getMinIntrinsicHeight(width) ??
      _thumb((thumb, limit) => thumb.getMaxIntrinsicWidth(limit)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _box?.getMaxIntrinsicHeight(width) ?? computeMinIntrinsicHeight(width);

  /// It is as wide as it can be. Only the thumb says how high it is, if nobody
  /// else does.
  Size _sizeFor(BoxConstraints constraints, Size Function(RenderBox) sizeOf) {
    final thumb = _firstThumb;
    final own = constraints.isTight || thumb == null
        ? Size.zero
        : sizeOf(thumb);
    return constraints.constrain(
      Size(
        constraints.hasBoundedWidth ? constraints.maxWidth : 2 * own.width,
        own.height,
      ),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _box?.getDryLayout(constraints) ??
      _sizeFor(
        constraints,
        (thumb) => thumb.getDryLayout(const BoxConstraints()),
      );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  void performLayout() {
    for (RenderBox? thumb = _firstThumb; thumb != null;) {
      thumb.layout(const BoxConstraints(), parentUsesSize: true);
      thumb = childAfter(thumb);
    }
    if (_box case final box?) {
      box.layout(constraints, parentUsesSize: true);
      size = box.size;
    } else {
      size = _sizeFor(constraints, (thumb) => thumb.size);
    }
    _shown = places.values;
    _padding = _paddingNow;
    final width = max(0.0, size.width - _padding.horizontal);

    // Where the middle of each thumb is.
    final middles = <double>[];
    RenderBox? thumb = _firstThumb;
    for (final place in _shown) {
      final own = thumb?.size.width ?? 0;
      if (thumb == _firstThumb) _run = width - own;
      final start = place * (width - own);
      middles.add(start + own / 2);
      if (thumb == null) continue;
      _put(thumb, start);
      thumb = childAfter(thumb);
    }

    if (!hasFill) return;
    // Something that bounces doesn't leave the track.
    double inside(double x) => x.clamp(0.0, width);
    final begin = middles.length < 2 ? 0.0 : inside(middles.first),
        end = inside(middles.last);
    final fill = firstChild!;
    fill.layout(
      BoxConstraints(
        minWidth: max(0, end - begin),
        maxWidth: max(0, end - begin),
        minHeight: isFillFree ? 0 : size.height,
        maxHeight: isFillFree ? double.infinity : size.height,
      ),
      parentUsesSize: true,
    );
    _put(fill, begin);
  }

  /// Puts a [child] at this distance from the start, in the middle of the
  /// height.
  void _put(RenderBox child, double start) {
    final EdgeInsets(:left, :right, :top, :vertical) = _padding;
    (child.parentData! as TrackParentData).offset = Offset(
      textDirection == TextDirection.ltr
          ? left + start
          : size.width - right - start - child.size.width,
      top + (size.height - vertical - child.size.height) / 2,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<double>('places', places.values))
      ..add(EnumProperty<TextDirection>('textDirection', textDirection));
  }
}
