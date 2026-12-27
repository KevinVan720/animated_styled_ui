import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'section.dart';

typedef _Song = ({String title, String artist, int seconds, Style cover});

/// Plays songs that nobody can hear.
class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage>
    with SingleTickerProviderStateMixin {
  static const _songs = <_Song>[
    (
      title: 'Morning Tide',
      artist: 'The Paper Boats',
      seconds: 194,
      cover: Style(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDE68A), Color(0xFFFB7185), Color(0xFF4338CA)],
        ),
        shape: CircleBorder(),
      ),
    ),
    (
      title: 'Glass Garden',
      artist: 'Mina Vale',
      seconds: 221,
      cover: Style(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6EE7B7), Color(0xFF0E7490)],
        ),
        shape: StarShapeBorder(
          corners: 6,
          insetFraction: 0.3,
          cornerRadius: 40,
          insetRadius: 40,
        ),
      ),
    ),
    (
      title: 'Night Train',
      artist: 'Copper & Co.',
      seconds: 176,
      cover: Style(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF312E81), Color(0xFFBE185D), Color(0xFFF59E0B)],
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(36)),
        ),
      ),
    ),
  ];

  late final _position = AnimationController(vsync: this, value: 0.35)
    ..addStatusListener((status) {
      if (status.isCompleted) _isRepeating ? _goTo(_index) : _goTo(_index + 1);
    });
  int _index = 0;
  bool _isPlaying = false, _isRepeating = false, _isShuffled = false;
  final _favorites = {1};
  double _volume = 0.7;

  _Song get _song => _songs[_index];

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _play(bool isPlaying) {
    setState(() => _isPlaying = isPlaying);
    _position.duration = Duration(seconds: _song.seconds);
    isPlaying ? _position.forward() : _position.stop();
  }

  void _goTo(int index) {
    setState(() => _index = index % _songs.length);
    _position.value = 0;
    _play(_isPlaying);
  }

  static String _time(double seconds) =>
      '${seconds ~/ 60}:${(seconds.round() % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            // The next cover grows out of this one.
            Center(
              child: StyledContainer(
                style: const Style(
                  width: 220,
                  height: 220,
                  motion: StyleMotion.spring(
                    duration: Duration(milliseconds: 600),
                    bounce: 0.25,
                  ),
                ).merge(_song.cover).merge(Style(scale: _isPlaying ? 1 : 0.86)),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Heading(_song.title, size: 22),
                      Text(_song.artist),
                    ],
                  ),
                ),
                StyledToggle(
                  selected: _favorites.contains(_index),
                  onChanged: (isFavorite) => setState(() {
                    isFavorite
                        ? _favorites.add(_index)
                        : _favorites.remove(_index);
                  }),
                  semanticLabel: 'Favorite',
                  child: const Icon(Icons.favorite_border),
                ),
              ],
            ),
            ListenableBuilder(
              listenable: _position,
              builder: (context, _) => Column(
                children: [
                  StyledSlider(
                    value: _position.value,
                    onChanged: (value) => _position.value = value,
                    onChangeStart: (_) => _position.stop(),
                    onChangeEnd: (_) => _play(_isPlaying),
                    semanticLabel: 'Position',
                    semanticFormatterCallback: (value) =>
                        _time(value * _song.seconds),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_time(_position.value * _song.seconds)),
                      Text(_time(_song.seconds.toDouble())),
                    ],
                  ),
                ],
              ),
            ),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 12,
              children: [
                StyledToggle(
                  selected: _isShuffled,
                  onChanged: (isShuffled) =>
                      setState(() => _isShuffled = isShuffled),
                  semanticLabel: 'Shuffle',
                  child: const Icon(Icons.shuffle),
                ),
                StyledButton.secondary(
                  onPressed: () => _goTo(_index - 1),
                  semanticLabel: 'Previous song',
                  child: const Icon(Icons.skip_previous),
                ),
                StyledButton(
                  onPressed: () => _play(!_isPlaying),
                  semanticLabel: _isPlaying ? 'Pause' : 'Play',
                  style: const Style(minHeight: 60, minWidth: 76),
                  child: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    size: 30,
                  ),
                ),
                StyledButton.secondary(
                  onPressed: () => _goTo(_index + 1),
                  semanticLabel: 'Next song',
                  child: const Icon(Icons.skip_next),
                ),
                StyledToggle(
                  selected: _isRepeating,
                  onChanged: (isRepeating) =>
                      setState(() => _isRepeating = isRepeating),
                  semanticLabel: 'Repeat',
                  child: const Icon(Icons.repeat),
                ),
              ],
            ),
            Row(
              spacing: 12,
              children: [
                const Icon(Icons.volume_up_outlined),
                Expanded(
                  child: StyledSlider(
                    value: _volume,
                    onChanged: (volume) => setState(() => _volume = volume),
                    semanticLabel: 'Volume',
                  ),
                ),
              ],
            ),
            StyledButton.secondary(
              onPressed: _showSongs,
              child: const Text('All songs'),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _showSongs() async {
    final chosen = await showStyledBottomSheet<int>(
      context: context,
      semanticLabel: 'All songs',
      // A finger can make it higher.
      heightFractions: [0.45, 0.9],
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          const Heading('All songs'),
          for (final (index, song) in _songs.indexed)
            StyledToggle(
              selected: index == _index,
              onChanged: (_) => Navigator.pop(context, index),
              child: Row(
                spacing: 12,
                children: [
                  StyledContainer(
                    style: const Style(width: 40, height: 40).merge(song.cover),
                  ),
                  Expanded(
                    child: Text(
                      '${song.title}\n${song.artist}',
                      textAlign: TextAlign.start,
                    ),
                  ),
                  Text(_time(song.seconds.toDouble())),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen != null && chosen != _index) _goTo(chosen);
  }
}
