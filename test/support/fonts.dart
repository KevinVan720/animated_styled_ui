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
  final cache = '${Platform.environment['FLUTTER_ROOT']}/bin/cache';
  final folder = '$cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File(file).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    return loader.load();
  }

  await load('Roboto', [
    '$folder/Roboto-Regular.ttf',
    '$folder/Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['$folder/MaterialIcons-Regular.otf']);
  // Not every computer has the font for code. This one is in the DevTools.
  await load('Menlo', [
    '$cache/dart-sdk/bin/resources/devtools'
        '/assets/fonts/Roboto_Mono/RobotoMono-Regular.ttf',
  ]);
}
