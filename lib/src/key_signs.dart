import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawTypeface, rawWithKeySigns;

/// The [style] of some texts with a font for the signs of a keyboard, such as
/// ⌘, behind its own. What is [around] them can have fonts already.
///
/// Few fonts have these signs. A phone or a computer brings one that does, but a
/// browser draws boxes until it has loaded one. So this only changes something
/// there.
TextStyle withKeySigns(TextStyle style, {TextStyle? around}) {
  final fonts = style.fontFamilyFallback ?? around?.fontFamilyFallback;
  final all = rawWithKeySigns(fonts);
  return identical(all, fonts)
      ? style
      : RawTypeface(fallback: all!).apply(style);
}
