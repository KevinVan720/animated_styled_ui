import 'dart:math' show max, min, pi;
import 'dart:ui' show SemanticsAction, SemanticsActionEvent, lerpDouble;

import 'package:animated_styled_ui/src/fading.dart';
import 'package:animated_styled_ui/src/leaders.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Something that can turn into what it opens: a button, a card, or a row of a
/// list.
class Opener {
  /// The space of the button, the button, and what is in its frame. That is null
  /// for a button of an app.
  _RenderButtonSpace? _space;
  _RenderButtonFrame? _button;
  _RenderButtonContent? _content;

  /// Everything of the button that somebody can press.
  _RenderButtonReach? _reach;

  /// The look of the button. Null if an app has brought it along.
  Style? _look;
  set look(Style? value) {
    final before = _look;
    _look = value;
    if (_growth case final growth? when value != before) growth._onLook();
  }

  /// What has grown out of it. Only the last thing that it has opened can also
  /// go back into it.
  Growth? _growth;

  /// Where it is in the layers of the app, and where what is in its frame is, as
  /// long as something that is open can go back to it.
  final _mark = FadeMark(), _markInFrame = FadeMark();
  int _open = 0;

  void _onOpen() {
    if (_open++ == 0) _update();
  }

  void _onClosed() {
    if (--_open > 0) return;
    _mark.dispose();
    _markInFrame.dispose();
    _update();
  }

  /// What has opened the menu or the dialog that this was in when somebody has
  /// pressed it, then what has opened the one around that, and so on.
  List<Opener> _before = const [];

  /// Draws the button again when a popup has come or gone.
  void _update() {
    _button?._update();
    _content?._update();
    _reach?._update();
  }

  /// The one that somebody has pressed last, as long as they haven't done
  /// anything else since then, and how long ago that was.
  static Opener? _pressed;
  static final _since = Stopwatch();

  /// Does the same as [onPressed], see [press].
  VoidCallback? around(VoidCallback? onPressed) =>
      onPressed == null ? null : () => press(onPressed);

  /// Calls [onPressed], and what that opens can grow out of this. It can also
  /// take a moment to open.
  void press(VoidCallback onPressed) {
    forget();
    _pressed = this;
    _before = _whatHasOpened(_button);
    _since
      ..reset()
      ..start();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    HardwareKeyboard.instance.addHandler(_onKey);
    SemanticsBinding.instance.addSemanticsActionListener(_onAction);
    onPressed();
  }

  static List<Opener> _whatHasOpened(RenderObject? node) {
    final found = <Opener>{};
    while (node != null) {
      if (node case _InPopup(:final openedBy)) {
        if (!found.add(openedBy)) break;
        node = openedBy._button;
        if (node == null) found.addAll(openedBy._before);
      } else {
        node = node.parent;
      }
    }
    return [...found];
  }

  static void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) forget();
  }

  static bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent) forget();
    return false;
  }

  /// What a screen reader does while it only goes to something else, and when
  /// what it has read out is gone.
  static const _reading = {
    SemanticsAction.didGainAccessibilityFocus,
    SemanticsAction.didLoseAccessibilityFocus,
    SemanticsAction.showOnScreen,
    SemanticsAction.focus,
  };

  static void _onAction(SemanticsActionEvent event) {
    if (!_reading.contains(event.type)) forget();
  }

  /// Has to be called when somebody does something else.
  static void forget() {
    if (_pressed == null) return;
    _pressed = null;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    HardwareKeyboard.instance.removeHandler(_onKey);
    SemanticsBinding.instance.removeSemanticsActionListener(_onAction);
  }

  /// What somebody has just pressed. Null if there is nothing like that. Nobody
  /// else gets it after this.
  static Opener? take() {
    final opener = _pressed;
    forget();
    return _since.elapsed < const Duration(seconds: 10) ? opener : null;
  }

  /// Lets something in this [navigator] grow out of it. Null if that can't be.
  ///
  /// The navigator can be a part of the app, for example beside a list of all
  /// pages. Nothing can come out of a row of that, because a navigator cuts off
  /// everything outside of it.
  Growth? growIn(NavigatorState navigator) {
    final around = navigator.context.findRenderObject();
    final openers = [this, ..._before];
    for (final (index, opener) in openers.indexed) {
      for (
        RenderObject? node = opener._button;
        node != null;
        node = node.parent
      ) {
        if (node != around) continue;
        return Growth(
          opener,
          before: openers.sublist(index + 1),
          isBeside: false,
        );
      }
    }
    return null;
  }
}

