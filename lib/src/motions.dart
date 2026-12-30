import 'dart:math' show max;

import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The same [motion] for the routes and popovers of ui_core.
RawMotion rawMotionOf(StyleMotion? motion) => switch (motion) {
  null => const RawMotion.spring(dampingRatio: 1, stiffness: 1400),
  SpringMotion(:final frequency, :final bounce) => RawMotion.spring(
    dampingRatio: 1 - bounce,
    stiffness: frequency * frequency,
  ),
  CurveMotion(:final duration, :final curve) =>
    duration <= Duration.zero
        ? RawMotion.none
        : RawMotion.timed(duration: duration, curve: curve),
};

/// The same motions for something that only takes a time and a curve.
AnimationStyle animationStyleOf(StyleMotion open, StyleMotion close) =>
    AnimationStyle(
      duration: timeOf(open),
      curve: curveOf(open),
      reverseDuration: timeOf(close),
      reverseCurve: curveOf(close).flipped,
    );

/// How long a [motion] takes. Nobody sees a difference any more after one and a
/// half times the duration of a spring.
Duration timeOf(StyleMotion motion) => switch (motion) {
  SpringMotion(:final duration) => duration * 1.5,
  CurveMotion(:final duration) => duration,
};

/// How far a [motion] is at each moment of its time.
Curve curveOf(StyleMotion motion) => switch (motion) {
  SpringMotion() => _SpringCurve(motion),
  CurveMotion(:final curve) => curve,
};

/// Turns the time that something takes to open into how open it is.
///
/// A [CurvedAnimation] goes back the way it has come if that turns around before
/// it has arrived. The end of a spring is so slow that nothing would move for a
/// moment. This one closes from there as it always does.
class BothWays extends Animation<double> with AnimationWithParentMixin<double> {
  /// Follows the [parent], which goes from 0 to 1 and back.
  BothWays(this.parent, {required this.motion, required this.closeMotion}) {
    _start = _opened = _isOpening ? 0 : 1;
    parent.addStatusListener(_onStatus);
  }

  @override
  final Animation<double> parent;

  /// How it opens and closes.
  final StyleMotion motion, closeMotion;

  late bool _isOpening = parent.isForwardOrCompleted;

  /// Where the [parent] was when it turned around for the last time, and how
  /// open it was then.
  late double _start, _opened;

  @override
  double get value {
    final now = parent.value, end = _isOpening ? 1.0 : 0.0;
    if (now == end || _start == end) return end;
    final share = clampDouble((now - _start) / (end - _start), 0, 1);
    final curve = curveOf(_isOpening ? motion : closeMotion);
    return _opened + (end - _opened) * curve.transform(share);
  }

  /// How much of its way back is left, from 1 to 0.
  double get left => _isOpening ? 1 : value / _opened;

  void _onStatus(AnimationStatus status) {
    if (status.isForwardOrCompleted == _isOpening) return;
    _opened = value;
    _start = parent.value;
    _isOpening = !_isOpening;
  }

  /// Has to be called when nobody needs it any more.
  void dispose() => parent.removeStatusListener(_onStatus);
}

class _SpringCurve extends Curve {
  const _SpringCurve(this.motion);

  final SpringMotion motion;

  @override
  double transformInternal(double t) => SpringSimulation(
    SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: motion.frequency * motion.frequency,
      ratio: 1 - motion.bounce,
    ),
    0,
    1,
    0,
  ).x(t * timeOf(motion).inMicroseconds / Duration.microsecondsPerSecond);

  @override
  bool operator ==(Object other) =>
      other is _SpringCurve && other.motion == motion;

  @override
  int get hashCode => motion.hashCode;
}

/// What is left of a [motion] if an app or a device asks for less of it.
StyleMotion motionIn(BuildContext context, StyleMotion motion) =>
    lessOf(motion, motionsIn(context));

/// What is left of a [motion] in this [mode]. That can be a fade as short as
/// those of ui_core, so that all of them end together.
///
/// The container already follows the settings of the device, but it doesn't
/// know the [RawMotionScope] of an app.
StyleMotion lessOf(StyleMotion motion, RawMotionMode mode) =>
    switch ((mode, motion)) {
      (RawMotionMode.off, _) => StyleMotion.none,
      (RawMotionMode.full, _) => motion,
      (_, SpringMotion(:final duration)) => StyleMotion.spring(
        duration: _least(duration, _shortFade * (2 / 3)),
      ),
      (_, CurveMotion(:final duration, :final curve)) => StyleMotion.curve(
        _least(duration, _shortFade),
        curve,
      ),
    };

