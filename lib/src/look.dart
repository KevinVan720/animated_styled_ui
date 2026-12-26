import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawTapTargets;

/// What the built-in look of all components is made of.
///
/// It comes from the page and from the themes around a component. So it fits a
/// light and a dark page, and one color is enough to make it your own.
@immutable
class BaseLook {
  const BaseLook._({
    required this.ink,
    required this.page,
    required this.surface,
    required this.onSurface,
    required this.accent,
    required this.onAccent,
    required this.error,
    required this.radius,
    required this.target,
    required this.wantsContrast,
    required this._motion,
  });

  /// Finds out what is around the [context].
  factory BaseLook.of(BuildContext context) {
    final themes = StyledTheme.allOf(context);
    T? last<T extends Object>(T? Function(StyledThemeData theme) of) {
      for (final theme in themes.reversed) {
        if (of(theme) case final value?) return value;
      }
      return null;
    }

    // Texts without any color are white.
    final text = _steady(DefaultTextStyle.of(context).style.color ?? white);
    final surface =
        last((theme) => theme.surfaceColor) ??
        (_isLight(text) ? const Color(0xFF1B1B1F) : white);
    // Many texts are a little translucent, but a button shouldn't be.
    final ink = Color.alphaBlend(text, _isLight(text) ? black : white);
    final accent = last((theme) => theme.accentColor) ?? ink;
    return BaseLook._(
      ink: ink,
      // Nobody knows the color of the page, but light texts need a dark one.
      page: _isLight(surface) != _isLight(ink)
          ? surface
          : _isLight(ink)
          ? black
          : white,
      surface: surface,
      onSurface: textOn(surface, ink),
      accent: accent,
      onAccent: textOn(accent, surface),
      error:
          last((theme) => theme.errorColor) ??
          (_isLight(ink) ? const Color(0xFFF87171) : const Color(0xFFDC2626)),
      // Flutter draws sharp corners for an infinite one.
      radius: min(last((theme) => theme.cornerRadius) ?? 8, 9999),
      target: RawTapTargets.of(context).sizeOn().height,
      wantsContrast: MediaQuery.maybeHighContrastOf(context) ?? false,
      motion: last((theme) => theme.motion),
    );
  }

  /// The color of the texts around the component.
  final Color ink;

  /// The color behind the component, as far as that is known.
  final Color page;

  /// The color of what is in front of the page, and of texts on it.
  final Color surface, onSurface;

  /// The color of what is filled or switched on, and of texts on it.
  final Color accent, onAccent;

  /// The color of what is wrong.
  final Color error;

  /// How round the corners of a button are.
  final double radius;

  /// How high everything has to be at least that somebody taps. An app can ask
  /// for more than usual.
  final double target;

  /// Whether somebody has asked their device for a high contrast.
  final bool wantsContrast;

  final StyleMotion? _motion;

  /// How something answers to a finger or a mouse.
  StyleMotion get motion =>
      _motion ??
      const StyleMotion.spring(duration: Duration(milliseconds: 180));

  /// How something opens or closes, or moves a longer way.
  StyleMotion get slowMotion =>
      _motion ??
      const StyleMotion.spring(duration: Duration(milliseconds: 260));

  /// How a mark appears.
  StyleMotion get popMotion =>
      _motion ??
      const StyleMotion.spring(
        duration: Duration(milliseconds: 260),
        bounce: 0.4,
      );

  /// A translucent [ink].
  Color tint(double opacity) => ink.withValues(alpha: opacity);

  /// The color of a track that is empty, so that a thumb in the color of the
  /// [surface] can be seen on it.
  Color get groove {
    for (var opacity = 0.5; opacity < 1; opacity += 0.05) {
      final color = tint(opacity);
      if (_contrast(Color.alphaBlend(color, page), surface) >= 3) return color;
    }
    return ink;
  }

  /// The color of what is still empty beside something with this look, such as
  /// the rest of a progress bar. It is lighter or darker than that, so nobody
  /// has to see colors to tell them apart.
  Color emptyBeside(Style fill) {
    // The page may be a little darker than it seems to be, so this is a little
    // more than the 3 that people need.
    final enough = wantsContrast ? 3.5 : 1.5;
    final fills = _fillsOf(fill.color == null ? Style(color: accent) : fill);
    for (var opacity = 0.2; opacity < 1; opacity += 0.05) {
      final color = tint(opacity), empty = Color.alphaBlend(color, page);
      if (fills.every((fill) => _contrast(empty, fill) >= enough)) return color;
    }
    return ink;
  }