/// What an [Opener] and the popup that it turns into know about each other.
///
/// The box of the popup starts right below the button, with the same size, shape
/// and color, and grows from there. The frame of the button is above it for a
/// moment, and what is in there takes a little longer to fade out. So nothing
/// jumps, whatever the button looks like at the moment: somebody still presses
/// it, for example, or it is turned around, or only half of it is on the screen.
/// On the way back, all of this is the same.
///
/// The button is in the page, and the popup is in front of that. So as long as
/// both of them are there, the popup also draws the button. Everything else of
/// the button stays in the page, such as the focus.
///
/// It tells its listeners when the button looks different.
class Growth extends ChangeNotifier {
  /// Lets something grow out of the [_opener], which something in [before] has
  /// opened.
  Growth(this._opener, {List<Opener> before = const [], this.isBeside = true})
    : _all = [_opener, ...before];

  Opener _opener;

  /// Everything that it can go back to when it closes, in this order. An item of
  /// a menu is only there as long as that is open, for example, but not the
  /// button of the menu.
  final List<Opener> _all;

  /// Whether the popup opens right at the button, as a menu does. Then what is
  /// in both of them stays where it is. Otherwise, it goes along with the box,
  /// at the corner where a text begins.
  final bool isBeside;

  bool get _hasButton => _opener._growth == this;

  /// Gets the button. Whatever has had it before goes on without one.
  void _join() {
    final before = _opener._growth;
    if (before == this) return;
    _opener._growth = this;
    before?._popup?.markNeedsPaint();
    _opener._update();
  }

  void _leave() {
    if (!_hasButton) return;
    _opener._growth = null;
    _opener._update();
  }

  _RenderButtonSpace? get _space => _hasButton ? _opener._space : null;
  _RenderButtonContent? get _buttonContent =>
      _hasButton ? _opener._content : null;
  _RenderButtonFrame? get _button => _hasButton ? _opener._button : null;
  Style? get _look => _opener._look;

  /// The space of the popup, and what is in its box.
  _RenderGrowingPopup? _popup;
  _RenderGrown? _content;

  /// Where the button was last, seen from the place of the open popup.
  Rect? _lastPlace;

  /// How open the popup was when nobody could see its button any more, on the
  /// way back to it. It still goes to where that was, but fades until then.
  double? _lostAt;

  /// Whether there was no button any more when it began to close. Then it closes
  /// as if there had never been one.
  bool get _isLost => _lostAt == 1;

  /// Whether it has just turned out that nobody can see the button. The box was
  /// there in the last frame, but nobody could see that yet. So it doesn't have
  /// to come from there.
  bool get startsAnew => _startsAnew;
  bool _startsAnew = false;

  /// Whether it has been open since it has closed the last time.
  bool _wasOpen = false;

  /// Whether its button is in the page while this is open, because this has come
  /// out of something else.
  bool _isInPage = false;

  /// Whether the button and the popup have nothing to do with each other. If
  /// nothing can move, only something beside its button still turns into that.
  bool get isApart => _isLost || !isBeside && !(_popup?._slides ?? true);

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

  /// Whether nothing shines through the color of the button.
  bool get _isSolid => switch (_look) {
    null => false,
    Style(gradient: null, image: null, :final color) => color?.a == 1,
    _ => true,
  };

