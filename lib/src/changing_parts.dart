import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/widgets.dart';

/// A text that can turn into another one. The old one fades out, and its place
/// gets as high as the new one needs, so nothing below it jumps.
///
/// Numbers in it just go on. They can change in each frame, and nobody could
/// read them if each one had to fade in first.
class ChangingText extends StatelessWidget {
  /// Creates a text.
  const ChangingText(
    this.text, {
    super.key,
    this.alignment = AlignmentDirectional.topStart,
  });

  /// What it says.
  final String text;

  /// Where the old one and the new one are in the place.
  final AlignmentGeometry alignment;

  static final _numbers = RegExp(r'\p{Nd}+', unicode: true);

  /// What stays the same in a [text] while only the numbers in it change.
  static String wordsIn(String text) => text.replaceAll(_numbers, '');

  @override
  Widget build(BuildContext context) => Changing(
    value: wordsIn(text),
    alignment: alignment,
    motion: BaseLook.of(context).slowMotion,
    child: Text(text),
  );
}

/// Something that somebody gives to a component, such as an icon. If there is
/// another one instead, the old one fades out.
class ChangingChild extends StatelessWidget {
  /// Shows what is [given], or nothing.
  const ChangingChild({super.key, required this.given, this.child});

  /// What it is.
  final Widget? given;

  /// What it looks like here. Without this, it is just what is [given].
  final Widget? child;

  /// A text just goes on, because it can change in each frame.
  static Object? _valueOf(Widget? widget) => switch (widget) {
    Text(:final key) => (Text, key),
    _ => Changing.valueOf(widget),
  };

  @override
  Widget build(BuildContext context) => Changing(
    value: _valueOf(given),
    motion: BaseLook.of(context).slowMotion,
    child: child ?? given ?? const SizedBox.shrink(),
  );
}
