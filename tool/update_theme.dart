import 'dart:io';

/// Every style of a `StyledThemeData` is in four places: its field, the
/// constructor, and two lists that save, load and mix themes. This writes the
/// last three, so a new style only needs a documented field:
///
/// ```sh
/// dart run tool/update_theme.dart
/// ```
void main() {
  final file = File('lib/src/theme.dart');
  file.writeAsStringSync(updateTheme(file.readAsStringSync()));
}

/// The same [source] with the styles of all fields in its lists.
String updateTheme(String source) {
  final names = [
    for (final field in RegExp(
      r'^  final Style\? (\w+);$',
      multiLine: true,
    ).allMatches(source))
      field[1]!,
  ];
  String list(String line, String start, String end, String source) {
    final from = source.indexOf(start) + start.length;
    final to = source.indexOf(end, from);
    return source.replaceRange(
      from,
      to,
      [for (final name in names) line.replaceAll('NAME', name)].join(),
    );
  }

  source = list('    this.NAME,\n', '    this.motion,\n', '  })', source);
  source = list(
    "      NAME: style('NAME'),\n",
    '      motion: motion,\n',
    '    );',
    source,
  );
  return list(
    "    'NAME': NAME,\n",
    '  Map<String, Style?> get _styles => {\n',
    '  };',
    source,
  );
}
