import 'package:animated_styled_ui/src/bars.dart';
import 'package:animated_styled_ui/src/lane.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/strip.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The items of a bar or a column that ui_core has built, with something that
/// moves to the chosen one.
class BarStrip extends StatefulWidget {
  /// Creates a strip.
  const BarStrip({
    super.key,
    required this.looks,
    required this.chosen,
    required this.direction,
    required this.children,
  });

  /// What the indicator looks like, and how it moves.
  final BarLooks looks;

  /// The number of the chosen item.
  final double chosen;

  /// Whether the items are beside or below each other. Beside each other, all
  /// of them have the same size, and their numbers are 0, 1, 2 and so on.
  final Axis direction;

  /// The items. In a column, each one has its number as its key, and there can
  /// be something without a number between them.
  final List<Widget> children;

  /// Tells the strip around the chosen item about its [states], because the
  /// indicator can look different in them, too.
  static void tell(BuildContext context, Set<WidgetState> states) {
    final strip = context.getInheritedWidgetOfExactType<_Scope>()?.strip;
    if (strip == null || setEquals(strip._states.value, states)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (strip.mounted) strip._states.value = states;
    });
  }

  @override
  State<BarStrip> createState() => _BarStripState();
}

class _BarStripState extends State<BarStrip> {
  final _states = ValueNotifier(const <WidgetState>{});

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BarStrip(:looks, :chosen, :direction, :children) = widget;
    return _Scope(
      strip: this,
      child: Gliding(
        places: [chosen],
        motion: looks.indicatorIn(context).motion,
        builder: (context, place) {
          final indicator = ValueListenableBuilder(
            valueListenable: _states,
            builder: (context, states, _) =>
                Part(look: looks.indicatorIn(context, states), states: states),
          );
          return direction == Axis.horizontal
              ? SegmentStrip(
                  place: place,
                  direction: direction,
                  indicator: indicator,
                  segments: children,
                )
              : Lane(
                  place: place,
                  direction: direction,
                  indicator: indicator,
                  children: children,
                );
        },
      ),
    );
  }
}

class _Scope extends InheritedWidget {
  const _Scope({required this.strip, required super.child});

  final _BarStripState strip;

  @override
  bool updateShouldNotify(_Scope oldWidget) => false;
}
