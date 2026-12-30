import 'package:animated_styled_ui/src/in_text.dart';
import 'package:animated_styled_ui/src/key_signs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show rawShortcutKeys, rawShortcutLabel;

/// A key of a keyboard, such as in a help or beside an item of a menu.
///
/// ```dart
/// const StyledKbd('Esc')
/// ```
///
/// With [StyledKbd.shortcut], there is a box for each key of a shortcut, in the
/// order and with the names or symbols of the device. A screen reader says all
/// of it at once.
///
/// ```dart
/// const StyledKbd.shortcut(
///   SingleActivator(LogicalKeyboardKey.keyS, control: true),
/// )
/// ```
class StyledKbd extends StatelessWidget {
  /// Creates a key with a [label].
  const StyledKbd(String this.label, {super.key, this.style}) : shortcut = null;

  /// Creates all keys of a [shortcut].
  const StyledKbd.shortcut(
    MenuSerializableShortcut this.shortcut, {
    super.key,
    this.style,
  }) : label = null;

  /// What is on the key.
  final String? label;

  /// The keys to press together.
  final MenuSerializableShortcut? shortcut;

  /// What each key looks like, on top of [StyledThemeData.kbd].
  final Style? style;

  @override
  Widget build(BuildContext context) => GrowsWithText(builder: _build);

  Widget _build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: plainKey(context, base),
      part: (theme) => theme.kbd,
      own: style,
    );
    Widget key(String label) => Part(
      look: look,
      child: Hug(child: Text(label, textDirection: TextDirection.ltr)),
    );
    return switch (shortcut) {
      final shortcut? => Semantics(
        label: rawShortcutLabel(context, shortcut, appleSymbols: false),
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          spacing: 3,
          children: rawShortcutKeys(context, shortcut).map(key).toList(),
        ),
      ),
      null => key(label!),
    };
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(
        DiagnosticsProperty<MenuSerializableShortcut>(
          'shortcut',
          shortcut,
          defaultValue: null,
        ),
      );
  }
}

/// The look of a key without any style. Its [context] is around the key.
Style plainKey(BuildContext context, BaseLook base) => Style(
  minWidth: 22,
  minHeight: 22,
  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
  color: base.tint(0.07),
  shape: base.corners(0.625),
  side: BorderSide(color: base.tint(0.18)),
  textStyle: withKeySigns(
    TextStyle(color: base.tint(0.8), fontSize: 12, height: 1.3),
    around: RestingTextStyle.of(context),
  ),
  motion: base.motion,
);
