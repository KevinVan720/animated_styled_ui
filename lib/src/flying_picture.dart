import 'dart:math' show atan2, max, min, sqrt;
import 'dart:ui' show lerpDouble;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/pictures.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What a viewer has to know about a small picture that it opens out of.
class SmallPicture {
  /// Creates one that has to be in the list of [all] as long as it is on a page.
  SmallPicture();

  /// All small pictures that are on a page.
  static final all = <SmallPicture>{};

  /// The one that shows the picture with this [index]. If there are several, it
  /// is the one that belongs to the same [images], as for ui_core.
  static SmallPicture? of(List<RawViewerImage> images, int index) {
    SmallPicture? found;
    for (final small in all) {
      if (small.index >= small.images.length ||
          small.images[small.index] != images[index]) {
        continue;
      }
      if (listEquals(small.images, images)) return small;
      found ??= small;
    }
    return found;
  }

  /// All pictures of its viewer.
  late List<RawViewerImage> images;

  /// Which of them this is.
  late int index;

  /// What the box around it looks like.
  late Style look;

  /// The button, and the picture in it.
  final button = GlobalKey(), picture = GlobalKey();
}

/// A picture that covers all of its box.
///
/// ui_core has one, too. But that one wants to be endlessly large, and Flutter
/// can't measure that.
class CoveringPicture extends StatelessWidget {
  /// Creates a small picture of an [image].
  const CoveringPicture(this.image, {super.key});

  /// What it shows.
  final RawViewerImage image;

  @override
  Widget build(BuildContext context) => Pictures(
    image: image.thumbnail ?? image.imageProvider,
    // An app can have a new function each time, for the same picture.
    drawn: (image.title, image.semanticLabel, image.size),
    // Without one, the box stays empty. The viewer says what is wrong.
    instead: switch (image.builder) {
      final builder? => FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox.fromSize(
          size: image.size,
          child: Builder(builder: builder),
        ),
      ),
      null => null,
    },
  );
}

/// The pictures of a viewer. While one of them opens out of a small picture, or
/// goes back into it, it has the look of that: its shape, its frame, and how it
/// is turned.
///
/// ui_core moves and cuts the picture, but it only knows the corners of the
/// small one. If the pages are still turning, it also brings the picture to a
/// place beside the small one.
class FlyingPicture extends SingleChildRenderObjectWidget {
  /// Creates the surroundings of the pictures.
  const FlyingPicture({
    super.key,
    required this.images,
    required this.index,
    required this.startsLike,
    required this.padding,
    required super.child,
  });

  /// All pictures of the viewer.
  final List<RawViewerImage> images;

  /// The one that somebody sees.
  final int index;

  /// What the box around the small picture looked like when the viewer opened.
  /// After that, it doesn't have the focus any more, or a mouse over it.
  final Style? startsLike;

  /// The space around the pictures. They are in the middle of the rest.
  final EdgeInsets padding;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFlyingPicture(
    images: images,
    index: index,
    startsLike: startsLike,
    padding: padding,
    open: ModalRoute.of(context)!.animation!,
    direction: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFlyingPicture)
        ..images = images
        ..index = index
        ..startsLike = startsLike
        ..padding = padding
        ..open = ModalRoute.of(context)!.animation!
        ..direction = Directionality.of(context);
}

class _RenderFlyingPicture extends RenderProxyBox {
  _RenderFlyingPicture({
    required this.images,
    required this.index,
    required this.startsLike,
    required this.padding,
    required this._open,
    required this.direction,
  });

  // While a picture flies, all of it is painted in each frame. Otherwise, these
  // don't matter.
  List<RawViewerImage> images;
  int index;
  Style? startsLike;
  EdgeInsets padding;
  TextDirection direction;

