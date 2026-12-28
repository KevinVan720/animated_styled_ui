import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../shapes.dart';
import 'scene.dart';

/// Somebody buys a ticket: the track closes around its thumb, and that grows
/// into the ticket. Then its end can be torn off. The edge gets its teeth while
/// a finger pulls.
class TicketScene extends StatefulWidget {
  const TicketScene({super.key});

  @override
  State<TicketScene> createState() => _TicketSceneState();
}

class _TicketSceneState extends State<TicketScene> {
  /// Whether somebody has paid, and whether the stub has come out from behind
  /// the ticket.
  bool _isBought = false, _hasStub = false;

  /// Whether the stub is off, and whether the ticket makes room for a new one.
  bool _isTorn = false, _isLeaving = false;

  /// How far a finger has pulled, from 0 to 1. Then the paper gives in.
  double? _pull;

  Timer? _next;

  /// Changes something after a while, or at once for somebody who wants less
  /// motion.
  void _after(int milliseconds, VoidCallback change) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    _next = Timer(
      Duration(milliseconds: isStill ? 0 : milliseconds),
      () => setState(change),
    );
  }

  Future<void> _buy() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    // First, the track closes around the check mark.
    _after(650, () {
      _isBought = true;
      _after(440, () => _hasStub = true);
    });
  }

  void _onPull(DragUpdateDetails details) {
    if (_isTorn) return;
    final pull = (_pull ?? 0) + details.primaryDelta! / 60;
    setState(() {
      _pull = pull.clamp(0, 1);
      if (pull >= 1) _tear();
    });
  }

  void _tear() {
    _isTorn = true;
    _pull = null;
  }

  void _startAgain() {
    _isLeaving = true;
    _after(460, () => _isBought = _hasStub = _isTorn = _isLeaving = false);
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  static const _stubWidth = 84.0;

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Night train',
    about: !_isBought
        ? 'Vienna to Venice, tonight at 22:14.'
        : _isTorn
        ? 'Have a good trip! Tap the stub for another ticket.'
        : 'Pull at the stub, or tap it, to tear it off.',
    child: Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 34),
      child: SizedBox(
        height: 128,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - _stubWidth;
            return Stack(
              alignment: Alignment.center,
              children: [
                // This is where the ticket will be.
                for (final isStub in const [false, true])
                  Positioned.fill(
                    left: isStub ? width : 0,
                    right: isStub ? 0 : _stubWidth,
                    child: StyledContainer(
                      style: Style(
                        color: context.accent.withValues(alpha: 0.09),
                        shape: Torn(isStub: isStub),
                      ),
                    ),
                  ),
                if (_isBought) ...[
                  if (_hasStub) Positioned(right: 0, child: _stub(context)),
                  _trip(context, width),
                ] else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _track(context),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _track(BuildContext context) => StyledSlideToConfirm(
    label: 'Slide to pay €49',
    doneLabel: 'Paid',
    onConfirm: _buy,
    style: const Style(
      shape: StadiumBorder(),
      selected: Style(width: 52),
      motion: StyleMotion.spring(duration: Duration(milliseconds: 380)),
      // It opens where the last ticket was.
      hidden: Style(width: 52, height: 52),
    ),
    fillStyle: const Style(shape: StadiumBorder()),
    thumbStyle: Style(
      width: 44,
      color: context.accent,
      side: BorderSide.none,
      shadows: const [],
      shape: const CircleBorder(),
      textStyle: TextStyle(color: context.onAccent),
    ),
  );

  Widget _trip(BuildContext context, double width) => StyledContainer(
    hidden: _isLeaving,
    style: Style(
      width: width,
      height: 128,
      margin: const EdgeInsets.only(right: _stubWidth),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      color: context.accent,
      shape: Torn(depth: 7 * _depth),
      clipBehavior: Clip.antiAlias,
      textStyle: TextStyle(color: context.onAccent),
      motion: _motion,
      // This is the thumb of the track, so it grows out of that.
      hidden: const Style(
        width: 44,
        height: 44,
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        shape: CircleBorder(),
      ),
    ),
    child: IconTheme.merge(
      data: IconThemeData(color: context.onAccent),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Center(
            child: StyledContainer(
              style: Style(opacity: 0),
              animations: [
                Keyframes([Style(opacity: 1), Style(opacity: 0)]),
              ],
              child: StyledGlyph(RawGlyph.check, size: 16),
            ),
          ),
          StyledContainer(
            hidden: _isLeaving,
            startsHidden: false,
            style: const Style(hidden: Style(opacity: 0)),
            animations: const [
              Keyframes(
                [Style(opacity: 0), Style()],
                timeline: StyleTimeline.time(
                  Duration(milliseconds: 240),
                  delay: Duration(milliseconds: 160),
                ),
              ),
            ],
            child: _Trip(isStamped: _isTorn),
          ),
        ],
      ),
    ),
  );

  double get _depth => _isTorn ? 1 : _pull ?? 0;

  /// The paper follows a finger at once, and swings when it is off.
  StyleMotion get _motion => _pull != null
      ? const StyleMotion.spring(duration: Duration(milliseconds: 80))
      : _isTorn && !_isLeaving
      ? const StyleMotion.spring(
          duration: Duration(milliseconds: 520),
          bounce: 0.3,
        )
      : const StyleMotion.spring(duration: Duration(milliseconds: 420));

  Widget _stub(BuildContext context) => GestureDetector(
    onHorizontalDragUpdate: _onPull,
    onHorizontalDragEnd: (_) => setState(() => _pull = null),
    child: StyledContainer(
      hidden: _isLeaving,
      style: Style(
        width: _stubWidth,
        transformAlignment: Alignment.bottomLeft,
        offset: _isTorn
            ? const Offset(0, 28)
            // There is no gap in between.
            : Offset(16 * _depth - 0.5, 0),
        turns: _isTorn ? 0.024 : 0.012 * _depth,
        motion: _motion,
        // It comes out from behind the ticket, and falls down in the end.
        hidden: _isLeaving
            ? const Style(offset: Offset(18, 90), turns: 0.1, opacity: 0)
            : const Style(offset: Offset(-_stubWidth, 0)),
      ),
      child: StyledButton(
        onPressed: () => setState(_isTorn ? _startAgain : _tear),
        semanticLabel: _isTorn ? 'Buy another ticket' : 'Tear off the stub',
        style: Style(
          height: 128,
          minWidth: 0,
          padding: EdgeInsets.zero,
          color: context.accent,
          side: BorderSide.none,
          shadows: const [],
          offset: Offset.zero,
          textStyle: TextStyle(color: context.onAccent),
          shape: Torn(isStub: true, depth: 7 * _depth),
          motion: _motion,
        ),
        child: _Stub(isTorn: _depth > 0),
      ),
    ),
  );
}

