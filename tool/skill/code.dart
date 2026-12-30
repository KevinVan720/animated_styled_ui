import 'dart:io';

/// The components of this package, as their code describes them.
///
/// This only knows how the code of this package looks: `dart format` has
/// written it, and everything that others can use has a comment.
class Library {
  Library._(this.parts, this.names);

  /// Reads all files in the `lib` [folder] of a package.
  factory Library.read(String folder) {
    final main = File('$folder/animated_styled_ui.dart');
    final source = main.existsSync() ? main.readAsStringSync() : '';
    final parts = <Part>[];
    String? group;
    for (final match in RegExp(
      r"^// (.+)$|^export '(src/[^']+)'\s+show\s+([^;]+);",
      multiLine: true,
    ).allMatches(source)) {
      if (match[1] case final title?) {
        group = title;
        continue;
      }
      parts.add(
        Part(group!, match[2]!, match[3]!.split(',').map((it) => it.trim())),
      );
    }
    final names = <String, Declared>{};
    for (final file in Directory('$folder/src').listSync(recursive: true)) {
      if (file is File && file.path.endsWith('.dart')) {
        for (final it in Declared.allIn(file.readAsStringSync())) {
          names[it.name] = it;
        }
      }
    }
    return Library._(parts, names);
  }

  /// The names of another [package] that this one passes on.
  static List<String> namesFrom(String package) {
    final source = File('lib/animated_styled_ui.dart').readAsStringSync();
    final match = RegExp(
      "^export 'package:$package/[^']+'\\s+show\\s+([^;]+);",
      multiLine: true,
    ).firstMatch(source)!;
    return [for (final name in match[1]!.split(',')) name.trim()];
  }

  /// The files with components, in the order of the library.
  final List<Part> parts;

  /// Everything in the code, by its name.
  final Map<String, Declared> names;

  /// The file that an app can use this [name] from, or null.
  Part? partOf(String name) =>
      parts.where((part) => part.names.contains(name)).firstOrNull;

  /// The field with this [name] in a class, or in one that it extends.
  Field? fieldOf(Declared owner, String name) {
    for (Declared? it = owner; it != null; it = names[it.parent]) {
      final field = it.fields.where((it) => it.name == name).firstOrNull;
      if (field != null) return field;
    }
    return null;
  }

  /// The class of Flutter or of another package that a class goes back to.
  String rootOf(Declared owner) {
    var parent = owner.parent!;
    while (names[parent]?.parent != null) {
      parent = names[parent]!.parent!;
    }
    return parent;
  }

  /// What a parameter is if nobody passes it, or null.
  String? valueOf(Declared owner, Parameter parameter) {
    Declared? it = owner;
    Parameter? here = parameter;
    while (here != null && here.value == null && here.isInherited) {
      it = names[it?.parent];
      here = it?.calls.firstOrNull?.parameters
          .where((it) => it.name == parameter.name)
          .firstOrNull;
    }
    return here?.value;
  }

  /// The other names that the parameters and the docs of [it] are about.
  Set<String> usedBy(Declared it) => {
    for (final text in [
      it.docs,
      for (final call in it.calls)
        for (final parameter in call.parameters) ...[
          parameter.type ?? '',
          fieldOf(it, parameter.name)?.type ?? '',
          fieldOf(it, parameter.name)?.docs ?? '',
        ],
    ])
      for (final match in RegExp(r'\b(?:show)?Styled\w+').allMatches(text))
        if (partOf(match[0]!) != null) match[0]!,
  };
}

/// A file with components.
class Part {
  /// Creates a part.
  Part(this.group, String path, Iterable<String> names)
    : slug = RegExp(r'(\w+)\.dart$')
          .firstMatch(path)![1]!
          .replaceAll('_', '-') {
    final own = slug.replaceAll('-', '');
    bool isMain(String name) =>
        name.toLowerCase().replaceAll(RegExp('show|styled'), '') == own;
    final all = names.where((name) => name.isNotEmpty);
    this.names = [...all.where(isMain), ...all.where((name) => !isMain(name))];
  }

  /// What it is about, as a comment in the library says.
  final String group;

  /// What an app can use from it. What the file is called after comes first.
  late final List<String> names;

  /// Its name in a path.
  final String slug;

  /// Its name in a title.
  String get title =>
      slug[0].toUpperCase() + slug.substring(1).replaceAll('-', ' ');
}

/// A class, an enum, a type or a function.
class Declared {
  Declared._(this.name, this.docs, this.parent);

