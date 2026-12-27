@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/update_theme.dart';
import 'support/components.dart';

void main() {
  test('The lists in the code of the theme have every field', () {
    final source = File('lib/src/theme.dart').readAsStringSync();
    expect(updateTheme(source), source, reason: 'See tool/update_theme.dart');
  });

  test('The docs of a style for a whole kind say what that is', () {
    final source = File('lib/src/theme.dart').readAsStringSync();
    for (final MapEntry(key: kind, value: names) in kinds.entries) {
      final docs = RegExp('((?:  ///.*\n)+)  final Style\\? $kind;')
          .firstMatch(source)![1]!;
      expect({
        for (final name in RegExp(r'\[(\w+)\]').allMatches(docs)) name[1],
      }, names);
    }
  });

  test('Whatever uses a part of a kind uses the style of that kind, too', () {
    final kindOf = {
      for (final MapEntry(key: kind, value: names) in kinds.entries)
        for (final name in names) name: kind,
    };
    final forgotten = <String>[];
    for (final file in Directory('lib/src').listSync(recursive: true)) {
      if (file is! File) continue;
      final lines = file.readAsLinesSync();
      for (final (index, line) in lines.indexed) {
        final part = RegExp(r'^ *part: \(theme\) => theme\.(\w+),$')
            .firstMatch(line)?[1];
        final kind = kindOf[part];
        if (kind == null ||
            lines[index - 1].trim() == 'kind: (theme) => theme.$kind,' ||
            // This takes care of it for everything that opens beside something.
            lines
                .sublist(0, index)
                .reversed
                .take(6)
                .any((line) => line.contains('popupLookOf('))) {
          continue;
        }
        forgotten.add('${file.path}:${index + 1}: $part');
      }
    }
    expect(forgotten, isEmpty);
  });
}
