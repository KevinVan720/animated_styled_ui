import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../section.dart';

/// A card with something in it to try out.
class Scene extends StatelessWidget {
  const Scene({
    super.key,
    required this.title,
    required this.about,
    this.picture,
    this.child,
  });

  final String title;

  /// What somebody can do here, and what happens then.
  final String about;

  /// What goes up to the edges of the card, above its texts.
  final Widget? picture;

  /// What is below the texts.
  final Widget? child;

  @override
  Widget build(BuildContext context) => StyledCard(
    style: const Style(
      width: double.infinity,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?picture,
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Heading(title),
              Text(about),
              if (child case final child?)
                Padding(padding: const EdgeInsets.only(top: 14), child: child),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The colors of the look around it.
extension SceneColors on BuildContext {
  Color get accent => StyledTheme.of(this).accentColor!;

  /// What can be read on the [accent].
  Color get onAccent => accent.computeLuminance() > 0.3
      ? const Color(0xFF17171B)
      : const Color(0xFFFFFFFF);
}
