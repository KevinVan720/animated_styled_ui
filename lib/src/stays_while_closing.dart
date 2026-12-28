import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What is in something that ui_core opens. While that closes, this stays as it
/// is.
///
/// Choosing an item of a menu often changes it, for example from "Pin" to
/// "Unpin". Nobody should see that in a menu that is about to go away.
class StaysWhileClosing extends StatefulWidget {
  /// Creates something that can change until it closes.
  const StaysWhileClosing({super.key, required this.child});

  /// What there is to see.
  final Widget child;

  @override
  State<StaysWhileClosing> createState() => _StaysWhileClosingState();
}

class _StaysWhileClosingState extends State<StaysWhileClosing> {
  late Widget _child = widget.child;

  @override
  Widget build(BuildContext context) {
    if (!isClosing(context)) _child = widget.child;
    return _child;
  }
}

/// While a popup closes, it is as wide as it was.
///
/// A popup is at least as wide as its button. That often says what somebody has
/// just chosen in there, for example "By name". So it can get narrower or wider
/// at once.
class WidthStaysWhileClosing extends StatelessWidget {
  /// Creates the space for a popup.
  const WidthStaysWhileClosing({super.key, required this.child});

  /// All of the popup.
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      _WidthStays(stays: isClosing(context), child: child);
}

class _WidthStays extends SingleChildRenderObjectWidget {
  const _WidthStays({required this.stays, required super.child});

  final bool stays;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWidthStays(stays);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWidthStays).stays = stays;
}

class _RenderWidthStays extends RenderProxyBox {
  _RenderWidthStays(this._stays);

  bool _stays;
  set stays(bool value) {
    if (value == _stays) return;
    _stays = value;
    markNeedsLayout();
  }

  /// The space that there was the last time.
  BoxConstraints? _before;

  BoxConstraints _inside(BoxConstraints constraints) => switch (_before) {
    BoxConstraints(:final minWidth, :final maxWidth) when _stays =>
      constraints.copyWith(minWidth: minWidth, maxWidth: maxWidth),
    _ => constraints,
  };

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_inside(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(_inside(constraints), baseline);

  @override
  void performLayout() {
    final inside = _before = _inside(constraints);
    child!.layout(inside, parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }
}

/// Whether what ui_core has opened around this [context] is about to go away.
///
/// ui_core doesn't tell this. But as soon as something closes, nothing in it can
/// have the focus any more.
bool isClosing(BuildContext context) =>
    Focus.maybeOf(context, createDependency: false)?.ancestors
        .takeWhile((node) => node is! FocusScopeNode)
        .any((node) => !node.descendantsAreFocusable) ??
    false;
