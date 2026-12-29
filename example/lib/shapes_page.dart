import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'scenes/day.dart';
import 'scenes/flower.dart';
import 'scenes/garden.dart';
import 'scenes/island.dart';
import 'scenes/letters.dart';
import 'scenes/loading.dart';
import 'scenes/menu.dart';
import 'scenes/mood.dart';
import 'scenes/parts.dart';
import 'scenes/places.dart';
import 'scenes/postcards.dart';
import 'scenes/ticket.dart';

/// Shapes that say something: each of them turns into another one when
/// something happens.
class ShapesPage extends StatelessWidget {
  const ShapesPage({super.key});

  /// What is in each column, for one, two and three of them.
  static const _columns = <List<List<Widget>>>[
    [
      [
        DayScene(),
        MenuScene(),
        LettersScene(),
        PostcardsScene(),
        IslandScene(),
        TicketScene(),
        GardenScene(),
        MoodScene(),
        FlowerScene(),
        PlacesScene(),
        PartsScene(),
        LoadingScene(),
      ],
    ],
    [
      [
        DayScene(),
        MenuScene(),
        TicketScene(),
        MoodScene(),
        PlacesScene(),
        LoadingScene(),
      ],
      [
        LettersScene(),
        PostcardsScene(),
        IslandScene(),
        GardenScene(),
        FlowerScene(),
        PartsScene(),
      ],
    ],
    [
      [DayScene(), MenuScene(), TicketScene(), LoadingScene()],
      [LettersScene(), PostcardsScene(), PlacesScene(), PartsScene()],
      [GardenScene(), MoodScene(), IslandScene(), FlowerScene()],
    ],
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = _columns[(constraints.maxWidth ~/ 380).clamp(1, 3) - 1];
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: columns.length * 430),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 20,
              children: [
                for (final column in columns)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 20,
                      children: [
                        for (final (i, scene) in column.indexed)
                          _entrance(scene, i),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// Lets a card come in as soon as somebody can see it. At the start, that are
  /// a few of them, which come one after the other.
  Widget _entrance(Widget card, int place) => StyledContainer(
    animations: [
      Keyframes(
        const [Style(opacity: 0, offset: Offset(0, 48)), Style()],
        curve: Curves.easeOutCubic,
        timeline: StyleTimeline.time(
          const Duration(milliseconds: 450),
          delay: Duration(milliseconds: place < 3 ? 80 * place : 0),
        ),
      ),
    ],
    child: card,
  );
}
