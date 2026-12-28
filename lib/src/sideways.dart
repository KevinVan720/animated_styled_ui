import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something that needs a certain width, such as a table. Where there is less
/// space, somebody can scroll it to the side.
///
/// A [SingleChildScrollView] doesn't tell its child how wide it is itself. So
/// that couldn't fill it.
class Sideways extends StatelessWidget {
  /// Creates something that is never less wide than [least].
  const Sideways({
    super.key,
    required this.controller,
    required this.least,
    required this.child,
  });

  /// Knows how far it is scrolled.
  final ScrollController controller;

  /// How much space the [child] needs.
  final double least;

  /// What is as wide as there is space, and never less wide than [least].
  final Widget child;

  @override
  Widget build(BuildContext context) => Scrollable(
    controller: controller,
    axisDirection: textDirectionToAxisDirection(Directionality.of(context)),
    physics: const OnlyIfNeeded(),
    viewportBuilder: (context, position) => _Window(
      position: position,
      isMirrored: Directionality.of(context) == TextDirection.rtl,
      least: least,
      child: child,
    ),
  );
}

/// Lets something scroll only if there is more of it than somebody can see,
/// also if everything around it can always scroll. Otherwise, a finger on it
/// couldn't scroll the page.
class OnlyIfNeeded extends ScrollPhysics {
  /// Creates the physics of a part of a page.
  const OnlyIfNeeded({super.parent});