  /// Corners that are [times] as round as those of a button.
  OutlinedBorder corners([double times = 1, double most = double.infinity]) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(min(radius * times, most)),
      );

  /// The [accent] for texts, if they are easy to read in it.
  Color get accentText => _contrast(accent, page) >= 4.5 ? accent : ink;

  /// The [accent] for thin lines, if they are easy to see in it.
  Color get accentLine => _contrast(accent, page) >= 3 ? accent : ink;

  /// The [error] color for texts. If they aren't easy to read in it, it gets
  /// more like the [ink].
  Color get errorText {
    for (var part = 0.0; part < 1; part += 0.1) {
      final color = Color.lerp(error, ink, part)!;
      if (_contrast(color, page) >= 4.5) return color;
    }
    return ink;
  }

  /// The style of a text for something that nobody can undo.
  Style get destructiveText => Style(textStyle: TextStyle(color: errorText));

  /// The color of something that lies in a gray box. If the texts in there are
  /// light, it is lighter than the box, too.
  Color get raised =>
      _isLight(ink) ? Color.alphaBlend(tint(0.14), page) : surface;

  /// The color of something that is on a box with this [look]: the [preferred]
  /// one, if there is enough [contrast] between both.
  Color on(Style look, Color preferred, {double contrast = 4.5}) {
    final fills = _fillsOf(look);
    double worst(Color color) => [
      for (final fill in fills) _contrast(Color.alphaBlend(color, fill), fill),
    ].reduce(min);
    // Nothing has to be easier to read than the texts of the page.
    final enough = min(contrast, _contrast(ink, page));
    final colors = [
      preferred,
      // A pale text can be a little stronger.
      for (var opacity = preferred.a + 0.05; opacity < 1; opacity += 0.05)
        preferred.withValues(alpha: opacity),
      ink,
      surface,
      white,
      black,
    ];
    for (final color in colors) {
      if (worst(color) >= enough) return color;
    }
    // Nothing fits a gradient from white to black.
    return colors.reduce((a, b) => worst(b) > worst(a) ? b : a);
  }

  /// The same for something that is in a box with this [look].
  BaseLook inside(Style look) {
    final text = look.textStyle?.color, fills = _fillsOf(look);
    Color inkOn(Color fill) =>
        text == null ? on(look, ink) : Color.alphaBlend(text, fill);
    // Where the texts are the hardest to read, everything else is, too.
    final fill = fills.reduce(
      (a, b) => _contrast(inkOn(b), b) < _contrast(inkOn(a), a) ? b : a,
    );
    return BaseLook._(
      ink: inkOn(fill),
      page: fill,
      surface: surface,
      onSurface: onSurface,
      accent: accent,
      onAccent: onAccent,
      error: error,
      radius: radius,
      target: target,
      wantsContrast: wantsContrast,
      motion: _motion,
    );
  }

  /// All colors that are behind something in a box with this [look].
  ///
  /// Those of an image are not known, so it should also have a color like them.
  List<Color> _fillsOf(Style look) {
    final Style(:color, :gradient) = look;
    final below = color == null ? page : Color.alphaBlend(color, page);
    return [
      if (gradient == null) below,
      for (final color in gradient?.colors ?? const <Color>[])
        Color.alphaBlend(color, below),
    ];
  }

  /// The line around something that has the focus. Everybody can read the texts
  /// on the page, so everybody can also see this.
  Style get focusRing => Style(outline: BorderSide(color: ink, width: 2));

  /// The same inside of something that is too close to others.
  Style get focusLine => Style(side: BorderSide(color: ink, width: 2));

  /// How something looks that can't be used.
  static const disabled = Style(opacity: 0.4);

  /// The shadow of something in front of the page.
  static const shadows = [
    BoxShadow(
      color: Color(0x29000000),
      blurRadius: 20,
      spreadRadius: -2,
      offset: Offset(0, 6),
    ),
  ];

  /// The colors that are always there.
  static const white = Color(0xFFFFFFFF), black = Color(0xFF000000);

  static bool _isLight(Color color) => color.computeLuminance() > 0.4;

  /// This [color] in 255 steps, like most colors are written.
  ///
  /// While a text style changes, a color that stays the same still has other
  /// last digits in each frame. Then every component would start again and
  /// again to move to its new look.
  static Color _steady(Color color) {
    double of(double part) => (part * 255).roundToDouble() / 255;
    return Color.from(
      alpha: of(color.a),
      red: of(color.r),
      green: of(color.g),
      blue: of(color.b),
      colorSpace: color.colorSpace,
    );
  }

  static double _contrast(Color a, Color b) {
    final one = a.computeLuminance(), other = b.computeLuminance();
    return (max(one, other) + 0.05) / (min(one, other) + 0.05);
  }

  /// The color of texts on a [background]: the [preferred] one, if they are
  /// easy to read with it. Otherwise, this is black or white.
  static Color textOn(Color background, Color preferred) {
    if (_contrast(background, preferred) >= 4.5) return preferred;
    return _contrast(background, white) >= _contrast(background, black)
        ? white
        : black;
  }

  /// Black or white, whichever can be seen better on this [color].
  static Color shadeOn(Color color) => _isLight(color) ? black : white;
}

