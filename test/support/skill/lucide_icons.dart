import 'package:flutter/widgets.dart';

/// A few icons of `package:lucide_icons_flutter`, which the skill uses. All of
/// them would be a lot to download for the tests.
abstract final class LucideIcons {
  static const plus = IconData(57661, fontFamily: _family, fontPackage: _from);
  static const trash2 = IconData(
    57742,
    fontFamily: _family,
    fontPackage: _from,
  );
  static const receiptText = IconData(
    58796,
    fontFamily: _family,
    fontPackage: _from,
  );

  static const wallet = IconData(
    57860,
    fontFamily: _family,
    fontPackage: _from,
  );
  static const mapPin = IconData(
    57617,
    fontFamily: _family,
    fontPackage: _from,
  );

  static const _family = 'Lucide', _from = 'lucide_icons_flutter';
}
