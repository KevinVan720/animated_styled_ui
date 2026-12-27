import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'shapes.dart';

/// Something to listen to, and what its cover looks like.
class Song {
  const Song({
    required this.title,
    required this.artist,
    required this.seconds,
    required this.cover,
    required this.beat,
    required this.dance,
    this.stops,
  });

  final String title;
  final String artist;
  final int seconds;
  final Style cover;

  /// How long one round of the [dance] is.
  final Duration beat;

  /// What the cover looks like on the way, while the song plays.
  final List<Style> dance;
  final List<double>? stops;

  Keyframes dancing({Duration delay = Duration.zero}) => Keyframes(
    dance,
    stops: stops,
    curve: Curves.easeInOut,
    timeline: StyleTimeline.repeat(beat, delay: delay),
  );
}

final songs = [
  Song(
    title: 'Morning Tide',
    artist: 'The Paper Boats',
    seconds: 194,
    cover: _cover(const Petals(count: 12, depth: 0), const [
      Color(0xFFFDE68A),
      Color(0xFFFB7185),
      Color(0xFF4338CA),
    ]),
    // The rays of the sun wander around it.
    beat: const Duration(milliseconds: 1900),
    dance: const [
      Style(shape: Petals(count: 12, depth: 0)),
      Style(shape: Petals(count: 12, depth: 26, shift: 0.5)),
      Style(shape: Petals(count: 12, depth: 0, shift: 1)),
    ],
  ),
  Song(
    title: 'Glass Garden',
    artist: 'Mina Vale',
    seconds: 221,
    cover: _cover(const Petals(count: 6, depth: 34), const [
      Color(0xFF6EE7B7),
      Color(0xFF0E7490),
    ]),
    beat: const Duration(milliseconds: 2600),
    dance: const [
      Style(shape: Petals(count: 6, depth: 34)),
      Style(shape: Petals(count: 6, depth: 62, shift: 0.5), scale: 1.04),
      Style(shape: Petals(count: 6, depth: 34, shift: 1)),
    ],
  ),
  Song(
    title: 'Night Train',
    artist: 'Copper & Co.',
    seconds: 176,
    cover: _cover(_leaf(34, 34), const [
      Color(0xFF312E81),
      Color(0xFFBE185D),
      Color(0xFFF59E0B),
    ]),
    // It leans to one side, and to the other one.
    beat: const Duration(milliseconds: 2200),
    dance: [
      Style(shape: _leaf(34, 34)),
      Style(shape: _leaf(110, 34), turns: 0.02),
      Style(shape: _leaf(34, 34)),
      Style(shape: _leaf(34, 110), turns: -0.02),
      Style(shape: _leaf(34, 34)),
    ],
  ),
  Song(
    title: 'Paper Moon',
    artist: 'Ida and the Owls',
    seconds: 203,
    cover: _cover(moon, const [
      Color(0xFFFEF9C3),
      Color(0xFFA5B4FC),
      Color(0xFF6366F1),
    ]),
    // Full, and new again.
    beat: const Duration(milliseconds: 3200),
    dance: [
      Style(shape: moon),
      const Style(shape: CircleBorder()),
      Style(shape: moon),
    ],
  ),
  Song(
    title: 'Slow Heart',
    artist: 'June Rivera',
    seconds: 247,
    cover: _cover(heart, const [
      Color(0xFFFDA4AF),
      Color(0xFFE11D48),
      Color(0xFF881337),
    ]).merge(const Style(height: 204)),
    // Two beats, and a rest.
    beat: const Duration(milliseconds: 1100),
    dance: const [
      Style(),
      Style(scale: 1.1),
      Style(),
      Style(scale: 1.06),
      Style(),
      Style(),
    ],
    stops: const [0, 0.14, 0.28, 0.42, 0.58, 1],
  ),
];

Style _cover(ShapeBorder shape, List<Color> colors) => Style(
  width: 220,
  height: 220,
  shape: shape,
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: colors,
  ),
);

/// A square with one radius at two corners across from each other, and another
/// one at the other two.
RoundedRectangleBorder _leaf(double a, double b) => RoundedRectangleBorder(
  borderRadius: BorderRadius.only(
    topLeft: Radius.circular(a),
    topRight: Radius.circular(b),
    bottomRight: Radius.circular(a),
    bottomLeft: Radius.circular(b),
  ),
);

/// The cover of a song. The next one grows out of it, and it dances while the
/// song plays.
class Cover extends StatelessWidget {
  const Cover({super.key, required this.song, required this.isPlaying});

  final Song song;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 256,
    child: Stack(
      alignment: Alignment.center,
      children: [
        // Its echoes are the same box, only larger, paler and a bit later.
        for (var echo = 2; echo >= 0; echo--)
          StyledContainer(
            style: song.cover.merge(
              Style(
                scale: isPlaying ? 0.92 + echo * 0.12 : 0.86,
                opacity: echo == 0 ? 1 : (isPlaying ? 0.34 / echo : 0),
                motion: StyleMotion.spring(
                  duration: Duration(milliseconds: 600 + echo * 220),
                  bounce: 0.25,
                ),
              ),
            ),
            animations: [
              if (isPlaying)
                song.dancing(delay: Duration(milliseconds: echo * 130)),
            ],
          ),
      ],
    ),
  );
}

/// The same for a list of songs.
class SmallCover extends StatelessWidget {
  const SmallCover({super.key, required this.song, required this.isPlaying});

  final Song song;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: FittedBox(
      child: StyledContainer(
        style: song.cover,
        animations: [if (isPlaying) song.dancing()],
      ),
    ),
  );
}