  @override
  OnlyIfNeeded applyTo(ScrollPhysics? ancestor) =>
      OnlyIfNeeded(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      position.maxScrollExtent > position.minScrollExtent;
}

/// Something in a [Sideways] that is always where somebody can see it, such as
/// a text below the cells of a row. It is only as wide as there is space.
///
/// It has to be in something that is as wide as the [Sideways], apart from the
/// space around that.
class StaysInView extends SingleChildRenderObjectWidget {
  /// Creates something that doesn't scroll to the side.
  const StaysInView({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderStaysInView();
}

class _RenderStaysInView extends RenderShiftedBox {
  _RenderStaysInView() : super(null);

  /// What it is scrolled in.
  _RenderWindow? _window;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    var around = parent;
    while (around != null && around is! _RenderWindow) {
      around = around.parent;
    }
    _window = around as _RenderWindow?;
    _window?._staying.add(this);
  }

  @override
  void detach() {
    _window?._staying.remove(this);
    _window = null;
    super.detach();
  }

  void _onScroll() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  BoxConstraints _inside(BoxConstraints limits) {
    final window = _window, space = limits.maxWidth;
    if (window == null || !space.isFinite) return limits.loosen();
    final around = window._inner - space;
    return BoxConstraints.tightFor(
      width: (window._seen - around).clamp(0.0, space),
    );
  }

  Size _around(BoxConstraints limits, Size size) => limits.constrain(
    Size(limits.hasBoundedWidth ? limits.maxWidth : size.width, size.height),
  );

  // It doesn't make the table wider.
  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) =>
      child!.getMinIntrinsicHeight(_widthFor(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child!.getMaxIntrinsicHeight(_widthFor(width));

  double _widthFor(double width) =>
      _inside(BoxConstraints(maxWidth: width)).constrainWidth(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _around(constraints, child!.getDryLayout(_inside(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(_inside(constraints), baseline);

  @override
  void performLayout() {
    child!.layout(_inside(constraints), parentUsesSize: true);
    size = _around(constraints, child!.size);
    _place();
  }

  /// The window can still correct how far it is scrolled after this has been
  /// laid out. So this only asks for it when somebody wants to see it.
  void _place() {
    final window = _window, free = size.width - child!.size.width;
    final scrolled = window != null && window._position.hasPixels
        ? window._position.pixels.clamp(0.0, max<double>(0, free))
        : 0.0;
    (child!.parentData! as BoxParentData).offset = Offset(
      window?._isMirrored ?? false ? free - scrolled : scrolled,
      0,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _place();
    super.paint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    _place();
    return super.hitTestChildren(result, position: position);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    _place();
    super.applyPaintTransform(child, transform);
  }
}

class _Window extends SingleChildRenderObjectWidget {
  const _Window({
    required this.position,
    required this.isMirrored,
    required this.least,
    required super.child,
  });

  final ViewportOffset position;
  final bool isMirrored;
  final double least;

  @override
  SingleChildRenderObjectElement createElement() => _WindowElement(this);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWindow(position, isMirrored, least);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderWindow)
      ..position = position
      ..isMirrored = isMirrored
      ..least = least;
  }
}

class _WindowElement extends SingleChildRenderObjectElement
    with NotifiableElementMixin, ViewportElementMixin {
  _WindowElement(super.widget);
}

class _RenderWindow extends RenderShiftedBox implements RenderAbstractViewport {
  _RenderWindow(this._position, this._isMirrored, this._least) : super(null);

  ViewportOffset _position;
  set position(ViewportOffset value) {
    if (value == _position) return;
    if (attached) _position.removeListener(_onScroll);
    _position = value;
    if (attached) _position.addListener(_onScroll);
    markNeedsLayout();
  }

  bool _isMirrored;
  set isMirrored(bool value) {
    if (value == _isMirrored) return;
    _isMirrored = value;
    markNeedsLayout();
  }

  double _least;
  set least(double value) {
    if (value == _least) return;
    _least = value;
    markNeedsLayout();
  }

  /// How much of the child nobody can see at once.
  double get _more => max(0, child!.size.width - size.width);

  Offset _offsetAt(double pixels) =>
      Offset(_isMirrored ? pixels - _more : -pixels, 0);

  BoxParentData get _data => child!.parentData! as BoxParentData;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position.addListener(_onScroll);
  }

  @override
  void detach() {
    _position.removeListener(_onScroll);
    super.detach();
  }

  void _onScroll() {
    _data.offset = _offsetAt(_position.pixels);
    markNeedsPaint();
    markNeedsSemanticsUpdate();
    for (final it in _staying) {
      it._onScroll();
    }
  }

  /// What doesn't scroll with the rest, how wide the window is, and how wide
  /// everything in it is.
  final _staying = <_RenderStaysInView>{};
  double _seen = 0, _inner = 0;

  @override
  bool get isRepaintBoundary => true;

  BoxConstraints _inside(BoxConstraints limits) {
    final width = max(
      _least,
      limits.hasBoundedWidth
          ? limits.maxWidth
          : child!.getMaxIntrinsicWidth(double.infinity),
    );
    return limits.copyWith(minWidth: width, maxWidth: width);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(max(width, _least));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(max(width, _least));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_inside(constraints)));

  // It can't lie on a line with others, because it could scroll.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  @override
  void performLayout() {
    final inside = _inside(constraints);
    final seen = constraints.constrainWidth(inside.maxWidth);
    if (seen != _seen || inside.maxWidth != _inner) {
      _seen = seen;
      _inner = inside.maxWidth;
      // For everything else, the space can still be the same.
      invokeLayoutCallback<BoxConstraints>((_) {
        for (final it in _staying) {
          it.markNeedsLayout();
        }
      });
    }
    child!.layout(inside, parentUsesSize: true);
    size = constraints.constrain(child!.size);
    if (_position.hasPixels) {
      final pixels = _position.pixels;
      _position.correctBy(pixels.clamp(0, _more) - pixels);
    }
    _position
      ..applyViewportDimension(size.width)
      ..applyContentDimensions(0, _more);
    _data.offset = _offsetAt(_position.pixels);
  }

  final _clip = LayerHandle<ClipRectLayer>();

  bool get _isCut =>
      _data.offset.dx < 0 || _data.offset.dx + child!.size.width > size.width;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_isCut) {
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

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _isCut ? Offset.zero & size : null;

  /// A screen reader can also go to what nobody can see yet.
  @override
  Rect describeSemanticsClip(RenderObject? child) =>
      _data.offset & this.child!.size;

  @override
  RevealedOffset getOffsetToReveal(
    RenderObject target,
    double alignment, {
    Rect? rect,
    Axis? axis,
  }) {
    final place = MatrixUtils.transformRect(
      target.getTransformTo(child),
      rect ?? target.paintBounds,
    );
    // Some of a whole row can always be seen. So it stays where it is.
    final space = size.width - place.width;
    final offset = space < 0
        ? _position.pixels
        : (_isMirrored ? child!.size.width - place.right : place.left) -
              space * alignment;
    return RevealedOffset(offset: offset, rect: place.shift(_offsetAt(offset)));
  }

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) => super.showOnScreen(
    rect: RenderViewportBase.showInViewport(
      descendant: descendant,
      viewport: this,
      offset: _position,
      rect: rect,
      duration: duration,
      curve: curve,
    ),
    duration: duration,
    curve: curve,
  );
}
