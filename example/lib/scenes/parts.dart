import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../heart_icon.dart';
import '../shapes.dart';
import 'scene.dart';

/// Components of the package that only have other shapes.
class PartsScene extends StatefulWidget {
  const PartsScene({super.key});

  @override
  State<PartsScene> createState() => _PartsSceneState();
}

class _PartsSceneState extends State<PartsScene> {
  bool _isNight = false, _isLiked = false, _isWatered = false;
  double _water = 0.4;

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Small parts',
    about: 'A switch, a slider, a checkbox and a toggle, each with a style.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _row(
          _isNight ? 'Good night' : 'Good morning',
          StyledSwitch(
            value: _isNight,
            onChanged: (isNight) => setState(() => _isNight = isNight),
            semanticLabel: 'Night',
            style: const Style(
              width: 72,
              height: 38,
              padding: EdgeInsets.all(5),
              shape: StadiumBorder(),
              side: BorderSide.none,
              color: Color(0xFF7DD3FC),
              selected: Style(color: Color(0xFF1E1B4B)),
            ),
            thumbStyle: Style(
              width: 28,
              height: 28,
              color: const Color(0xFFFFD84D),
              shape: sun(28),
              side: BorderSide.none,
              motion: const StyleMotion.spring(
                duration: Duration(milliseconds: 500),
                bounce: 0.3,
              ),
              selected: Style(color: const Color(0xFFF3EBC8), shape: moon),
            ),
          ),
        ),
        _row(
          '${(_water * 500).round()} ml',
          SizedBox(
            width: 170,
            child: StyledSlider(
              value: _water,
              onChanged: (water) => setState(() => _water = water),
              semanticLabel: 'Water',
              semanticFormatterCallback: (water) =>
                  '${(water * 500).round()} milliliters',
              style: const Style(
                height: 10,
                color: Color(0x333B82F6),
                shape: StadiumBorder(),
                side: BorderSide.none,
              ),
              fillStyle: const Style(
                color: Color(0xFF3B82F6),
                shape: StadiumBorder(),
                side: BorderSide.none,
              ),
              // A drop, as long as somebody holds it.
              thumbStyle: Style(
                width: 26,
                height: 26,
                color: const Color(0xFF2563EB),
                shape: const CircleBorder(),
                side: BorderSide.none,
                pressed: Style(
                  width: 34,
                  height: 46,
                  shape: drop,
                  offset: const Offset(0, -10),
                ),
              ),
            ),
          ),
        ),
        _row(
          'Watered today',
          StyledCheckbox(
            value: _isWatered,
            onChanged: (isWatered) => setState(() => _isWatered = isWatered),
            semanticLabel: 'Watered today',
            style: const Style(
              width: 30,
              height: 30,
              shape: Petals(count: 8, depth: 0),
              selected: Style(
                color: Color(0xFF16A34A),
                side: BorderSide(color: Color(0xFF16A34A), width: 2),
                shape: Petals(count: 8, depth: 4),
              ),
            ),
          ),
        ),
        _row(
          _isLiked ? 'It likes you, too' : 'My favorite',
          StyledToggle(
            selected: _isLiked,
            onChanged: (isLiked) => setState(() => _isLiked = isLiked),
            semanticLabel: 'My favorite',
            child: HeartIcon(isFull: _isLiked),
          ),
        ),
      ],
    ),
  );

  Widget _row(String label, Widget part) => Row(
    children: [
      Expanded(child: ExcludeSemantics(child: Text(label))),
      part,
    ],
  );
}
