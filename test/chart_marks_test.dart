import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// What belongs together, as `a-b`. Something without a partner has a dot.
String _pairs(String before, String after, {bool inOrder = false}) => [
  for (final (a, b) in pairsOf(
    before.split(''),
    after.split(''),
    (one) => one.toLowerCase(),
    inOrder: inOrder,
  ))
    '${a ?? '.'}${b ?? '.'}',
].join(' ');

void main() {
  test('What has the same key belongs together', () {
    expect(_pairs('abc', 'ABC'), 'aA bB cC');
    expect(_pairs('abc', 'CBA'), 'cC bB aA');
    // Something new, at each place.
    expect(_pairs('ab', 'XAYBZ'), '.X aA .Y bB .Z');
    // Something that is gone is still behind the one that it was behind.
    expect(_pairs('xaybz', 'AB'), 'x. aA y. bB z.');
    expect(_pairs('axyb', 'BA'), 'bB aA x. y.');
    expect(_pairs('axb', 'AYB'), 'aA x. .Y bB');
  });

  test('If nothing has the same key, the places belong together', () {
    expect(_pairs('abc', 'XY'), 'aX bY c.');
    expect(_pairs('a', 'XYZ'), 'aX .Y .Z');
    expect(_pairs('', 'XY'), '.X .Y');
    expect(_pairs('ab', ''), 'a. b.');
  });

  test('A line never goes back', () {
    expect(_pairs('abc', 'BCD', inOrder: true), 'a. bB cC .D');
    expect(_pairs('abc', 'CBA', inOrder: true), 'aC bB cA');
  });

  test('Two things with the same name have different keys', () {
    expect(keysOf(['a', 'b', 'a', 'a']), ['a', 'b', ('a', 1), ('a', 2)]);
    expect(keysOf(const []), isEmpty);
  });

  test('A gradient has a color at each place', () {
    const two = LinearGradient(colors: [red, blue]);
    expect(colorIn(two, 0), red);
    expect(colorIn(two, 1), blue);
    expect(colorIn(two, 0.5), Color.lerp(red, blue, 0.5));
    const three = LinearGradient(
      colors: [red, blue, green],
      stops: [0.2, 0.4, 0.8],
    );
    expect(colorIn(three, 0), red);
    expect(colorIn(three, 0.3), isSameColorAs(Color.lerp(red, blue, 0.5)!));
    expect(colorIn(three, 0.4), blue);
    expect(colorIn(three, 1), green);
    // Two colors can be at the same place.
    const hard = LinearGradient(
      colors: [red, red, blue, blue],
      stops: [0, 0.5, 0.5, 1],
    );
    expect(colorIn(hard, 0.49), red);
    expect(colorIn(hard, 0.51), blue);
    expect(colorIn(const LinearGradient(colors: [red]), 0.7), red);
  });
}
