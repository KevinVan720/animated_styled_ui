import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../shapes.dart';
import 'scene.dart';

/// Asks how it was. This is a [StyledSegmentedButton] whose indicator has
/// another shape for each option, so it changes on its way there.
class MoodScene extends StatefulWidget {
  const MoodScene({super.key});

  @override
  State<MoodScene> createState() => _MoodSceneState();
}

enum _Mood {
  bright('Bright', Color(0xFFF59E0B)),
  lovely('Lovely', Color(0xFFE11D48)),
  dreamy('Dreamy', Color(0xFF6366F1)),
  cloudy('Cloudy', Color(0xFF64748B)),
  stormy('Stormy', Color(0xFF7C3AED));

  const _Mood(this.label, this.color);

  final String label;
  final Color color;

  ShapeBorder get shape => switch (this) {
    bright => sun(48),
    lovely => heart,
    dreamy => moon,
    cloudy => cloud,
    stormy => bolt,
  };

  /// How large the shape is, compared to a square.
  Size get size => switch (this) {
    lovely => const Size(1, 0.92),
    cloudy => const Size(1.16, 0.75),
    stormy => const Size(0.72, 1),
    _ => const Size.square(1),
  };
}

class _MoodSceneState extends State<MoodScene> {
  _Mood _mood = _Mood.bright;

  @override
  Widget build(BuildContext context) => Scene(
    title: 'How was your day?',
    about: '${_mood.label}. The mark turns into the shape that you choose.',
    child: StyledSegmentedButton(
      options: {
        for (final mood in _Mood.values)
          mood: Semantics(
            label: mood.label,
            child: SizedBox(
              height: 48,
              child: Center(
                child: StyledContainer(
                  style: Style(
                    width: mood.size.width * 22,
                    height: mood.size.height * 22,
                    shape: mood.shape,
                    color: DefaultTextStyle.of(context).style.color!
                        .withValues(alpha: 0.35),
                    // The mark is on top of it then.
                    opacity: mood == _mood ? 0 : 1,
                  ),
                ),
              ),
            ),
          ),
      },
      value: _mood,
      onChanged: (mood) => setState(() => _mood = mood),
      semanticLabel: 'How was your day?',
      style: const Style(width: double.infinity),
      segmentStyle: const Style(padding: EdgeInsets.zero),
      indicatorStyle: Style(
        width: _mood.size.width * 40,
        height: _mood.size.height * 40,
        selfAlignment: Alignment.center,
        shape: _mood.shape,
        color: _mood.color,
        motion: const StyleMotion.spring(
          duration: Duration(milliseconds: 480),
          bounce: 0.3,
        ),
      ),
    ),
  );
}