/// Finds the style that a theme has for a part of a component, or for another
/// one that it takes its form from.
typedef PartOfTheme = Style? Function(StyledThemeData theme);

/// Finds out what a part of a component looks like while it is in these
/// [states].
///
/// There are several layers: the [plain] look, those of all themes around the
/// component, its [own] style, and what [always] has to be like that. What is
/// missing in the styles that somebody gives to the component has to fit them,
/// so that one color is enough. See [StyledThemeData] for the rules.
///
/// If the component has a form like another one, but colors of its own, then
/// [formOf] finds the style of the other one.
///
/// The result has no styles for states any more, except for [Style.hidden].
Style lookOf(
  BuildContext context, {
  required BaseLook base,
  required Style plain,
  PartOfTheme? formOf,
  required PartOfTheme part,
  Style? own,
  Style? always,
  Set<WidgetState> states = const {},
  Set<WidgetState> answersTo = const {},
}) {
  final given = [
    for (final theme in StyledTheme.allOf(context)) ...[
      if (formOf?.call(theme) case final style?) withoutColors(style),
      ?part(theme),
    ],
    ?own,
  ];
  final layers = [plain, ...given];
  var (:look, :hasPlainText) = _stack(layers, states);

  // Everybody has to see an error and where the focus is, with any border.
  if (states.contains(WidgetState.focused)) {
    if (plain.focused?.outline case final ring?
        when !_isGiven(given, WidgetState.focused, (style) => style.outline)) {
      look = look.merge(Style(outline: ring));
    }
  }
  if (states.contains(WidgetState.focused) ||
      states.contains(WidgetState.error)) {
    look = look.merge(Style(side: _borderIn(states, plain, given)));
  }

  // A text without a color of its own can be read on any fill.
  if (hasPlainText) {
    final color = look.textStyle?.color ?? base.ink;
    final fitting = base.on(look, color);
    if (fitting != color) {
      look = look.merge(Style(textStyle: TextStyle(color: fitting)));
    }
  }

  // Something that is hovered or pressed gets a little darker or lighter, if
  // nothing else about it changes. So this works with any color.
  if (look.overlayColor == null && !states.contains(WidgetState.disabled)) {
    bool isPlain(WidgetState state) =>
        answersTo.contains(state) &&
        states.contains(state) &&
        !_changesWith(state, states, plain, given);
    final isPressed = isPlain(WidgetState.pressed);
    if (isPressed ||
        isPlain(WidgetState.hovered) ||
        isPlain(WidgetState.focused)) {
      final fill = look.gradient?.colors.first ?? look.color;
      final shade = fill == null || fill.a < 0.3
          ? base.ink
          : BaseLook.shadeOn(fill);
      look = look.merge(
        Style(overlayColor: shade.withValues(alpha: isPressed ? 0.16 : 0.08)),
      );
    }
  }

  if (always != null) look = look.merge(always.resolve(states));
  Style? hidden;
  for (final layer in layers) {
    if (layer.hidden case final style?) hidden = hidden?.merge(style) ?? style;
  }
  if (hidden != null && !canSlide(context)) {
    // It stays where it is, and only fades.
    hidden = hidden.merge(
      Style(
        opacity: hidden.opacity ?? 0,
        offset: look.offset ?? Offset.zero,
        offsetFraction: look.offsetFraction ?? Offset.zero,
        scale: look.scale ?? 1,
        turns: look.turns ?? 0,
      ),
    );
  }
  final motion = look.motion;
  return look.merge(
    Style(
      motion: motion == null ? null : motionIn(context, motion),
      hidden: hidden,
    ),
  );
}