  /// Reads all of them in the code of one file.
  static List<Declared> allIn(String source) {
    final lines = source.split('\n'), starts = _startsOf(lines);
    final found = <Declared>[];
    final start = RegExp(
      r'^(?:(?:abstract|final|base|sealed|interface|mixin) )*'
      r'(class|enum|mixin|typedef) (\w+)|^\w[\w<>?, ]* (\w+)(?:<[^>]*>)?\(',
    );
    for (final (index, line) in lines.indexed) {
      final match = start.firstMatch(line);
      if (match == null) continue;
      final name = match[2] ?? match[3]!;
      final docs = _docsAbove(lines, index);
      final rest = source.substring(starts[index]);
      final it = Declared._(
        name,
        docs,
        RegExp(r'\bextends (\w+)').firstMatch(rest.split('{').first)?[1],
      );
      if (match[3] != null) {
        it.calls.add(Call._(rest.substring(0, _endOf(rest)), docs));
      } else if (match[1] == 'typedef') {
        it.signature = _inOneLine(
          rest.substring(rest.indexOf('=') + 1, rest.indexOf(';')),
        );
      } else if (!line.endsWith('}')) {
        it._readBody(rest.substring(0, rest.indexOf('\n}')));
      } else if (match[1] == 'enum') {
        for (final value in line.split(RegExp('[{}]'))[1].split(',')) {
          it.values.add((value.trim(), ''));
        }
      }
      found.add(it);
    }
    return found;
  }

  /// What it is called.
  final String name;

  /// What it is.
  final String docs;

  /// The class that it extends.
  final String? parent;

  /// What a function has to look like that is of this type.
  String? signature;

  /// How it is made, or the function itself.
  final calls = <Call>[];

  /// What a class has.
  final fields = <Field>[];

  /// The values of an enum, and what they mean.
  final values = <(String, String)>[];

  /// What somebody can do with an object of a class.
  final members = <(String, String)>[];

  void _readBody(String body) {
    final lines = body.split('\n'), starts = _startsOf(lines);
    final isEnum = body.startsWith('enum');
    String? group;
    for (var i = 1; i < lines.length; i++) {
      final line = lines[i];
      if (RegExp(r'^  // (\w.*)$').firstMatch(line) case final match?) {
        // Such as "Buttons", for the fields after it.
        if (!match[1]!.contains(' ') || lines[i - 1].isEmpty) {
          group = match[1];
        }
      }
      if (!RegExp(r'^  [\w(]').hasMatch(line)) continue;
      final docs = _docsAbove(lines, i);
      final rest = body.substring(starts[i] + 2);
      final value = RegExp(r'^(\w+)[,;(]').firstMatch(rest);
      if (isEnum && value != null && !rest.startsWith('const ')) {
        values.add((value[1]!, docs));
        continue;
      }
      final isMade = RegExp(
        '^(?:const |factory |const factory )?($name(?:\\.\\w+)?)\\(',
      ).firstMatch(rest);
      if (isMade != null) {
        final made = isMade[1]!;
        // Saving something has nothing to do with a screen.
        if (!made.contains(RegExp(r'\._|\.fromJson$')) && docs.isNotEmpty) {
          calls.add(Call._(rest.substring(0, _endOf(rest)), docs));
        }
        continue;
      }
      if (docs.isEmpty) continue;
      final constant = RegExp(
        r'^static (?:const|final) (?:[\w<>?]+ )?([a-z]\w*) =',
      ).firstMatch(rest);
      if (constant != null) {
        members.add(('$name.${constant[1]}', docs));
      } else if (RegExp(r'^(?:late )?final ').hasMatch(rest)) {
        final end =
            RegExp(
              r'^(?:late )?final ([^;=]+?) (\w+(?:, \w+)*)(?: =|;)',
            ).firstMatch(
              rest.substring(0, rest.indexOf(';') + 1).replaceAll(_spaces, ' '),
            );
        if (end == null) continue;
        for (final one in end[2]!.split(', ')) {
          fields.add(Field._(one, end[1]!, docs, group));
        }
      } else if (!lines[i - 1].trim().startsWith('@') &&
          RegExp(r'^[^=;{(]*?\b(?!_)\w+(?:<[^>]*>)?(?:\(| =>| \{)')
              .hasMatch(rest)) {
        // A method or a getter.
        final isMethod = rest.startsWith(RegExp(r'[^={;]*\('));
        final head = isMethod
            ? rest.substring(0, _endOf(rest))
            : rest.split(RegExp(r' =>| \{|;')).first;
        if (head.contains(RegExp(r'\b(copyWith|lerp)\('))) continue;
        members.add((_inOneLine(head), docs));
      }
    }
  }

  /// The comment above a line, with the names in it as code.
  static String _docsAbove(List<String> lines, int index) {
    var start = index;
    while (start > 0 && lines[start - 1].trim().startsWith('@')) {
      start--;
    }
    final docs = <String>[];
    while (start > 0 && lines[start - 1].trim().startsWith('///')) {
      final line = lines[--start].trim().substring(3);
      docs.insert(0, line.startsWith(' ') ? line.substring(1) : line);
    }
    // These are for a website, and what comes after "See also" is a list of
    // other names.
    final end = docs.indexWhere((line) => line.startsWith('See also:'));
    if (end >= 0) docs.removeRange(end, docs.length);
    docs.removeWhere((line) => line.startsWith('{@'));
    while (docs.isNotEmpty && docs.last.trim().isEmpty) {
      docs.removeLast();
    }
    var isCode = false;
    return [
      for (final line in docs)
        if (line.startsWith('```'))
          () {
            isCode = !isCode;
            return line;
          }()
        else if (isCode)
          line
        else
          line.replaceAllMapped(
            RegExp(r'\[([A-Za-z_][\w.]*)\](?!\()'),
            (match) => '`${match[1]}`',
          ),
    ].join('\n');
  }
}