  /// The way of the box from the button to its own look, along with how [open] it
  /// is. If it can't be on its way ([slides]), it only fades. In the end, it has
  /// this [color].
  ///
  /// Whatever the button doesn't say has to be the same as without a style.
  /// Nobody knows what the button of an app looks like, so then there is nothing
  /// to say at all.
  ///
  /// If it can't go back to the button, it gets to its [closed] look instead.
  /// Something that fills the screen only has [shadows] on its way.
  List<Keyframes> waysTo(
    Animation<double> open, {
    required bool slides,
    Color? color,
    required Style? closed,
    List<BoxShadow>? shadows,
  }) {
    Keyframes from(Style start, double Function(double open) share) =>
        Keyframes([
          start,
          const Style(),
        ], timeline: StyleTimeline.animation(_Share(open, share)));
    if (_isLost) return [if (closed != null) from(closed, _shareOf)];
    if (!isBeside && !slides) return const [];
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
        from(
          Style(
            color: _isSolid ? look.color : null,
            gradient: look.gradient,
            image: look.image,
            overlayColor: look.overlayColor ?? _nothing,
            side: look.side ?? BorderSide.none,
            insetShadows: look.insetShadows ?? const [],
            backdropBlur: look.backdropBlur ?? 0,
            painter: look.painter ?? const StylePainter(),
          ),
          _shareOfColors,
        ),
        // If the page shines through the button, this ends soon. Otherwise,
        // nobody could read what is on the box. But it still looks like that.
        if (!_isSolid)
          if (look.color ?? _nothing case final start)
            Keyframes(
              [
                Style(color: start),
                Style(color: Color.alphaBlend(start, color ?? _nothing)),
                const Style(),
              ],
              stops: const [_boxIsThere, _pageIsGone, 1],
              timeline: StyleTimeline.animation(open),
            ),
        // The frame above it still has its own ones. While those go, these come
        // at the same place.
        Keyframes(
          [
            Style(
              shadows: [
                for (final shadow in look.shadows ?? const <BoxShadow>[])
                  shadow.copyWith(color: shadow.color.withValues(alpha: 0)),
              ],
              outline: BorderSide.none,
            ),
            Style(
              shadows: look.shadows ?? const [],
              outline: look.outline ?? BorderSide.none,
            ),
            const Style(),
          ],
          stops: const [_boxIsThere, _frameIsGone, 0.5],
          timeline: StyleTimeline.animation(open),
        ),
      ],
      if (shadows != null && slides)
        Keyframes(
          [
            const Style(shadows: []),
            Style(shadows: shadows),
            Style(shadows: shadows),
            const Style(),
          ],
          stops: const [0, 0.35, 0.8, 1],
          timeline: StyleTimeline.animation(open),
        ),
      from(const Style(opacity: 0), slides ? _visibilityOfBox : _fade),
    ];
  }

  /// How visible the box is.
  double _visibilityOfBox(double open) {
    final both = _visibilityOfBoth(open), look = _look;
    if (look == null) return _shareOf(open, 0, _coversAt) * both;
    final opacity = look.opacity ?? 1;
    if (!_isSolid || _isTranslucent || opacity < 1) {
      return _shareOf(open, _boxIsThere, _frameIsGone) *
          (opacity + (1 - opacity) * _shareOf(open, _boxIsThere, _pageIsGone)) *
          both;
    }
    // One of them is above the other one, so there is more of them together.
    final box = _shareOf(open, 0, _boxIsThere), frame = _visibilityOfFrame;
    return frame == 1 ? box : box * max(0, 1 - (1 - both) / (1 - frame));
  }

  /// The same if it doesn't move.
  double _fade(double open) => _shareOf(open) * _visibilityOfBoth(open);

  /// How visible the button and the box are together.
  ///
  /// The button can be translucent. It can also go away along with the page or
  /// the dialog that it is in, or with its row in a list. Then the box can't turn
  /// into a button any more, so in the end there is as little of it. While this
  /// opens, that doesn't matter: the button can be in a menu that closes.
  double _visibilityOfBoth(double open) {
    if (open == _lastOpen) return _lastVisibility;
    final opens = _popup?._open.isForwardOrCompleted ?? false;
    final (goal, at) = switch (_lostAt) {
      _ when opens => (1.0, 0.9),
      null => (_visibilityInPage ?? 1, 0.1),
      _ => (0.0, 0.0),
    };
    // It goes straight there from where it is, whenever it turns around.
    final way = opens ? open - _lastOpen : _lastOpen - open;
    final left = opens ? at - _lastOpen : _lastOpen - at;
    _lastOpen = open;
    return _lastVisibility = left <= 0
        ? goal
        : lerpDouble(_lastVisibility, goal, clampDouble(way / left, 0, 1))!;
  }

  double _lastOpen = 0, _lastVisibility = 1;

  /// Where the popup is in the layers of the app.
  final _inFront = FadeMark();

  /// How visible the button would be without the popup, as of the last frame.
  /// Null if there has been none yet.
  double? _visibilityInPage;

  /// Whether something makes all of the button translucent, for example its own
  /// look, because it is disabled now. Then what is in its frame only looks right
  /// together with that.
  ///
  /// This stays as it is while the popup draws the button.
  bool _isTranslucent = false, _isInSight = true;

  /// Whether the popup draws the button.
  ///
  /// Something in the page can cover a part of the button. A motion that goes too
  /// far gets back to it several times, but it only goes behind that once, at the
  /// end.
  bool get _isLifted => switch (_popup) {
    _RenderGrowingPopup(:final _open, :final _isOnStage) =>
      !isApart &&
          (_open.value > 0 ||
              !isBeside && _open.status == AnimationStatus.reverse) &&
          _isOnStage,
    null => false,
  };

  /// Whether this is there instead of the button. As soon as it closes, somebody
  /// can press that again.
  bool get _isInstead =>
      !isBeside && _isLifted && _popup!._open.isForwardOrCompleted;

  /// How visible the button still is in the page. If it is there until this
  /// closes, it goes away before the box gets close to it.
  double get _visibilityLeft => switch (_popup) {
    _RenderGrowingPopup(:final _open) when _isLifted =>
      _isInPage ? _shareOf(_open.value, 0.6) : 0,
    _ => 1,
  };

  /// How open the popup is when nobody can see the page through its box any more,
  /// and the button above that begins to go away. If it is the button of an app,
  /// the box doesn't look like that, and takes longer to come.
  double get _coversAt => _look == null ? 0.2 : _boxIsThere;

  /// How visible the button is above the box, or what is in its frame.
  double get _visibilityOfButton =>
      (_visibilityInPage ?? 1) *
      switch (_popup) {
        _ when isApart => 1,
        null => 1,
        _RenderGrowingPopup(:final _open, _slides: true) =>
          1 - _shareOf(_open.value, _coversAt, _coversAt + 0.3),
        _RenderGrowingPopup(:final _open) => 1 - _shareOf(_open.value),
      };

  /// How visible the frame of the button is above the box, which looks the same.
  /// So it only has to be there while they change places. Later, everybody would
  /// see that it gets out of shape.
  double get _visibilityOfFrame =>
      (_visibilityInPage ?? 1) *
      (1 - _shareOf(_popup!._open.value, _boxIsThere, _frameIsGone));

  /// Whether the popup draws the frame of the button and what is in there one
  /// after the other. Nobody knows what the button of an app consists of.
  bool get _isTakenApart =>
      _isLifted &&
      _popup!._slides &&
      _look != null &&
      _buttonContent != null &&
      !_isTranslucent;

  /// If a motion goes too far on its way back, the button gets a little smaller.
  double get _scaleOfButton => switch (_popup) {
    _RenderGrowingPopup(:final _open, _slides: true) when _open.value < 0 =>
      1 - _limited(-_open.value),
    _ => 1,
  };

  /// The button changes while the app builds something, or while it draws that.
  /// The popup is somewhere else, so it can only follow in the next frame.
  void _onLook() {
    if (!hasListeners) return;
    final SchedulerBinding(:schedulerPhase, :addPostFrameCallback) =
        SchedulerBinding.instance;
    if (schedulerPhase != SchedulerPhase.persistentCallbacks) {
      return notifyListeners();
    }
    addPostFrameCallback((_) {
      if (!_isGone) notifyListeners();
    });
  }

  /// Finds out whether there still is something to go back to for the [popup].
  void _lookForButton(_RenderGrowingPopup popup) {
    if (isBeside) return;
    final Animation(value: open, :status) = popup._open;
    if (status != AnimationStatus.reverse) {
      if (open == 1) _wasOpen = true;
    } else if (_wasOpen) {
      _wasOpen = false;
      // Nothing has moved yet. If this has covered the whole page, that also
      // comes back in this frame.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (_popup == popup) _chooseButton(popup);
      });
    } else if (_lostAt == null) {
      final button = _button;
      if (button == null || !isInSight(button, other: popup)) _setLost(open);
    }
  }

  /// Finds out how visible its button is.
  void _lookAtPage() {
    final Opener(:_mark, :_markInFrame) = _opener;
    final visibility = _mark.visibilityBeside(_inFront);
    if (visibility == null) return;
    var share = _look?.opacity ?? 1;
    // It starts just like the button. A pressed one can still be on its way back.
    if (_visibilityInPage == null) {
      _lastOpen = 0;
      _lastVisibility = visibility;
      _isInSight = false;
      // Something can also open by itself, when somebody is on another page
      // already. And while a page of Material comes, there only is a picture of
      // it. Then this opens as usual.
      if (visibility == 0 && !_wasOpen) {
        _startsAnew = true;
        SchedulerBinding.instance.addPostFrameCallback(
          (_) => _startsAnew = false,
        );
        _setLost(1);
      }
      if (_buttonContent != null) {
        share = min(share, _markInFrame.visibilityBeside(_mark) ?? 1);
      }
    }
    _visibilityInPage = visibility;
    if (!_isInSight) _isTranslucent = visibility * share < 1;
  }

  /// Goes back to the first button that somebody can see.
  void _chooseButton(_RenderGrowingPopup popup) {
    for (final opener in _all) {
      final Opener(_button: button, :_growth, :_mark) = opener;
      if (button == null || !isInSight(button, other: popup)) continue;
      // It can be on another tab, or below another page.
      if (_mark.visibilityBeside(_inFront) == 0) continue;
      if (_growth != this) {
        if (_growth?._popup?._open.isForwardOrCompleted ?? false) continue;
        _leave();
        _opener = opener;
        _join();
      } else if (_lostAt == null) {
        return;
      }
      _lostAt = null;
      _isInPage = true;
      popup
        .._closed = null
        ..markNeedsLayout();
      return notifyListeners();
    }
    _lostAt = 1;
    popup.markNeedsLayout();
    notifyListeners();
  }

  void _setLost(double? open) {
    if (open == _lostAt) return;
    _lostAt = open;
    _onLook();
  }

  /// Where the button is for the [popup]. If it has gone in the meantime, that
  /// is where it was.
  Rect? _buttonIn(_RenderGrowingPopup popup) {
    final button = _lostAt == null ? _button : null, end = popup._end;
    if (button == null) return _lastPlace?.shift(end);
    final way = wayBetween(button, popup);
    if (way == null) return null;
    final place = MatrixUtils.transformRect(way, Offset.zero & button.known);
    _lastPlace = place.shift(-end);
    return place;
  }

  /// Where the button is in this [space] of it, which can be a little larger, so
  /// that a finger finds it.
  ///
  /// During a layout, nobody can ask for the way to something further away. In
  /// between, there can be a page that slides, and that needs its size.
  Rect _buttonAt(Rect space) {
    final around = _space, button = _button;
    if (around == null || button == null) return space;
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
    _leave();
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

/// How open a popup is when its box is all there below the button, when the frame
/// of that is gone, and when the page doesn't shine through the box any more.
const _boxIsThere = 0.02, _frameIsGone = 0.12, _pageIsGone = 0.2;

const _nothing = Color(0x00000000);

/// How far its colors are. At first, the button only gets larger.
double _shareOfColors(double open) => _shareOf(open, 0.15);

/// What is left of something that goes too far. This starts at the same speed,
/// and never gets to a tenth.
double _limited(double more) => more / (1 + 10 * more);

/// How much there is of something that comes or goes while a popup is on its way
/// from a place [from] to another one.
double _shareOf(double open, [double from = 0, double to = 1]) =>
    from == to ? 1 : clampDouble((open - from) / (to - from), 0, 1);

int _alphaOf(double share) => (share * 255).round();

/// Something that is around everything in a popup.
abstract interface class _InPopup {
  /// What has opened that.
  Opener get openedBy;
}

/// Is around everything in a popup that doesn't have to grow out of its button.
/// Something else that this opens can still go back to the button.
class OpenedBy extends SingleChildRenderObjectWidget {
  /// Creates the content of a popup.
  const OpenedBy(this.opener, {super.key, required super.child});

  /// What has opened it.
  final Opener opener;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOpenedBy(opener);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderOpenedBy).openedBy = opener;
}

