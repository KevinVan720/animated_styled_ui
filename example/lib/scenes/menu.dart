import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'scene.dart';

/// A round button that turns into its menu, and back. This is just a
/// [StyledMenuButton.floating].
class MenuScene extends StatefulWidget {
  const MenuScene({super.key});

  @override
  State<MenuScene> createState() => _MenuSceneState();
}

class _MenuSceneState extends State<MenuScene> {
  /// The newest one is the first one.
  final _notes = [
    for (final text in ['Tomato seeds', 'Call Grace', 'Books to give back'])
      _Note(Icons.edit_outlined, text),
  ];

  /// There is a place for so many of them. The one after that closes its place
  /// just as fast as a new one opens its own, so nothing around them moves.
  static const _places = 3;

  static const _kinds = [
    (Icons.edit_outlined, 'Note'),
    (Icons.photo_camera_outlined, 'Photo'),
    (Icons.mic_none, 'Recording'),
    (Icons.brush_outlined, 'Drawing'),
  ];

  void _add(IconData icon, String kind) => setState(() {
    final note = _Note(icon, 'A new ${kind.toLowerCase()}', isNew: true);
    _notes.insert(0, note);
  });

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Notes',
    about: 'Tap the button. It turns into its menu.',
    child: Stack(
      alignment: Alignment.bottomRight,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 76),
          child: Column(
            children: [
              for (final (index, note) in _notes.indexed)
                StyledContainer(
                  key: ObjectKey(note),
                  startsHidden: note.isNew,
                  hidden: index >= _places,
                  onEnd: index < _places
                      ? null
                      : () => setState(() => _notes.remove(note)),
                  style: const Style(
                    motion: StyleMotion.spring(
                      duration: Duration(milliseconds: 460),
                    ),
                    hidden: Style(height: 0, opacity: 0),
                  ),
                  child: StyledListTile(
                    leading: Icon(note.icon),
                    title: Text(note.text),
                  ),
                ),
            ],
          ),
        ),
        StyledMenuButton.floating(
          icon: const Icon(Icons.add, size: 28),
          semanticLabel: 'New',
          items: [
            for (final (icon, label) in _kinds)
              StyledMenuItem(
                label: label,
                icon: Icon(icon),
                onPressed: () => _add(icon, label),
              ),
          ],
          // It keeps the color of the button.
          menuStyle: Style(
            minWidth: 210,
            padding: const EdgeInsets.all(8),
            color: context.accent,
            textStyle: TextStyle(color: context.onAccent),
            motion: const StyleMotion.spring(
              duration: Duration(milliseconds: 460),
              bounce: 0.2,
            ),
          ),
          itemStyle: Style(
            minHeight: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            textStyle: TextStyle(color: context.onAccent),
          ),
        ),
      ],
    ),
  );
}

class _Note {
  _Note(this.icon, this.text, {this.isNew = false});

  final IconData icon;
  final String text;

  /// Whether it has come out of the menu.
  final bool isNew;
}
