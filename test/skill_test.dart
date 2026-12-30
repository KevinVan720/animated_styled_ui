@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/skill/code.dart';
import '../tool/update_skill.dart';

/// What the skill in `skills/` tells a coding agent has to be true.
void main() {
  String read(String path) => File('$skillFolder/$path').readAsStringSync();
  // These are written by hand.
  final guides = {
    for (final path in [
      'SKILL.md',
      'references/app.md',
      'references/form.md',
      'references/look.md',
    ])
      path: read(path),
  };

  test('It is about the components as they are now', () {
    const why = 'Run: dart run tool/update_skill.dart';
    final files = ownFiles();
    for (final MapEntry(key: path, value: text) in files.entries) {
      expect(File('$skillFolder/$path').existsSync(), isTrue, reason: why);
      expect(read(path), text, reason: '$path is old. $why');
    }
    expect(
      {
        for (final file in Directory(
          '$skillFolder/references/parts',
        ).listSync())
          'references/parts/${file.uri.pathSegments.last}',
      },
      {
        for (final path in files.keys)
          if (path.startsWith('references/parts/')) path,
      },
      reason: why,
    );
  });

  test('Every component is in its list', () {
    final list = read('references/parts.md');
    for (final part in Library.read('lib').parts) {
      for (final name in part.names) {
        expect(list, contains('- [`$name`]('));
      }
    }
  });

  test('All its code is some that the tests run', () {
    final code = [
      for (final file in Directory('test/support/skill').listSync())
        if (file is File) _inOneLine(file.readAsStringSync()),
    ];
    for (final MapEntry(key: path, value: guide) in guides.entries) {
      final blocks = RegExp(
        r'^```dart\n(.*?)\n```$',
        multiLine: true,
        dotAll: true,
      ).allMatches(guide);
      expect(blocks, isNotEmpty);
      for (final block in blocks) {
        // One thing out of a list has a comma behind it.
        final snippet = _inOneLine(block[1]!).replaceFirst(RegExp(r',$'), '');
        expect(
          code.any((file) => file.contains(snippet)),
          isTrue,
          reason: 'This is in $path, but in no test:\n${block[1]}',
        );
      }
    }
  });

  test('Everything that it names is there', () {
    final known = {
      for (final file in Directory(
        '$skillFolder/references',
      ).listSync(recursive: true))
        if (file is File && !guides.keys.any(file.path.endsWith))
          for (final match in RegExp(
            // A class, a constructor or a function, a parameter or a field, a
            // value of an enum, and a member.
            r'^## `(\w+)`|^\*\*`([\w.]+)\(|^- `(?:[^`]*? )?(\w+)(?: = [^`]*)?`'
            r'|^- `([\w.]+)`',
            multiLine: true,
          ).allMatches(file.readAsStringSync()))
            for (var i = 1; i <= 4; i++) ?match[i],
    };
    for (final MapEntry(key: path, value: guide) in guides.entries) {
      final text = guide.replaceAll(
        RegExp(r'^```.*?^```$', multiLine: true, dotAll: true),
        '',
      );
      for (final match in RegExp(
        r'`((?:show)?Styled\w*(?:\.\w+)?|Raw\w+|Style(?:\.\w+)?|Keyframes)'
        r'[`(]',
      ).allMatches(text)) {
        final name = match[1]!;
        expect(
          known.contains(name) || known.contains(name.split('.').last),
          isTrue,
          reason: '$name is in $path',
        );
      }
    }
  });

  test('Its links lead somewhere', () {
    final files = Directory(skillFolder)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.md'));
    for (final file in files) {
      for (final link in RegExp(
        r'\]\(([^)#]+)(?:#([^)]+))?\)',
      ).allMatches(file.readAsStringSync())) {
        if (link[1]!.startsWith('http')) continue;
        final target = File.fromUri(file.uri.resolve(link[1]!));
        final reason = '${link[0]} in ${file.path}';
        expect(target.existsSync(), isTrue, reason: reason);
        if (link[2] case final title?) {
          expect(
            target.readAsStringSync().toLowerCase(),
            contains('\n## `$title`\n'),
            reason: reason,
          );
        }
      }
    }
  });

  test('An agent can find it, and reads it at once', () {
    final guide = guides['SKILL.md']!;
    final head = RegExp(
      r'^---\n(.*?)\n---\n',
      dotAll: true,
    ).firstMatch(guide)![1]!;
    final folder = skillFolder.split('/').last;
    expect(head, contains('name: $folder\n'));
    // A tool only finds it if its name begins with that of the package.
    expect(folder, startsWith('animated-styled-ui-'));
    final about = RegExp(r'description: >-\n  (.*)').firstMatch(head)![1]!;
    expect(about.length, lessThanOrEqualTo(1024));
    expect(guide.split('\n').length, lessThanOrEqualTo(500));
  });

  test('The files that it gives to an app are those that run here', () {
    String after(String source) =>
        source.substring(source.indexOf('void main() {'));
    expect(
      after(File('test/skill_screens_test.dart').readAsStringSync()),
      after(read('assets/screens_test.dart')),
    );
    expect(
      File('test/support/skill/app_page.dart').readAsStringSync(),
      read('assets/app_page.dart'),
    );
  });
}

String _inOneLine(String code) => code
    .replaceAll(RegExp(r'\s+'), ' ')
    // The last comma of a list depends on how long its lines are.
    .replaceAllMapped(RegExp(r',? ?([)\]}])'), (match) => match[1]!)
    .replaceAllMapped(RegExp(r'([(\[{]) '), (match) => match[1]!)
    .trim();
