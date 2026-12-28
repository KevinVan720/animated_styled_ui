import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawMotion;

/// What something looks like before it comes. If the [hidden] look doesn't say
/// that it moves in any way, it moves like the [plain] one.
///
/// These don't add up: something that comes from the right shouldn't also come
/// from below, only because it usually does.
Style comingFrom(Style? hidden, {required Style plain}) => switch (hidden) {
  null => plain,
  Style(offset: null, offsetFraction: null, scale: null, turns: null) =>
    plain.merge(hidden),
  _ => hidden,
};

/// Where something goes that has come from its [hidden] look: on to the other
/// side.
///
/// Its offsets and its turns are the other way round, seen from where it is in
/// its own [look]. Everything else is the same on both sides.
Style otherSideOf(Style look, Style hidden) {
  final Style(:offset, :offsetFraction, :turns) = hidden;
  Offset? over(Offset? place, Offset? own) =>
      place == null ? null : (own ?? Offset.zero) * 2 - place;
  return hidden.merge(
    Style(
      offset: over(offset, look.offset),
      offsetFraction: over(offsetFraction, look.offsetFraction),
      turns: turns == null ? null : (look.turns ?? 0) * 2 - turns,
    ),
  );
}

/// The same [motion] for something that comes while something else goes. Both
/// are always as far on their way, so one of them doesn't get in front of the
/// other one.
RawMotion rawMotionInStep(StyleMotion? motion) => switch (motion) {
  // Without this, something goes with the end of the curve first.
  CurveMotion(:final duration, :final curve) when duration > Duration.zero =>
    RawMotion.timed(
      duration: duration,
      curve: curve,
      reverseCurve: curve.flipped,
    ),
  _ => rawMotionOf(motion),
};
