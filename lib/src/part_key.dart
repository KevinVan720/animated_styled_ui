import 'package:flutter/widgets.dart';

/// A key for something inside of a component.
///
/// Apps can have the same words and numbers in their own keys. So a test of an
/// app that looks for one of those doesn't find anything of ours.
class PartKey extends ValueKey<Object> {
  /// Creates a key that is the same as others with the same [value].
  const PartKey(super.value);

  /// Whether there can only be one widget with the key that this is for.
  ///
  /// If an app gives something a [GlobalKey] and takes it away from here, it can
  /// be somewhere else already. So it can't stay here until it has faded away.
  static bool isUnique(Key? key) => switch (key) {
    GlobalKey() || PartKey(value: GlobalKey() || (GlobalKey(), _)) => true,
    _ => false,
  };
}
