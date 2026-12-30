import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// One component in the gallery, the way an app would use it. None of them has
/// a style of its own, so all of them look as the theme says.
class Demo {
  const Demo(this.name, this.about, this.builder);

  /// What it is called, without the "Styled".
  final String name;

  /// One short sentence that says when to use it.
  final String about;

  final WidgetBuilder builder;
}

/// Remembers a value for a demo, so that somebody can change it.
class Kept<T> extends StatefulWidget {
  const Kept(this.initial, {super.key, required this.builder});

  final T initial;

  final Widget Function(T value, ValueChanged<T> onChanged) builder;

  @override
  State<Kept<T>> createState() => _KeptState<T>();
}

class _KeptState<T> extends State<Kept<T>> {
  late T _value = widget.initial;

  @override
  Widget build(BuildContext context) => widget.builder(_value, (value) {
    // Somebody may have left the page in the meantime.
    if (mounted) setState(() => _value = value);
  });
}

/// Shows a short message.
void say(BuildContext context, String message) =>
    showStyledToast(context: context, message: message);
