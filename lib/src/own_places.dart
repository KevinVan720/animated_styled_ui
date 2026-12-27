import 'package:flutter/widgets.dart';

/// Whether the app wants to know how far somebody has scrolled something at
/// this [context]: it has a [PageStorageKey], or something around it has one.
///
/// If that is around a list which it is in, it is only for that list.
bool remembersPlace(BuildContext context) {
  if (context.widget.key is PageStorageKey) return true;
  var isWanted = false;
  context.visitAncestorElements((around) {
    isWanted = around.widget.key is PageStorageKey;
    return !isWanted && around.widget is! Scrollable;
  });
  return isWanted;
}

/// Lets everything in here that scrolls start at its beginning, unless it has a
/// [PageStorageKey] of its own.
///
/// A list with such a key remembers its place. Flutter also gives this place to
/// whatever scrolls in there without a key, for example to the wheels of a time
/// picker. These would then show another time. But it only looks for a key
/// below the closest [PageStorage].
class OwnPlaces extends StatelessWidget {
  /// Creates the surroundings of something that scrolls.
  const OwnPlaces({super.key, required this.child});

  /// What scrolls.
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (PageStorage.maybeOf(context)) {
    final places? => PageStorage(bucket: places, child: child),
    null => child,
  };
}
