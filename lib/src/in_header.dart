import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Is around the button beside a title.
///
/// What is below ends at the edge of the page. A button without a box has less
/// space at its sides here, so that its text ends almost there, too.
class InHeader extends InheritedWidget {
  /// Is around that button.
  const InHeader({super.key, required super.child});

  static const _button = Style(
    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
  );

  /// What a button without a box looks like here, without any styles.
  static Style? buttonAt(BuildContext context) =>
      context.getInheritedWidgetOfExactType<InHeader>() == null
      ? null
      : _button;

  @override
  bool updateShouldNotify(InHeader oldWidget) => false;
}
