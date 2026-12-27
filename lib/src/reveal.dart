import 'dart:math' show max, min;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Scrolls until somebody can see something, also while everything around that
/// still opens or goes to another place.
///
/// Flutter can only scroll as far as there is something already.
class Reveal {
  /// Creates something that can scroll.
  Reveal({required TickerProvider vsync}) {
    _way = AnimationController(vsync: vsync)..addListener(_onTick);
  }

  late final AnimationController _way;
  Curve _curve = Curves.linear;
  ScrollPosition? _position;
  BuildContext? Function()? _find;

  /// How far it was scrolled at the start, and by the last frame.
  double _start = 0, _last = 0;

  /// What opens may still grow a little when the way is over. So it goes on for
  /// as long again.
  static const _more = 2;

  /// Scrolls the nearest scroll view around [within] no further than it has to
  /// for what this can [find], and nothing around that view.
  ///
  /// If nobody sees anything of what is [within] it, they are busy with
  /// something else there, so nothing happens. This has to be called after a
  /// frame.
  void show(
    BuildContext? Function() find, {
    required BuildContext within,
    required StyleMotion motion,
  }) {
    final position = Scrollable.maybeOf(within)?.position;
    if (position == null || !position.hasContentDimensions) return;
    final (top, bottom) = _placeOf(within.findRenderObject()!);
    final start = position.pixels, space = position.viewportDimension;
    if (top - space >= start || bottom + space <= start) return;
    _position = position;
    _find = find;
    _start = _last = start;
    _curve = curveOf(motion);
    final time = timeOf(motion);
    if (time == Duration.zero) {
      _way.value = 1;
    } else {
      _way
        ..duration = time * _more
        ..forward(from: 0);
    }
  }

  /// How far the view is scrolled when this [box] starts at its top, and when
  /// it ends at its bottom.
  static (double top, double bottom) _placeOf(RenderObject box) {
    final view = RenderAbstractViewport.of(box);
    return (
      view.getOffsetToReveal(box, 0).offset,
      view.getOffsetToReveal(box, 1).offset,
    );
  }

  void _onTick() {
    final position = _position, box = _find?.call()?.findRenderObject();
    if (position == null) return;
    // It can be gone, and somebody who scrolls always wins.
    if (box == null ||
        !box.attached ||
        position.isScrollingNotifier.value ||
        position.pixels != _last) {
      _position = null;
      _way.stop();
      return;
    }
    final (top, bottom) = _placeOf(box);
    final goal = clampDouble(_start, min(top, bottom), max(top, bottom));
    final part = _curve.transform(min(1, _way.value * _more));
    _last = clampDouble(
      lerpDouble(_start, goal, part)!,
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (_last != position.pixels) position.jumpTo(_last);
  }

  /// Stops at once.
  void dispose() => _way.dispose();
}