class _RenderOpenedBy extends RenderProxyBox implements _InPopup {
  _RenderOpenedBy(this.openedBy);

  @override
  Opener openedBy;
}

/// Something to press that can turn into what it opens.
class CanOpen extends StatefulWidget {
  /// Builds something with its [opener]. Without one, it gets its own.
  const CanOpen({super.key, this.opener, required this.builder});

  /// What the popup finds it with.
  final Opener? opener;

  /// Builds it. The opener needs to know what it does, see [Opener.around], and
  /// what its box looks like, see `Part.opener`.
  final Widget Function(BuildContext context, Opener opener) builder;

  @override
  State<CanOpen> createState() => _CanOpenState();
}

class _CanOpenState extends State<CanOpen> {
  late final _own = Opener();

  @override
  Widget build(BuildContext context) {
    final opener = widget.opener ?? _own;
    return ButtonReach(opener: opener, child: widget.builder(context, opener));
  }
}

/// Is around everything of a button that somebody can press.
///
/// While something else is there instead of the button, nobody can press that,
/// and a screen reader doesn't find it. Most of the time, it is behind the other
/// thing anyway. But it can also be in front of all pages, such as the bubble of
/// a chat.
class ButtonReach extends SingleChildRenderObjectWidget {
  /// Creates the outside of a button.
  const ButtonReach({super.key, required this.opener, required super.child});

