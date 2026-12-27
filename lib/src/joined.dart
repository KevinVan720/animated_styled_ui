import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RenderTapTargetPadding;

/// Lays out some things that belong together so closely that they look like one:
/// beside each other, and as high as the highest one, or the same below each
/// other.
///
/// If there isn't enough space, the longest ones get shorter. If there is more,
/// all of them get longer. A [Joint] and a [JoinedChild] can do something else.
class Joined extends MultiChildRenderObjectWidget {
  /// Joins some [children].
  Joined({
    super.key,
    this.direction = Axis.horizontal,
    this.spacing = 0,
    this.cut,
    this.onTop,
    this.places,
    List<Widget> inFront = const [],
    required List<Widget> children,
  }) : assert(places == null || places.length == children.length),
       assert(inFront.isEmpty || inFront.length == children.length),
       _inFront = inFront.length,
       super(children: [...children, ...inFront]);

  /// Whether they are beside or below each other.
  final Axis direction;

  /// How much space is between two of them. A tap there is for what is closest
  /// to it. If this is negative, they share something, such as a border.
  final double spacing;

  /// If they are cut apart, this is how far behind the end of one of them the
  /// place of the next one starts. Then nothing of them can be seen in the place
  /// of another one, such as a shadow.
  final double? cut;

  /// Which of them is in front of the others. It can have something around it,
  /// such as the line that shows the focus.
  final int? onTop;

  /// Tells each of them where it is.
  final List<PieceOfAll>? places;

  /// How many of the last children are in front of the others, each at the same
  /// place as one of them. They are never cut.
  final int _inFront;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderJoined().._update(this, context);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderJoined)._update(this, context);
}

/// Says how one of the children of a [Joined] is different from the others.
class JoinedChild extends ParentDataWidget<_JoinedParentData> {
  /// Creates a child that is different.
  const JoinedChild({
    super.key,
    this.isLine = false,
    this.grows = true,
    this.isGoing = false,
    this.room = 1,
    required super.child,
  });

  /// Whether it is only between two others. Then it doesn't get longer, and a
  /// tap on it is for what is closest to it.
  final bool isLine;

  /// Whether it gets longer if there is more space.
  final bool grows;

  /// Whether it is on its way out.
  final bool isGoing;

  /// How much of the room that it needs there is for it at the moment.
  final double room;

  @override
  Type get debugTypicalAncestorWidgetClass => Joined;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _JoinedParentData;
    if (data.isLine == isLine &&
        data.grows == grows &&
        data.isGoing == isGoing &&
        data.room == room) {
      return;
    }
    data
      ..isLine = isLine
      ..grows = grows
      ..isGoing = isGoing
      ..room = room;
    renderObject.parent?.markNeedsLayout();
  }
}

/// Something in a [Joined] that comes and goes. The others make room for it.
class Joint extends StatefulWidget {
  /// Creates something that is there while it [isOpen].
  const Joint({
    super.key,
    this.isLine = false,
    this.isOpen = true,
    this.isNew = false,
    this.motion,
    this.onClosed,
    required this.child,
  });

  /// See [JoinedChild.isLine].
  final bool isLine;

  /// Whether it is here to stay. Otherwise, it is on its way out.
  final bool isOpen;

  /// Whether it has only come now.
  final bool isNew;

  /// How the others make room. Without this, it is the motion of what opens.
  final StyleMotion? motion;

  /// Called when it is gone.
  final VoidCallback? onClosed;

  /// What it is.
  final Widget child;

  @override
  State<Joint> createState() => _JointState();
}

class _JointState extends State<Joint> with SingleTickerProviderStateMixin {
  late final _room = Glide(
    vsync: this,
    places: [widget.isNew || !widget.isOpen ? 0 : 1],
    padding: EdgeInsets.zero,
  );

  /// Whether nothing of it can be seen any more.
  bool _hasFaded = false;

  StyleMotion get _motion => widget.motion ?? BaseLook.of(context).slowMotion;

  void _move() {
    if (widget.isOpen) _hasFaded = false;
    // Whoever wants less motion sees something fade in its place.
    final isOpen = widget.isOpen || !canSlide(context);
    _room.moveTo([isOpen ? 1 : 0], EdgeInsets.zero, slideIn(context, _motion));
  }

  void _tellIfClosed() {
    if (_hasFaded && !_room.isMoving) widget.onClosed?.call();
  }

