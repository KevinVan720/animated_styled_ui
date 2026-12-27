import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The numbers that somebody can choose: the first one, and more in steps.
@immutable
class Steps {
  /// Creates the numbers from [min] to [max] that are one [step] apart.
  const Steps({required this.min, required this.max, required this.step});

  /// The first number, and how far all others can go.
  final double min, max;

  /// How far apart they are.
  final double step;

  /// How many steps there are. The last one can end before the [max].
  int get count => ((max - min) / step + 1e-6).floor();

  /// The number after this many steps.
  ///
  /// It has no noise at its end: 0.1 and two more of these are 0.3, and not
  /// 0.30000000000000004. In the same way, there is a 0 between -0.1 and 0.1.
  double at(int index) {
    final value = min + index * step;
    final largest = math.max(min.abs(), max.abs());
    if (largest == 0) return 0;
    // A double only has 15 digits that are right. The largest numbers have none
    // of them after the point.
    final digits = 14 - (math.log(largest) / math.ln10).floor();
    if (digits < 0) return value;
    // Adding 0 makes a 0 of a -0.
    return double.parse(value.toStringAsFixed(math.min(digits, 20))) + 0;
  }

  /// How many steps are before a [value], which can be between two of them.
  double before(double value) => (value.clamp(min, max) - min) / step;

  /// The closest number to a [value].
  double closestTo(double value) => at(before(value).round().clamp(0, count));
}