  /// What the popup finds it with.
  final Opener opener;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonReach(opener);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderButtonReach).opener = opener;
}

/// The space of a button that can turn into a popup.
class ButtonSpace extends SingleChildRenderObjectWidget {
  /// Creates the space around everything that belongs to the button.
  const ButtonSpace({super.key, required this.opener, required super.child});

  /// What the popup finds it with.
  final Opener opener;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonSpace(opener);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderButtonSpace).opener = opener;
}

/// The frame of a button that can turn into a popup.
class ButtonFrame extends SingleChildRenderObjectWidget {
  /// Creates the box of a button that has this [look], or a whole button that
  /// an app has brought along.
  const ButtonFrame({
    super.key,
    required this.opener,
    required this.look,
    this.states = const {},
    required super.child,
  });

  /// What the popup finds it with.
  final Opener opener;

  /// What its box looks like. This has to come from `lookInside`.
  final Style? look;

  /// The states of the button.
  final Set<WidgetState> states;

  /// The popup grows out of what it looks like when nobody presses it. Otherwise,
  /// the color for that would fill the whole popup, and it only begins to show
  /// after a short tap.
  Opener get _informed {
    final isPressed = states.contains(WidgetState.pressed);
    if (!isPressed || opener._look == null) opener.look = look;
    return opener;
  }

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonFrame(_informed, Directionality.maybeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderButtonFrame)
        ..opener = _informed
        .._direction = Directionality.maybeOf(context);
}

/// Something that the popup has to find.
abstract class _RenderPlace extends RenderProxyBox {
  _RenderPlace(this._opener);

  Opener _opener;
  set opener(Opener value) {
    if (value == _opener) return;
    if (attached) _leave();
    _opener = value;
    if (attached) _join();
    _update();
  }

  /// How large it is. Flutter only lets a parent ask for the size itself.
  Size known = Size.zero;

  void _join();
  void _leave();

  /// Draws it again when a popup has come or gone.
  void _update() {
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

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

  /// Something in there can be easier to hit than it looks, and reach into the
  /// padding around this.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      child?.hitTest(result, position: position) ?? false;
}

class _RenderButtonSpace extends _RenderPlace {
  _RenderButtonSpace(super._opener);

  @override
  void _join() => _opener._space = this;

