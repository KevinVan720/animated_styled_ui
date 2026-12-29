import 'package:flutter/widgets.dart';

/// Follows an [animation] from 0 to 1 and back, but goes on from where it is if
/// that starts again.
///
/// With ui_core 3.17, a popup that somebody opens while it still closes starts
/// at zero. So it would be gone for a moment.
class Continuing extends StatefulWidget {
  /// Follows the [animation] without a jump.
  const Continuing(this.animation, {super.key, required this.builder});

  /// How open something is.
  final Animation<double> animation;

  /// Builds what follows it.
  final Widget Function(BuildContext context, Animation<double> animation)
  builder;

  @override
  State<Continuing> createState() => _ContinuingState();
}

class _ContinuingState extends State<Continuing> {
  /// Null if something around it does that already. That may stop at zero on its
  /// way back, which would look like a new start here.
  late var _continued = _continue();

  _Continued? _continue() =>
      _isContinued(widget.animation) ? null : _Continued(widget.animation);

  static bool _isContinued(Animation<double> animation) => switch (animation) {
    _Continued() => true,
    AnimationWithParentMixin<double>(:final Animation<double> parent) =>
      _isContinued(parent),
    _ => false,
  };

  @override
  void didUpdateWidget(Continuing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animation == oldWidget.animation) return;
    _continued?.dispose();
    _continued = _continue();
  }

  @override
  void dispose() {
    _continued?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _continued ?? widget.animation);
}

/// Is on a straight way from where it was to where the [parent] is going. As
/// long as nothing starts again, it is the same as that.
class _Continued extends Animation<double>
    with AnimationWithParentMixin<double> {
  _Continued(this.parent) {
    parent.addListener(_follow);
  }

  @override
  final Animation<double> parent;

  late double _last = parent.value;
  double _start = 0, _slope = 1;
  bool _isOpening = true;

  double _at(double value) => _start + _slope * value;

  @override
  double get value => _at(parent.value);

  void _follow() {
    final now = parent.value, shown = _at(_last);
    // A page also stops at zero, while its spring still goes too far.
    final isNew = _last != 0 || parent.status == AnimationStatus.forward;
    if (now == 0 && shown > 0.01 && isNew) {
      _goOn(shown, from: 0, isOpening: true);
    } else if (now <= 0 || now >= 1) {
      // Both of them are at the same place.
      _start = 0;
      _slope = 1;
    } else if (now != _last && (now > _last) != _isOpening) {
      _goOn(shown, from: _last, isOpening: now > _last);
    }
    _last = now;
  }

  /// Is at [shown] while the parent is at [from], and at the same place in the
  /// end.
  void _goOn(double shown, {required double from, required bool isOpening}) {
    _isOpening = isOpening;
    final end = isOpening ? 1.0 : 0.0;
    if (from == end) return;
    _slope = (end - shown) / (end - from);
    _start = end - _slope * end;
  }

  void dispose() => parent.removeListener(_follow);
}