  /// How open the viewer is.
  Animation<double> _open;
  set open(Animation<double> value) {
    if (value == _open) return;
    if (attached) {
      _open.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _open = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _open.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _open.removeListener(markNeedsPaint);
    super.detach();
  }

  /// What cuts the pictures in this [node]: the one that is on its way, and the
  /// one on the page beside it, if somebody can see that.
  static Iterable<RenderClipRRect> _cutsIn(RenderObject node) sync* {
    if (node is RenderClipRRect) {
      yield node;
      return;
    }
    // This is a picture, and it can have anything in it.
    if (node is RenderRepaintBoundary) return;
    final children = <RenderObject>[];
    node.visitChildren(children.add);
    for (final child in children) {
      yield* _cutsIn(child);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final flight = _open.isAnimating ? _flightNow() : null;
    if (flight == null) return super.paint(context, offset);
    // The small picture only goes away after the first frame.
    if (_open.value == 0 && _open.isForwardOrCompleted) return;
    final (:look, :opacity, :frame, :inside, :pose, :place, :picture, :others) =
        flight;
    final shape = look.clipBehavior == Clip.none
        ? const RoundedRectangleBorder()
        : look.shape ?? const RoundedRectangleBorder();

    void paintPicture(PaintingContext context, Offset offset) =>
        context.pushTransform(
          true,
          offset,
          place,
          (context, offset) => context.paintChild(picture, offset),
        );

    void paintFrame(PaintingContext context, Offset offset) {
      void mark(MarkPart part) => paintMark(
        context.canvas,
        frame.shift(offset),
        look,
        direction: direction,
        only: part,
      );

      mark(MarkPart.behind);
      final path = shape.getOuterPath(frame, textDirection: direction);
      context.pushClipPath(
        true,
        offset,
        path.getBounds(),
        path,
        (context, offset) => inside == frame
            ? paintPicture(context, offset)
            : context.pushClipRect(true, offset, inside, paintPicture),
      );
      mark(MarkPart.lines);
      if (look.outline case final ring? when ring.width > 0) {
        final around = (look.shape ?? shape).getOuterPath(
          frame,
          textDirection: direction,
        );
        _paintRing(context.canvas, around.shift(offset), ring);
      }
    }

    int alpha(double share) => (255 * share.clamp(0.0, 1.0)).round();
    // The pages were still turning. Now the other picture just fades.
    for (final other in others) {
      context.pushOpacity(
        offset,
        alpha(_open.value),
        (context, offset) => context.pushTransform(
          true,
          offset,
          other.getTransformTo(this),
          (context, offset) => context.paintChild(other.child!, offset),
        ),
      );
    }
    context.pushOpacity(
      offset,
      alpha(opacity),
      (context, offset) =>
          context.pushTransform(true, offset, pose, paintFrame),
    );
  }

  /// Draws the focus ring around the frame, just as a box has it.
  static void _paintRing(Canvas canvas, Path path, BorderSide ring) {
    const gap = 2.0;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2 * (gap + ring.width)
      ..color = ring.color;
    final nothing = Paint()..blendMode = BlendMode.clear;
    canvas
      ..saveLayer(path.getBounds().inflate(gap + ring.width + 1), Paint())
      ..drawPath(path, line)
      ..drawPath(path, nothing)
      ..drawPath(
        path,
        nothing
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2 * gap,
      )
      ..restore();
  }

  /// Where everything is now, and what the frame looks like. The [frame] and
  /// what is [inside] of it are around the middle of the frame, which the `pose`
  /// brings to its place.
  ({
    Style look,
    double opacity,
    Rect frame,
    Rect inside,
    Matrix4 pose,
    Matrix4 place,
    RenderBox picture,
    List<RenderClipRRect> others,
  })?
  _flightNow() {
    final small = SmallPicture.of(images, index);
    final cuts = _cutsIn(child!).toList();
    // Only the one that is on its way is cut.
    final cut = cuts.where((cut) => cut.clipper != null).firstOrNull;
    final others = cuts..remove(cut);
    final button = small?.button.currentContext?.findRenderObject();
    final inButton = small?.picture.currentContext?.findRenderObject();
    final picture = cut?.child;
    if (button is! RenderBox || inButton is! RenderBox || picture == null) {
      return null;
    }
    final t = _open.value.clamp(0.0, 1.0), left = 1 - t;

    // This is where ui_core has the picture, and what there is to see of it.
    final way = cut!.getTransformTo(this), whole = cut.size;
    final shown = MatrixUtils.transformRect(
      way,
      cut.clipper!.getClip(whole).outerRect,
    );

    // This is how the small one lies in its button. A style can turn it or make
    // it larger, and there can be some space around it.
    final (:zoom, turn: _) = _measure(button.getTransformTo(null));
    final lies = inButton.getTransformTo(button);
    final (zoom: scale, :turn) = _measure(lies);
    final start = _open.isForwardOrCompleted ? startsLike : null;
    final looks = start ?? small!.look;
    final frameSpace = (looks.padding ?? EdgeInsets.zero).resolve(direction);
    final middle =
        MatrixUtils.transformPoint(lies, inButton.size.center(Offset.zero)) -
        button.size.center(Offset.zero);
    final toPicture =
        Offset(
          frameSpace.left - frameSpace.right,
          frameSpace.top - frameSpace.bottom,
        ) *
        (scale / 2);
    final toFrame =
        middle -
        Offset.fromDirection(turn + toPicture.direction, toPicture.distance);

    double grown(double end, double start, double button) =>
        end * lerpDouble(button == 0 ? 1 : start * scale / button, 1, t)!;
    final frame = Rect.fromCenter(
      center: Offset.zero,
      width: grown(
        shown.width,
        inButton.size.width + frameSpace.horizontal,
        button.size.width,
      ),
      height: grown(
        shown.height,
        inButton.size.height + frameSpace.vertical,
        button.size.height,
      ),
    );
    final inside = (frameSpace * (scale * zoom * left)).deflateRect(frame);

    // Both fill their place, so the picture is larger if that has another form.
    double filling(Size place) =>
        max(place.width / whole.width, place.height / whole.height);
    final size =
        way.storage[0] *
        lerpDouble(
          filling(inButton.size) * scale / filling(button.size),
          1,
          t,
        )!;
    // This is how far the turning pages have it beside its place.
    final home = globalToLocal(
      button.localToGlobal(button.size.center(Offset.zero)),
    );
    final room = padding.deflateRect(Offset.zero & this.size);
    final aside = others.isEmpty
        ? 0.0
        : shown.center.dx - lerpDouble(home.dx, room.center.dx, t)!;
    final center =
        shown.center - Offset(aside * left, 0) + toFrame * (zoom * left);
    final look = _lookAt(looks, t);
    return (
      look: look.merge(const Style(opacity: 1)),
      opacity: look.opacity ?? 1,
      frame: frame,
      inside: inside,
      pose: Matrix4.translationValues(center.dx, center.dy, 0)
        ..rotateZ(turn * left),
      place: Matrix4.translationValues(
        inside.center.dx - whole.width * size / 2,
        inside.center.dy - whole.height * size / 2,
        0,
      )..scaleByDouble(size, size, 1, 1),
      picture: picture,
      others: others,
    );
  }

  /// A small picture with this [look] on its way to the large one. Its shadow
  /// fades first, so that nobody sees it through the frame, and so does its
  /// focus ring.
  static Style _lookAt(Style look, double t) {
    Style at(double t) =>
        Style.lerp(look, const Style(shape: RoundedRectangleBorder()), t);
    final first = at(min(1, 2 * t)), last = at(max(0, 2 * t - 1));
    return at(t).merge(
      Style(
        shadows: first.shadows ?? const [],
        outline: first.outline,
        color: last.color,
        gradient: last.gradient,
      ),
    );
  }

  static ({double zoom, double turn}) _measure(Matrix4 matrix) {
    final [x, y, ...] = matrix.storage;
    return (zoom: sqrt(x * x + y * y), turn: atan2(y, x));
  }
}