  @override
  void initState() {
    super.initState();
    _room.addListener(_tellIfClosed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _move();
  }

  @override
  void didUpdateWidget(Joint oldWidget) {
    super.didUpdateWidget(oldWidget);
    _move();
  }

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _room,
    builder: (context, child) => JoinedChild(
      isLine: widget.isLine,
      isGoing: !widget.isOpen,
      room: _room.values.single,
      child: child!,
    ),
    child: MovingBox(
      style: Style(
        motion: motionIn(context, _motion),
        hidden: const Style(opacity: 0),
      ),
      startsHidden: widget.isNew || !widget.isOpen,
      hidden: !widget.isOpen,
      onEnd: () {
        _hasFaded = !widget.isOpen;
        _tellIfClosed();
      },
      child: widget.child,
    ),
  );
}

class _JoinedParentData extends ContainerBoxParentData<RenderBox> {
  bool isLine = false, grows = true, isGoing = false;
  double room = 1;

  /// What there is to see of it, without the space for a finger around it.
  Rect piece = Rect.zero;

  /// Whether all of it can be seen.
  bool get isWhole => room >= 1;
}

/// How one of the children is laid out: its own [limits], and the [length] of
/// its room.
typedef _Room = ({BoxConstraints limits, double length});

class _RenderJoined extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _JoinedParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _JoinedParentData> {
  bool _isRow = true;
  TextDirection _textDirection = TextDirection.ltr;
  double _spacing = 0, _pixel = 1;
  double? _cut;
  int _inFront = 0;
  List<PieceOfAll>? _places;
  int? _onTop;

