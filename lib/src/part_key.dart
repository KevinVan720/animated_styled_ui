import 'package:flutter/foundation.dart';

/// A key for something inside of a component.
///
/// Apps can have the same words and numbers in their own keys. So a test of an
/// app that looks for one of those doesn't find anything of ours.
class PartKey extends ValueKey<Object> {
  /// Creates a key that is the same as others with the same [value].
  const PartKey(super.value);
}
