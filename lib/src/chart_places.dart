import 'dart:math' show max;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:flutter/foundation.dart';

/// Where things are in one direction of a chart: its days, its rows, or the
/// numbers at its side.
///
/// Everything in a chart follows them. So if there are more days than before,
/// it looks as if somebody had only seen a part of the chart until now: the new
/// bars, their names and their lines come from beside it, and all of them stay
/// in their order.
@immutable
class AxisPlaces {
  /// Creates some places from 0 to 1. The [unit] says how far two of them are
  /// away from each other, or how long the number 1 is.
  const AxisPlaces(this.at, {required this.unit})
    : _goals = null,
      isInOrder = false;

  /// Creates a place for each of these [keys]. All of them take the same space.
  AxisPlaces.bands(List<Object> keys)
    : at = {for (final (i, key) in keys.indexed) key: (i + 0.5) / keys.length},
      unit = 1 / max(1, keys.length),
      _goals = null,
      isInOrder = false;

  /// Creates a place for each of these [keys] along a line. The first one is at
  /// the start of the chart, and the last one at its end.
  AxisPlaces.points(List<Object> keys)
    : at = {
        for (final (i, key) in keys.indexed)
          key: keys.length == 1 ? 0.5 : i / (keys.length - 1),
      },
      unit = 1 / max(1, keys.length - 1),
      _goals = null,
      isInOrder = true;

  const AxisPlaces._(
    this.at,
    this.unit,
    this._goals, {
    required this.isInOrder,
  });

  /// Nothing.
  static const none = AxisPlaces({}, unit: 1);

  /// Where each of them is, from the start or from the bottom.
  final Map<Object, double> at;

  /// How far two neighbors are away from each other.
  final double unit;

  /// If they are on their way: see [goalsOf].
  final Map<Object, Mix<double>>? _goals;

  /// Whether a line connects them, which can't go back.
  final bool isInOrder;

  /// Whether they are on their way. Then some of them can be outside of the
  /// chart.
  bool get areMoving => _goals != null;

  /// Between which places in the chart the one with this [key] is. If it isn't
  /// on its way, this is only its own one.
  Mix<double> goalsOf(Object key) => _goals?[key] ?? Mix(at[key]!);

  /// Which of them belong to which of the [next] ones, and what they are called
  /// on the way. See [pairsOf].
  List<({Object key, Object? from, Object? to})> pairsWith(AxisPlaces next) => [
    for (final (from, to) in pairsOf<Object>(
      [...at.keys],
      [...next.at.keys],
      (key) => key,
      inOrder: isInOrder,
    ))
      (
        // Another one can have the name of one that is gone.
        key: to ?? (next.at.containsKey(from) ? (gone: from) : from!),
        from: from,
        to: to,
      ),
  ];

  /// Says where something that is anywhere in here belongs among the [next]
  /// places.
  ///
  /// It is still between the same two of those that stay. At the ends, it is as
  /// far away from the last one as before, but counted in the new [unit].
  double Function(double place) wayTo(AxisPlaces next) {
    if (next == this) return (place) => place;
    final stay = [
      for (final (key: _, :from, :to) in pairsWith(next))
        if (from != null && to != null) (at[from]!, next.at[to]!),
    ];
    return (place) {
      (double, double)? before, after;
      for (final one in stay) {
        if (one.$1 < place) {
          if (before == null || one.$1 > before.$1) before = one;
        } else {
          if (after == null || one.$1 < after.$1) after = one;
        }
      }
      return switch ((before, after)) {
        ((final a, final x), (final b, final y)) => between(
          x,
          y,
          (place - a) / (b - a),
        ),
        ((final a, final x), null) ||
        (null, (final a, final x)) => x + (place - a) * next.unit / unit,
        (null, null) => place,
      };
    };
  }

  /// All of them on the way to the [next] ones, from the start to the end.
  AxisPlaces moveTo(AxisPlaces next, double t) {
    if (next == this) return next;
    final there = wayTo(next), back = next.wayTo(this), pairs = pairsWith(next);
    final all = [
      for (final (:key, :from, :to) in pairs)
        (
          key,
          between(
            at[from] ?? back(next.at[to]!),
            next.at[to] ?? there(at[from]!),
            t,
          ),
        ),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return AxisPlaces._(
      {for (final (key, place) in all) key: place},
      between(unit, next.unit, t),
      {
        for (final (:key, :from, :to) in pairs)
          // What wasn't there or won't be there has no other place in it.
          key: Mix.between(
            from == null ? next.goalsOf(to!) : goalsOf(from),
            to == null ? goalsOf(from!) : next.goalsOf(to),
            t,
          ),
      },
      isInOrder: next.isInOrder,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AxisPlaces &&
      other.unit == unit &&
      other.isInOrder == isInOrder &&
      mapEquals(other.at, at) &&
      mapEquals(other._goals, _goals);

  @override
  int get hashCode => Object.hash(unit, areMoving, Object.hashAll(at.values));
}
