import 'dart:math' show max;

import 'package:animated_styled_ui/src/fading.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What a button and the popup that it turns into know about each other.
///
/// The box of the popup starts right below the button, with the same size, shape
/// and color, and grows from there. In the meantime, the button above it fades
/// out: its frame gets as large as the box, and its icon or text stays where it
/// is. So nothing jumps, whatever the button looks like at the moment: somebody
/// still presses it, for example, or it is turned around, or only half of it is
/// on the screen. On the way back, all of this is the same.
///
/// The button is in the page, and the popup is in front of that. So as long as
/// both of them are there, the popup also draws the button. Everything else of
/// the button stays in the page, such as the focus.
///
/// It tells its listeners when the button looks different.
class Growth extends ChangeNotifier {
  /// The space of the button, the button, and what is in its frame. That is null
  /// for a button of an app.
  _RenderButtonSpace? _space;
  _RenderGrowingButton? _button;
  _RenderButtonContent? _buttonContent;

  /// The space of the popup, and what is in its box.
  _RenderGrowingPopup? _popup;
  _RenderGrown? _content;

  /// The look of the button. Null if an app has brought it along.
  Style? _look;

  bool _isGone = false;

  /// Where the popup would like to be: above or below the button, and which side
  /// of the button it keeps.
  RawPopoverPlacement placement = const RawPopoverPlacement();

  /// Whether the popup has opened only a moment ago. Then another tap at the
  /// same place still belongs to the first one.
  bool isNew = false;

  /// Which corner of the button stays where it is. For x, -1 is the left and 1
  /// the right side, and for y, -1 is the top and 1 the bottom.
  Alignment? _corner;

  /// In which direction everybody was reading when that was chosen.
  TextDirection? _direction;

  /// Whether the box of the button covers everything behind it.
  bool get _isSolid => switch (_look) {
    null => false,
    Style(:final opacity?) when opacity < 1 => false,
    Style(gradient: null, image: null, :final color) => color?.a == 1,
    _ => true,
  };

  /// The way of the box from the button to its own look, along with how [open] it
  /// is. If it can't be on its way ([slides]), it only fades.
  ///
  /// Whatever the button doesn't say has to be the same as without a style.
  /// Nobody knows what the button of an app looks like, so then there is nothing
  /// to say at all.
  List<Keyframes> waysTo(Animation<double> open, {required bool slides}) {
    Keyframes from(Style start, double Function(double open) share) =>
        Keyframes([
          start,
          const Style(),
        ], timeline: StyleTimeline.animation(_Share(open, share)));
    return [
      if (_look case final look? when slides) ...[
        from(
          Style(
            shape: look.shape ?? const RoundedRectangleBorder(),
            offset: look.offset ?? Offset.zero,
            offsetFraction: look.offsetFraction ?? Offset.zero,
            scale: look.scale ?? 1,
            turns: look.turns ?? 0,
            transformAlignment: look.transformAlignment ?? Alignment.center,
          ),
          _wayAt,
        ),
        // If the page shines through the button, the box has its own color from
        // the start. Otherwise, nobody could read what is on it.
        from(
          Style(
            color: _isSolid ? look.color : null,
            gradient: look.gradient,
            image: look.image,
            overlayColor: look.overlayColor ?? const Color(0x00000000),
            side: look.side ?? BorderSide.none,
            insetShadows: look.insetShadows ?? const [],
            backdropBlur: look.backdropBlur ?? 0,
            painter: look.painter ?? const StylePainter(),
          ),
          _shareOfColors,
        ),
        // The button above it still has its own ones.
        from(
          const Style(shadows: [], outline: BorderSide.none),
          _shareOfShadows,
        ),
      ],
      from(const Style(opacity: 0), slides ? _visibilityOfBox : _fade),
    ];
  }

  /// How open the popup is when its box is all there. Before that, it can't be
  /// seen below the button if that is solid.
  double get _coversAt => _isSolid ? 0.02 : 0.2;

  /// How visible the box is.
  double _visibilityOfBox(double open) {
    final box = _shareOf(open, 0, _coversAt), both = _visibilityOfBoth(open);
    if (!_isSolid) return box * both;
    // One of them is above the other one, so there is more of them together.
    final button = _visibilityOfButton;
    return button == 1 ? box : box * (1 - (1 - both) / (1 - button));
  }

