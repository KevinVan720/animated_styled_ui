import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'scene.dart';

/// A round button that a menu grows out of. While it is closed, the menu has the
/// shape, the size and the color of the button, and is behind it.
class MenuScene extends StatefulWidget {
  const MenuScene({super.key});

  @override
  State<MenuScene> createState() => _MenuSceneState();
}

class _MenuSceneState extends State<MenuScene> {
  bool _isOpen = false;
  final _notes = [
    for (final text in ['Tomato seeds', 'Call Grace', 'Books to give back'])
      (key: UniqueKey(), text: text),
  ];

  static const _kinds = [
    (Icons.edit_outlined, 'Note'),
    (Icons.photo_camera_outlined, 'Photo'),
    (Icons.mic_none, 'Recording'),
  ];

  static const _motion = StyleMotion.spring(
    duration: Duration(milliseconds: 460),
    bounce: 0.28,
  );

  void _add(String kind) => setState(() {
    _isOpen = false;
    _notes
      ..insert(0, (key: UniqueKey(), text: 'A new ${kind.toLowerCase()}'))
      ..removeLast();
  });

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Notes',
    about: 'Tap the button. The menu grows out of it.',
    child: Stack(
      alignment: Alignment.bottomRight,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 100),
          child: Column(
            children: [
              for (final note in _notes)
                StyledContainer(
                  key: note.key,
                  startsHidden: true,
                  style: const Style(hidden: Style(height: 0, opacity: 0)),
                  child: StyledListTile(title: Text(note.text)),
                ),
            ],
          ),
        ),
        StyledContainer(
          style: _isOpen ? _open : _closed,
          // It has its own size, even if there isn't enough space for it yet.
          child: OverflowBox(
            fit: OverflowBoxFit.deferToChild,
            minWidth: 0,
            maxWidth: double.infinity,
            minHeight: 0,
            maxHeight: double.infinity,
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
              child: Column(
                children: [
                  for (final (i, (icon, label)) in _kinds.indexed)
                    _item(i, icon, label),
                ],
              ),
            ),
          ),
        ),
        StyledButton.floating(
          onPressed: () => setState(() => _isOpen = !_isOpen),
          semanticLabel: _isOpen ? 'Close' : 'New',
          style: const Style(
            width: 60,
            height: 60,
            padding: EdgeInsets.zero,
            shape: CircleBorder(),
          ),
          icon: StyledContainer(
            style: Style(turns: _isOpen ? 0.375 : 0, motion: _motion),
            child: const Icon(Icons.add, size: 28),
          ),
        ),
      ],
    ),
  );

  Style get _closed => Style(
    width: 60,
    height: 60,
    margin: EdgeInsets.zero,
    color: context.accent,
    shape: const CircleBorder(),
    motion: _motion,
  );

  /// It has the outline and the shadow of all menus in this look.
  Style get _open => (StyledTheme.of(context).popups ?? const Style()).merge(
    Style(
      margin: const EdgeInsets.only(bottom: 72),
      color: context.accent,
      // Its arrow points at the middle of the button.
      shape: const BubbleShapeBorder(
        cornerRadius: 24,
        arrowHeight: 12,
        arrowWidth: 22,
        arrowCenterFraction: 1,
        arrowOffset: -30,
      ),
      motion: _motion,
    ),
  );

  Widget _item(int i, IconData icon, String label) => StyledContainer(
    hidden: !_isOpen,
    style: Style(
      // The one that is closest to the button is the first.
      motion: StyleMotion.spring(
        duration: Duration(milliseconds: 560 - i * 90),
        bounce: 0.2,
      ),
      hidden: const Style(opacity: 0, scale: 0.6, offset: Offset(40, 40)),
    ),
    child: StyledButton.plain(
      onPressed: () => _add(label),
      icon: Icon(icon, size: 20),
      style: Style(
        minWidth: 180,
        minHeight: 44,
        textStyle: TextStyle(color: context.onAccent),
        childAlignment: AlignmentDirectional.centerStart,
      ),
      child: Text(label),
    ),
  );
}
