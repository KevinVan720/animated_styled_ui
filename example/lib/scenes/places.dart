import 'dart:ui' show PointerDeviceKind;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../shapes.dart';
import 'scene.dart';

/// Flowers that open up on their way to the middle. No code follows the list:
/// a [StyleTimeline.view] does.
class PlacesScene extends StatefulWidget {
  const PlacesScene({super.key});

  @override
  State<PlacesScene> createState() => _PlacesSceneState();
}

class _PlacesSceneState extends State<PlacesScene> {
  static const _places = [
    ('The coast', Icons.sailing_outlined, 0xFF7DD3FC, 0xFF0369A1),
    ('The hills', Icons.landscape_outlined, 0xFFBEF264, 0xFF15803D),
    ('The castle', Icons.castle_outlined, 0xFFFDBA74, 0xFFC2410C),
    ('The woods', Icons.forest_outlined, 0xFF6EE7B7, 0xFF0F766E),
    ('The beach', Icons.beach_access_outlined, 0xFFFDE68A, 0xFFDB2777),
    ('The old town', Icons.location_city, 0xFFC4B5FD, 0xFF6D28D9),
    ('The path', Icons.hiking, 0xFFFDA4AF, 0xFFBE123C),
    ('The lake', Icons.kayaking_outlined, 0xFFA5B4FC, 0xFF3730A3),
  ];

  final _pages = PageController(viewportFraction: 0.34, initialPage: 2);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Places nearby',
    about: 'Swipe, or tap a flower. It opens up on its way to the middle.',
    picture: Padding(
      padding: const EdgeInsets.only(top: 20),
      child: SizedBox(
        height: 172,
        child: ScrollConfiguration(
          // A mouse can drag them, too.
          behavior: ScrollConfiguration.of(context)
              .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: PageView.builder(
            controller: _pages,
            itemCount: _places.length,
            // An open one is a bit wider than its page.
            itemBuilder: (context, i) =>
                OverflowBox(minWidth: 160, maxWidth: 160, child: _place(i)),
          ),
        ),
      ),
    ),
  );

  Widget _place(int i) {
    final (name, icon, top, bottom) = _places[i];
    return StyledContainer(
      style: Style(
        width: 76,
        height: 76,
        selfAlignment: Alignment.center,
        textStyle: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontWeight: FontWeight.bold,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(top), Color(bottom)],
        ),
      ),
      animations: [
        _open(
          const Style(shape: Petals(count: 8, depth: 12), turns: 0.125),
          const Style(
            width: 148,
            height: 164,
            turns: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(30)),
            ),
          ),
        ),
      ],
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _pages.animateToPage(
          i,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 34),
            StyledContainer(
              style: const Style(),
              animations: [
                _open(const Style(height: 0, opacity: 0), const Style()),
              ],
              child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }

  /// Goes from one style to the other one and back, on the way through the list.
  static Keyframes _open(Style closed, Style open) => Keyframes(
    [closed, closed, open, closed, closed],
    stops: const [0, 0.22, 0.5, 0.78, 1],
    curve: Curves.easeInOut,
    timeline: const StyleTimeline.view(axis: Axis.horizontal),
  );
}
