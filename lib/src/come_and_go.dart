import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Some things below or beside each other, which can come and go.
///
/// The key of each one says what is still the same after a change. A new one
/// makes space for itself, and one that is gone closes its gap where it was. So
/// nothing around them jumps. Space between them has to be a part of them, so
/// that it comes and goes, too.
///
/// If one that is gone could be somewhere else now, there is only its gap, see
/// [PartKey.isUnique].
class ComeAndGo extends StatefulWidget {
  /// Creates a column or a row of [children] with different keys.
  const ComeAndGo({
    super.key,
    this.direction = Axis.vertical,
    this.crossAxisAlignment,
    this.makesSpace = true,
    this.motion,
    this.builder,
    required this.children,
  });

  /// Whether they are below or beside each other.
  final Axis direction;

  /// Where those are that aren't as large as the others. Without this, all of
  /// them are as wide as the column, or in the middle of the row.
  final CrossAxisAlignment? crossAxisAlignment;

  /// Whether they make space for themselves. What is on top of something else
  /// doesn't need any, so it only fades.
  final bool makesSpace;

  /// How they come and go. Without this, it is the motion of what opens.
  final StyleMotion? motion;

  /// Puts all of them into their places, also those that are still on their way
  /// out. Each one that it gets has the key of its child. Without this, they
  /// are in a [Column] or a [Row].
  final Widget Function(BuildContext context, List<Widget> children)? builder;

  /// What there is now. All of them need a key.
  ///
  /// Those that have a [numberOf] have to be in the order of that. Then one
  /// that goes away is at its place between the new ones, too.
  final List<Widget> children;

  /// The number of something that has a [PartKey] with one.
  static num? numberOf(Widget child) => switch (child.key) {
    PartKey(value: final num value) => value,
    _ => null,
  };

  /// The style of a box that can close in this [direction].
  static Style styleIn(
    BuildContext context, {
    Axis direction = Axis.vertical,
    bool makesSpace = true,
    StyleMotion? motion,
  }) => Style(
    motion: motionIn(context, motion ?? BaseLook.of(context).slowMotion),
    hidden: closedLookIn(
      context,
      !makesSpace
          ? const Style(scale: 0.5, opacity: 0)
          : direction == Axis.vertical
          ? const Style(height: 0, opacity: 0)
          : const Style(width: 0, opacity: 0),
    ),
  );

  @override
  State<ComeAndGo> createState() => _ComeAndGoState();
}

class _ComeAndGoState extends State<ComeAndGo> {
  /// What is there, and what is still on its way out.
  late List<Widget> _shown = widget.children;
  final _gone = <Key>{};
  bool _isFirst = true;

  @override
  void didUpdateWidget(ComeAndGo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isFirst = false;
    final before = _shown;
    _shown = [...widget.children];
    final there = {for (final child in _shown) child.key!};
    assert(there.length == _shown.length, 'Two of them have the same key.');
    _gone.removeAll(there);
    // Whoever wants less motion doesn't have to look at any gaps.
    if (!canSlide(context)) return _gone.clear();
    var index = 0;
    for (final child in before) {
      final key = child.key!;
      if (there.contains(key)) {
        index = _shown.indexWhere((other) => other.key == key) + 1;
        continue;
      }
      // It stays behind the one that it was behind. The new ones that are there
      // now can belong before or after it.
      if (ComeAndGo.numberOf(child) case final number?) {
        while (index < _shown.length) {
          final other = ComeAndGo.numberOf(_shown[index]);
          if (other == null || other > number) break;
          index++;
        }
      }
      _shown.insert(index++, child);
      _gone.add(key);
    }
  }

  void _remove(Key key) => setState(() {
    if (_gone.remove(key)) {
      _shown = [..._shown]..removeWhere((child) => child.key == key);
    }
  });

  @override
  Widget build(BuildContext context) {
    final ComeAndGo(:direction, :crossAxisAlignment, :motion, :builder) =
        widget;
    final style = ComeAndGo.styleIn(
      context,
      direction: direction,
      makesSpace: widget.makesSpace,
      motion: motion,
    );
    final children = [
      for (final child in _shown)
        LazyContainer(
          key: child.key,
          style: style,
          startsHidden: !_isFirst,
          hidden: _gone.contains(child.key),
          onEnd: () => _remove(child.key!),
          child: _gone.contains(child.key) && PartKey.isUnique(child.key)
              ? const SizedBox.shrink()
              : child,
        ),
    ];
    if (builder != null) return builder(context, children);
    return Flex(
      direction: direction,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          crossAxisAlignment ??
          (direction == Axis.vertical
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center),
      children: children,
    );
  }
}
