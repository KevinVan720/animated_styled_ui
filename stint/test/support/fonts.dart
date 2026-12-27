import 'dart:io';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Loads real letters. Without them, a test draws a wide box for each one, and
/// nothing has the size that it has on a phone.
///
/// They come from the copy of Flutter that runs the test.
Future<void> loadFonts() {
  final folder =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('$folder/Roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  return loader.load();
}

/// Shows an [app] with those letters.
Widget withFonts(Widget app) => StyledTheme(
  data: const StyledThemeData(textStyle: TextStyle(fontFamily: 'Roboto')),
  child: app,
);