  /// The same if it doesn't move.
  double _fade(double open) => _shareOf(open) * _visibilityOfBoth(open);

  /// How visible the button and the box are together.
  ///
  /// The button can be translucent. It can also go away along with the page or
  /// the dialog that it is in, or with its row in a list. Then the box can't turn
  /// into a button any more, so in the end there is as little of it.
  double _visibilityOfBoth(double open) =>
      _visibilityInPage + (1 - _visibilityInPage) * _shareOf(open, 0.1, 0.9);

  /// Where the button and the popup are in the layers of the app.
  final _inPage = FadeMark(), _inFront = FadeMark();

  /// How visible the button would be without the popup, as of the last frame.
  double _visibilityInPage = 1;

  /// Whether the popup draws the button.
  bool get _isLifted => (_popup?._open.value ?? 0) > 0;

  /// How visible the button is above the box. It stays until the box is there,
  /// so nobody ever sees the page through both of them.
  double get _visibilityOfButton =>
      _visibilityInPage *
      switch (_popup) {
        null => 1,
        _RenderGrowingPopup(:final _open, _slides: true) =>
          1 - _shareOf(_open.value, _coversAt, _coversAt + 0.3),
        _RenderGrowingPopup(:final _open) => 1 - _shareOf(_open.value),
      };

  /// Whether the frame of the button gets as large as the box of the popup. If
  /// it cuts off what is in it, such as a picture, all of it stays as it is.
  bool get _isFrameGrowing =>
      _look != null && _look!.clipBehavior == null && _buttonContent != null;

  /// If a motion goes too far on its way back, the button gets a little smaller.
  double get _scaleOfButton => switch (_popup) {
    _RenderGrowingPopup(:final _open, _slides: true) when _open.value < 0 =>
      1 - _limited(-_open.value),
    _ => 1,
  };

  void _setLook(Style? look) {
    if (look == _look) return;
    _look = look;
    if (!hasListeners) return;
    // The button changes while the app builds something. The popup is somewhere
    // else, so it can only follow in the next frame.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!_isGone) notifyListeners();
    });
  }

  /// Where the button is for the [popup].
  Rect? _buttonIn(_RenderGrowingPopup popup) {
    final button = _button;
    if (button == null || !button.attached) return null;
    final way = wayBetween(button, popup);
    return way == null
        ? null
        : MatrixUtils.transformRect(way, Offset.zero & button.known);
  }

  /// Where the button is in this [space] of it, which can be a little larger, so
  /// that a finger finds it.
  ///
  /// During a layout, nobody can ask for the way to something further away. In
  /// between, there can be a page that slides, and that needs its size.
  Rect _buttonAt(Rect space) {
    final around = _space, button = _button;
    if (around == null || button == null || !button.attached) return space;
    // The app can be scaled. If it is turned around, too, the space has to do.
    final Size(:width, :height) = around.known;
    final scale = space.width / width;
    if (!scale.isFinite || (space.height - height * scale).abs() > 0.5) {
      return space;
    }
    final Rect(:topLeft, :size) = MatrixUtils.transformRect(
      button.getTransformTo(around),
      Offset.zero & button.known,
    );
    return space.topLeft + topLeft * scale & size * scale;
  }

  /// Where the popup is when it is open.
  Offset placeOf(RawPopoverPositionContext context) {
    final RawPopoverPositionContext(:bounds, :surfaceSize, :textDirection) =
        context;
    final margin = _popup?._margin ?? EdgeInsets.zero;
    final button = _buttonAt(context.anchorRect);
    // It keeps away from the edges of the screen, but not from a button that is
    // closer to them.
    final screen = bounds.inflate(placement.margin);
    final room = margin.deflateRect(
      button.overlaps(screen)
          ? bounds.expandToInclude(button.intersect(screen))
          : bounds,
    );
    final box = margin.deflateSize(surfaceSize);
    // It keeps the corner that it started with, as long as it is open. In
    // another language, all of the page can turn around, and so does this.
    if (textDirection != _direction) _corner = null;
    _direction = textDirection;
    final corner = _corner ??= _cornerFor(box, button, room, textDirection);
    final place = corner.inscribe(box, button);
    return Offset(
          clampDouble(
            place.left,
            room.left,
            max(room.left, room.right - box.width),
          ),
          clampDouble(
            place.top,
            room.top,
            max(room.top, room.bottom - box.height),
          ),
        ) -
        margin.topLeft;
  }

  /// The corner that the app wants, unless a [box] of this size only fits on the
  /// other side.
  Alignment _cornerFor(
    Size box,
    Rect button,
    Rect room,
    TextDirection direction,
  ) {
    final start = direction == TextDirection.ltr ? -1.0 : 1.0;
    final align = switch (placement.align) {
      RawPopoverAlign.start => -1.0,
      RawPopoverAlign.center => 0.0,
      RawPopoverAlign.end => 1.0,
    };
    final (x, y) = switch (placement.side) {
      RawPopoverSide.below => (align * -start, -1.0),
      RawPopoverSide.above => (align * -start, 1.0),
      RawPopoverSide.start => (-start, align),
      RawPopoverSide.end => (start, align),
    };
    if (!placement.flip) return Alignment(x, y);
    double fitting(double side, {required bool before, required bool after}) =>
        side < 0 && !after && before || side > 0 && !before && after
        ? -side
        : side;
    return Alignment(
      fitting(
        x,
        before: button.right - box.width >= room.left,
        after: button.left + box.width <= room.right,
      ),
      fitting(
        y,
        before: button.bottom - box.height >= room.top,
        after: button.top + box.height <= room.bottom,
      ),
    );
  }

  @override
  void dispose() {
    _isGone = true;
    _inPage.dispose();
    _inFront.dispose();
    super.dispose();
  }
}

