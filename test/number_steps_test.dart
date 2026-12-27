import 'dart:math';

import 'package:animated_styled_ui/src/number_steps.dart';
import 'package:flutter_test/flutter_test.dart';

/// The numbers of a ruler or a dial.
void main() {
  List<double> all(double min, double max, double step) {
    final steps = Steps(min: min, max: max, step: step);
    return [for (var i = 0; i <= steps.count; i++) steps.at(i)];
  }

  test('They have no noise at their ends', () {
    expect(all(0, 0.5, 0.1), [0, 0.1, 0.2, 0.3, 0.4, 0.5]);
    expect(all(-0.3, 0.3, 0.1), [-0.3, -0.2, -0.1, 0, 0.1, 0.2, 0.3]);
    expect(all(-1.1, 0.1, 0.4), [-1.1, -0.7, -0.3, 0.1]);
    expect(all(99.7, 100.3, 0.2), [99.7, 99.9, 100.1, 100.3]);
    expect(all(-5e-9, 5e-9, 5e-9), [-5e-9, 0, 5e-9]);
    expect(all(1e15, 1e15 + 4, 2), [1e15, 1e15 + 2, 1e15 + 4]);
    expect(all(-2e20, 2e20, 1e20), [-2e20, -1e20, 0, 1e20, 2e20]);
  });

  test('A 0 has no minus', () {
    for (final (min, step) in [(-0.3, 0.1), (-3.0, 1.0), (-0.7, 0.07)]) {
      final zero = all(min, -min, step).singleWhere((value) => value == 0);
      expect(zero.isNegative, isFalse);
    }
    expect(all(0, 0, 1), [0]);
  });

  test('They are the ones that somebody would write', () {
    final random = Random(7);
    for (var i = 0; i < 2000; i++) {
      // The same in whole numbers, which are always right.
      final digits = random.nextInt(5);
      final unit = pow(10, digits).toInt();
      final step = 1 + random.nextInt(3 * unit);
      final min = random.nextInt(2000 * unit) - 1000 * unit;
      final index = random.nextInt(400);
      final max = min + (index + random.nextInt(9)) * step;
      final value = Steps(
        min: min / unit,
        max: max / unit,
        step: step / unit,
      ).at(index);
      expect(value, (min + index * step) / unit);
    }
  });
}
