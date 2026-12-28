import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../landscapes.dart';
import '../shapes.dart';
import 'scene.dart';

/// Small pictures with all kinds of shapes. Each of them opens out of its own
/// one, and goes back into the one that somebody has seen last.
class PostcardsScene extends StatelessWidget {
  const PostcardsScene({super.key});

  static const _pictures = [
    RawViewerImage(
      Landscape(dunes),
      title: 'Dunes',
      caption: 'The sand is still warm.',
    ),
    RawViewerImage(
      Landscape(mountain),
      title: 'The mountain',
      caption: 'We were up before the sun.',
    ),
    RawViewerImage(
      Landscape(lights),
      title: 'Northern lights',
      caption: 'Nobody wanted to go to bed.',
    ),
    RawViewerImage(
      Landscape(lighthouse),
      title: 'The lighthouse',
      caption: 'It has 217 stairs.',
    ),
    RawViewerImage(
      Landscape(farm),
      title: 'The farm',
      caption: 'The best bread of the whole trip.',
    ),
    RawViewerImage(
      Landscape(balloons),
      title: 'Balloons',
      caption: 'Ours was the red one.',
    ),
  ];

  /// What each of them is cut out like.
  static final _styles = [
    Style(shape: sun(96), turns: -0.02),
    const Style(shape: Petals(count: 5, depth: 20), turns: 0.015),
    const Style(
      shape: PolygonShapeBorder(sides: 6, cornerRadius: 12),
      turns: -0.01,
    ),
    // This is a window of a ship.
    const Style(
      shape: CircleBorder(),
      side: BorderSide(color: Color(0xFFD9A441), width: 8),
    ),
    const Style(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(56),
          bottom: Radius.circular(6),
        ),
      ),
      turns: 0.012,
    ),
    Style(shape: balloon, turns: -0.015),
  ];

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Postcards',
    about: 'Tap one, and it opens out of its shape. Then swipe to the others.',
    child: LayoutBuilder(
      builder: (context, constraints) {
        // Three of them are always next to each other.
        final size = min((constraints.maxWidth - 28) / 3, 112.0);
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final (index, style) in _styles.indexed)
              StyledThumbnail(
                images: _pictures,
                index: index,
                style: Style(
                  width: size,
                  height: size,
                  side: const BorderSide(color: Color(0xFFFFFFFF), width: 4),
                  shadows: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                  hovered: const Style(turns: 0),
                ).merge(style),
              ),
          ],
        );
      },
    ),
  );
}