/// Something that depends on how open a popup is, which is the [parent].
class _Share extends Animation<double> with AnimationWithParentMixin<double> {
  const _Share(this.parent, this.at);

  @override
  final Animation<double> parent;
  final double Function(double open) at;

  @override
  double get value => at(parent.value);

  @override
  bool operator ==(Object other) =>
      other is _Share && other.parent == parent && other.at == at;

  @override
  int get hashCode => Object.hash(_Share, parent, at);
}

/// How far a popup is on its way from the button.
///
/// Many motions go a little too far and come back. For a large popup, that would
/// be a lot, so there is a limit. And nothing gets smaller than its button.
double _wayAt(double open) => switch (open) {
  <= 0 => 0,
  > 1 => 1 + _limited(open - 1),
  _ => open,
};

/// How far its colors are. At first, the button only gets larger, so nobody sees
/// where it ends and where the box begins.
double _shareOfColors(double open) => _shareOf(open, 0.15);

/// How much there is of its own shadow, and not that of the button.
double _shareOfShadows(double open) => _shareOf(open, 0, 0.35);

/// What is left of something that goes too far. This starts at the same speed,
/// and never gets to a tenth.
double _limited(double more) => more / (1 + 10 * more);

/// How much there is of something that comes or goes while a popup is on its way
/// from a place [from] to another one.
double _shareOf(double open, [double from = 0, double to = 1]) =>
    clampDouble((open - from) / (to - from), 0, 1);

int _alphaOf(double share) => (share * 255).round();

/// The space of a button that can turn into a popup.
class ButtonSpace extends SingleChildRenderObjectWidget {
  /// Creates the space around everything that belongs to the button.
  const ButtonSpace({super.key, required this.growth, required super.child});

  /// What the popup knows about it.
  final Growth growth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonSpace(growth);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderButtonSpace).growth = growth;
}

/// A button that can turn into a popup.
class GrowingButton extends SingleChildRenderObjectWidget {
  /// Creates the box of a button that has this [look], or a whole button that
  /// an app has brought along.
  const GrowingButton({
    super.key,
    required this.growth,
    required this.look,
    required super.child,
  });

  /// What the popup knows about it.
  final Growth growth;

  /// What its box looks like. This has to come from `lookInside`.
  final Style? look;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGrowingButton(growth.._setLook(look));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderGrowingButton).growth = growth.._setLook(look);
}

/// Something that the popup has to find.
abstract class _RenderPlace extends RenderProxyBox {
  _RenderPlace(this._growth);

  Growth _growth;
  set growth(Growth value) {
    if (value == _growth) return;
    if (attached) _leave();
    _growth = value;
    if (attached) _join();
    markNeedsPaint();
  }

  /// How large it is. Flutter only lets a parent ask for the size itself.
  Size known = Size.zero;

  void _join();
  void _leave();

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _join();
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    known = Size.copy(size);
  }
}

