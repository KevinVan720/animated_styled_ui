import 'dart:math' show max;
import 'dart:ui' show ColorSpace;

import 'package:animated_styled_ui/src/color_area.dart';
import 'package:animated_styled_ui/src/color_box.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/drags.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/swatches.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Chooses a color, with an area for how strong and how light it is, and a
/// track for its hue.
///
/// ```dart
/// StyledColorPicker(
///   value: color,
///   onChanged: (color) => setState(() => this.color = color),
///   swatches: const [Color(0xFFE11D48), Color(0xFF2563EB)],
/// )
/// ```
///
/// The colors go from the left to the right in every language.
class StyledColorPicker extends StatefulWidget {
  /// Creates a color picker.
  const StyledColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.showAlpha = false,
    this.swatches = const [],
    this.style,
    this.trackStyle,
    this.thumbStyle,
    this.swatchStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// The chosen color.
  final Color value;

  /// Called with the new color while somebody moves a thumb. Without it, the
  /// picker is disabled.
  final ValueChanged<Color>? onChanged;

  /// Called when somebody starts to choose a color, and when they are done.
  final ValueChanged<Color>? onChangeStart, onChangeEnd;

  /// Whether there is another track for how opaque the color is.
  final bool showAlpha;

  /// Some colors to choose with a tap.
  final List<Color> swatches;

  /// What the area looks like, on top of [StyledThemeData.colorArea].
  ///
  /// The whole picker is as wide as this, and has its [Style.margin]. If the
  /// [value] changes, all thumbs and colors move as its [Style.motion] says.
  final Style? style;

  /// What the tracks for the hue and the opacity look like, on top of
  /// [StyledThemeData.colorTrack].
  final Style? trackStyle;

  /// What the thumbs look like, on top of [StyledThemeData.colorThumb].
  /// Without a color of their own, they have the one that they are on.
  final Style? thumbStyle;

  /// What each of the [swatches] looks like around its color, on top of
  /// [StyledThemeData.colorSwatch]. The check mark in the chosen one has the
  /// color of its [Style.textStyle].
  final Style? swatchStyle;

  /// What a screen reader calls all of it, such as "Color of the label".
  final String? semanticLabel;

  /// Lets you give the area the focus.
  final FocusNode? focusNode;

  /// Whether the area has the focus at the start.
  final bool autofocus;

  @override
  State<StyledColorPicker> createState() => _StyledColorPickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('value', value))
      ..add(FlagProperty('showAlpha', value: showAlpha, ifTrue: 'showAlpha'))
      ..add(IterableProperty<Color>('swatches', swatches, ifEmpty: null))
      ..add(FlagProperty('enabled', value: onChanged != null, ifFalse: 'off'));
  }
}

