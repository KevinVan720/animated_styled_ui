import 'dart:math' show min;

/// Gives a number to each of some things in a row, which can come and go.
///
/// Something keeps its number while others come before it, and the numbers are
/// always in the order of the row. So something that moves from one number to
/// another one passes everything between them.
class Numbers {
  List<String> _names = const [];
  List<double> _numbers = const [];

  /// The numbers of what is there now.
  ///
  /// If there are as many as before, then nothing has come or gone. It only has
  /// other [names] now, for example in another language.
  List<double> of(List<String> names) {
    if (names.length != _names.length) _numbers = _match(names);
    _names = names;
    return _numbers;
  }

  List<double> _match(List<String> names) {
    // What is still the same, before and after the change.
    final most = min(names.length, _names.length);
    var start = 0, end = 0;
    while (start < most && names[start] == _names[start]) {
      start++;
    }
    while (end < most - start &&
        names[names.length - 1 - end] == _names[_names.length - 1 - end]) {
      end++;
    }
    final before = _numbers.take(start).toList();
    final after = _numbers.skip(_numbers.length - end).toList();
    final count = names.length - start - end;
    double between(int index) =>
        switch ((before.lastOrNull, after.firstOrNull)) {
          (null, null) => index.toDouble(),
          (null, final next?) => next - count + index,
          (final last?, null) => last + 1 + index,
          (final last?, final next?) =>
            last + (next - last) * (index + 1) / (count + 1),
        };
    return [...before, for (var i = 0; i < count; i++) between(i), ...after];
  }
}