class _RenderButtonSpace extends _RenderPlace {
  _RenderButtonSpace(super._growth);

  @override
  void _join() => _growth._space = this;

  @override
  void _leave() {
    if (_growth._space == this) _growth._space = null;
  }
}

class _RenderGrowingButton extends _RenderPlace {
  _RenderGrowingButton(super._growth);

  @override
  void _join() => _growth._button = this;

  @override
  void _leave() {
    if (_growth._button == this) _growth._button = null;
  }

  /// Draws it again when a popup has come or gone.
  void _update() {
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _growth._popup != null;

  @override
  bool paintsChild(RenderBox child) =>
      _alphaOf(_growth._visibilityOfButton) > 0;

  /// Whether the popup has drawn it the last time, and otherwise its scale.
  (bool, double)? _shown;

  (bool, double) get _shows => (_growth._isLifted, _growth._scaleOfButton);

  /// Draws it again if that has changed. Otherwise, the page stays as it is
  /// while the popup moves.
  void _follow() {
    if (_shows != _shown) markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final (isLifted, scale) = _shown = _shows;
    if (_growth._popup != null) _growth._inPage.paint(context);
    if (isLifted) return;
    if (scale == 1) return super.paint(context, offset);
    // Nobody else has to know about this. It is only for a moment.
    final Offset(:dx, :dy) = size.center(Offset.zero);
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.translationValues(dx, dy, 0)
        ..scaleByDouble(scale, scale, 1, 1)
        ..translateByDouble(-dx, -dy, 0, 1),
      super.paint,
    );
  }

  /// Draws it in the [popup], where it is in the page. If its frame [grows], only
  /// what is in there stays in its place.
  void _paintIn(
    _RenderGrowingPopup popup,
    PaintingContext context,
    Offset offset, {
    Matrix4? grows,
  }) {
    final alpha = _alphaOf(_growth._visibilityOfButton);
    final way = alpha == 0 ? null : wayBetween(this, popup);
    if (way == null) return;
    final part = visiblePartOf(this, other: popup);
    // Nobody knows whether there is a layer in it, so all of these have one.
    void paintThere(PaintingContext context, Offset offset) =>
        context.pushTransform(
          true,
          offset,
          grows == null ? way : (grows.clone()..multiply(way)),
          (context, offset) => part == null
              ? super.paint(context, offset)
              : context.pushClipRect(true, offset, part, super.paint),
        );
    final content = grows == null ? null : _growth._buttonContent;
    content?._stayIn(popup, grows!);
    alpha == 255
        ? paintThere(context, offset)
        : context.pushOpacity(offset, alpha, paintThere);
    content?._back = null;
  }
}

/// What is in the frame of a button that can turn into a popup, such as an icon
/// or a text.
class ButtonContent extends SingleChildRenderObjectWidget {
  /// Creates the content of a [GrowingButton].
  const ButtonContent({super.key, required this.growth, required super.child});

  /// What the popup knows about it.
  final Growth growth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonContent(growth);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderButtonContent).growth = growth;
}

class _RenderButtonContent extends _RenderPlace {
  _RenderButtonContent(super._growth);

  @override
  void _join() => _growth._buttonContent = this;

  @override
  void _leave() {
    if (_growth._buttonContent == this) _growth._buttonContent = null;
  }

  /// The way back to its place from where the frame would take it.
  Matrix4? _back;

  void _stayIn(_RenderGrowingPopup popup, Matrix4 grows) {
    final way = wayBetween(this, popup), back = Matrix4.identity();
    if (way == null || back.copyInverse(grows) == 0) return;
    final start = Matrix4.identity();
    if (start.copyInverse(way) != 0) {
      _back = start..multiply(back..multiply(way));
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) => switch (_back) {
    null => super.paint(context, offset),
    final back => context.pushTransform(
      needsCompositing,
      offset,
      back,
      super.paint,
    ),
  };
}

/// The space of a popup that has grown out of a button.
///
/// It has the size of the open popup from the start. The box in it moves there
/// from the button, and what is in that has its final place already.
class GrowingPopup extends SingleChildRenderObjectWidget {
  /// Creates the space around the [child], which is the box of the popup.
  const GrowingPopup({
    super.key,
    required this.growth,
    required this.open,
    required this.slides,
    required this.margin,
    required super.child,
  });

  /// What the button knows about it.
  final Growth growth;

