import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../cover.dart';
import '../shapes.dart';
import 'scene.dart';

/// One box for whatever is going on right now. Everything has a shape of its own:
/// a sign for the way, a bubble for a message, and a seal at the end.
class IslandScene extends StatefulWidget {
  const IslandScene({super.key});

  @override
  State<IslandScene> createState() => _IslandSceneState();
}

enum _Now {
  timer(Size(148, 48), Color(0xFF17171B), StadiumBorder()),
  song(
    Size(276, 84),
    Color(0xFF17171B),
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(26))),
  ),
  turn(
    Size(232, 72),
    Color(0xFF15803D),
    // Its right corners are cut so far that there is only a tip.
    RectangleShapeBorder(
      borderRadius: BorderRadius.horizontal(
        left: Radius.circular(18),
        right: Radius.elliptical(34, 36),
      ),
      cornerStyles: RectangleCornerStyles.only(
        topRight: CornerStyle.straight,
        bottomRight: CornerStyle.straight,
      ),
    ),
  ),
  message(
    Size(228, 88),
    Color(0xFFFFFFFF),
    BubbleShapeBorder(
      cornerRadius: 22,
      arrowHeight: 14,
      arrowWidth: 24,
      arrowCenterFraction: 0.2,
    ),
  ),
  done(Size(84, 84), Color(0xFF7C3AED), Petals(count: 10, depth: 11));

  const _Now(this.size, this.color, this.shape);

  final Size size;
  final Color color;
  final ShapeBorder shape;
}

class _IslandSceneState extends State<IslandScene>
    with SingleTickerProviderStateMixin {
  static const _each = Duration(milliseconds: 3000);

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: _each * _Now.values.length,
  )..addListener(_look);

  _Now _now = _Now.timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Not for somebody who doesn't want anything to move.
    if (!MediaQuery.disableAnimationsOf(context)) _clock.repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _look() {
    final place = (_clock.value * _Now.values.length + 1e-6).floor();
    final now = _Now.values[place % _Now.values.length];
    if (now != _now) setState(() => _now = now);
  }

  void _next() {
    final isRunning = _clock.isAnimating;
    final next = (_now.index + 1) % _Now.values.length;
    _clock.value = next / _Now.values.length;
    if (isRunning) _clock.repeat();
  }

  @override
  Widget build(BuildContext context) => Scene(
    title: 'What is going on',
    about: 'One box has a shape for everything. Tap it for the next one.',
    picture: StyledContainer(
      style: Style(
        height: 168,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(context.accent, const Color(0xFFFFFFFF), 0.72)!,
            Color.lerp(context.accent, const Color(0xFFFFFFFF), 0.3)!,
          ],
        ),
      ),
      child: Center(
        child: GestureDetector(
          onTap: _next,
          child: StyledContainer(
            style: Style(
              width: _now.size.width,
              height: _now.size.height,
              color: _now.color,
              shape: _now.shape,
              clipBehavior: Clip.antiAlias,
              shadows: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
              motion: const StyleMotion.spring(
                duration: Duration(milliseconds: 560),
                bounce: 0.25,
              ),
            ),
            // It has its size from the start, so no text is wrapped on the way.
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                // One after the other, so nobody has to read both.
                switchInCurve: const Interval(0.45, 1),
                switchOutCurve: const Interval(0.55, 1),
                child: SizedBox.fromSize(
                  key: ValueKey(_now),
                  size: _now.size,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: _ink),
                    child: IconTheme.merge(
                      data: IconThemeData(color: _ink),
                      child: _content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Color get _ink =>
      _now == _Now.message ? const Color(0xFF17171B) : const Color(0xFFFFFFFF);

  Widget get _content => switch (_now) {
    _Now.timer => _Timer(clock: _clock),
    _Now.song => const _Playing(),
    _Now.turn => const _Info(
      padding: EdgeInsets.fromLTRB(18, 0, 44, 0),
      start: Icon(Icons.turn_right, size: 34),
      title: '200 m',
      text: 'then turn right',
    ),
    _Now.message => const _Info(
      // The bubble is above its arrow.
      padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
      start: _Face(),
      title: 'Ada',
      text: 'I am at the door!',
    ),
    _Now.done => const Icon(Icons.check, size: 40),
  };
}

/// The last seconds of a timer.
class _Timer extends StatelessWidget {
  const _Timer({required this.clock});

  final Animation<double> clock;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: clock,
    builder: (context, _) {
      final left = (1 - clock.value * _Now.values.length).clamp(0.0, 1.0);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          StyledProgressRing(
            value: left,
            style: const Style(
              width: 24,
              height: 24,
              color: Color(0x33FFFFFF),
              side: BorderSide(width: 4),
              shape: CircleBorder(),
            ),
            fillStyle: const Style(
              color: Color(0xFFFFB020),
              side: BorderSide(width: 4),
            ),
          ),
          Flexible(
            child: Fitting(
              child: Text(
                '0:0${(left * 3).ceil()}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _Playing extends StatelessWidget {
  const _Playing();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(width: 18),
      SmallCover(song: songs.first, isPlaying: true),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Fitting(
              child: Text(
                songs.first.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const StyledContainer(
              style: Style(height: 14, color: Color(0xFFFB7185)),
              animations: [
                Keyframes(
                  [
                    Style(shape: Wave(line: 3, length: 20)),
                    Style(shape: Wave(line: 3, length: 20, shift: 1)),
                  ],
                  curve: Curves.linear,
                  timeline: StyleTimeline.repeat(Duration(milliseconds: 900)),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(width: 22),
    ],
  );
}

/// A picture with two lines beside it.
class _Info extends StatelessWidget {
  const _Info({
    required this.padding,
    required this.start,
    required this.title,
    required this.text,
  });

  final EdgeInsets padding;
  final Widget start;
  final String title, text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      spacing: 14,
      children: [
        start,
        Expanded(
          child: Fitting(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(text),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _Face extends StatelessWidget {
  const _Face();

  @override
  Widget build(BuildContext context) => const StyledAvatar(
    name: 'Ada',
    style: Style(
      width: 42,
      height: 42,
      color: Color(0xFFFFD84D),
      shape: Petals(count: 8, depth: 5),
      side: BorderSide.none,
      textStyle: TextStyle(color: Color(0xFF17171B)),
    ),
  );
}
