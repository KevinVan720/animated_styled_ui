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
              // A text that changes can need more space than before.
              AnimatedSize(
                // It always takes some time, because Flutter has a problem with
                // one that doesn't.
                duration: MediaQuery.disableAnimationsOf(context)
                    ? const Duration(microseconds: 1)
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional.topStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [
                        // A long title gets smaller, but its line doesn't.
                        const ExcludeSemantics(child: Heading('')),
                        Fitting(child: Heading(title)),
                      ],
                    ),
                    Text(about),
                  ],
                ),
              ),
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

/// Makes a text smaller if the letters of the device are too large for a box
/// whose size is part of the picture.
class Fitting extends StatelessWidget {
  const Fitting({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: child,
  );
}