  /// How open it is.
  final Animation<double> open;

  /// Whether the box moves. Whoever wants less motion only sees it fade.
  final bool slides;

  /// The space around the open box.
  final EdgeInsets margin;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGrowingPopup(growth, open, slides: slides, margin: margin);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderGrowingPopup)
        ..open = open
        ..slides = slides
        ..margin = margin;
}

class _RenderGrowingPopup extends RenderProxyBox {
  _RenderGrowingPopup(
    this.growth,
    this._open, {
    required this._slides,
    required this._margin,
  });

  final Growth growth;

  Animation<double> _open;
  set open(Animation<double> value) {
    if (value == _open) return;
    if (attached) {
      _open.removeListener(_move);
      value.addListener(_move);
    }
    _open = value;
    _move();
  }

  bool _slides;
  set slides(bool value) {
    if (value == _slides) return;
    _slides = value;
    _move();
  }

  EdgeInsets _margin;
  set margin(EdgeInsets value) {
    if (value == _margin) return;
    _margin = value;
    markNeedsLayout();
  }

  void _move() {
    markNeedsLayout();
    growth
      .._visibilityInPage =
          growth._inPage.visibilityBeside(growth._inFront) ??
          growth._visibilityInPage
      .._content?.markNeedsPaint()
      .._button?._follow();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _open.addListener(_move);
    growth
      .._popup = this
      .._visibilityInPage = 1
      .._button?._update();
  }

  @override
  void detach() {
    _open.removeListener(_move);
    if (growth._popup == this) {
      growth
        .._popup = null
        .._corner = null
        .._button?._update();
    }
    super.detach();
  }

  /// How far the box is on its way.
  double get _way => _slides ? _wayAt(_open.value) : 1;

  RenderBox get _inside => growth._content!;

  @override
  double computeMinIntrinsicWidth(double height) =>
      _inside.getMinIntrinsicWidth(max(0, height - _margin.vertical)) +
      _margin.horizontal;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _inside.getMaxIntrinsicWidth(max(0, height - _margin.vertical)) +
      _margin.horizontal;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _inside.getMinIntrinsicHeight(max(0, width - _margin.horizontal)) +
      _margin.vertical;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _inside.getMaxIntrinsicHeight(max(0, width - _margin.horizontal)) +
      _margin.vertical;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    _margin.inflateSize(_inside.getDryLayout(constraints.deflate(_margin))),
  );

  /// The size of the button when this was drawn for the last time. Before that,
  /// nobody can say whether the button has another scale.
  Size? _closed;

  @override
  void performLayout() {
    final content = growth._content!, room = constraints.deflate(_margin);
    if (content.room != room) {
      content.room = room;
      invokeLayoutCallback<BoxConstraints>((_) => content.markNeedsLayout());
    }
    final closed = _closed ?? growth._button?.known;
    // The content says how large the open box is. It is in the box, so it can
    // only do that afterwards. Most of the time, it is as large as before.
    final before = content.known;
    _layOutBox(closed ?? before, before);
    if (content.known != before) {
      _layOutBox(closed ?? content.known, content.known);
    }
    size = constraints.constrain(_margin.inflateSize(content.known));
  }

  void _layOutBox(Size closed, Size open) {
    final Size(:width, :height) = Size.lerp(closed, open, _way)!;
    child!.layout(
      BoxConstraints(
        minWidth: width,
        maxWidth: width,
        minHeight: height,
        // If there was no choice at all, Flutter wouldn't say when something in
        // there gets another size.
        maxHeight: height + precisionErrorTolerance,
      ),
      parentUsesSize: true,
    );
  }

  /// Where the box is at the moment. Each of its sides is on a straight way from
  /// the button to its final place.
  Offset get _place {
    final way = _way, end = _margin.topLeft;
    final start = way == 1 ? null : growth._buttonIn(this)?.topLeft;
    return Offset.lerp(start ?? end, end, way)!;
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    final Offset(:dx, :dy) = _place;
    transform.translateByDouble(dx, dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _place,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    growth._inFront.paint(context);
    final place = _place, closed = growth._buttonIn(this);
    _closed = closed?.size;
    final button = growth._button;
    void paintBox(PaintingContext context, Offset offset) =>
        context.paintChild(child!, offset + place);
    if (!growth._isLifted || button == null || closed == null) {
      return paintBox(context, offset);
    }
    // From the button to the box, as large as that is at the moment.
    final Size(:width, :height) = child!.size;
    final grows = !_slides || closed.isEmpty
        ? null
        : (Matrix4.translationValues(place.dx, place.dy, 0)
            ..scaleByDouble(width / closed.width, height / closed.height, 1, 1)
            ..translateByDouble(-closed.left, -closed.top, 0, 1));
    final part = grows == null
        ? null
        : _partOf(button, place & child!.size, grows);
    part == null
        ? paintBox(context, offset)
        : context.pushClipRect(true, offset, part, paintBox);
    button._paintIn(
      this,
      context,
      offset,
      grows: growth._isFrameGrowing ? grows : null,
    );
  }

  /// Which part of the [box] there is to see, if something cuts off a part of
  /// the [button]. For example, half of it is scrolled away. Then the box also
  /// comes out of the other half, and only covers more from there.
  Rect? _partOf(_RenderGrowingButton button, Rect box, Matrix4 grows) {
    final whole = Offset.zero & button.known;
    final part = visiblePartOf(button, other: this)?.intersect(whole);
    final way = part == null || part == whole ? null : wayBetween(button, this);
    if (way == null) return null;
    final start = MatrixUtils.transformRect(
      grows.clone()..multiply(way),
      part!,
    );
    // At the other sides, there also is its shadow.
    final all = box.inflate(100), share = _shareOf(_open.value, 0, 0.6);
    double side(double start, double edge, double end) =>
        (start - edge).abs() < 0.5 ? end : start + (end - start) * share;
    return Rect.fromLTRB(
      side(start.left, box.left, all.left),
      side(start.top, box.top, all.top),
      side(start.right, box.right, all.right),
      side(start.bottom, box.bottom, all.bottom),
    );
  }
}

