import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// The title of something, in the look of all other titles. If that changes, or
/// the color of the texts does, this moves there as smoothly as all components.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.size = 17});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: StyledContainer(
      style: Style(
        textStyle: TextStyle(
          color: DefaultTextStyle.of(context).style.color,
          fontSize: size,
          fontWeight: FontWeight.w700,
        ),
      ).merge(StyledTheme.of(context).titles),
      child: Text(text),
    ),
  );
}

/// Some widgets below a title.
class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.about, required this.children});

  final String title;

  /// A sentence below the title.
  final String? about;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Heading(title),
        if (about case final about?) Text(about),
        ...children,
      ],
    ),
  );
}

/// Widgets beside each other, or below if there is no space.
class Items extends StatelessWidget {
  const Items(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );
}