/// What something answers to that can be pressed.
const answersToPress = {WidgetState.hovered, WidgetState.pressed};

/// What something in a list answers to. There, a key looks like a mouse.
const answersToAll = {...answersToPress, WidgetState.focused};

/// The states that say what a finger, a mouse or a key does, and those that say
/// how something is. In both, a later one goes on top of those before it.
const _touches = [
  WidgetState.hovered,
  WidgetState.focused,
  WidgetState.pressed,
  WidgetState.dragged,
];
const _facts = [
  WidgetState.selected,
  WidgetState.scrolledUnder,
  WidgetState.error,
  WidgetState.disabled,
];

Style? _styleFor(WidgetState state, Style style) => switch (state) {
  WidgetState.hovered => style.hovered,
  WidgetState.focused => style.focused,
  WidgetState.pressed => style.pressed,
  WidgetState.dragged => style.dragged,
  WidgetState.selected => style.selected,
  WidgetState.scrolledUnder => style.scrolledUnder,
  WidgetState.error => style.error,
  WidgetState.disabled => style.disabled,
};

/// All of these [layers] on top of each other, and whether the color of the
/// texts comes from the first one, or from nowhere.
///
/// What a layer has for the [_touches] only goes with its own colors: if
/// another layer makes something red, it doesn't turn blue under a mouse. What
/// it has for the [_facts] stays until another layer has something for the same
/// one. Otherwise, a red checkbox would look the same with and without a check
/// mark.
({Style look, bool hasPlainText}) _stack(
  List<Style> layers,
  Set<WidgetState> states,
) {
  var look = const Style(), hasPlainText = true;
  void add(int layer, Style? style) {
    if (style == null) return;
    look = look.merge(style);
    if (style.textStyle?.color != null) hasPlainText = layer == 0;
  }

  for (final (index, layer) in layers.indexed) {
    add(index, layer.resolve(const {}));
    for (final state in _touches) {
      if (!states.contains(state)) continue;
      add(index, _styleFor(state, layer)?.resolve(states));
    }
  }
  for (final state in _facts) {
    if (!states.contains(state)) continue;
    for (final (index, layer) in layers.indexed) {
      add(index, _styleFor(state, layer)?.resolve(states));
    }
  }
  return (look: look, hasPlainText: hasPlainText);
}

/// Whether anything that somebody has [given] changes with this [state].
bool _changesWith(
  WidgetState state,
  Set<WidgetState> states,
  Style plain,
  List<Style> given,
) {
  const same = Style();
  final layers = [
    plain.copyWith(hovered: same, focused: same, pressed: same, dragged: same),
    ...given,
  ];
  final others = states.difference(_touches.toSet());
  return _stack(layers, {...others, state}).look != _stack(layers, others).look;
}

/// Whether one of the [given] styles says how this [line] looks in a [state].
bool _isGiven(
  List<Style> given,
  WidgetState state,
  BorderSide? Function(Style style) line,
) {
  final last = given.lastIndexWhere(
    (style) => switch (_styleFor(state, style)) {
      final style? => line(style) != null,
      null => false,
    },
  );
  return last >= 0 &&
      (_facts.contains(state) ||
          last >= given.lastIndexWhere((style) => line(style) != null));
}