class _StyledColorPickerState extends State<StyledColorPicker>
    with Drags<StyledColorPicker, Color> {
  @override
  bool get isEnabled => widget.onChanged != null;

  @override
  ValueChanged<Color>? get onChangeEnd => widget.onChangeEnd;

  /// The color as somebody has chosen it here.
  HSVColor _color = HSVColor.fromColor(BaseLook.black);

  /// The same for another [color]. Gray has no hue, and black doesn't even have
  /// a saturation. Then the thumbs stay where they are.
  HSVColor _placesOf(Color color) {
    final HSVColor(:alpha, :hue, :saturation, :value) = HSVColor.fromColor(
      color.withValues(colorSpace: ColorSpace.sRGB),
    );
    return HSVColor.fromAHSV(
      alpha,
      value == 0 || saturation == 0 ? _color.hue : hue,
      value == 0 ? _color.saturation : saturation,
      value,
    );
  }

  void _start() {
    final color = held = _color.toColor();
    widget.onChangeStart?.call(color);
  }

  void _change(HSVColor color) {
    final before = _color.toColor(), next = color.toColor();
    setState(() => _color = color);
    if (held != null) held = next;
    // With another hue, gray is still the same gray.
    if (next != before) widget.onChanged!(next);
  }

  void _end() {
    final last = held;
    if (last == null) return;
    setState(() => held = null);
    widget.onChangeEnd?.call(last);
  }

  void _choose(Color swatch) {
    _start();
    _change(_placesOf(swatch));
    _end();
  }

  @override
  Widget build(BuildContext context) {
    // An app can choose another color, or not take the new one.
    if (hexOf(_color.toColor()) != hexOf(widget.value)) {
      _color = _placesOf(widget.value);
    }
    final base = BaseLook.of(context);
    Style areaIn(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        height: 160,
        shape: base.corners(),
        side: _lineOf(base),
        motion: base.motion,
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.colorArea,
      own: widget.style,
      states: states,
    );
    // Everybody has to see the focus on any color.
    final onColor = base.inside(Style(color: _color.withAlpha(1).toColor()));
    final states = {if (!isEnabled) WidgetState.disabled};
    final area = areaIn(states);
    final inset = ColorField.area.insetFor(
      context,
      area,
      _thumbIn(context, onColor, states),
    );
    return Place(
      look: area,
      usualWidth: Place.fieldWidth,
      child: Semantics(
        container: widget.semanticLabel != null,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Measurable(
                  size: Size(Place.fieldWidth, _heightOf(area)),
                  child: ColorArea(
                    color: () => _color,
                    onChanged: isEnabled ? _change : null,
                    onChangeStart: _start,
                    onChangeEnd: _end,
                    inset: inset,
                    focusNode: widget.focusNode,
                    autofocus: widget.autofocus,
                    builder: (context, states) => ColorBox(
                      ColorField.area,
                      color: _color,
                      inset: inset,
                      motion: area.motion,
                      isHeld: held != null,
                      look: lookInside(areaIn(states), isWide: true),
                      states: states,
                      thumb: _thumbIn(context, onColor, states),
                      thumbStates: states,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ComeAndGo(
                children: [
                  _track(context, base, ColorField.hue, area.motion),
                  if (widget.showAlpha)
                    _track(context, base, ColorField.opacity, area.motion),
                  if (widget.swatches.isNotEmpty)
                    Swatches(
                      key: const PartKey('swatches'),
                      colors: widget.swatches,
                      value: widget.value,
                      onChosen: isEnabled ? _choose : null,
                      style: widget.swatchStyle,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The line around colors that can be the same as the one of the page.
  static BorderSide _lineOf(BaseLook base) =>
      BorderSide(color: base.tint(base.wantsContrast ? 0.6 : 0.16));

  /// How high something with this [look] is, or a [usual] height if it doesn't
  /// know that yet.
  static double _heightOf(Style look, {double usual = 160}) =>
      switch (look.height) {
        final height? when height.isFinite => height,
        _ => usual,
      };

  Style _thumbIn(
    BuildContext context,
    BaseLook base,
    Set<WidgetState> states,
  ) => lookOf(
    context,
    base: base,
    plain: Style(
      width: 20,
      height: 20,
      shape: const CircleBorder(),
      side: const BorderSide(color: BaseLook.white, width: 3),
      // A white line on a white page needs one more.
      shadows: const [BoxShadow(color: Color(0x73000000), spreadRadius: 1)],
      motion: base.motion,
      hovered: const Style(scale: 1.1),
      pressed: const Style(scale: 1.2),
      focused: base.focusRing,
    ),
    part: (theme) => theme.colorThumb,
    own: widget.thumbStyle,
    states: states,
  );

  Widget _track(
    BuildContext context,
    BaseLook base,
    ColorField field,
    StyleMotion? motion,
  ) {
    final words = RawWidgetsLocalizations.of(context);
    final isHue = field == ColorField.hue, most = isHue ? 360.0 : 1.0;
    Style railIn(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        height: 12,
        shape: const StadiumBorder(),
        side: _lineOf(base),
        motion: base.motion,
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.colorTrack,
      own: widget.trackStyle,
      states: states,
    );
    final states = {if (!isEnabled) WidgetState.disabled};
    final rail = railIn(states), thumb = _thumbIn(context, base, states);
    final inset = field.insetFor(context, rail, thumb);
    final height = [
      base.target,
      32.0,
      for (final look in [rail, thumb]) _heightOf(look, usual: 0),
    ].reduce(max);
    // On a phone, a screen reader needs a swipe for each step, so there should
    // not be too many of them.
    final isTouched = RawTapTargets.of(context).inputOn() == RawInput.touch;
    return Place(
      key: PartKey(field),
      look: rail,
      height: height,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Measurable(
          size: Size(Place.fieldWidth, height),
          // The RawColorSlider in ui_core can't be disabled, and it changes the
          // color when a finger only scrolls the page.
          child: RawSlider(
            value: isHue ? _color.hue : _color.alpha,
            max: most,
            step: isTouched ? most / 20 : (isHue ? 1 : 0.01),
            onChanged: isEnabled
                ? (value) => _change(
                    isHue ? _color.withHue(value) : _color.withAlpha(value),
                  )
                : null,
            onChangeStart: (_) => _start(),
            onChangeEnd: (_) => _end(),
            semanticLabel: words.colorChannelLabel(
              isHue ? RawColorChannel.hue : RawColorChannel.alpha,
            ),
            semanticFormatterCallback: isHue
                ? (value) => '${words.formatDecimal(value.round())}°'
                : words.formatPercent,
            thumbSize: Size(inset.horizontal, height),
            trackBuilder: (context, details) => OverflowBox(
              minHeight: 0,
              maxHeight: double.infinity,
              child: ColorBox(
                field,
                color: _color,
                inset: inset,
                motion: motion,
                isHeld: held != null,
                look: lookInside(railIn(details.states), isWide: true),
                states: details.states,
                thumb: _thumbIn(context, base, details.thumbStates),
                thumbStates: details.thumbStates,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
