import 'dart:math' show max;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The room for something that comes and goes, so that nothing around it jumps.
///
/// This doesn't cut anything off. So what is in there has to get smaller or fade
/// at the same time.
class Room extends StatefulWidget {
  /// Creates the room for a [child].
  const Room({
    super.key,
    required this.isOpen,
    this.startsClosed = false,
    this.share = 1,
    this.alignment = Alignment.center,
    required this.motion,
    this.child,
  });

  /// Whether the [child] is here to stay. Otherwise, it is on its way out.
  final bool isOpen;

  /// Whether the [child] has only come now.
  final bool startsClosed;

  /// How much of the width of the [child] there is room for. The rest of it is
  /// on top of something else.
  final double share;

  /// Where the [child] is in the room.
  final AlignmentGeometry alignment;

  /// How the room opens and closes.
  final StyleMotion? motion;

  /// What comes and goes. Without anything, there is no room.
  final Widget? child;

  @override
  State<Room> createState() => _RoomState();
}

class _RoomState extends State<Room> with SingleTickerProviderStateMixin {
  /// How much of the width and of the height there is room for.
  late final _shares = Glide(
    vsync: this,
    places: widget.startsClosed ? const [0, 0] : _goal,
    padding: EdgeInsets.zero,
  );

  List<double> get _goal {
    // Whoever wants less motion sees something fade in its place.
    final isOpen = widget.isOpen || !canSlide(context);
    return widget.child == null || !isOpen ? const [0, 0] : [widget.share, 1];
  }

  void _move() =>
      _shares.moveTo(_goal, EdgeInsets.zero, slideIn(context, widget.motion));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _move();
  }

  @override
  void didUpdateWidget(Room oldWidget) {
    super.didUpdateWidget(oldWidget);
    _move();
  }

  @override
  void dispose() {
    _shares.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _shares,
    builder: (context, child) {
      final [width, height] = _shares.values;
      return Align(
        alignment: widget.alignment,
        widthFactor: max(0, width),
        heightFactor: max(0, height),
        child: child,
      );
    },
    child: widget.child,
  );
}
