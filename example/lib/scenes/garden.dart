import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../shapes.dart';
import 'scene.dart';

/// Plants on a board. Each of them turns into what it is in its column: a seed,
/// a bud, or a flower.
class GardenScene extends StatefulWidget {
  const GardenScene({super.key});

  @override
  State<GardenScene> createState() => _GardenSceneState();
}

/// How far a plant is.
enum _Stage {
  seed('Seeds'),
  bud('Buds'),
  flower('Flowers');

  const _Stage(this.column);

  final String column;
}

enum _Plant {
  poppy('Poppy', Color(0xFFE5484D), Petals(count: 5, depth: 13)),
  cosmos('Cosmos', Color(0xFFEC6CB9), Petals(count: 8, depth: 10)),
  aster('Aster', Color(0xFF8B5CF6), Petals(count: 14, depth: 7)),
  buttercup('Buttercup', Color(0xFFF5B301), Petals(count: 6, depth: 12));

  const _Plant(this.label, this.color, this.flower);

  final String label;
  final Color color;
  final Petals flower;
}

class _GardenSceneState extends State<GardenScene>
    with SingleTickerProviderStateMixin {
  final _plants = {
    _Stage.seed: [_Plant.cosmos, _Plant.buttercup],
    _Stage.bud: [_Plant.aster],
    _Stage.flower: [_Plant.poppy],
  };

  /// The plant that somebody has moved, and what it was before.
  (_Plant, _Stage)? _moved;

  /// How far that one has grown.
  late final _growth = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  void _onMove(RawBoardMove<_Plant> move) {
    final from = move.from.column as _Stage;
    setState(() {
      _plants[from]!.removeAt(move.from.index);
      _plants[move.to.column]!.insert(move.to.index, move.item);
      _moved = (move.item, from);
    });
    _growth.forward(from: 0);
  }

  @override
  void dispose() {
    _growth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Garden',
    about: 'Drag a seed to the flowers, and see it grow.',
    child: SizedBox(
      height: 288,
      child: StyledBoard<_Plant>(
        semanticLabel: 'Garden',
        columnWidth: 88,
        columns: [
          for (final stage in _Stage.values)
            RawBoardColumn(
              id: stage,
              label: stage.column,
              items: _plants[stage]!,
            ),
        ],
        labelOf: (plant) => plant.label,
        onMove: _onMove,
        columnStyle: const Style(
          margin: EdgeInsets.symmetric(horizontal: 4),
          padding: EdgeInsets.fromLTRB(6, 2, 6, 6),
        ),
        headerStyle: const Style(
          padding: EdgeInsetsDirectional.fromSTEB(10, 6, 6, 4),
          textStyle: TextStyle(fontSize: 13),
        ),
        itemStyle: const Style(padding: EdgeInsets.fromLTRB(6, 8, 6, 6)),
        itemBuilder: (context, plant) => _PlantCard(
          plant: plant,
          stage: _Stage.values.firstWhere(
            (stage) => _plants[stage]!.contains(plant),
          ),
          last: switch (_moved) {
            (final moved, final last) when moved == plant => last,
            _ => null,
          },
          growth: _growth,
        ),
      ),
    ),
  );
}

class _PlantCard extends StatelessWidget {
  const _PlantCard({
    required this.plant,
    required this.stage,
    required this.last,
    required this.growth,
  });

  final _Plant plant;
  final _Stage stage;
  final _Stage? last;

  /// While a card lands, the board shows it twice: in its place, and on its way
  /// there. Both of them follow this, so the plant only grows once.
  final Animation<double> growth;

  static const _green = Color(0xFF3F9B4B);

  /// What the head of the plant looks like.
  Style _head(_Stage stage) => switch (stage) {
    _Stage.seed => Style(
      width: 17,
      height: 22,
      color: const Color(0xFF8A5A3B),
      turns: 0.09,
      shape: drop,
    ),
    _Stage.bud => Style(
      width: 25,
      height: 34,
      margin: const EdgeInsets.only(bottom: 25),
      color: Color.lerp(plant.color, _green, 0.3),
      turns: 0,
      shape: drop,
    ),
    _Stage.flower => Style(
      width: 52,
      height: 52,
      margin: const EdgeInsets.only(bottom: 21),
      color: plant.color,
      turns: 0.1,
      shape: plant.flower,
    ),
  };

  /// It ends in the middle of the head.
  Style _stem(_Stage stage) => Style(
    width: 3.5,
    height: switch (stage) {
      _Stage.seed => 0,
      _Stage.bud => 35,
      _Stage.flower => 45,
    },
    color: _green,
  );

  /// A leaf on the [side] of the stem: -1 is on the left, and 1 on the right.
  Style _leaf(_Stage stage, int side) => Style(
    width: 10,
    height: 18,
    color: _green,
    turns: side * 0.14,
    transformAlignment: Alignment.bottomCenter,
    shape: drop,
    scale: switch (stage) {
      _Stage.seed => 0,
      _Stage.bud => 0.7,
      _Stage.flower => 1,
    },
  );

  Style _middle(_Stage stage) => Style(
    width: 14,
    height: 14,
    color: const Color(0xFFFFE27A),
    shape: const CircleBorder(),
    scale: stage == _Stage.flower ? 1 : 0,
  );

  @override
  Widget build(BuildContext context) {
    /// It grows from what it was before.
    Widget part(Style Function(_Stage stage) of, {Widget? child}) =>
        StyledContainer(
          style: of(stage),
          animations: [
            if (last case final last? when last != stage)
              Keyframes(
                [of(last), of(stage)],
                curve: Curves.easeOutBack,
                timeline: StyleTimeline.animation(growth),
              ),
          ],
          child: child,
        );

    return Column(
      spacing: 4,
      children: [
        SizedBox(
          height: 74,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              for (final side in const [-1, 1])
                Transform.translate(
                  offset: Offset(side * 2, -1),
                  child: part((stage) => _leaf(stage, side)),
                ),
              part(_stem),
              part(_head, child: Center(child: part(_middle))),
            ],
          ),
        ),
        Fitting(child: Text(plant.label)),
      ],
    );
  }
}
