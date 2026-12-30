import 'package:animated_styled_ui/src/choice.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Something that is on or off, with an optional label beside it.
///
/// With a [label], it is a row for a list of settings: the label is at the
/// start, and the switch at the end.
///
/// ```dart
/// StyledSwitch(
///   value: isDark,
///   onChanged: (isDark) => setState(() => this.isDark = isDark),
///   label: const Text('Dark mode'),
///   style: const Style(selected: Style(color: Color(0xFF16A34A))),
/// )
/// ```
class StyledSwitch extends StatefulWidget {
  /// Creates a switch.
  const StyledSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.style,
    this.thumbStyle,
    this.labelStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether it is on.
  final bool value;

  /// Called with the new value, after a tap or after somebody has moved the
  /// thumb to the other side. Without it, the switch is disabled.
  final ValueChanged<bool>? onChanged;

  /// What it is about. A tap on it counts, too.
  final Widget? label;

  /// What the track looks like, on top of [StyledThemeData.switchTrack]. While
  /// the switch is on, it is in the state [WidgetState.selected], and so are
  /// the thumb and the label.
  ///
  /// The thumb moves inside its [Style.padding], as its [Style.motion] says.
  final Style? style;

  /// What the thumb looks like, on top of [StyledThemeData.switchThumb].
  final Style? thumbStyle;

  /// What the box around the [label] looks like, on top of
  /// [StyledThemeData.switchLabel].
  final Style? labelStyle;

  /// What a screen reader says instead of the [label]. Without a label, a
  /// switch needs one.
  final String? semanticLabel;

  /// Lets you give the switch the focus.
  final FocusNode? focusNode;

  /// Whether the switch has the focus at the start.
  final bool autofocus;

  @override
  State<StyledSwitch> createState() => _StyledSwitchState();
}

class _StyledSwitchState extends State<StyledSwitch> {
  final _trackKey = GlobalKey();

  /// Where a finger has moved the thumb to, from 0 to 1.
  double? _held;

  void _drag(DragUpdateDetails details) {
    final track = _trackKey.currentContext?.findRenderObject();
    if (_held == null || track is! RenderTrack || track.run <= 0) return;
    final way = details.delta.dx / track.run;
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    setState(
      () => _held = (_held! + (isMirrored ? -way : way)).clamp(0.0, 1.0),
    );
  }

  void _drop([DragEndDetails? details]) {
    final held = _held;
    if (held == null) return;
    setState(() => _held = null);
    // A quick swipe is enough, too.
    final speed =
        (details?.primaryVelocity ?? 0) *
        (Directionality.of(context) == TextDirection.rtl ? -1 : 1);
    final value = speed.abs() > 300 ? speed > 0 : held > 0.5;
    if (value != widget.value) widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final StyledSwitch(:value, :onChanged, :label) = widget;
    return PressOnce(
      child: RawTapTargetPadding(
        child: RawButton(
          role: RawButtonRole.toggleSwitch,
          checked: value,
          selected: value,
          isError: RawInputDecorator.isErrorOf(context),
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onPressed: onChanged == null ? null : () => onChanged(!value),
          builder: (context, states, _) {
            final isHeld = _held != null && onChanged != null;
            final trackStates = {
              ...states,
              if (isHeld) ...{WidgetState.pressed, WidgetState.dragged},
            };
            final track = lookOf(
              context,
              base: base,
              plain: _plainTrack(
                base,
                thumb: givenColorOf(
                  context,
                  part: (theme) => theme.switchThumb,
                  own: widget.thumbStyle,
                  states: trackStates,
                ),
              ),
              part: (theme) => theme.switchTrack,
              own: widget.style,
              states: trackStates,
              answersTo: answersToPress,
            );
            return ChoiceRow(
              states: states,
              isLabelFirst: true,
              semanticLabel: widget.semanticLabel,
              label: label,
              labelLook: lookOf(
                context,
                base: base,
                plain: plainChoiceLabel(
                  base,
                  const EdgeInsetsDirectional.only(end: 12),
                ).merge(const Style(width: double.infinity)),
                part: (theme) => theme.switchLabel,
                own: widget.labelStyle,
                states: states,
              ),
              control: GestureDetector(
                excludeFromSemantics: true,
                onHorizontalDragStart: onChanged == null
                    ? null
                    : (_) => setState(() => _held = value ? 1 : 0),
                onHorizontalDragUpdate: _drag,
                onHorizontalDragEnd: _drop,
                onHorizontalDragCancel: _drop,
                child: Place(
                  look: track,
                  child: Gliding(
                    places: [if (isHeld) _held! else value ? 1 : 0],
                    padding: paddingOf(context, track),
                    motion: track.motion,
                    isHeld: isHeld,
                    builder: (context, places) => Track(
                      look: lookInside(track),
                      states: trackStates,
                      places: places,
                      layoutKey: _trackKey,
                      thumbs: [
                        Part(
                          look: lookOf(
                            context,
                            base: base,
                            plain: _plainThumb(
                              base,
                              track,
                              isOn: value,
                              canGrow: canSlide(context),
                            ),
                            part: (theme) => theme.switchThumb,
                            own: widget.thumbStyle,
                            states: trackStates,
                          ),
                          states: trackStates,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

Style _plainTrack(BaseLook base, {required Color? thumb}) => Style(
  width: 44,
  height: 26,
  padding: const EdgeInsets.all(3),
  color: base.groove,
  shape: const StadiumBorder(),
  motion: base.motion,
  focused: base.focusRing,
  selected: Style(color: base.fillBelow(thumb, base.accent)),
  error: Style(side: BorderSide(color: base.error, width: 1.5)),
  disabled: BaseLook.disabled,
);

Style _plainThumb(
  BaseLook base,
  Style track, {
  required bool isOn,
  required bool canGrow,
}) => Style(
  width: 20,
  height: 20,
  color: base.on(track, isOn ? base.onAccent : base.surface, contrast: 3),
  shape: const StadiumBorder(),
  motion: base.motion,
  pressed: canGrow ? const Style(width: 25) : null,
);
