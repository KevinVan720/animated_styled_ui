import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../play_pause.dart';
import '../shapes.dart';
import 'scene.dart';

/// The weather of a day. All of it is one box that turns from the sun into a
/// cloud, a drop, a lightning and the moon.
class DayScene extends StatefulWidget {
  const DayScene({super.key});

  @override
  State<DayScene> createState() => _DaySceneState();
}

class _DaySceneState extends State<DayScene>
    with SingleTickerProviderStateMixin {
  static const _hours = [
    ('6:00', 'The sun comes up', 9),
    ('10:00', 'Sunny', 17),
    ('13:00', 'Cloudy', 19),
    ('16:00', 'Rain', 15),
    ('19:00', 'Thunder', 13),
    ('23:00', 'A clear night', 8),
  ];

  /// Goes through the day, until somebody does that on their own.
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 15))
        ..addListener(() {
          final hour = (_clock.value * _hours.length).floor();
          final time = hour.clamp(0, _hours.length - 1) / (_hours.length - 1);
          if (time != _time) setState(() => _time = time);
        });

  /// From 0 in the morning to 1 at night.
  double _time = 0;
  bool _isHeld = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Not for somebody who doesn't want anything to move.
    if (!MediaQuery.disableAnimationsOf(context) && !_wasStopped) {
      _clock.repeat();
    }
  }

  bool _wasStopped = false;

  void _run(bool isRunning) => setState(() {
    _wasStopped = !isRunning;
    isRunning ? _clock.repeat() : _clock.stop();
  });

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (hour, weather, degrees) =
        _hours[(_time * (_hours.length - 1)).round()];
    final states = {if (_isHeld) WidgetState.dragged};
    return Scene(
      title: '$hour, $weather, $degrees °C',
      about: 'One box is all of the weather. Drag through the day.',
      picture: StyledContainer(
        value: _time,
        states: states,
        style: const Style(height: 220, clipBehavior: Clip.antiAlias),
        animations: [_along(_skies)],
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final (i, place) in _stars.indexed)
              Align(
                alignment: place,
                child: StyledContainer(
                  value: _time,
                  states: states,
                  style: Style(
                    width: 10 + i % 3 * 5,
                    height: 10 + i % 3 * 5,
                    color: const Color(0xFFFFF7D6),
                    shape: const StarShapeBorder(insetFraction: 0.7),
                    motion: _motion,
                  ),
                  animations: [
                    // They come out one after the other.
                    _along(
                      const [
                        Style(scale: 0, turns: -0.25),
                        Style(scale: 0, turns: -0.25),
                        Style(scale: 1, turns: 0),
                      ],
                      stops: [0, 0.8 + i * 0.02, 0.9 + i * 0.02],
                    ),
                  ],
                ),
              ),
            StyledContainer(
              value: _time,
              states: states,
              style: const Style(motion: _motion),
              animations: [_along(_weathers)],
            ),
          ],
        ),
      ),
      child: Row(
        spacing: 14,
        children: [
          StyledIconButton(
            icon: PlayPause(isPlaying: _clock.isAnimating),
            semanticLabel: _clock.isAnimating ? 'Stop' : 'Play',
            onPressed: () => _run(!_clock.isAnimating),
          ),
          Expanded(
            child: StyledSlider(
              value: _time,
              onChanged: (time) => setState(() => _time = time),
              onChangeStart: (_) => setState(() {
                _isHeld = true;
                _run(false);
              }),
              onChangeEnd: (_) => setState(() => _isHeld = false),
              semanticLabel: 'Time of the day',
              semanticFormatterCallback: (time) =>
                  _hours[(time * (_hours.length - 1)).round()].$1,
            ),
          ),
        ],
      ),
    );
  }

  static const _motion = StyleMotion.spring(
    duration: Duration(milliseconds: 700),
    bounce: 0.25,
  );

  static Keyframes _along(List<Style> frames, {List<double>? stops}) =>
      Keyframes(frames, stops: stops, timeline: const StyleTimeline.value());

  static const _stars = [
    Alignment(-0.75, -0.7),
    Alignment(0.7, -0.75),
    Alignment(-0.5, 0.65),
    Alignment(0.82, 0.2),
    Alignment(0.45, 0.75),
  ];

  static final _skies = [
    for (final (top, bottom) in const [
      (Color(0xFF8B9DF0), Color(0xFFFFB38A)),
      (Color(0xFF38BDF8), Color(0xFFBAE6FD)),
      (Color(0xFF7C9DB8), Color(0xFFCBDCE8)),
      (Color(0xFF3F5872), Color(0xFF86A1B8)),
      (Color(0xFF2B2752), Color(0xFF655B9C)),
      (Color(0xFF0B1033), Color(0xFF2B3576)),
    ])
      Style(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ),
      ),
  ];

  static final _weathers = [
    // Half of it is still below the horizon.
    _weather(120, 120, sun(120), 0xFFFFE08A, 0xFFFF8A5B, at: 100),
    _weather(130, 130, sun(130), 0xFFFFE066, 0xFFFFA62B),
    _weather(160, 104, cloud, 0xFFFFFFFF, 0xFFDDE8F1),
    _weather(86, 118, drop, 0xFFB6E0FF, 0xFF3B82F6),
    _weather(84, 120, bolt, 0xFFFFF3A3, 0xFFFFC22E),
    _weather(112, 112, moon, 0xFFFFFBE6, 0xFFEBDFA8),
  ];

  static Style _weather(
    double width,
    double height,
    ShapeBorder shape,
    int top,
    int bottom, {
    double at = 0,
  }) => Style(
    width: width,
    height: height,
    offset: Offset(0, at),
    shape: shape,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(top), Color(bottom)],
    ),
    shadows: [
      BoxShadow(color: Color(bottom).withValues(alpha: 0.45), blurRadius: 36),
    ],
  );
}
