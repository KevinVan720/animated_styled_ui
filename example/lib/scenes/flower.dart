import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../shapes.dart';
import 'scene.dart';

/// Some colors to choose from, as the petals of a flower. While it is closed, all
/// of them are folded behind its middle.
class FlowerScene extends StatefulWidget {
  const FlowerScene({super.key});

  @override
  State<FlowerScene> createState() => _FlowerSceneState();
}

class _FlowerSceneState extends State<FlowerScene> {
  static const _colors = {
    'Poppy': Color(0xFFE11D48),
    'Marigold': Color(0xFFF97316),
    'Sunflower': Color(0xFFFACC15),
    'Fern': Color(0xFF16A34A),
    'Cornflower': Color(0xFF2563EB),
    'Iris': Color(0xFF7C3AED),
  };

  bool _isOpen = false;
  String _color = 'Marigold';

  @override
  Widget build(BuildContext context) => Scene(
    title: _color,
    about: 'Tap the flower, and pick a petal.',
    child: SizedBox(
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (i, name) in _colors.keys.indexed) _petal(i, name),
          StyledButton(
            onPressed: () => setState(() => _isOpen = !_isOpen),
            semanticLabel: _isOpen ? 'Close the flower' : 'Choose a color',
            style: Style(
              width: _isOpen ? 58 : 104,
              height: _isOpen ? 58 : 104,
              padding: EdgeInsets.zero,
              color: _isOpen ? const Color(0xFFFFF7D6) : _colors[_color],
              side: BorderSide.none,
              shadows: const [],
              shape: Petals(count: 6, depth: _isOpen ? 0 : 26),
              textStyle: const TextStyle(color: Color(0xFF713F12)),
              motion: const StyleMotion.spring(
                duration: Duration(milliseconds: 520),
                bounce: 0.25,
              ),
            ),
            child: StyledContainer(
              hidden: !_isOpen,
              style: const Style(hidden: Style(scale: 0, turns: -0.25)),
              child: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    ),
  );

  /// A petal is a drop whose tip is close to the middle of the flower. They open
  /// like a fan.
  Widget _petal(int i, String name) => StyledContainer(
    style: Style(
      offset: const Offset(0, 71),
      transformAlignment: const Alignment(0, -1.87),
      turns: _isOpen ? i / _colors.length : 0,
      scale: _isOpen ? 1 : 0.4,
      opacity: _isOpen ? 1 : 0,
      motion: StyleMotion.spring(
        duration: Duration(milliseconds: 420 + 60 * i),
        bounce: 0.2,
      ),
    ),
    child: ExcludeFocus(
      excluding: !_isOpen,
      child: IgnorePointer(
        ignoring: !_isOpen,
        child: StyledButton(
          onPressed: () => setState(() {
            _color = name;
            _isOpen = false;
          }),
          semanticLabel: name,
          style: Style(
            width: 56,
            height: 76,
            padding: EdgeInsets.zero,
            color: _colors[name],
            side: BorderSide.none,
            shadows: const [],
            shape: drop,
            hovered: const Style(scale: 1.08),
          ),
          child: const SizedBox(),
        ),
      ),
    ),
  );
}