  @override
  void _leave() {
    if (_opener._space == this) _opener._space = null;
  }
}

class _RenderButtonReach extends _RenderPlace {
  _RenderButtonReach(super._opener);

  bool get _isGone => _opener._growth?._isInstead ?? false;
  bool _wasGone = false;

  @override
  void _join() => _opener._reach = this;

  @override
  void _leave() {
    if (_opener._reach == this) _opener._reach = null;
  }

  @override
  void _update() {
    if (_isGone == _wasGone) return;
    _wasGone = !_wasGone;
    markNeedsSemanticsUpdate();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !_isGone && super.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (!_isGone) super.visitChildrenForSemantics(visitor);
  }
}

class _RenderButtonFrame extends _RenderPlace {
  _RenderButtonFrame(super._opener, this._direction);

  /// In which direction somebody reads it.
  TextDirection? _direction;

  Growth? get _growth => _opener._growth;

  /// The way back from where its look has moved it to, for example because it is
  /// turned around. The [size] is how large the popup sees it, because the box of
  /// that begins with the same size and the same look.
  Matrix4 _wayBack(Size size) {
    final Style(:offset, :offsetFraction, :scale, :turns, :transformAlignment) =
        _opener._look ?? const Style();
    final middle = (transformAlignment ?? Alignment.center)
        .resolve(_direction)
        .alongSize(size);
    final Offset(:dx, :dy) =
        middle +
        (offset ?? Offset.zero) +
        (offsetFraction ?? Offset.zero).scale(size.width, size.height);
    final way = Matrix4.translationValues(dx, dy, 0)
      ..rotateZ((turns ?? 0) * 2 * pi)
      ..scaleByDouble(scale ?? 1, scale ?? 1, 1, 1)
      ..translateByDouble(-middle.dx, -middle.dy, 0, 1);
    return way.invert() == 0 ? Matrix4.identity() : way;
  }

  @override
  void _join() => _opener._button = this;

  @override
  void _leave() {
    if (_opener._button == this) _opener._button = null;
  }

  @override
  bool get alwaysNeedsCompositing => _opener._open > 0;

  @override
  bool paintsChild(RenderBox child) => switch (_growth) {
    final growth? =>
      _alphaOf(max(growth._visibilityOfButton, growth._visibilityLeft)) > 0,
    null => true,
  };

  final _leaders = Leaders();

  /// How visible it was in the page the last time, and its scale there.
  (int, double)? _shown;

  (int, double) get _shows => switch (_growth) {
    final growth? => (_alphaOf(growth._visibilityLeft), growth._scaleOfButton),
    null => (255, 1),
  };

  /// Draws it again if that has changed. Otherwise, the page stays as it is
  /// while the popup moves.
  void _follow() {
    if (_shows != _shown) markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final (alpha, scale) = _shown = _shows;
    if (_opener._open > 0) _opener._mark.paint(context);
    if (alpha == 0) return _leaders.stay(this, context, offset);
    if (alpha < 255) {
      context.pushOpacity(offset, alpha, super.paint);
    } else if (scale == 1) {
      super.paint(context, offset);
    } else {
      final to = _scaledBy(scale);
      context.pushTransform(needsCompositing, offset, to, super.paint);
    }
    _leaders.comeBack();
  }

  /// Nobody else has to know about this. It is only for a moment.
  Matrix4 _scaledBy(double scale) {
    final Offset(:dx, :dy) = size.center(Offset.zero);
    return Matrix4.translationValues(dx, dy, 0)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-dx, -dy, 0, 1);
  }

  /// Draws it in the [popup], where it is in the page, or as far away from there
  /// as it [moves]. Its frame [grows] in the meantime, without what is in there.
  void _paintIn(
    _RenderGrowingPopup popup,
    PaintingContext context,
    Offset offset, {
    required Matrix4? grows,
    required Matrix4 moves,
  }) {
    final way = wayBetween(this, popup);
    if (way == null) return;
    final growth = popup.growth;
    way.multiply(_scaledBy(growth._scaleOfButton));
    final part = visiblePartOf(this, other: popup);
    Layer draw(double visibility, Matrix4 to, PaintingContextCallback paint) {
      final alpha = _alphaOf(visibility);
      // Nobody knows whether there is a layer in it, so all of these have one.
      Layer paintThere(PaintingContext context, Offset offset) =>
          context.pushTransform(
            true,
            offset,
            to.multiplied(way),
            part == null
                ? paint
                : (context, offset) =>
                      context.pushClipRect(true, offset, part, paint),
          )!;
      return alpha == 255
          ? paintThere(context, offset)
          : context.pushOpacity(offset, alpha, paintThere);
    }

    final visibility = growth._visibilityOfButton;
    growth._isInSight = _alphaOf(visibility) > 0;
    if (!growth._isInSight) return _leaders.leave(const []);
    if (!growth._isTakenApart) {
      return _leaders.leave([draw(visibility, moves, super.paint)]);
    }
    // Its look can also make what is in there translucent. Only the frame knows
    // how much, so it is still there when nobody can see it any more.
    final frame = draw(growth._visibilityOfFrame, grows ?? moves, super.paint);
    final share = _opener._markInFrame.visibilityIn(frame);
    _leaders.leave([
      frame,
      if (share > 0) draw(visibility * share, moves, _paintContent),
    ]);
  }