/// What it says on the ticket.
class _Trip extends StatelessWidget {
  const _Trip({required this.isStamped});

  final bool isStamped;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: AlignmentDirectional.centerStart,
    children: [
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Fitting(child: Text('Vienna'))),
          Flexible(
            child: Fitting(
              child: Row(
                spacing: 6,
                children: [
                  Icon(Icons.nights_stay_outlined, size: 16),
                  Text('22:14'),
                ],
              ),
            ),
          ),
          Flexible(child: Fitting(child: Text('Venice'))),
        ],
      ),
      // Somebody has checked it.
      PositionedDirectional(
        end: 0,
        child: StyledContainer(
          hidden: !isStamped,
          style: Style(
            width: 72,
            height: 72,
            turns: -0.06,
            side: BorderSide(color: context.onAccent, width: 3),
            shape: const Petals(count: 12, depth: 6),
            motion: const StyleMotion.spring(
              duration: Duration(milliseconds: 380),
            ),
            hidden: const Style(opacity: 0, scale: 2.4, turns: 0.1),
          ),
          child: const Icon(Icons.check, size: 32),
        ),
      ),
    ],
  );
}

/// The end of the ticket, with a line of dots where it can be torn off.
class _Stub extends StatelessWidget {
  const _Stub({required this.isTorn});

  final bool isTorn;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Center(child: _Bars()),
      Positioned(
        left: 0,
        top: 14,
        bottom: 14,
        child: StyledContainer(
          hidden: isTorn,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 11; i++)
                Container(
                  width: 1.5,
                  height: 4.5,
                  color: context.onAccent.withValues(alpha: 0.7),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// The lines that a machine can read.
class _Bars extends StatelessWidget {
  const _Bars();

  static const _widths = [3, 1, 2, 1, 4, 1, 1, 3, 2, 1, 3, 1, 2];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 36,
    height: 92,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, width) in _widths.indexed)
          Expanded(
            flex: width,
            child: i.isEven
                ? ColoredBox(color: DefaultTextStyle.of(context).style.color!)
                : const SizedBox(),
          ),
      ],
    ),
  );
}