  void _update(Joined widget, BuildContext context) {
    _isRow = widget.direction == Axis.horizontal;
    _spacing = widget.spacing;
    _cut = widget.cut;
    _textDirection = Directionality.of(context);
    _pixel = 1 / MediaQuery.devicePixelRatioOf(context);
    _inFront = widget._inFront;
    _places = widget.places;
    _onTop = widget.onTop;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _JoinedParentData) {
      child.parentData = _JoinedParentData();
    }
  }

  static _JoinedParentData _dataOf(RenderBox child) =>
      child.parentData! as _JoinedParentData;

  /// What is laid out, and what is in front of that.
  List<RenderBox> get _pieces =>
      getChildrenAsList().sublist(0, childCount - _inFront);
  List<RenderBox> get _covers =>
      getChildrenAsList().sublist(childCount - _inFront);

  double _along(Size size) => _isRow ? size.width : size.height;

  double _across(Size size) => _isRow ? size.height : size.width;

  /// Swaps both directions for a column.
  BoxConstraints _turned(BoxConstraints constraints) =>
      _isRow ? constraints : constraints.flipped;

  /// What can be seen of a [child] that a finger can also hit a little beside.
  static RenderBox _visible(RenderBox child) =>
      child is RenderTapTargetPadding ? child.child ?? child : child;

  /// All of the space between the [children].
  double _spacesIn(List<RenderBox> children) =>
      _spacing * max(0, children.length - 1);

  /// How long a [child] wants to be if the space [across] it is limited.
  double _lengthOf(RenderBox child, double across) => _isRow
      ? child.getMaxIntrinsicWidth(double.infinity)
      : child.getMaxIntrinsicHeight(across);

  /// How long the longest word of a [child] is.
  double _leastOf(RenderBox child, double across) => _isRow
      ? child.getMinIntrinsicWidth(double.infinity)
      : child.getMinIntrinsicHeight(across);

  /// How long all of them are in this [space], and how long each of them could
  /// be at most.
  ///
  /// The longest ones get shorter. But as long as there is enough space, none
  /// gets shorter than its [least] length.
  static ({double most, List<double> lengths}) _share(
    List<double> least,
    List<double> wanted,
    double space,
  ) {
    double sum(List<double> lengths) =>
        lengths.fold(0, (sum, length) => sum + length);
    if (sum(wanted) <= space + precisionErrorTolerance) {
      return (most: double.infinity, lengths: wanted);
    }
    if (sum(least) > space) {
      return _share([for (final _ in least) 0], least, space);
    }
    List<double> lengthsAt(double most) => [
      for (final (index, length) in wanted.indexed)
        clampDouble(most, min(least[index], length), length),
    ];
    final steps = [0.0, ...least, ...wanted]..sort();
    final step = steps.lastWhere((step) => sum(lengthsAt(step)) <= space);
    // What is left goes to all that can still get longer from there on.
    final growing = [
      for (final (index, length) in wanted.indexed)
        if (least[index] <= step && step < length) index,
    ];
    final most = step + (space - sum(lengthsAt(step))) / max(1, growing.length);
    return (most: most, lengths: lengthsAt(most));
  }

  /// The rooms of all [children], so that they look like one.
  ///
  /// This only depends on how much room there is for each of them now. So
  /// nothing jumps while some of them come or go.
  List<_Room> _roomsFor(List<RenderBox> children, BoxConstraints constraints) {
    final all = _turned(constraints), spaces = _spacesIn(children);
    final limits = all.copyWith(
      minWidth: max(0, all.minWidth - spaces),
      maxWidth: max(0, all.maxWidth - spaces),
    );
    // The width of a column comes first.
    final width = _isRow
        ? double.infinity
        : limits.constrainHeight(
            _mixed(children, (index) {
              return children[index].getMaxIntrinsicWidth(double.infinity);
            }),
          );
    final wanted = [for (final child in children) _lengthOf(child, width)];
    final least = [for (final child in children) _leastOf(child, width)];
    double openingOf(int index) => max(0, _dataOf(children[index]).room);
    final (:most, :lengths) = _share(
      [for (final (index, least) in least.indexed) least * openingOf(index)],
      [for (final (index, length) in wanted.indexed) length * openingOf(index)],
      limits.maxWidth,
    );

    // What is left goes to all that can get longer.
    final shares = [
      for (final (index, child) in children.indexed)
        switch (_dataOf(child)) {
          _JoinedParentData(isLine: false, grows: true) => openingOf(index),
          _ => 0.0,
        },
    ];
    final allShares = shares.fold(0.0, (sum, share) => sum + share);
    final used = lengths.fold(0.0, (sum, length) => sum + length);
    final spare = allShares == 0 ? 0.0 : max(0.0, limits.minWidth - used);
    double roomOf(int index) =>
        lengths[index] + (spare == 0 ? 0 : spare * shares[index] / allShares);

    // What comes or goes has the size that it has when all of it is there.
    ({double length, double most}) sizeOf(int index) {
      final data = _dataOf(children[index]), room = roomOf(index);
      if (data.isWhole) return (length: room, most: max(room, most));
      final there = [
        for (final (index, child) in children.indexed)
          if (data.isGoing || !_dataOf(child).isGoing) index,
      ];
      final all = _share(
        [for (final index in there) least[index]],
        [for (final index in there) wanted[index]],
        limits.maxWidth,
      );
      final length = max(room, all.lengths[there.indexOf(index)]);
      return (length: length, most: max(length, all.most));
    }

    final sizes = [
      for (var index = 0; index < children.length; index++) sizeOf(index),
    ];
    final across = _isRow
        ? limits.constrainHeight(
            _mixed(children, (index) {
              return _visible(children[index])
                  .getMaxIntrinsicHeight(sizes[index].most);
            }),
          )
        : width;
    return [
      for (final (index, child) in children.indexed)
        (
          limits: _turned(
            BoxConstraints(
              minWidth: sizes[index].length,
              // A text that is changing gets as much space as it can have when
              // it is there. Otherwise, it would have more lines on the way.
              maxWidth: min(
                sizes[index].most,
                max(sizes[index].length, limits.maxWidth),
              ),
              minHeight: across,
              maxHeight: _visible(child) == child
                  ? across
                  : max(across, limits.maxHeight),
            ),
          ),
          length: roomOf(index),
        ),
    ];
  }

  /// The size of a child in its [room], if it is laid out with [layOut].
  Size _fit(_Room room, Size Function(BoxConstraints limits) layOut) {
    final size = layOut(room.limits);
    final limits = _turned(room.limits), least = limits.minWidth;
    if (_along(size) <= least + precisionErrorTolerance) return size;
    // Something that is as large as it can be would be on top of the others.
    return layOut(_turned(limits.copyWith(maxWidth: least)));
  }

  /// How large the largest of the [children] is. While that comes or goes, it
  /// only counts as much as there is room for it, and others fill the rest.
  double _mixed(List<RenderBox> children, double Function(int index) sizeOf) {
    final sizes = [
      for (final (index, child) in children.indexed)
        if (_dataOf(child) case final data when !data.isLine)
          (size: sizeOf(index), room: data.room),
    ]..sort((a, b) => b.size.compareTo(a.size));
    var mixed = 0.0, rest = 1.0;
    for (final (:size, :room) in sizes) {
      final share = clampDouble(room, 0, rest);
      mixed += size * share;
      rest -= share;
      if (rest <= 0) break;
    }
    return mixed;
  }

  /// The size of everything together.
  Size _sizeOf(
    BoxConstraints constraints,
    List<_Room> rooms,
    List<Size> sizes,
  ) {
    var along = _spacing * max(0, rooms.length - 1), across = 0.0;
    for (final (index, room) in rooms.indexed) {
      along += room.length;
      across = max(across, _across(sizes[index]));
    }
    return constraints.constrain(
      _isRow ? Size(along, across) : Size(across, along),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final children = _pieces, rooms = _roomsFor(children, constraints);
    return _sizeOf(constraints, rooms, [
      for (final (index, child) in children.indexed)
        _fit(rooms[index], child.getDryLayout),
    ]);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final children = _pieces, rooms = _roomsFor(children, constraints);
    final size = getDryLayout(constraints);
    var before = 0.0;
    for (final (index, child) in children.indexed) {
      var limits = rooms[index].limits;
      final Size(:height) = _fit(rooms[index], (asked) {
        return child.getDryLayout(limits = asked);
      });
      if (child.getDryBaseline(limits, baseline) case final line?) {
        return line + (_isRow ? (size.height - height) / 2 : before);
      }
      before += rooms[index].length + _spacing;
    }
    return null;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    for (final child in _pieces) {
      if (child.getDistanceToActualBaseline(baseline) case final line?) {
        return line + _dataOf(child).offset.dy;
      }
    }
    return null;
  }

  @override
  void performLayout() {
    final children = _pieces, rooms = _roomsFor(children, constraints);
    size = _sizeOf(constraints, rooms, [
      for (final (index, child) in children.indexed)
        _fit(rooms[index], (limits) {
          child.layout(limits, parentUsesSize: true);
          return child.size;
        }),
    ]);

    final isMirrored = _isRow && _textDirection == TextDirection.rtl;
    var before = 0.0;
    for (final (index, child) in children.indexed) {
      final across = (_across(size) - _across(child.size)) / 2;
      final along = isMirrored
          ? size.width - before - child.size.width
          : before;
      _dataOf(child).offset = _isRow
          ? Offset(along, across)
          : Offset(across, along);
      before += rooms[index].length + _spacing;
    }

    final pieces = [
      for (final child in children)
        _dataOf(child).piece =
            ((child is RenderTapTargetPadding ? child.visibleRect : null) ??
                    Offset.zero & child.size)
                .shift(_dataOf(child).offset),
    ];
    for (final (index, child) in _covers.indexed) {
      child.layout(BoxConstraints.tight(pieces[index].size));
      _dataOf(child).offset = pieces[index].topLeft;
    }
    if (_places case final places? when pieces.isNotEmpty) {
      final all = pieces.reduce((a, b) => a.expandToInclude(b));
      for (final (index, place) in places.indexed) {
        place._all = all.shift(-pieces[index].topLeft);
      }
    }
  }

  double _sum(double Function(RenderBox child) of) {
    final children = _pieces;
    return children.fold(
      _spacesIn(children),
      (sum, child) => sum + of(child) * max(0, _dataOf(child).room),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    double least(RenderBox child) =>
        child.getMinIntrinsicWidth(double.infinity);
    final children = _pieces;
    return _isRow
        ? _sum(least)
        : _mixed(children, (index) => least(children[index]));
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final children = _pieces;
    return _isRow
        ? _sum((child) => _lengthOf(child, 0))
        : _mixed(children, (index) {
            return children[index].getMaxIntrinsicWidth(double.infinity);
          });
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    if (!_isRow) return _sum((child) => _lengthOf(child, width));
    final children = _pieces;
    final rooms = _roomsFor(children, BoxConstraints(maxWidth: width));
    return _mixed(children, (index) {
      return children[index].getMaxIntrinsicHeight(
        rooms[index].limits.maxWidth,
      );
    });
  }

  /// Everything that a [piece] could cover with what is around it.
  static final _everywhere = Rect.fromCircle(center: Offset.zero, radius: 1e4);

  /// The same place, but only from its [start] and to its [end], if they are
  /// not null. In a language from the right to the left, it starts at the right.
  Rect _between(Rect place, double? start, double? end) {
    final Rect(:left, :top, :right, :bottom) = place;
    if (!_isRow) return Rect.fromLTRB(left, start ?? top, right, end ?? bottom);
    if (_textDirection == TextDirection.ltr) {
      return Rect.fromLTRB(start ?? left, top, end ?? right, bottom);
    }
    return Rect.fromLTRB(
      end == null ? left : size.width - end,
      top,
      start == null ? right : size.width - start,
      bottom,
    );
  }

  /// Where a [place] ends.
  double _endOf(Rect place) => !_isRow
      ? place.bottom
      : _textDirection == TextDirection.ltr
      ? place.right
      : size.width - place.left;

  /// Paints one of the [pieces], or only what there is room for.
  void _paintPiece(
    PaintingContext context,
    Offset offset,
    List<RenderBox> pieces,
    int index,
  ) {
    final child = pieces[index];
    if (!paintsChild(child)) return;
    void paint(PaintingContext context, Offset offset) =>
        context.paintChild(child, _placeOf(child, offset));

    final _JoinedParentData(:isWhole, :room) = _dataOf(child);
    if (!isWhole) {
      final end = _endOf(_dataOf(child).offset & child.size);
      final start = end - _along(child.size);
      context.pushClipRect(
        needsCompositing,
        offset,
        _between(_everywhere, start, start + _along(child.size) * room),
        paint,
      );
      return;
    }
    final cut = _cut;
    if (cut == null || pieces.length < 2) return paint(context, offset);
    final places = [for (final child in pieces) _dataOf(child).piece];
    final others = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(_everywhere);
    for (final (other, place) in places.indexed) {
      if (other == index) continue;
      final start = other == 0 ? null : _endOf(places[other - 1]) + cut;
      final end = other == places.length - 1 ? null : _endOf(place) + cut;
      others.addRect(_between(place, start, end));
    }
    context.pushClipPath(
      needsCompositing,
      offset,
      _everywhere,
      others,
      paint,
      // With soft edges, there would be a gap between them.
      clipBehavior: Clip.hardEdge,
    );
  }

  /// Where a [child] is painted. A thin line that isn't on whole pixels would be
  /// blurred.
  Offset _placeOf(RenderBox child, Offset offset) {
    final _JoinedParentData(offset: inHere, :isLine) = _dataOf(child);
    final place = inHere + offset;
    if (!isLine) return place;
    double onPixel(double value) => (value / _pixel).roundToDouble() * _pixel;
    return _isRow
        ? Offset(onPixel(place.dx), place.dy)
        : Offset(place.dx, onPixel(place.dy));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final pieces = _pieces, onTop = _onTop;
    for (var index = 0; index < pieces.length; index++) {
      if (index != onTop) _paintPiece(context, offset, pieces, index);
    }
    if (onTop != null && onTop < pieces.length) {
      _paintPiece(context, offset, pieces, onTop);
    }
    for (final child in _covers) {
      context.paintChild(child, _placeOf(child, offset));
    }
  }

  @override
  bool paintsChild(RenderBox child) => _dataOf(child).room > 0;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    RenderBox? closest;
    double least = double.infinity;
    for (final child in _pieces) {
      final _JoinedParentData(:offset, :isLine, :isGoing) = _dataOf(child);
      final area = offset & child.size;
      if (area.isEmpty || isLine || isGoing) continue;
      final place = Offset(
        clampDouble(position.dx, area.left, area.right),
        clampDouble(position.dy, area.top, area.bottom),
      );
      final distance = (place - position).distanceSquared;
      if (distance < least) (closest, least) = (child, distance);
    }
    final child = closest;
    if (child == null) return false;
    final offset = _dataOf(child).offset;
    return result.addWithPaintOffset(
      offset: offset,
      // A tap on a line is for the button beside it, not for its margin.
      position: (offset & child.size).contains(position)
          ? position
          : (offset & child.size).center,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }
}

/// The part of a [shape] that one of several [Joined] pieces has if all of them
/// have that shape together. It only has the corners that are at the outside.
ShapeBorder pieceOf(
  ShapeBorder? shape, {
  required Axis direction,
  required TextDirection textDirection,
  required bool isFirst,
  required bool isLast,
}) {
  final (atStart, atEnd) = (isFirst ? 0.0 : 1.0, isLast ? 0.0 : 1.0);
  final cut = switch ((direction, textDirection)) {
    (Axis.vertical, _) => EdgeInsets.only(top: atStart, bottom: atEnd),
    (_, TextDirection.ltr) => EdgeInsets.only(left: atStart, right: atEnd),
    (_, TextDirection.rtl) => EdgeInsets.only(left: atEnd, right: atStart),
  };
  BorderRadius cornersOf(BorderRadiusGeometry radius) {
    final all = radius.resolve(textDirection);
    Radius corner(Radius radius, double a, double b) =>
        a + b == 0 ? radius : Radius.zero;
    return BorderRadius.only(
      topLeft: corner(all.topLeft, cut.top, cut.left),
      topRight: corner(all.topRight, cut.top, cut.right),
      bottomLeft: corner(all.bottomLeft, cut.bottom, cut.left),
      bottomRight: corner(all.bottomRight, cut.bottom, cut.right),
    );
  }

  return switch (shape) {
    null => const RoundedRectangleBorder(),
    final shape when cut == EdgeInsets.zero => shape,
    RoundedRectangleBorder(:final borderRadius) => RoundedRectangleBorder(
      borderRadius: cornersOf(borderRadius),
    ),
    RoundedSuperellipseBorder(:final borderRadius) => RoundedSuperellipseBorder(
      borderRadius: cornersOf(borderRadius),
    ),
    BeveledRectangleBorder(:final borderRadius) => BeveledRectangleBorder(
      borderRadius: cornersOf(borderRadius),
    ),
    ContinuousRectangleBorder(:final borderRadius) => ContinuousRectangleBorder(
      borderRadius: cornersOf(borderRadius),
    ),
    final shape => _Piece(shape, cut),
  };
}

/// A part of any other shape.
@immutable
class _Piece extends ShapeBorder {
  const _Piece(this.whole, this.cut);

  /// The shape of all pieces together.
  final ShapeBorder whole;

  /// At which sides the shape goes on: 1 for all of its corners, 0 for none.
  final EdgeInsets cut;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    // What is round there can be as large as the piece is high.
    final all = Rect.fromLTRB(
      rect.left - cut.left * rect.height,
      rect.top - cut.top * rect.width,
      rect.right + cut.right * rect.height,
      rect.bottom + cut.bottom * rect.width,
    );
    final path = whole.getOuterPath(all, textDirection: textDirection);
    return Path.combine(PathOperation.intersect, path, Path()..addRect(rect));
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  /// A style can have a border. The shape has none.
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => _Piece(whole.scale(t), cut);

  static ShapeBorder? _between(ShapeBorder? a, ShapeBorder? b, double t) =>
      a is _Piece && b is _Piece
      ? _Piece(
          a.whole.runtimeType == b.whole.runtimeType
              ? ShapeBorder.lerp(a.whole, b.whole, t)!
              : MorphShapeBorder.lerp(a.whole, b.whole, t),
          EdgeInsets.lerp(a.cut, b.cut, t)!,
        )
      : null;

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => _between(a, this, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => _between(this, b, t);

  @override
  bool operator ==(Object other) =>
      other is _Piece && other.whole == whole && other.cut == cut;

  @override
  int get hashCode => Object.hash(whole, cut);
}

/// Where one of several [Joined] pieces is. This is known when they are drawn.
class PieceOfAll {
  /// All of them together, as seen from this one.
  Rect _all = Rect.zero;

  /// Its part of a [gradient] that goes through all of them.
  Gradient? partOf(Gradient? gradient) =>
      gradient == null ? null : _PartOfGradient(gradient, this);
}

class _PartOfGradient extends Gradient {
  _PartOfGradient(this.whole, this.piece)
    : super(colors: whole.colors, stops: whole.stops);

  final Gradient whole;
  final PieceOfAll piece;

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) =>
      whole.createShader(
        piece._all.shift(rect.topLeft),
        textDirection: textDirection,
      );

  @override
  Gradient scale(double factor) => _PartOfGradient(whole.scale(factor), piece);

  @override
  Gradient withOpacity(double opacity) =>
      _PartOfGradient(whole.withOpacity(opacity), piece);

  Gradient? _between(Gradient? a, Gradient? b, double t) =>
      (a == null || a is _PartOfGradient) && (b == null || b is _PartOfGradient)
      ? piece.partOf(
          Gradient.lerp(
            (a as _PartOfGradient?)?.whole,
            (b as _PartOfGradient?)?.whole,
            t,
          ),
        )
      : null;

  @override
  Gradient? lerpFrom(Gradient? a, double t) => _between(a, this, t);

  @override
  Gradient? lerpTo(Gradient? b, double t) => _between(this, b, t);

  @override
  bool operator ==(Object other) =>
      other is _PartOfGradient && other.whole == whole && other.piece == piece;

  @override
  int get hashCode => Object.hash(whole, piece);
}
