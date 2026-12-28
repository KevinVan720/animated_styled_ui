import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/widgets.dart';

/// Lets the mentions around a field know its text, and what is behind it. They
/// have to be readable on that.
class MentionsAround extends InheritedWidget {
  /// Creates the surroundings of a field.
  const MentionsAround({
    super.key,
    required this.onField,
    required super.child,
  });

  /// Called while a field in the [child] is built, before its text.
  final void Function(TextEditingController text, BaseLook inField) onField;

  /// Tells the mentions around this [context] about it, if there are any.
  static void tell(
    BuildContext context,
    TextEditingController text,
    BaseLook inField,
  ) => context.getInheritedWidgetOfExactType<MentionsAround>()?.onField(
    text,
    inField,
  );

  @override
  bool updateShouldNotify(MentionsAround oldWidget) => false;
}