/// What is in the box of a popup that has grown out of a button.
///
/// While the box gets larger, its content already is where it will be in the
/// end, so the box uncovers it.
class Grown extends SingleChildRenderObjectWidget {
  /// Creates the content of a popup. The [child] says how large that is.
  const Grown({super.key, required this.growth, required super.child});

  /// What the button knows about it.
  final Growth growth;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGrown(growth);
}

class _RenderGrown extends RenderProxyBox {
  _RenderGrown(this.growth);

  final Growth growth;

  /// The space that there is for all of it, whatever the box around it says.
  BoxConstraints room = const BoxConstraints();

  /// How large it is in the end.
  Size known = Size.zero;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    growth._content = this;
  }

  @override
  void detach() {
    if (growth._content == this) growth._content = null;
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(room));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(room, baseline);

  @override
  void performLayout() {
    child!.layout(room, parentUsesSize: true);
    known = Size.copy(child!.size);
    size = constraints.constrain(known);
  }

  /// How far it is from here to the place where it will be in the end. This is
  /// right at the edge of the box, so it is only the way of that.
  Offset get _place => switch (growth._popup) {
    final popup? => popup._margin.topLeft - popup._place,
    null => Offset.zero,
  };

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    final Offset(:dx, :dy) = _place;
    transform.translateByDouble(dx, dy, 0, 1);
  }

  /// How visible it is. It only comes when the button has gone.
  double get _visibility => switch (growth._popup) {
    final popup? when popup._slides => _shareOf(popup._open.value, 0.3, 0.8),
    _ => 1,
  };

  /// Whether somebody who taps here only taps the button twice. That should not
  /// also choose something that has just come up there.
  bool _isSecondTap(Offset position) {
    final popup = growth._popup;
    if (!growth.isNew || popup == null) return false;
    final button = growth._buttonIn(popup)?.inflate(kTouchSlop);
    return button != null && button.contains(position + popup._place);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      // Nobody can choose what isn't there yet.
      _visibility == 1 &&
      !_isSecondTap(position) &&
      result.addWithPaintOffset(
        offset: _place,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );

  @override
  bool paintsChild(RenderBox child) => _alphaOf(_visibility) > 0;

  final _layer = LayerHandle<OpacityLayer>();

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final alpha = _alphaOf(_visibility), place = offset + _place;
    _layer.layer = alpha == 0 || alpha == 255
        ? null
        : context.pushOpacity(
            place,
            alpha,
            super.paint,
            oldLayer: _layer.layer,
          );
    if (alpha == 255) super.paint(context, place);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}
