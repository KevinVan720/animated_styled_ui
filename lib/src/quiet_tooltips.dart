import 'package:flutter/widgets.dart';

/// Keeps new tooltips away while something is open, such as a menu. They would
/// be in front of it.
class QuietTooltips extends InheritedWidget {
  /// Is around the button that opens something.
  const QuietTooltips({super.key, required this.isQuiet, required super.child});

  /// Whether it is open.
  final bool isQuiet;

  /// Whether no tooltip should appear here.
  static bool isQuietAt(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<QuietTooltips>()?.isQuiet ??
      false;

  @override
  bool updateShouldNotify(QuietTooltips oldWidget) =>
      isQuiet != oldWidget.isQuiet;
}
