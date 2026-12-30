// The same as skills/animated-styled-ui-screens/assets/screens_test.dart, but with
// the screens that are the examples there. The skill_test.dart compares both.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/skill/app.dart';
import 'support/skill/lucide_icons.dart';
import 'support/skill/places.dart';

final screens = <String, Widget Function()>{
  'places': () => const PlacesPage(),
  'frame': () => const HomeFrame(),
  'new_expense': () => const HomeFrame(),
  'invite_errors': () => const PlacesPage(),
};

final steps = <String, Future<void> Function(WidgetTester tester)>{
  'new_expense': (tester) => tapOn(tester, find.byIcon(LucideIcons.plus)),
  'invite_errors': (tester) => tapOn(tester, find.text('Invite')),
};

const fontsOfTheDevice = <String>[];

void main() {
  setUpAll(() {
    // Somebody who taps beside a button has made a mistake.
    WidgetController.hitTestWarningShouldBeFatal = true;
    return _loadFonts();
  });

  for (final name in screens.keys) {
    for (final (width, brightness, direction, scale) in [
      for (final width in [360.0, 1440.0])
        for (final brightness in Brightness.values)
          for (final direction in TextDirection.values)
            for (final scale in [1.0, 2.0])
              (width, brightness, direction, scale),
      // Between a phone and a computer, a shell has a rail.
      (800.0, Brightness.light, TextDirection.ltr, 1.0),
    ]) {
      final picture =
          '${name}_${width.round()}_${brightness.name}_${direction.name}'
          '_${scale.round()}x';
      testWidgets(picture, (tester) async {
        // Without this, a test draws all shadows with hard edges.
        debugDisableShadows = false;
        try {
          await _open(
            tester,
            name,
            width,
            brightness: brightness,
            direction: direction,
            scale: scale,
          );
          await _save(tester, picture);
        } finally {
          debugDisableShadows = true;
        }
      });
    }

    for (final width in [360.0, 1440.0]) {
      testWidgets('$name at ${width.round()} with the keyboard', (
        tester,
      ) async {
        await _open(tester, name, width);
        final stops = <FocusNode>{};
        final names = <String>[];
        for (var i = 0; i < 200; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final focus = FocusManager.instance.primaryFocus;
          if (focus == null || focus is FocusScopeNode || !stops.add(focus)) {
            break;
          }
          names.add(_nameOfFocus());
        }
        await _rest(tester);
        debugPrint(
          '$name at ${width.round()}, the tab key goes to: '
          '${names.join(' > ')}',
        );
        expect(
          names,
          everyElement(isNotEmpty),
          reason: 'A control without a text needs a semanticLabel.',
        );
      });
    }
  }
}

/// Scrolls to something, and taps on it.
Future<void> tapOn(WidgetTester tester, FinderBase<Element> target) async {
  await tester.ensureVisible(target);
  await _rest(tester);
  await tester.tap(target);
  await _rest(tester);
}

final _frame = GlobalKey();

/// Shows a screen in a window of this [width], and does its steps.
Future<void> _open(
  WidgetTester tester,
  String name,
  double width, {
  Brightness brightness = Brightness.light,
  TextDirection direction = TextDirection.ltr,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, width < 600 ? 780 : 900);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _frame,
      child: StyledApp(
        debugShowCheckedModeBanner: false,
        // For an app without a font of its own.
        theme: const StyledThemeData(textStyle: TextStyle(fontFamily: 'Roboto'))
            .merge(theme),
        darkTheme: darkTheme,
        brightness: brightness,
        builder: (context, child) =>
            Directionality(textDirection: direction, child: child!),
        home: screens[name]!(),
      ),
    ),
  );
  await _rest(tester);
  await steps[name]?.call(tester);
  await _rest(tester);
}

/// Waits until nothing moves any more. Something that loads never comes to an
/// end, so this stops after 3 seconds.
Future<void> _rest(WidgetTester tester) async {
  for (var i = 0; i < 30 && tester.binding.hasScheduledFrame; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _save(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final frame = _frame.currentContext!.findRenderObject()!;
      final image = await (frame as RenderRepaintBoundary).toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File('build/screens/$name.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

/// What a screen reader says about the control that has the focus.
String _nameOfFocus() {
  var node = find.semantics
      .byPredicate(
        (node) => node.flagsCollection.isFocused == ui.Tristate.isTrue,
      )
      .evaluate()
      .firstOrNull;
  while (node != null && node.isMergedIntoParent) {
    node = node.parent;
  }
  final data = node?.getSemanticsData();
  return [
    data?.label,
    data?.value,
    data?.tooltip,
  ].nonNulls.where((text) => text.isNotEmpty).join(', ').replaceAll('\n', ' ');
}

/// Loads the fonts and the icons of the app. Without them, a test draws a box
/// for each letter.
Future<void> _loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = json.decode(await rootBundle.loadString('FontManifest.json'));
  for (final font in fonts as List) {
    final loader = FontLoader((font as Map)['family'] as String);
    for (final file in font['fonts'] as List) {
      loader.addFont(rootBundle.load((file as Map)['asset'] as String));
    }
    await loader.load();
  }
  final folder =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  for (final name in ['Roboto', ...fontsOfTheDevice]) {
    final loader = FontLoader(name);
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File('$folder/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
