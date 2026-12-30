import 'dart:convert';
import 'dart:io';

import 'skill/code.dart';

/// The skill in `skills/` tells a coding agent how to use this package. Its
/// `SKILL.md`, its `form.md` and its `look.md` are written by hand. This writes
/// everything else from the comments in the code: a list of all components with
/// a file for each of them, the styles of a theme, and what an app needs from
/// the packages that this one is built on.
///
/// ```sh
/// dart run tool/update_skill.dart
/// ```
void main() {
  final files = {...ownFiles(), ...otherFiles()};
  final parts = Directory('$skillFolder/references/parts');
  if (parts.existsSync()) {
    for (final file in parts.listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (!files.containsKey('references/parts/$name')) file.deleteSync();
    }
  }
  files.forEach((path, text) {
    File('$skillFolder/$path')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(text);
  });
}

/// Where the skill is. Its name has to start with that of the package.
const skillFolder = 'skills/animated-styled-ui-screens';

/// What this writes about the code of this package, by its place in the
/// [skillFolder].
Map<String, String> ownFiles() {
  final library = Library.read('lib');
  return {
    'references/parts.md': _index(library),
    'references/theme.md': _theme(library),
    for (final part in library.parts)
      if (part.slug != 'theme')
        'references/parts/${part.slug}.md': _page(library, part),
  };
}

/// What this writes about other packages. It belongs to the versions of them
/// that are there when somebody runs this.
Map<String, String> otherFiles() {
  final config = File('.dart_tool/package_config.json');
  final packages =
      (jsonDecode(config.readAsStringSync()) as Map)['packages'] as List;
  Library read(String name) {
    final package = packages.firstWhere(
      (package) => (package as Map)['name'] == name,
    ) as Map;
    final root = config.absolute.uri.resolve('${package['rootUri']}/');
    return Library.read(root.resolve('lib/').toFilePath());
  }

  return {
    'references/style.md': _others(
      read('animated_styled_widget'),
      'Styles, motion and animations',
      'Everything that can be in a `Style`, and the box that you can put it '
          'on. How to use them for a look is in [look.md](look.md).',
      [
        'Style',
        'StyledContainer',
        'StyleMotion',
        'Keyframes',
        'StyleTrigger',
        'StyleTimeline',
        'StylePainter',
        'StyledBox',
        'RestingTextStyle',
      ],
    ),
    'references/shapes.md': _others(
      read('morphable_shape'),
      'Shapes',
      'These are for `Style.shape`, beside those of Flutter: '
          '`RoundedRectangleBorder`, `StadiumBorder`, `CircleBorder`, '
          '`BeveledRectangleBorder`, `ContinuousRectangleBorder` and so on. '
          'Every one of them can turn into every other one. All sizes are in '
          'pixels. What ends in `Fraction` is from 0 to 1.',
      [
        'RectangleShapeBorder',
        'RoundedRectangleShapeBorder',
        'StarShapeBorder',
        'PolygonShapeBorder',
        'BubbleShapeBorder',
        'ArcShapeBorder',
        'ArrowShapeBorder',
        'TrapezoidShapeBorder',
        'TriangleShapeBorder',
        'CircleShapeBorder',
        'PathShapeBorder',
        'CornerStyle',
        'RectangleCornerStyles',
        'ShapeSide',
        'DynamicBorderSide',
        'ShapeShadow',
      ],
    ),
    'references/raw.md': _others(
      read('ui_core'),
      'What comes from ui_core',
      'The components are built on ui_core. These names of it are parameters '
          'of components, or go around them, and '
          '`package:animated_styled_ui/animated_styled_ui.dart` has them too. '
          'For anything else that starts with `Raw`, an app needs ui_core '
          'itself.',
      Library.namesFrom('ui_core'),
    ),
  };
}

// The pages

String _index(Library library) {
  final out = StringBuffer(
    '# All components\n\n'
    'Find the one that you need, and then read its file. It has everything '
    'that you can pass to it, and an example.\n',
  );
  String? group;
  for (final part in library.parts) {
    if (part.group != group) {
      group = part.group;
      out.writeln('\n## $group\n');
    }
    for (final name in part.names) {
      final it = library.names[name]!;
      out.writeln(
        '- [`$name`](${part.slug == 'theme' ? '' : 'parts/'}${part.slug}.md): '
        '${_oneLine(it.docs.split('\n\n').first)}${_takes(library, it)}',
      );
    }
  }
  return _tidy('$out');
}

/// What something needs and takes, in a few words.
String _takes(Library library, Declared it) {
  if (it.calls.isEmpty) return '';
  final parameters = it.calls.first.parameters;
  String list(Iterable<Parameter> some) =>
      some.map((parameter) => '`${parameter.name}`').join(', ');
  final first = parameters.where((it) => !it.isNamed);
  final needs = parameters.where((it) => it.isNamed && it.isRequired);
  final takes = parameters.where((it) => it.isNamed && !it.isRequired);
  const most = 8;
  final more = takes.length - most;
  return [
    if (first.isNotEmpty) ' First ${list(first)}, without a name.',
    if (needs.isNotEmpty) ' Needs ${list(needs)}.',
    if (takes.isNotEmpty)
      ' Takes ${list(takes.take(most))}${more > 0 ? ' and $more more' : ''}.',
  ].join();
}

