import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// The title of something. If the color of the texts changes, this moves there
/// as smoothly as all components do.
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
      ),
      child: Text(text),
    ),
  );
}

/// Some widgets below a title.
class Section extends StatelessWidget {
  const Section(this.title, {super.key, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [Heading(title), ...children],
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
