import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

/// Configuration shared by all the tests of this package.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Undisposed controllers, animations, images, etc. fail the test that created
  // them. Not in a browser: Flutter itself leaks something there each time that
  // a test looks at the pixels of a widget.
  if (!kIsWeb) LeakTesting.enable();
  LeakTesting.settings = LeakTesting.settings.withIgnored(
    createdByTestHelpers: true,
  );

  // In a browser, the page would be as light or dark as the computer is.
  if (kIsWeb) {
    setUp(() {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    });
  }

  await testMain();
}
