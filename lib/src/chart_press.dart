import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Something that knows which place in a chart somebody points at.
mixin Picks<T extends StatefulWidget> on State<T> {
  /// The place, if there is one.
  int? get picked => _picked;
  int? _picked;

  /// Has to be called with each new place.
  void onPicked(int? place) {
    if (place == _picked) return;
    _picked = place;
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      return setState(() {});
    }
    // What somebody pointed at is gone, and the chart is just being built.
    binding.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }
}

/// Lets somebody tap on one of the places in a chart, for example on a bar.
///
/// A finger or a mouse presses the place that it is at. With the keyboard and
/// with a screen reader, it is the one that somebody has gone to.
class PressablePlaces extends StatefulWidget {
  /// Creates the surroundings of a chart.
  const PressablePlaces({
    super.key,
    required this.count,
    required this.space,
    required this.canPress,
    required this.onPressed,
    required this.builder,
  });

  /// How many places there are. All of them are equally wide.
  final int count;

  /// The space around all of them.
  final EdgeInsetsDirectional space;

  /// Whether there is anything at one of them.
  final bool Function(int place) canPress;

  /// Called for a tap. Without it, there is only the chart.
  final ValueChanged<int>? onPressed;

  /// Builds the chart. It has to say which place somebody points at.
  final Widget Function(
    BuildContext context,
    int? pressed,
    ValueChanged<int?> onPicked,
  )
  builder;

  @override
  State<PressablePlaces> createState() => _PressablePlacesState();
}

class _PressablePlacesState extends State<PressablePlaces>
    with Picks<PressablePlaces> {
  /// Keeps what the chart knows when nobody can tap on it any more. Otherwise,
  /// its marks wouldn't move smoothly then.
  final _chart = GlobalKey();

  /// The place that a finger holds down.
  int? _pressed;

  @override
  void didUpdateWidget(PressablePlaces oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Then nothing notices the finger any more.
    if (widget.onPressed == null) _pressed = null;
  }

  void _hold(int? place) {
    if (place != _pressed) setState(() => _pressed = place);
  }

  int? _placeAt(Offset at) {
    final EdgeInsetsDirectional(:start, :horizontal) = widget.space;
    final width = context.size!.width;
    // Something this small has no space for a chart.
    if (width <= horizontal) return null;
    final x = Directionality.of(context) == TextDirection.rtl
        ? width - at.dx
        : at.dx;
    final place = ((x - start) / (width - horizontal) * widget.count).floor();
    return place >= 0 && place < widget.count && widget.canPress(place)
        ? place
        : null;
  }

  void _press(int? place) {
    if (place != null && place < widget.count && widget.canPress(place)) {
      widget.onPressed!(place);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final pressed = _pressed;
    final chart = KeyedSubtree(
      key: _chart,
      child: widget.builder(
        context,
        // It can be gone while the finger is still there.
        pressed == null || pressed >= widget.count ? null : pressed,
        // This only has to be built again for somebody who can tap.
        isEnabled ? onPicked : (place) => _picked = place,
      ),
    );
    if (!isEnabled) return chart;
    final canPress = picked != null;
    return MergeSemantics(
      child: Semantics(
        onTap: canPress ? () => _press(picked) : null,
        child: Actions(
          actions: {
            if (canPress) ...{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) => _press(picked),
              ),
              // This is what the enter key does in a browser.
              ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
                onInvoke: (_) => _press(picked),
              ),
            },
          },
          child: MouseRegion(
            cursor: canPress ? SystemMouseCursors.click : MouseCursor.defer,
            child: GestureDetector(
              excludeFromSemantics: true,
              onTapDown: (details) => _hold(_placeAt(details.localPosition)),
              onTapUp: (_) {
                final place = _pressed;
                _hold(null);
                _press(place);
              },
              onTapCancel: () => _hold(null),
              child: chart,
            ),
          ),
        ),
      ),
    );
  }
}
