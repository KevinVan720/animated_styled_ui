import 'package:flutter/widgets.dart';

/// What a screen reader says for the content of a button: a [label] of the app,
/// or else the texts that are in it.
///
/// `RawButton` has a parameter for that, too. But if a label came or went there,
/// everything in the button would start again, and lose its state.
class SaidAs extends StatelessWidget {
  /// Creates the content of a button.
  const SaidAs(this.label, {super.key, required this.child});

  /// What the screen reader says. Without one, it reads the [child].
  final String? label;

  /// What is in the button.
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(label: label, excludeSemantics: label != null, child: child);
}