/// The border in these [states].
///
/// If nobody has said how it shows an error or the focus, it is like the one
/// without that, only in another color. With the focus, it is also thicker.
BorderSide? _borderIn(Set<WidgetState> states, Style plain, List<Style> given) {
  for (final (state, more) in const [
    (WidgetState.error, 0.0),
    (WidgetState.focused, 1.0),
  ]) {
    final line = _styleFor(state, plain)?.side;
    if (line == null ||
        !states.contains(state) ||
        _isGiven(given, state, (style) => style.side)) {
      continue;
    }
    final usual = _borderIn(states.difference({state}), plain, given);
    return usual == null || usual.style == BorderStyle.none
        ? line
        : BorderSide(
            color: line.color,
            width: max(line.width, usual.width + more),
            strokeAlign: usual.strokeAlign,
          );
  }
  final Style(:side, :shape) = _stack([plain, ...given], states).look;
  return side ?? (shape is OutlinedBorder ? shape.side : null);
}

/// How much space there is between the edges of something with this [look] and
/// what is in it.
EdgeInsets paddingOf(BuildContext context, Style look) =>
    (look.padding ?? EdgeInsets.zero).resolve(Directionality.of(context));

/// The same [look] without what is around it: its margin, and its place in the
/// space that there is.
///
/// Both belong around everything that can be tapped. See `Place`, which can
/// also take care of the width. Then the rest [isWide], so it fills that.
///
/// An alignment makes a box fill the space that it gets. If something else
/// takes care of it, the box doesn't have to be [isAligned].
Style lookInside(Style look, {bool isWide = false, bool isAligned = true}) =>
    Style(
      width: isWide ? double.infinity : look.width,
      height: look.height,
      minWidth: isWide ? null : look.minWidth,
      maxWidth: isWide ? null : look.maxWidth,
      minHeight: look.minHeight,
      maxHeight: look.maxHeight,
      padding: look.padding,
      childAlignment: isAligned ? look.childAlignment : null,
      color: look.color,
      gradient: look.gradient,
      image: look.image,
      overlayColor: look.overlayColor,
      shape: look.shape,
      side: look.side,
      shadows: look.shadows,
      insetShadows: look.insetShadows,
      outline: look.outline,
      clipBehavior: look.clipBehavior,
      opacity: look.opacity,
      backdropBlur: look.backdropBlur,
      offset: look.offset,
      offsetFraction: look.offsetFraction,
      scale: look.scale,
      turns: look.turns,
      transformAlignment: look.transformAlignment,
      textStyle: look.textStyle,
      textAlign: look.textAlign,
      mouseCursor: look.mouseCursor,
      motion: look.motion,
      painter: look.painter,
      hidden: look.hidden,
    );

/// What is left of a [style] for something that has the same form, but other
/// colors: its size, its shape, its font, and how it moves.
Style withoutColors(Style style) {
  Style? inState(Style? style) => style == null ? null : withoutColors(style);
  final text = style.textStyle;
  return Style(
    width: style.width,
    height: style.height,
    minWidth: style.minWidth,
    maxWidth: style.maxWidth,
    minHeight: style.minHeight,
    maxHeight: style.maxHeight,
    margin: style.margin,
    padding: style.padding,
    selfAlignment: style.selfAlignment,
    childAlignment: style.childAlignment,
    shape: switch (style.shape) {
      final OutlinedBorder shape => shape.copyWith(side: BorderSide.none),
      final shape => shape,
    },
    clipBehavior: style.clipBehavior,
    opacity: style.opacity,
    offset: style.offset,
    offsetFraction: style.offsetFraction,
    scale: style.scale,
    turns: style.turns,
    transformAlignment: style.transformAlignment,
    textStyle: text == null
        ? null
        : TextStyle(
            fontFamily: text.fontFamily,
            fontFamilyFallback: text.fontFamilyFallback,
            fontSize: text.fontSize,
            fontWeight: text.fontWeight,
            fontStyle: text.fontStyle,
            letterSpacing: text.letterSpacing,
            wordSpacing: text.wordSpacing,
            height: text.height,
            leadingDistribution: text.leadingDistribution,
            fontFeatures: text.fontFeatures,
            fontVariations: text.fontVariations,
            decoration: text.decoration,
            decorationStyle: text.decorationStyle,
            decorationThickness: text.decorationThickness,
          ),
    textAlign: style.textAlign,
    mouseCursor: style.mouseCursor,
    motion: style.motion,
    hovered: inState(style.hovered),
    focused: inState(style.focused),
    pressed: inState(style.pressed),
    disabled: inState(style.disabled),
  );
}
