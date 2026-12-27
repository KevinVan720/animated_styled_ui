import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Lets something disappear, puts it somewhere else, and shows it again there.
/// This is for everybody who wants less motion.
class Fader {
  /// Creates that for something that can be seen.
  Fader({required TickerProvider vsync})
    : _opacity = AnimationController(vsync: vsync, value: 1);

  final AnimationController _opacity;

  /// How much of it can be seen.
  Animation<double> get opacity => _opacity;

  /// Does a [change] where nobody can see it. All of it takes as long as the
  /// [motion]. If there is another one before that, this one never happens.
  void hideFor(VoidCallback change, StyleMotion motion) {
    final time = timeOf(motion) ~/ 2;
    _opacity
      ..duration = time
      ..reverseDuration = time;
    _opacity.reverse().then((_) {
      change();
      _opacity.forward();
    });
  }

  /// Shows it at once, for example because a finger is on it.
  void show() => _opacity.value = 1;

  /// Has to be called at the end.
  void dispose() => _opacity.dispose();
}
