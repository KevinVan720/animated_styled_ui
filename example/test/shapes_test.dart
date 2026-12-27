import 'package:animated_styled_ui_example/shapes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sizes = [Size(220, 220), Size(52, 52), Size(300, 48), Size(40, 90)];

  /// The share of a grid of points for which the two shapes don't agree.
  double difference(ShapeBorder a, ShapeBorder b, Size size) {
    final first = a.getOuterPath(Offset.zero & size);
    final second = b.getOuterPath(Offset.zero & size);
    var others = 0;
    for (var x = 0.5; x < 60; x++) {
      for (var y = 0.5; y < 60; y++) {
        final point = Offset(x / 60 * size.width, y / 60 * size.height);
        if (first.contains(point) != second.contains(point)) others++;
      }
    }
    return others / 3600;
  }

  test('Petals that have not grown yet are a round box', () {
    for (final size in sizes) {
      expect(
        difference(const Petals(depth: 0), const StadiumBorder(), size),
        lessThan(0.005),
        reason: '$size',
      );
    }
    expect(
      difference(
        const Petals(depth: 0, count: 12),
        const CircleBorder(),
        sizes[0],
      ),
      lessThan(0.005),
    );
  });

  test('Petals that have moved by one look the same again', () {
    const before = Petals(count: 6, depth: 34);
    const half = Petals(count: 6, depth: 34, shift: 0.5);
    const after = Petals(count: 6, depth: 34, shift: 1);
    expect(difference(before, after, sizes.first), lessThan(0.002));
    expect(difference(before, half, sizes.first), greaterThan(0.05));
  });

  test('A wave that has moved by one looks the same again', () {
    const size = Size(300, 14);
    expect(
      difference(const Wave(), const Wave(shift: 1), size),
      lessThan(0.002),
    );
    expect(
      difference(const Wave(), const Wave(shift: 0.5), size),
      greaterThan(0.05),
    );
  });

  test('A wave without a swing is a straight line', () {
    final line = const Wave(swing: 0)
        .getOuterPath(Offset.zero & const Size(300, 14));
    expect(line.getBounds().top, closeTo(5, 0.01));
    expect(line.getBounds().bottom, closeTo(9, 0.01));
  });

  test('All of them stay in their box', () {
    for (final size in sizes) {
      final box = Offset.zero & size;
      for (final shape in [
        const Petals(),
        const Petals(depth: 12, count: 8, shift: 0.3),
        const Petals(depth: 60, count: 5),
        const Petals(depth: 4, radius: 8),
        const Wave(),
        const Wave(swing: 0.4, shift: 0.7, line: 10, length: 46),
        heart,
        cloud,
        drop,
        moon,
        bolt,
        sun(size.shortestSide),
      ]) {
        final outline = shape.getOuterPath(box).getBounds();
        expect(
          box.inflate(0.5).expandToInclude(outline),
          box.inflate(0.5),
          reason: '$shape, $size',
        );
      }
    }
  });

  test('They know when they are the same', () {
    const side = BorderSide(width: 2);
    for (final (a, b) in const [
      (Petals(), Petals(depth: 5)),
      (Petals(), Petals(length: 20)),
      (Petals(), Petals(count: 8)),
      (Petals(), Petals(shift: 0.5)),
      (Petals(), Petals(radius: 8)),
      (Petals(), Petals(side: side)),
      (Wave(), Wave(swing: 0.5)),
      (Wave(), Wave(shift: 0.5)),
      (Wave(), Wave(length: 40)),
      (Wave(), Wave(line: 6)),
      (Wave(), Wave(side: side)),
      (Petals(), Wave()),
    ]) {
      expect(a, isNot(b));
      expect(b, isNot(a));
      for (final shape in [a, b]) {
        final same = shape.copyWith();
        expect(same, shape);
        expect(same.hashCode, shape.hashCode);
        expect(shape.copyWith(side: const BorderSide(width: 7)), isNot(shape));
      }
    }
  });
}