/// The same for the [motion] of a style, which doesn't have to have one.
StyleMotion? ownMotionIn(BuildContext context, StyleMotion? motion) =>
    motion == null ? null : motionIn(context, motion);

/// How long a fade takes at most for somebody who wants less motion.
const _shortFade = Duration(milliseconds: 100);

Duration _least(Duration a, Duration b) => a < b ? a : b;

/// How something moves to another place, or grows. Whoever wants less motion
/// only sees it there.
StyleMotion slideIn(BuildContext context, StyleMotion? motion) =>
    canSlide(context) ? motion ?? const StyleMotion.spring() : StyleMotion.none;

/// The later one of two times.
///
/// The clock of a device can be set back. Nothing should run backwards then: a
/// spring would soon be far away.
Duration laterOf(Duration a, Duration b) => a > b ? a : b;

/// Whether something can move to another place.
bool canSlide(BuildContext context) => motionsIn(context) == RawMotionMode.full;

/// How something looks that opens or closes, at the closed end. Whoever wants
/// less motion only sees it fade.
Style? closedLookIn(BuildContext context, Style? hidden) =>
    hidden == null || canSlide(context)
    ? hidden
    : Style(
        opacity: hidden.opacity ?? 0,
        motion: ownMotionIn(context, hidden.motion),
      );

