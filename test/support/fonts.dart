import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The icons that Flutter comes with.
const IconData homeIcon = IconData(0xe318, fontFamily: 'MaterialIcons');

/// Loads real letters and icons. Without them, a test draws a box for each one.
///
/// They come from the copy of Flutter that runs the test. In a browser, a test
/// can't read them.
Future<void> loadFonts() async {
  if (kIsWeb) return;
  final folder =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('$folder/$file').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    return loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}