/// A field of a class.
class Field {
  Field._(this.name, this.type, this.docs, this.group);

  /// Its name.
  final String name;

  /// Its type.
  final String type;

  /// What it is.
  final String docs;

  /// The title of the fields that it belongs to.
  final String? group;
}

/// A constructor or a function, with its parameters.
class Call {
  Call._(String source, this.docs)
    : name = RegExp(r'([\w.]+)(?:<[^>]*>)?\(').firstMatch(source)![1]!,
      returns = RegExp(r'^(?!const |factory )(\w[^(]*?) [\w.]+(?:<[^>]*>)?\(')
          .firstMatch(source)?[1] {
    final all = source
        .substring(source.indexOf('(') + 1, source.length - 1)
        .replaceAll(RegExp(r'^ *//.*\n', multiLine: true), '');
    for (final one in _split(all)) {
      if (one.startsWith('{') || one.startsWith('[')) {
        for (final named in _split(one.substring(1, one.length - 1))) {
          _add(named, isNamed: one.startsWith('{'));
        }
      } else {
        _add(one, isNamed: false);
      }
    }
  }

  /// What somebody writes to call it.
  final String name;

  /// What a function gives back.
  final String? returns;

  /// What it does.
  final String docs;

  /// What somebody can pass to it.
  final parameters = <Parameter>[];

  /// The name, and what a function gives back.
  String get head =>
      '$name(${parameters.isEmpty ? '' : '…'})${returns == null ? '' : ' → $returns'}';

  void _add(String source, {required bool isNamed}) {
    if (source.startsWith('@Deprecated')) return;
    final match = RegExp(
      r'^(required )?'
      r'(?:(?:(.+?) )?(this|super)\.(\w+)|(.+?) (\w+))(?: = (.+))?$',
      dotAll: true,
    ).firstMatch(source);
    if (match == null) throw StateError('This is no parameter: $source');
    final name = match[4] ?? match[6]!;
    if (name == 'key') return;
    parameters.add(
      Parameter._(
        name,
        match[2] ?? match[5],
        match[7],
        isInherited: match[3] == 'super',
        isNamed: isNamed,
        isRequired: match[1] != null || !isNamed,
      ),
    );
  }

  /// The parts between the commas that aren't in any brackets.
  static List<String> _split(String source) {
    final parts = <String>[];
    var depth = 0, start = 0;
    String? quote;
    for (var i = 0; i < source.length; i++) {
      final char = source[i];
      if (quote != null) {
        if (char == quote) quote = null;
      } else if (char == "'" || char == '"') {
        quote = char;
      } else if ('([{<'.contains(char)) {
        depth++;
      } else if (')]}'.contains(char) || char == '>' && source[i - 1] != '=') {
        depth--;
      } else if (char == ',' && depth == 0) {
        parts.add(source.substring(start, i));
        start = i + 1;
      }
    }
    parts.add(source.substring(start));
    return [
      for (final part in parts)
        if (part.trim().isNotEmpty) _inOneLine(part),
    ];
  }
}

/// What somebody can pass to a constructor or a function.
class Parameter {
  Parameter._(
    this.name,
    this.type,
    this.value, {
    required this.isInherited,
    required this.isNamed,
    required this.isRequired,
  });

  /// Its name.
  final String name;

  /// Its type, if the parameter itself says that.
  final String? type;

  /// What it is if nobody passes it.
  final String? value;

  /// Whether it is one of the class that this one extends.
  final bool isInherited;

  /// Whether somebody writes its name.
  final bool isNamed;

  /// Whether it is always needed.
  final bool isRequired;
}

final _spaces = RegExp(r'\s+');

/// Where each line begins in the text that they are from.
List<int> _startsOf(List<String> lines) {
  var next = 0;
  return [
    for (final line in lines)
      () {
        final start = next;
        next += line.length + 1;
        return start;
      }(),
  ];
}

/// Some code without the breaks between its lines.
String _inOneLine(String code) => code
    .replaceAll(_spaces, ' ')
    .replaceAllMapped(RegExp(r'([(\[{]) '), (match) => match[1]!)
    .replaceAllMapped(RegExp(r',? ([)\]}])'), (match) => match[1]!)
    .trim();

/// Where the first bracket in some code closes.
int _endOf(String source) {
  var depth = 0;
  for (var i = source.indexOf('('); i < source.length; i++) {
    if ('([{'.contains(source[i])) depth++;
    if (')]}'.contains(source[i]) && --depth == 0) return i + 1;
  }
  throw StateError('It has no end: $source');
}
