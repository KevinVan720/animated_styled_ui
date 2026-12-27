import 'package:animated_styled_ui/src/typing.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// An area where somebody chooses the saturation of a color, from the left to
/// the right, and its brightness, from the bottom to the top.
///
/// The [RawColorArea] in ui_core can't be disabled, a list around it takes each
/// finger that goes up or down, and a screen reader can't change the
/// saturation.
class ColorArea extends StatefulWidget {
  /// Creates an area.
  const ColorArea({
    super.key,
    required this.color,
    required this.onChanged,
    required this.onChangeStart,
    required this.onChangeEnd,
    required this.inset,
    this.focusNode,
    this.autofocus = false,
    required this.builder,
  });

  /// Finds the chosen color. Somebody can change it again before the next
  /// build.
  final ValueGetter<HSVColor> color;

  /// Called with a color of the same hue. Without it, the area is disabled.
  final ValueChanged<HSVColor>? onChanged;

  /// Called before the first and after the last change.
  final VoidCallback onChangeStart, onChangeEnd;

  /// How far away from the edges the smallest and the largest values are.
  final EdgeInsets inset;

  /// Gives it the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  /// Shows it.
  final Widget Function(BuildContext context, Set<WidgetState> states) builder;

  @override
  State<ColorArea> createState() => _ColorAreaState();
}

class _ColorAreaState extends State<ColorArea> {
  late final RawFocusShown _focusShown;
  FocusNode? _ownNode;
  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  bool _isFocused = false, _isHovered = false, _isHeld = false;

  /// Which of the two somebody has changed last. A screen reader should hear
  /// about that one.
  RawColorChannel _latest = RawColorChannel.saturation;

  bool get _isEnabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _focusShown = RawFocusShown(
      (isShown) => setState(() => _isFocused = isShown),
    );
  }

  @override
  void didUpdateWidget(ColorArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEnabled) _isHeld = false;
  }

  @override
  void dispose() {
    _focusShown.dispose();
    _ownNode?.dispose();
    super.dispose();
  }

  void _moveTo(Offset finger) {
    final size = (context.findRenderObject()! as RenderBox).size;
    final EdgeInsets(:left, :top, :horizontal, :vertical) = widget.inset;
    double part(double way, double length) =>
        length <= 0 ? 0 : (way / length).clamp(0.0, 1.0);
    widget.onChanged!(
      widget
          .color()
          .withSaturation(part(finger.dx - left, size.width - horizontal))
          .withValue(1 - part(finger.dy - top, size.height - vertical)),
    );
  }

  /// Changes one of them by this many percent, to a whole number of them.
  void _step(RawColorChannel channel, int percent) {
    final color = widget.color();
    final next =
        ((channel.of(color) * 100).round() + percent).clamp(0, 100) / 100;
    setState(() => _latest = channel);
    if (next == channel.of(color)) return;
    widget.onChangeStart();
    widget.onChanged!(
      channel == RawColorChannel.saturation
          ? color.withSaturation(next)
          : color.withValue(next),
    );
    widget.onChangeEnd();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || isWithCommand || !_isEnabled) {
      return KeyEventResult.ignored;
    }
    const saturation = RawColorChannel.saturation,
        brightness = RawColorChannel.brightness;
    final far = HardwareKeyboard.instance.isShiftPressed ? 10 : 1;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => (saturation, far),
      LogicalKeyboardKey.arrowLeft => (saturation, -far),
      LogicalKeyboardKey.end => (saturation, 100),
      LogicalKeyboardKey.home => (saturation, -100),
      LogicalKeyboardKey.arrowUp => (brightness, far),
      LogicalKeyboardKey.arrowDown => (brightness, -far),
      LogicalKeyboardKey.pageUp => (brightness, 10),
      LogicalKeyboardKey.pageDown => (brightness, -10),
      _ => null,
    };
    if (step == null) return KeyEventResult.ignored;
    _step(step.$1, step.$2);
    return KeyEventResult.handled;
  }

  /// Each of them has a node of its own, so that a screen reader can change
  /// both.
  Widget _heard(RawColorChannel channel) {
    final words = RawWidgetsLocalizations.of(context);
    final now = channel.of(widget.color());
    final more = (now + 0.05).clamp(0.0, 1.0),
        less = (now - 0.05).clamp(0.0, 1.0);
    return Semantics(
      container: true,
      slider: true,
      enabled: _isEnabled,
      focusable: _isEnabled ? true : null,
      focused: _isEnabled ? _node.hasFocus && channel == _latest : null,
      onFocus: _isEnabled
          ? () {
              setState(() => _latest = channel);
              _node.requestFocus();
            }
          : null,
      label: words.colorChannelLabel(channel),
      value: words.formatPercent(now),
      increasedValue: more > now ? words.formatPercent(more) : null,
      decreasedValue: less < now ? words.formatPercent(less) : null,
      onIncrease: _isEnabled && more > now ? () => _step(channel, 5) : null,
      onDecrease: _isEnabled && less < now ? () => _step(channel, -5) : null,
      child: const SizedBox.expand(),
    );
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: _onKey,
    child: FocusableActionDetector(
      enabled: _isEnabled,
      focusNode: _node,
      autofocus: widget.autofocus,
      includeFocusSemantics: false,
      mouseCursor: _isEnabled
          ? SystemMouseCursors.precise
          : SystemMouseCursors.basic,
      onFocusChange: (hasFocus) {
        _focusShown.onFocusChange(hasFocus);
        setState(() {});
      },
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: {
            if (_isEnabled)
              _Drag: GestureRecognizerFactoryWithHandlers<_Drag>(
                _Drag.new,
                (drag) => drag
                  ..onStart = (details) {
                    setState(() => _isHeld = true);
                    _node.requestFocus();
                    widget.onChangeStart();
                    _moveTo(details.localPosition);
                  }
                  ..onUpdate = ((details) => _moveTo(details.localPosition))
                  ..onEnd = (_) {
                    setState(() => _isHeld = false);
                    widget.onChangeEnd();
                  },
              ),
          },
          child: Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              ExcludeSemantics(
                child: widget.builder(context, {
                  if (!_isEnabled)
                    WidgetState.disabled
                  else ...{
                    if (_isFocused) WidgetState.focused,
                    if (_isHovered) WidgetState.hovered,
                    if (_isHeld) ...{WidgetState.pressed, WidgetState.dragged},
                  },
                }),
              ),
              for (final channel in [
                RawColorChannel.saturation,
                RawColorChannel.brightness,
              ])
                Positioned.fill(child: _heard(channel)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Takes a finger at once. Otherwise, a list would take each one that goes up
/// or down, after it has already changed the color.
class _Drag extends PanGestureRecognizer {
  _Drag()
    : super(
        supportedDevices: {
          // Two fingers on a trackpad scroll the page.
          for (final device in PointerDeviceKind.values)
            if (device != PointerDeviceKind.trackpad) device,
        },
      ) {
    dragStartBehavior = DragStartBehavior.down;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