String _page(Library library, Part part) {
  final out = StringBuffer('# ${part.title}\n');
  final names = part.names.toSet();
  for (final name in part.names) {
    out.write('\n## `$name`\n\n${_describe(library, name)}');
  }
  final others = {
    for (final name in part.names) ...library.usedBy(library.names[name]!),
  }.difference({...names, 'StyledTheme', 'StyledThemeData'});
  final passedOn = Library.namesFrom('ui_core').toSet().intersection({
    for (final match in RegExp(r'\bRaw\w+').allMatches('$out')) match[0]!,
  });
  final links = [
    for (final name in others) '[`$name`](${library.partOf(name)!.slug}.md)',
    for (final name in passedOn) '[`$name`](../raw.md#${name.toLowerCase()})',
  ];
  if (links.isNotEmpty) out.write('\nSee also ${links.join(', ')}.\n');
  return _tidy('$out');
}

/// Everything about a class or a function. If [onlyShared], only the members
/// that belong to the class itself.
String _describe(Library library, String name, {bool onlyShared = false}) {
  final it = library.names[name]!;
  final docs = it.docs.replaceAllMapped(
    RegExp(r'^#+ (.+)$', multiLine: true),
    (title) => '**${title[1]}**',
  );
  final out = StringBuffer('$docs\n\n');
  if (it.signature case final signature?) out.write('`$signature`\n\n');
  final first = it.calls.firstOrNull;
  for (final call in it.calls) {
    out.write('**`${call.head}`**');
    // The docs of the class are already above.
    if (call.name != name) {
      out.write(': ${call.docs}');
    }
    out.write('\n\n');
    final same = <String>[];
    for (final parameter in call.parameters) {
      final before = call == first
          ? null
          : first!.parameters
                .where((other) => other.name == parameter.name)
                .firstOrNull;
      if (before != null &&
          before.isRequired == parameter.isRequired &&
          before.value == parameter.value) {
        same.add('`${parameter.name}`');
        continue;
      }
      out.writeln(_parameter(library, it, parameter));
    }
    if (same.isNotEmpty) {
      out.writeln('- ${same.join(', ')}: as in `${first!.name}`');
    }
    out.writeln();
  }
  for (final (head, docs) in [
    for (final (value, docs) in it.values) ('$name.$value', docs),
    for (final (head, docs) in it.members)
      if (!onlyShared || head.startsWith(RegExp('static |$name\\.')))
        (head, docs),
  ]) {
    out.writeln('- `$head`${docs.isEmpty ? '' : ': ${_item(docs)}'}');
  }
  return '${_tidy('$out')}\n';
}

String _parameter(Library library, Declared owner, Parameter it) {
  final field = library.fieldOf(owner, it.name);
  final type = it.type ?? field?.type, value = library.valueOf(owner, it);
  final docs = _item(field?.docs ?? '');
  return [
    '- `',
    if (it.isRequired && it.isNamed) 'required ',
    if (type != null) '$type ',
    it.name,
    if (value != null) ' = $value',
    '`',
    if (docs.isNotEmpty)
      ': $docs'
    else if (it.isInherited && field == null && owner.parent != null)
      ": as in Flutter's `${library.rootOf(owner).replaceFirst('Raw', '')}`",
  ].join();
}

String _others(
  Library library,
  String title,
  String about,
  List<String> names,
) {
  final out = StringBuffer('# $title\n\n$about\n');
  // An example with a widget that an app doesn't have is of no use.
  String withoutCode(String docs) => docs.replaceAllMapped(
    RegExp(r'\n*```dart.*?```', dotAll: true),
    (code) =>
        RegExp(r'\bRaw\w+')
            .allMatches(code[0]!)
            .any((name) => !names.contains(name[0]))
        ? ''
        : code[0]!,
  );
  for (final name in names) {
    // The words of the components are a hundred members that nobody needs here.
    final isLong = name.endsWith('Localizations');
    final text = _describe(library, name, onlyShared: isLong);
    out.write('\n## `$name`\n\n${withoutCode(text)}');
  }
  return _tidy('$out');
}

String _theme(Library library) {
  final theme = library.names['StyledThemeData']!;
  final out = StringBuffer(
    '# The theme\n\n'
    '## `StyledTheme`\n\n${_describe(library, 'StyledTheme')}\n'
    '## `StyledThemeData`\n\n${theme.docs}\n\n',
  );
  for (final (head, docs) in theme.members) {
    out.writeln('- `$head`: ${_item(docs)}');
  }
  String? group = '';
  for (final field in theme.fields) {
    if (field.group != group) {
      group = field.group;
      out.writeln('\n### ${group ?? 'Values'}\n');
    }
    out.writeln('- `${field.type} ${field.name}`: ${_item(field.docs)}');
  }
  return _tidy('$out');
}

/// The text of a comment in one line, without its code.
String _oneLine(String docs) => docs.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The text of a comment behind a dash. If it has some code, that is in lines
/// of its own.
String _item(String docs) {
  final out = StringBuffer();
  for (final (index, part) in docs.split('```').indexed) {
    if (index.isOdd) {
      out.write(
        '\n\n  ```${part.trimRight().replaceAll('\n', '\n  ')}\n  ```\n',
      );
    } else if (part.trim().isNotEmpty) {
      out.write('${index == 0 ? '' : '\n  '}${_oneLine(part)}');
    }
  }
  return '$out'.replaceAll(RegExp(r' +$', multiLine: true), '');
}

/// At most one blank line, and one end of a line at the end.
String _tidy(String text) =>
    '${text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim()}\n';
