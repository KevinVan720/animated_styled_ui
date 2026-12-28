import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../shapes.dart';
import 'scene.dart';

/// A ticket whose end can be torn off. The edge gets its teeth while a finger
/// pulls.
class TicketScene extends StatefulWidget {
  const TicketScene({super.key});

  @override
  State<TicketScene> createState() => _TicketSceneState();
}

class _TicketSceneState extends State<TicketScene> {
  bool _isTorn = false;

  /// How far a finger has pulled, from 0 to 1. Then the paper gives in.
  double? _pull;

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

  @override
  Widget build(BuildContext context) {
    final pull = _isTorn ? 1.0 : _pull ?? 0;
    final color = context.accent;
    // The paper follows the finger at once, and springs back without it.
    final motion = _pull == null
        ? const StyleMotion.spring(
            duration: Duration(milliseconds: 520),
            bounce: 0.3,
          )
        : const StyleMotion.spring(duration: Duration(milliseconds: 80));
    return Scene(
      title: 'Night train',
      about: _isTorn
          ? 'Have a good trip! Tap the stub to put it back.'
          : 'Pull at the stub, or tap it, to tear it off.',
      child: IconTheme.merge(
        data: IconThemeData(color: context.onAccent),
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 34),
          child: SizedBox(
            height: 128,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StyledContainer(
                    style: Style(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                      color: color,
                      shape: Torn(depth: 7 * pull),
                      textStyle: TextStyle(color: context.onAccent),
                      motion: motion,
                    ),
                    child: _Trip(isStamped: _isTorn),
                  ),
                ),
                GestureDetector(
                  onHorizontalDragUpdate: _onPull,
                  onHorizontalDragEnd: (_) => setState(() => _pull = null),
                  child: StyledContainer(
                    style: Style(
                      width: 84,
                      transformAlignment: Alignment.bottomLeft,
                      offset: _isTorn
                          ? const Offset(4, 26)
                          // There is no gap in between.
                          : Offset(16 * pull - 0.5, 0),
                      turns: _isTorn ? 0.03 : 0.012 * pull,
                      motion: motion,
                    ),
                    child: StyledButton(
                      onPressed: () =>
                          setState(() => _isTorn ? _isTorn = false : _tear()),
                      semanticLabel: _isTorn
                          ? 'Put the stub back'
                          : 'Tear off the stub',
                      style: Style(
                        height: 128,
                        minWidth: 0,
                        padding: EdgeInsets.zero,
                        color: color,
                        side: BorderSide.none,
                        shadows: const [],
                        offset: Offset.zero,
                        textStyle: TextStyle(color: context.onAccent),
                        shape: Torn(isStub: true, depth: 7 * pull),
                        motion: motion,
                      ),
                      child: _Stub(isTorn: _isTorn || pull > 0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