  void _paintContent(PaintingContext context, Offset offset) {
    final content = _opener._content!, edge = _edgeOfContent;
    void paint(PaintingContext context, Offset offset) => context.pushTransform(
      true,
      offset,
      content.getTransformTo(this),
      content._paintIn,
    );
    edge == null
        ? paint(context, offset)
        : context.pushClipPath(true, offset, edge.getBounds(), edge, paint);
  }

  /// Where the look cuts off what is in the frame. Null if it doesn't do that.
  Path? get _edgeOfContent {
    final Style(:clipBehavior, :shape, :side) = _opener._look!;
    if ((clipBehavior ?? Clip.none) == Clip.none) return null;
    final border = switch (shape ?? const RoundedRectangleBorder()) {
      // Its line is in front of that.
      final OutlinedBorder shape when side?.color.a == 1 => shape.copyWith(
        side: side,
      ),
      final shape => shape,
    };
    return border
        .getInnerPath(Offset.zero & size, textDirection: _direction)
        .transform((_wayBack(size)..invert()).storage);
  }
}

/// What is in the frame of a button that can turn into a popup, such as an icon
/// or a text.
class ButtonContent extends SingleChildRenderObjectWidget {
  /// Creates the content of a [ButtonFrame].
  const ButtonContent({super.key, required this.opener, required super.child});

  /// What the popup finds it with.
  final Opener opener;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtonContent(opener);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderButtonContent).opener = opener;
}

class _RenderButtonContent extends _RenderPlace {
  _RenderButtonContent(super._opener);

  @override
  void _join() => _opener._content = this;

  @override
  void _leave() {
    if (_opener._content == this) _opener._content = null;
  }

  /// Whether the popup draws this now, and not the frame around it.
  bool get _isInPopup => switch (_opener._growth) {
    final growth? =>
      growth._isTakenApart && _alphaOf(growth._visibilityLeft) == 0,
    null => false,
  };

  /// Whether that was so when the frame was drawn the last time. Between that
  /// and this, there can be layers that nobody draws again.
  bool _wasInPopup = false;

  /// Draws it again if that has changed.
  void _follow() {
    if (_isInPopup != _wasInPopup) markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _opener._open > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_opener._open > 0) _opener._markInFrame.paint(context);
    _wasInPopup = _isInPopup;
    if (!_wasInPopup) super.paint(context, offset);
  }

  void _paintIn(PaintingContext context, Offset offset) =>
      super.paint(context, offset);
}

