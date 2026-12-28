import 'dart:math' show min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The same [motion], but it never goes too far.
///
/// This is for something that would be wrong there, such as a bar beside the
/// numbers of a chart, or a list that is too short for its options.
StyleMotion steady(StyleMotion motion) => switch (motion) {
  SpringMotion(:final duration) => StyleMotion.spring(duration: duration),
  CurveMotion(:final duration, :final curve) when duration > Duration.zero =>
    StyleMotion.curve(duration, _Inside(curve)),
  _ => motion,
};

/// A [curve] that stays between its start and its end.
class _Inside extends Curve {
  const _Inside(this.curve);

  final Curve curve;

  @override
  double transformInternal(double t) => curve.transform(t).clamp(0.0, 1.0);

  @override
  bool operator ==(Object other) => other is _Inside && other.curve == curve;

  @override
  int get hashCode => curve.hashCode;
}

/// Turns something into each new [value].
///
/// A box does that with its style, but each of them on its own. This is for
/// what has to fit together at each moment, such as the bars of a chart and the
/// numbers beside them. So nothing goes too far, also if the [motion] bounces.
///
/// If the [value] changes again on the way, nothing stops. What was going on
/// ends while it already turns into the new one. On a page that is behind another
/// one, it is there at once.
class Morphing<T extends Object> extends StatefulWidget {
  /// Creates something that turns into something else.
  const Morphing({
    super.key,
    required this.value,
    this.from,
    required this.between,
    required this.motion,
    required this.builder,
  });

  /// What it is, or will be soon.
  final T value;

  /// What it comes from at first. Without this, it is simply there.
  final T? from;

  /// What it is on the way from one to another, from 0 to 1.
  final T Function(T from, T to, double t) between;

  /// How it gets there. This is what is left of a motion after `motionIn`.
  final StyleMotion motion;

  /// Builds what follows it. This is only called for a new [value]. On the way
  /// there, `now` tells its listeners.
  ///
  /// If it is there at once, nobody is told. So a [ValueListenableBuilder] would
  /// still show the last one, and a [ListenableBuilder] is right.
  final Widget Function(BuildContext context, ValueListenable<T> now) builder;

  @override
  State<Morphing<T>> createState() => _MorphingState<T>();
}

/// What something is now.
class _Now<T> extends ChangeNotifier implements ValueListenable<T> {
  _Now(this.value);

  @override
  T value;

  void tell() => notifyListeners();
}

typedef _Way<T> = ({T goal, Duration begin, StyleMotion motion});

class _MorphingState<T extends Object> extends State<Morphing<T>>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;

  /// What it was before the first one of the [_ways]. Each of them starts from
  /// wherever the ones before it are.
  late T _start = widget.from ?? widget.value;
  final _ways = <_Way<T>>[];
  late final _now = _Now<T>(_start);
  Duration _time = Duration.zero;

  /// If something changes all the time, the first ways are almost at their end
  /// when there are this many.
  static const _most = 12;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (widget.from != null) _go();
  }

  @override
  void didUpdateWidget(Morphing<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _go();
  }

  /// Everybody who follows it is built after this, so nobody has to be told.
  void _go() {
    final motion = steady(widget.motion);
    if (timeOf(motion) <= Duration.zero || _ticker.muted) return _stop();
    if (_ways.length == _most) {
      final first = _ways.removeAt(0);
      _start = widget.between(_start, first.goal, _shareOf(first));
    }
    if (!_ticker.isActive) {
      _time = Duration.zero;
      _ticker.start();
    }
    _ways.add((goal: widget.value, begin: _time, motion: motion));
    _now.value = _find();
  }

  void _stop() {
    _ways.clear();
    _ticker.stop();
    _now.value = _start = widget.value;
  }

  void _onTick(Duration time) {
    _time = laterOf(_time, time);
    // A curve can be there before its time is over, and what fades away still
    // needs that.
    if (_timeOn(_ways.last) == 1) {
      _stop();
    } else {
      _now.value = _find();
    }
    _now.tell();
  }

  /// How much of the time for a way is over.
  double _timeOn(_Way<T> way) => min(
    1,
    (_time - way.begin).inMicroseconds / timeOf(way.motion).inMicroseconds,
  );

  /// How much of a way is done.
  double _shareOf(_Way<T> way) => curveOf(way.motion).transform(_timeOn(way));

  T _find() => _ways.fold(
    _start,
    (now, way) => widget.between(now, way.goal, _shareOf(way)),
  );

  @override
  void dispose() {
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}

/// A value, or what is between several of them on the way from one to another.
///
/// This is for what can only be found out for the values themselves, such as a
/// layout that is another one for each size.
@immutable
class Mix<T> {
  /// Creates a single value.
  Mix(T value) : shares = {value: 1};

  const Mix._(this.shares);

  /// How much there is of each value. All of them together are 1.
  final Map<T, double> shares;

  /// What is between two of them, from 0 to 1.
  static Mix<T> between<T>(Mix<T> from, Mix<T> to, double t) {
    if (from == to) return to;
    double share(T value) =>
        (from.shares[value] ?? 0) * (1 - t) + (to.shares[value] ?? 0) * t;
    return Mix._({
      for (final value in {...from.shares.keys, ...to.shares.keys})
        // Nobody can see less than that, and it would never end.
        if (share(value) > 1e-6) value: share(value),
    });
  }

  /// The numbers of all values, each of them as much as there is of its value.
  double sum(double Function(T value) numberOf) =>
      shares.entries.fold(0, (sum, one) => sum + one.value * numberOf(one.key));

  @override
  bool operator ==(Object other) =>
      other is Mix<T> && mapEquals(other.shares, shares);

  @override
  int get hashCode => Object.hashAllUnordered(shares.keys);
}