/// How much motion somebody wants. Some devices can turn off all animations, and
/// others only those that move.
RawMotionMode motionsIn(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false
    ? RawMotionMode.off
    : RawMotionScope.of(context);

/// Moves some numbers to new [places] in the same way as a style moves.
class Gliding extends StatefulWidget {
  /// Creates numbers that move.
  const Gliding({
    super.key,
    required this.places,
    this.areNew = false,
    this.padding = EdgeInsets.zero,
    required this.motion,
    this.isHeld = false,
    required this.builder,
  });

  /// Where they should be.
  final List<double> places;

  /// Whether something only appears at these [places], so that it doesn't come
  /// from anywhere.
  final bool areNew;

  /// How much space there should be around all of them. It moves along.
  final EdgeInsets padding;

  /// How they get there.
  final StyleMotion? motion;

  /// Whether a finger moves them. Then they stay with it.
  final bool isHeld;

  /// Builds what follows them. It is only called for a new goal. On the way
  /// there, the [Glide] tells its listeners.
  final Widget Function(BuildContext context, Glide places) builder;

  @override
  State<Gliding> createState() => _GlidingState();
}

class _GlidingState extends State<Gliding> with SingleTickerProviderStateMixin {
  late final _glide = Glide(
    vsync: this,
    places: widget.places,
    padding: widget.padding,
  );

  /// A finger jumps when it touches something, and again when it is clear that
  /// it wants to move it.
  int _jumps = 0;

  @override
  void didUpdateWidget(Gliding oldWidget) {
    super.didUpdateWidget(oldWidget);
    final Gliding(:places, :padding, :isHeld) = widget;
    if (isHeld && !oldWidget.isHeld) _jumps = 2;
    if (padding == _glide.goalPadding) {
      if (listEquals(places, _glide.goal)) return;
      if (isHeld && _jumps == 0) return _glide.carryTo(places);
    }
    if (_jumps > 0) _jumps--;
    _glide.moveTo(
      places,
      padding,
      slideIn(context, widget.motion),
      areNew: widget.areNew,
    );
  }

  @override
  void dispose() {
    _glide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _glide);
}

/// Some numbers, and the space around them, that move to where they should be
/// in the same way as a style.
///
/// If that changes on the way, they turn around without a jump.
class Glide extends ChangeNotifier {
  /// Creates numbers that are somewhere already.
  Glide({
    required TickerProvider vsync,
    required List<double> places,
    required EdgeInsets padding,
  }) {
    _values = _goal = [...places, ..._sidesOf(padding)];
    _ticker = vsync.createTicker(_onTick);
  }

  late final Ticker _ticker;

  /// The numbers now and at the end, and after them the sides of the padding.
  late List<double> _values, _goal;

  /// Where they are now.
  List<double> get values => _values.sublist(0, _values.length - 4);

  /// How much space is around them now.
  EdgeInsets get padding => _paddingIn(_values);

  /// Where they are going, or already are.
  List<double> get goal => _goal.sublist(0, _goal.length - 4);

  /// How much space will be around them, or already is.
  EdgeInsets get goalPadding => _paddingIn(_goal);

  static List<double> _sidesOf(EdgeInsets padding) => [
    padding.left,
    padding.top,
    padding.right,
    padding.bottom,
  ];

  /// There can't be less than no space, also if it bounces.
  static EdgeInsets _paddingIn(List<double> numbers) {
    double side(int index) => max(0, numbers[numbers.length - 4 + index]);
    return EdgeInsets.fromLTRB(side(0), side(1), side(2), side(3));
  }

  /// Whether they are still on their way.
  bool get isMoving => _ways.isNotEmpty;
  List<Simulation> _ways = const [];
  StyleMotion _motion = StyleMotion.none;
  Duration _now = Duration.zero, _start = Duration.zero;
  double get _time =>
      (_now - _start).inMicroseconds / Duration.microsecondsPerSecond;

  /// Starts to move, but only tells it to its listeners in the next frame. So
  /// this can also be called while something is laid out.
  ///
  /// If the [places] [areNew], they are there at once, and so are all others on a
  /// page that is behind another one.
  void moveTo(
    List<double> places,
    EdgeInsets padding,
    StyleMotion motion, {
    bool areNew = false,
  }) {
    final goal = [...places, ..._sidesOf(padding)];
    if (listEquals(goal, _goal)) return;
    if (motion == StyleMotion.none ||
        goal.length != _values.length ||
        _ticker.muted) {
      return _jumpTo(goal);
    }
    final stay = areNew ? places.length : 0;
    final speeds = [
      for (final (index, _) in goal.indexed)
        isMoving && index >= stay ? _ways[index].dx(_time) : 0.0,
    ];
    if (areNew) _values = [...places, ..._values.skip(stay)];
    _goal = goal;
    _motion = motion;
    _start = _now;
    _ways = [
      for (final (index, end) in goal.indexed)
        _way(motion, _values[index], end, speeds[index]),
    ];
    if (!_ticker.isActive) {
      _now = _start = Duration.zero;
      _ticker.start();
    }
  }

  /// Goes along with something else at once, such as a finger. If they were
  /// still on their way, they keep what is left of it.
  void carryTo(List<double> places) {
    final goal = [...places, ..._goal.skip(_goal.length - 4)];
    if (!isMoving || goal.length != _goal.length) return _jumpTo(goal);
    final time = _time;
    final ways = [
      for (final (index, end) in goal.indexed)
        _way(
          _motion,
          _values[index] + end - _goal[index],
          end,
          _ways[index].dx(time),
        ),
    ];
    _values = [
      for (final (index, end) in goal.indexed)
        _values[index] + end - _goal[index],
    ];
    _goal = goal;
    _start = _now;
    _ways = ways;
  }

  /// Is there at once. This tells nobody.
  void _jumpTo(List<double> goal) {
    _values = _goal = goal;
    _ways = const [];
    _ticker.stop();
  }

  void _onTick(Duration elapsed) {
    _now = laterOf(_now, elapsed);
    final time = _time;
    if (_ways.every((way) => way.isDone(time))) {
      _jumpTo(_goal);
    } else {
      _values = [for (final way in _ways) way.x(time)];
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  static Simulation _way(
    StyleMotion motion,
    double begin,
    double end,
    double speed,
  ) {
    switch (motion) {
      case SpringMotion(:final frequency, :final bounce):
        // Half of a thousandth of the way is less than anybody can see.
        final far = (end - begin).abs();
        return SpringSimulation(
          SpringDescription.withDampingRatio(
            mass: 1,
            stiffness: frequency * frequency,
            ratio: 1 - bounce,
          ),
          begin,
          end,
          speed,
          tolerance: Tolerance(
            distance: far == 0 ? 1e-3 : far / 2000,
            velocity: far == 0 ? 1e-3 : far / 200,
          ),
        );
      case CurveMotion():
        return _CurveSimulation(begin, end, motion);
    }
  }
}

class _CurveSimulation extends Simulation {
  _CurveSimulation(this.begin, this.end, this.motion);

  final double begin, end;
  final CurveMotion motion;

  double get _seconds =>
      motion.duration.inMicroseconds / Duration.microsecondsPerSecond;

  @override
  double x(double time) =>
      begin +
      (end - begin) * motion.curve.transform((time / _seconds).clamp(0.0, 1.0));

  @override
  double dx(double time) => (x(time + 1e-3) - x(time - 1e-3)) / 2e-3;

  @override
  bool isDone(double time) => time >= _seconds;
}