/// The space of a popup that has grown out of a button.
///
/// It has the size of the open popup from the start. The box in it moves there
/// from the button, and what is in that has its final size already.
class GrowingPopup extends SingleChildRenderObjectWidget {
  /// Creates the space around the [child], which is the box of the popup.
  const GrowingPopup({
    super.key,
    required this.growth,
    required this.open,
    required this.slides,
    required this.margin,
    this.shade,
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

  /// What makes everything behind a page darker while that opens.
  final Color? shade;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGrowingPopup(
    growth,
    open,
    slides: slides,
    margin: margin,
    shade: shade,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderGrowingPopup)
        ..open = open
        ..slides = slides
        ..margin = margin
        ..shade = shade;
}

class _RenderGrowingPopup extends RenderShiftedBox implements _InPopup {
  _RenderGrowingPopup(
    this.growth,
    this._open, {
    required this._slides,
    required this._margin,
    required this._shade,
  }) : super(null);

  final Growth growth;

  @override
  Opener get openedBy => growth._opener;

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

  Color? _shade;
  set shade(Color? value) {
    if (value == _shade) return;
    _shade = value;
    markNeedsPaint();
  }

  /// Whether it has got to its place, or back to its button. Many motions go a
  /// little too far and come back, but if it also got smaller again, there would
  /// be a gap beside a page or a sheet. And the button would get out of its place.
  bool _isThere = false, _isBack = false;

  void _move() {
    final opens = _open.isForwardOrCompleted;
    _isThere = opens && (_isThere || _open.value >= 1);
    _isBack = !opens && (_isBack || _open.value <= 0);
    markNeedsLayout();
    growth
      .._lookAtPage()
      .._content?.markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _open.addListener(_move);
    for (final opener in growth._all) {
      opener._onOpen();
    }
    growth
      .._popup = this
      .._visibilityInPage = null
      .._join();
  }

  @override
  void detach() {
    _open.removeListener(_move);
    for (final opener in growth._all) {
      opener._onClosed();
    }
    if (growth._popup == this) {
      growth
        .._popup = null
        .._corner = null
        .._leave();
      // The next time, a menu can grow out of its button again.
      if (growth.isBeside) growth._setLost(null);
    }
    super.detach();
  }

  /// How far the box is on its way.
  double get _way {
    if (!_slides || growth.isApart) return 1;
    return _isBack ? 0 : max(_isThere ? 1 : 0, _wayAt(_open.value));
  }

  /// Whether it is drawn at all. Before Flutter opens a page, it looks for the
  /// final places of everything on it. For that, it lays out all of it once.
  bool get _isOnStage {
    for (RenderObject? node = parent; node != null; node = node.parent) {
      if (node is RenderOffstage && node.offstage) return false;
    }
    return true;
  }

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
    // Only now, it is sure whether this is drawn at all.
    growth
      .._button?._follow()
      .._buttonContent?._follow()
      .._opener._reach?._update();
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

  /// Where the open box is.
  Offset get _end => _margin.topLeft;

  /// Where the box is at the moment. Each of its sides is on a straight way from
  /// the button to its final place.
  Offset get _place {
    final way = _way, end = _end;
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
    if ((_shade, _shareOf(_open.value)) case (final shade?, final share)
        when share > 0 && share < 1 && !growth.isApart) {
      // A finger can push the page to the side, but not this.
      context.canvas.drawRect(
        (offset & size).inflate(size.width),
        Paint()..color = shade.withValues(alpha: shade.a * share),
      );
    }
    growth
      .._inFront.paint(context)
      .._lookForButton(this);
    final place = _place, closed = growth._buttonIn(this);
    _closed = closed?.size;
    final button = growth._button;
    void paintBox(PaintingContext context, Offset offset) =>
        context.paintChild(child!, offset + place);
    if (!growth._isLifted || button == null || closed == null) {
      return paintBox(context, offset);
    }
    // From the button to the box, as large as that is at the moment. The look of
    // both of them can also move them away from their places.
    final canGrow = _slides && !closed.isEmpty;
    final Size(:width, :height) = child!.size;
    Matrix4 to(double x, double y) =>
        Matrix4.translationValues(place.dx, place.dy, 0)
          ..multiply(growth._content!.getTransformTo(child))
          ..scaleByDouble(x, y, 1, 1)
          ..multiply(button._wayBack(closed.size))
          ..translateByDouble(-closed.left, -closed.top, 0, 1);
    final zoom = width / closed.width;
    final grows = canGrow ? to(zoom, height / closed.height) : null;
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
      grows: grows,
      moves: growth.isBeside || !canGrow ? Matrix4.identity() : to(zoom, zoom),
    );
  }

  /// Which part of the [box] there is to see, if something cuts off a part of
  /// the [button]. For example, half of it is scrolled away. Then the box also
  /// comes out of the other half, and only covers more from there.
  Rect? _partOf(_RenderButtonFrame button, Rect box, Matrix4 grows) {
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
/// It has its final layout from the start. Beside the button, it also is where it
/// will be in the end, so the box uncovers it. Otherwise, it gets larger along
/// with the box, and always is as wide as that.
class Grown extends SingleChildRenderObjectWidget {
  /// Creates the content of a popup. The [child] says how large that is.
  const Grown({super.key, required this.growth, required super.child});

  /// What the button knows about it.
  final Growth growth;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGrown(growth);
}

class _RenderGrown extends RenderShiftedBox {
  _RenderGrown(this.growth) : super(null);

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
    final popup? when growth.isBeside => popup._end - popup._place,
    _ => Offset.zero,
  };

  /// How large it looks, compared with its layout.
  double get _zoom =>
      growth.isBeside || known.width == 0 ? 1 : size.width / known.width;

  Matrix4 get _way {
    final Offset(:dx, :dy) = _place;
    final zoom = _zoom;
    return Matrix4.translationValues(dx, dy, 0)
      ..scaleByDouble(zoom, zoom, 1, 1);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.multiply(_way);

  /// A screen reader says the name of a page or a dialog when that opens. So the
  /// name has to be there from the start, also if the box doesn't get to it yet.
  @override
  Rect? describeSemanticsClip(RenderObject? child) => size == known
      ? null
      : MatrixUtils.transformRect(_way, Offset.zero & known);

  /// How visible it is. It only comes when the button has gone.
  double get _visibility => switch (growth._popup) {
    final popup? when popup._slides && !growth.isApart => _shareOf(
      popup._open.value,
      0.3,
      0.8,
    ),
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
      result.addWithPaintTransform(
        transform: _way,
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
    final alpha = _alphaOf(_visibility), place = _place, isZoomed = _zoom != 1;
    void paintAll(PaintingContext context, Offset offset) => isZoomed
        ? context.pushTransform(true, offset, _way, super.paint)
        : super.paint(context, offset + place);
    _layer.layer = alpha == 0 || alpha == 255
        ? null
        : context.pushOpacity(offset, alpha, paintAll, oldLayer: _layer.layer);
    if (alpha == 255) paintAll(context, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}
