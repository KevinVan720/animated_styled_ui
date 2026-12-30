import 'dart:math' show max, min, sqrt;
import 'dart:ui' show ColorSpace;

import 'package:animated_styled_ui/src/chart_colors.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawDensity, RawGlyphs, RawMotionMode, RawTapTargets;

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
    required this._accent,
    required this._onAccent,
    required this._hidden,
    required this.radius,
    required this.density,
    required this.target,
    required this.wantsContrast,
    required this._whiteFrom,
    required this._themes,
    required this._motions,
  });

  /// Finds out what is around the [context].
  factory BaseLook.of(BuildContext context) {
    final themes = StyledTheme.allOf(context);
    final text =
        AllThemes.inkOf(context) ??
        // Texts without any color are white.
        _steady(RestingTextStyle.of(context).color ?? white);
    // The same gray can be on a light page and on a dark one. But somebody could
    // have put another color in between, and then nobody could read it on this
    // one.
    final ground = AllThemes.groundOf(context);
    final isDark = ground != null && _contrast(blend(text, ground), ground) >= 3
        ? _isDarker(ground, text)
        : _isLight(text);
    final surface =
        _last(themes, (theme) => theme.surfaceColor) ??
        (isDark ? darkSurface : white);
    // Many texts are a little translucent, but a button shouldn't be.
    final ink = blend(text, isDark ? black : white);
    final page = [?ground, surface].firstWhere(
      (color) =>
          _isLight(color) != _isLight(ink) || _contrast(color, ink) >= 4.5,
      orElse: () => isDark ? black : white,
    );
    final accent = _last(themes, (theme) => theme.accentColor) ?? ink;
    Color? onAccent;
    for (final theme in themes) {
      if (theme.accentColor != null) onAccent = null;
      onAccent = theme.onAccentColor ?? onAccent;
    }
    final wantsContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    final whiteFrom = _enoughForWhite(ink, page, wantsContrast: wantsContrast);
    return BaseLook._(
      ink: ink,
      page: page,
      surface: surface,
      onSurface: _textOn(surface, ink, whiteFrom),
      accent: accent,
      onAccent: onAccent ?? _textOn(accent, surface, whiteFrom),
      hidden: page == ground
          ? AllThemes.hiddenOf(context)
          : hiddenOn(page, themes, around: const {}),
      // Flutter draws sharp corners for an infinite one.
      radius: min(_last(themes, (theme) => theme.cornerRadius) ?? 8, 9999),
      density: _last(themes, (theme) => theme.density) ?? RawDensity.standard,
      target: RawTapTargets.of(context).sizeOn().height,
      wantsContrast: wantsContrast,
      whiteFrom: whiteFrom,
      themes: themes,
      motions: motionsIn(context),
    );
  }

  /// All themes around the component, from the outermost to the closest one.
  final List<StyledThemeData> _themes;

  /// How much motion somebody wants.
  final RawMotionMode _motions;

  /// What the closest theme has that has anything there.
  static T? _last<T extends Object>(
    List<StyledThemeData> themes,
    T? Function(StyledThemeData theme) of,
  ) {
    for (final theme in themes.reversed) {
      if (of(theme) case final value?) return value;
    }
    return null;
  }

  /// The color of the texts around the component. If they are paler than the
  /// others on purpose, it is that of the others. See [AllThemes.ink].
  final Color ink;

  /// The color behind the component, as far as that is known.
  final Color page;

  /// The color of what is in front of the page, and of texts on it.
  final Color surface, onSurface;

  /// The color of what is filled or switched on.
  ///
  /// In a box with that color, nobody could see it. So there, it is the [ink].
  Color get accent => _seen(_accent);

  /// The color of texts on the [accent].
  Color get onAccent => _hidden.contains(_accent)
      ? _readable(_accent, on: ink, most: shadeOn(ink), contrast: 4.5)
      : _onAccent;
  final Color _accent, _onAccent;

  /// The colors of the themes that nobody could see on the [page].
  final Set<Color> _hidden;

  Color _seen(Color color) => _hidden.contains(color) ? ink : color;

  /// The colors of these [themes] that nobody could see on a box with the color
  /// [ground], if those [around] it can't be seen beside the box.
  ///
  /// A pale button on a white page is there on purpose, and so is one without a
  /// color. So only a color that is the same as the ground is hidden, but also in
  /// all boxes in there that are only a little lighter or darker.
  static Set<Color> hiddenOn(
    Color? ground,
    List<StyledThemeData> themes, {
    required Set<Color> around,
  }) {
    if (ground == null) return const {};
    return {
      for (final of in _strongColors)
        if (_last(themes, of) case final color?
            when _isSame(ground, color) ||
                around.contains(color) && _contrast(ground, color) < 2)
          color,
    };
  }

  static final _strongColors = <Color? Function(StyledThemeData theme)>[
    (theme) => theme.accentColor,
    (theme) => theme.infoColor,
    (theme) => theme.successColor,
    (theme) => theme.warningColor,
    (theme) => theme.errorColor,
  ];

  static bool _isSame(Color ground, Color color) {
    final Color(:r, :g, :b) = blend(color, ground);
    return color.a > 0.5 &&
        [
          r - ground.r,
          g - ground.g,
          b - ground.b,
        ].every((way) => way.abs() < 0.02);
  }

  /// This [fill] of a box, if somebody has given a [mark] in it that color.
  ///
  /// They have chosen it for the accent color, or for that of an error. If the
  /// [ink] is there instead, nobody may see the mark. Then the box has the color
  /// that it was chosen for.
  Color fillBelow(Color? mark, Color fill) {
    if (mark == null || fill != ink || _hidden.isEmpty) return fill;
    final hidden = _hidden.first;
    double seenOn(Color color) => _contrast(blend(mark, color), color);
    return seenOn(fill) < min(3, seenOn(hidden)) ? hidden : fill;
  }

  /// How round the corners of a button are.
  final double radius;

  /// How much space the plain looks take. `lookOf` takes care of that.
  final RawDensity density;

  /// How high everything has to be at least that somebody taps. An app can ask
  /// for more than usual.
  final double target;

  /// Whether somebody has asked their device for a high contrast.
  final bool wantsContrast;

  /// How much contrast white texts need on a strong color. With less, they are
  /// black.
  final double _whiteFrom;

  /// Everybody expects white texts on a strong blue, red or green, although
  /// black ones often have more contrast there. So they are white if that is
  /// clear enough, as in Flutter's own `ThemeData.estimateBrightnessForColor`.
  ///
  /// They don't have to be if somebody wants more contrast, or has black texts
  /// on such a color themselves.
  static double _enoughForWhite(
    Color ink,
    Color page, {
    required bool wantsContrast,
  }) => wantsContrast || _isDarker(ink, page) && _contrast(white, page) >= 3
      ? 4.5
      : 3;

  /// Whether white texts are clear enough on this. On a gray, nobody expects
  /// them, so there they need as much contrast as all others.
  static bool _canBeWhite(Color background, double whiteFrom) {
    final Color(:r, :g, :b) = background;
    final isGray = max(r, max(g, b)) - min(r, min(g, b)) < 0.2;
    return _contrast(white, background) >= (isGray ? 4.5 : whiteFrom);
  }

  StyleMotion _motionOr(StyleMotion plain) =>
      lessOf(_last(_themes, (theme) => theme.motion) ?? plain, _motions);

  /// Whether the button of a menu or a popover turns into that.
  bool get popupsMorph => _last(_themes, (theme) => theme.popupsMorph) ?? false;

  /// The icons that components draw by themselves.
  RawGlyphs get glyphs =>
      _themes.fold(drawnGlyphs, (glyphs, theme) => glyphs.merge(theme.glyphs));

  /// The color of what is wrong.
  Color get error => toneColor(StyledTone.error);

  /// Whether this is on a dark page.
  bool get isDark => _isDarker(page, ink);

  /// The color of what has this [tone].
  Color toneColor(StyledTone tone) => _seen(_colorOf(tone));

  Color _colorOf(StyledTone tone) {
    final isDark = this.isDark;
    return switch (tone) {
      StyledTone.neutral => ink,
      StyledTone.accent => _accent,
      StyledTone.info =>
        _last(_themes, (theme) => theme.infoColor) ??
            (isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB)),
      StyledTone.success =>
        _last(_themes, (theme) => theme.successColor) ??
            (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D)),
      StyledTone.warning =>
        _last(_themes, (theme) => theme.warningColor) ??
            (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309)),
      StyledTone.error =>
        _last(_themes, (theme) => theme.errorColor) ??
            (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626)),
    };
  }

  /// The color of the texts that have this [tone].
  Color toneText(StyledTone tone) => readable(toneColor(tone));

  /// The colors of the series of a chart.
  List<Color> get chartColors =>
      _last(_themes, (theme) => theme.chartColors) ??
      chartColorsAfter(readable(accent, contrast: 3), isDark: isDark);

  /// How something answers to a finger or a mouse.
  StyleMotion get motion => _motionOr(
    const StyleMotion.spring(duration: Duration(milliseconds: 180)),
  );

  /// How something opens or closes, or moves a longer way.
  StyleMotion get slowMotion => _motionOr(
    const StyleMotion.spring(duration: Duration(milliseconds: 260)),
  );

  /// How a mark appears.
  StyleMotion get popMotion => _motionOr(
    const StyleMotion.spring(
      duration: Duration(milliseconds: 260),
      bounce: 0.4,
    ),
  );

  /// How something makes space for itself, and appears after that.
  StyleMotion get calmMotion => _motionOr(
    const StyleMotion.spring(duration: Duration(milliseconds: 400)),
  );

  /// A translucent [ink].
  Color tint(double opacity) => ink.withValues(alpha: opacity);

  /// The color of a track that is empty, so that a thumb in the color of the
  /// [surface] can be seen on it.
  Color get groove {
    for (var opacity = 0.5; opacity < 1; opacity += 0.05) {
      final color = tint(opacity);
      if (_contrast(blend(color, page), surface) >= 3) return color;
    }
    return ink;
  }

  /// The color of what is still empty beside something with this look, such as
  /// the rest of a progress bar. It is lighter or darker than that, so nobody
  /// has to see colors to tell them apart.
  ///
  /// If there is also something to see in the rest, it can be as strong as
  /// [most], as long as it isn't too much like the other one.
  Color emptyBeside(Style fill, {double most = 0.2}) {
    // The page may be a little darker than it seems to be, so this is a little
    // more than the 3 that people need.
    final enough = wantsContrast ? 3.5 : 1.5;
    final fills = _fillsOf(fill.color == null ? Style(color: accent) : fill);
    for (final opacity in [
      for (var opacity = most; opacity > 0.2; opacity -= 0.05) opacity,
      for (var opacity = 0.2; opacity < 1; opacity += 0.05) opacity,
    ]) {
      final color = tint(opacity), empty = blend(color, page);
      if (fills.every((fill) => _contrast(empty, fill) >= enough)) return color;
    }
    return ink;
  }

  /// Corners that are [times] as round as those of a button.
  OutlinedBorder corners([double times = 1, double most = double.infinity]) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(min(radius * times, most)),
      );

  /// The corners of a box around some rows. They are never so round that they
  /// cut off what is in the corner of a row, or that a tap in a row misses it.
  OutlinedBorder get cornersAroundRows {
    const usual = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    final EdgeInsets(:left, :top) = density.padding(usual, least: 4);
    return corners(1.5, min(24, left + top + sqrt(2 * left * top)));
  }

  /// The [accent] for texts.
  Color get accentText => _accentWith(4.5);

  /// The [accent] for thin lines.
  Color get accentLine => _accentWith(3);

  /// The [accent], or a stronger one with this [contrast]. A yellow would turn
  /// into brown for that, so then it is the [ink].
  Color _accentWith(double contrast) =>
      _contrast(accent, page) >= 2 ? readable(accent, contrast: contrast) : ink;

  /// The [error] color for texts.
  Color get errorText => readable(error);

  /// The color of a text that is less important than those around it.
  Color get paleText => on(const Style(), tint(0.62));

  /// A [color] for texts. If they aren't easy to read in it, it gets more like
  /// the [ink].
  Color readable(Color color, {double contrast = 4.5}) =>
      _readable(color, on: page, most: ink, contrast: contrast);

  static Color _readable(
    Color color, {
    required Color on,
    required Color most,
    required double contrast,
  }) {
    for (var part = 0.0; part < 1; part += 0.1) {
      final mixed = Color.lerp(color, most, part)!;
      if (_contrast(mixed, on) >= contrast) return mixed;
    }
    return most;
  }

  /// The style of a text for something that nobody can undo, in a box with this
  /// [look].
  Style destructiveTextOn(Style look) =>
      Style(textStyle: TextStyle(color: inside(look).errorText));

  /// The color of something that lies in a gray box. If the texts in there are
  /// light, it is lighter than the box, too.
  Color get raised => isDark ? blend(tint(0.14), page) : surface;

  /// The color of texts on a [background]: the [preferred] one, if they are easy
  /// to read with it. Otherwise, this is white or black.
  Color textOn(Color background, Color preferred) =>
      _textOn(background, preferred, _whiteFrom);

  static Color _textOn(Color background, Color preferred, double whiteFrom) {
    final contrast = _contrast(background, preferred);
    final canBeWhite = _canBeWhite(background, whiteFrom);
    if (_isDarker(background, preferred) &&
        contrast >= (canBeWhite ? whiteFrom : 4.5)) {
      return preferred;
    }
    if (canBeWhite) return white;
    return contrast >= 4.5 ? preferred : black;
  }

  /// The [ink] for components between [texts] with this color. The [ground] is
  /// the color behind them, if it isn't the [page].
  Color inkBeside(Color texts, {Color? ground}) =>
      ground != null && ground != page || !_isPaler(texts) ? texts : ink;

  /// Whether a [color] is the [ink], only with less contrast.
  bool _isPaler(Color color) {
    final seen = blend(color, page);
    List<double> way(Color to) => [to.r - page.r, to.g - page.g, to.b - page.b];
    final whole = way(ink), way_ = way(seen);
    double times(List<double> a, List<double> b) =>
        a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    final part = times(way_, whole) / times(whole, whole);
    if (part <= 0 || part > 1) return false;
    for (final (index, way) in way_.indexed) {
      if ((way - whole[index] * part).abs() > 0.08) return false;
    }
    return true;
  }

  /// The color of something that is on a box with this [look]: the [preferred]
  /// one, if there is enough [contrast] between both.
  Color on(Style look, Color preferred, {double contrast = 4.5}) {
    final fills = _fillsOf(look);
    // Somebody can say what is on the accent color.
    if (preferred == onAccent && fills.every((fill) => fill == accent)) {
      return preferred;
    }
    double worst(Color color) =>
        [for (final fill in fills) _contrast(blend(color, fill), fill)]
            .reduce(min);
    // Nothing has to be easier to read than the texts of the page.
    final enough = min(contrast, _contrast(ink, page));
    // Texts are white on a strong color, and pale texts are a pale white.
    final canBeWhite =
        contrast >= 4.5 && fills.every((fill) => _canBeWhite(fill, _whiteFrom));
    if (canBeWhite && fills.any((fill) => _isDarker(preferred, fill))) {
      preferred = white.withValues(alpha: preferred.a);
    }
    final colors = [
      preferred,
      // A pale text can be a little stronger.
      for (var opacity = preferred.a + 0.05; opacity < 1; opacity += 0.05)
        preferred.withValues(alpha: opacity),
      if (canBeWhite) white,
      ink,
      surface,
      white,
      black,
    ];
    for (final color in colors) {
      if (worst(color) >= (canBeWhite && color == white ? 0 : enough)) {
        return color;
      }
    }
    // Nothing fits a gradient from white to black.
    return colors.reduce((a, b) => worst(b) > worst(a) ? b : a);
  }

  /// The same for something that is in a box with this [look].
  BaseLook inside(Style look) {
    final text = look.textStyle?.color, fills = _fillsOf(look);
    Color inkOn(Color fill) => text == null ? on(look, ink) : blend(text, fill);
    // Where the texts are the hardest to read, everything else is, too.
    final fill = fills.reduce(
      (a, b) => _contrast(inkOn(b), b) < _contrast(inkOn(a), a) ? b : a,
    );
    return BaseLook._(
      ink: inkOn(fill),
      page: fill,
      surface: surface,
      onSurface: onSurface,
      accent: _accent,
      onAccent: _onAccent,
      hidden: hiddenOn(fill, _themes, around: _hidden),
      radius: radius,
      density: density,
      target: target,
      wantsContrast: wantsContrast,
      whiteFrom: _enoughForWhite(
        inkOn(fill),
        fill,
        wantsContrast: wantsContrast,
      ),
      themes: _themes,
      motions: _motions,
    );
  }

  /// All colors that are behind something in a box with this [look].
  ///
  /// Those of an image are not known, so it should also have a color like them.
  List<Color> _fillsOf(Style look) {
    final Style(:color, :gradient) = look;
    final below = color == null ? page : blend(color, page);
    return [
      if (gradient == null) below,
      for (final color in gradient?.colors ?? const <Color>[])
        blend(color, below),
    ];
  }

  /// The line around something that has the focus. Everybody can read the texts
  /// on the page, so everybody can also see this.
  Style get focusRing => Style(outline: BorderSide(color: ink, width: 2));

  /// The same inside of something that is too close to others.
  ///
  /// With an [edge], it is at the edge of a box with that look. The border of
  /// the box is in front of it, so the line has to be wider than that.
  Style focusLine([Style? edge]) => Style(
    side: BorderSide(color: ink, width: 2 + (edge == null ? 0 : coverOf(edge))),
  );

  /// How much the border of a box with this [look] covers at its edges.
  static double coverOf(Style look) {
    final border = switch (look) {
      Style(:final side?) => side,
      Style(shape: OutlinedBorder(:final side)) => side,
      _ => BorderSide.none,
    };
    final isSeen = border.style != BorderStyle.none && border.color.a > 0.5;
    return isSeen ? border.strokeInset : 0;
  }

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

  /// What is in front of a dark page.
  static const darkSurface = Color(0xFF1B1B1F);

  /// Whether dark texts can be read better on this [color] than light ones.
  static bool isLight(Color color) => _isLight(color);
  static bool _isLight(Color color) => color.computeLuminance() > 0.4;
  static bool _isDarker(Color color, Color other) =>
      color.computeLuminance() < other.computeLuminance();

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

  /// What can be seen if the color [above] is on top of the one [below].
  ///
  /// An app can have colors of a larger color space, such as Display P3. They
  /// can only be mixed with others after they are in the same one.
  static Color blend(Color above, Color below) {
    if (above.colorSpace == below.colorSpace) {
      return Color.alphaBlend(above, below);
    }
    Color plain(Color color) => color.withValues(colorSpace: ColorSpace.sRGB);
    return Color.alphaBlend(plain(above), plain(below));
  }

  /// How well one of these can be seen on the other, with the steps that the
  /// colors of a screen have.
  static double _contrast(Color a, Color b) {
    final one = _steady(a).computeLuminance();
    final other = _steady(b).computeLuminance();
    return (max(one, other) + 0.05) / (min(one, other) + 0.05);
  }

  /// Black or white, whichever can be seen better on this [color].
  static Color shadeOn(Color color) => _isLight(color) ? black : white;
}

/// Finds the style that a theme has for a part of a component, for its kind, or
/// for another part that it takes its form from.
typedef PartOfTheme = Style? Function(StyledThemeData theme);

/// Finds out what a part of a component looks like while it is in these
/// [states].
///
/// There are several layers: the [plain] look, those of all themes around the
/// component, its [own] style, and what [always] has to be like that. What is
/// missing in the styles that somebody gives to the component has to fit them,
/// so that one color is enough. See [StyledThemeData] for the rules.
///
/// In a theme, a [kind] finds the style of everything that is like this part,
/// and [part] that of only this one. If it has a form like another part, but
/// colors of its own, then [formOf] finds the style of the other one.
///
/// Without [followsDensity], the [plain] look always takes the same space.
///
/// The result has no styles for states any more, except for [Style.hidden].
Style lookOf(
  BuildContext context, {
  required BaseLook base,
  required Style plain,
  PartOfTheme? kind,
  PartOfTheme? formOf,
  required PartOfTheme part,
  Style? own,
  Style? always,
  bool followsDensity = true,
  Set<WidgetState> states = const {},
  Set<WidgetState> answersTo = const {},
}) {
  final given = [
    for (final theme in StyledTheme.allOf(context)) ...[
      ?kind?.call(theme),
      if (formOf?.call(theme) case final style?) withoutColors(style),
      ?part(theme),
    ],
    ?own,
  ];
  final layers = [if (followsDensity) _dense(plain, base) else plain, ...given];
  var (:look, :hasPlainText, :hasPlainFill) = _stack(layers, states);

  // Everybody has to see an error, what is chosen, and where the focus is, with
  // any border.
  final isFocused = states.contains(WidgetState.focused);
  if (isFocused ||
      states.contains(WidgetState.error) ||
      states.contains(WidgetState.selected) && plain.selected?.side != null) {
    look = look.merge(Style(side: _borderIn(states, plain, given, base)));
  }
  if (isFocused) look = look.merge(_focusOn(look, states, plain, given, base));

  // A text without a color of its own can be read on any fill.
  if (hasPlainText) {
    final color = look.textStyle?.color ?? base.ink;
    final fitting = base.on(look, color);
    if (fitting != color) {
      look = look.merge(Style(textStyle: TextStyle(color: fitting)));
    }
  } else if (look.color case final fill? when hasPlainFill) {
    final below = base.fillBelow(look.textStyle!.color, fill);
    if (below != fill) look = look.merge(Style(color: below));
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
        motion: ownMotionIn(context, hidden.motion),
      ),
    );
  }
  return look.merge(
    Style(
      motion: motionIn(context, look.motion ?? const StyleMotion.spring()),
      hidden: hidden,
    ),
  );
}

/// The [plain] look with as much space as the theme wants. Nothing gets too low
/// for a finger because of that.
Style _dense(Style plain, BaseLook base) {
  final BaseLook(:density, :target) = base;
  if (density.horizontal == 0 && density.vertical == 0) return plain;
  final Style(:minHeight, :padding) = plain;
  return plain.merge(
    Style(
      minHeight: minHeight == null
          ? null
          : density.height(minHeight, least: min(minHeight, target)),
      padding: switch (padding) {
        final EdgeInsets padding => density.padding(padding, least: 4),
        final EdgeInsetsDirectional padding => switch (density.padding(
          EdgeInsets.fromLTRB(
            padding.start,
            padding.top,
            padding.end,
            padding.bottom,
          ),
          least: 4,
        )) {
          EdgeInsets(:final left, :final top, :final right, :final bottom) =>
            EdgeInsetsDirectional.fromSTEB(left, top, right, bottom),
        },
        _ => padding,
      },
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
/// texts and that of the box come from the first one, or from nowhere.
///
/// What a layer has for the [_touches] only goes with its own colors: if
/// another layer makes something red, it doesn't turn blue under a mouse. What
/// it has for the [_facts] stays until another layer has something for the same
/// one. Otherwise, a red checkbox would look the same with and without a check
/// mark.
({Style look, bool hasPlainText, bool hasPlainFill}) _stack(
  List<Style> layers,
  Set<WidgetState> states,
) {
  var look = const Style(), hasPlainText = true, hasPlainFill = true;
  void add(int layer, Style? style) {
    if (style == null) return;
    look = look.merge(style);
    if (style.textStyle?.color != null) hasPlainText = layer == 0;
    if ((style.color ?? style.gradient) != null) hasPlainFill = layer == 0;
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
  return (look: look, hasPlainText: hasPlainText, hasPlainFill: hasPlainFill);
}

/// The color that somebody has given to a part of a component while it is in
/// these [states], if any.
Color? givenColorOf(
  BuildContext context, {
  required PartOfTheme part,
  required Style? own,
  required Set<WidgetState> states,
}) => _stack([
  const Style(),
  for (final theme in StyledTheme.allOf(context)) ?part(theme),
  ?own,
], states).look.color;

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
/// If nobody has said how it shows an error, the focus or that something is
/// chosen, it is like the one without that, only in another color. For the last
/// two, it is also wider.
BorderSide? _borderIn(
  Set<WidgetState> states,
  Style plain,
  List<Style> given,
  BaseLook base,
) {
  for (final state in const [
    WidgetState.error,
    WidgetState.focused,
    WidgetState.selected,
  ]) {
    final line = _styleFor(state, plain)?.side;
    if (line == null ||
        !states.contains(state) ||
        _isGiven(given, state, (style) => style.side)) {
      continue;
    }
    final usual = _borderIn(states.difference({state}), plain, given, base);
    if (line.style == BorderStyle.none ||
        usual == null ||
        usual.style == BorderStyle.none) {
      return line;
    }
    final more = switch (state) {
      WidgetState.error => 0,
      WidgetState.focused when _isLike(usual, line, base) => 2,
      _ => 1,
    };
    return BorderSide(
      color: line.color,
      width: max(line.width, usual.width + more),
      strokeAlign: usual.strokeAlign,
    );
  }
  final Style(:side, :shape) = _stack([plain, ...given], states).look;
  return side ?? (shape is OutlinedBorder ? shape.side : null);
}

/// What else shows the focus in something with this [look], if nobody has said
/// how that should be.
Style _focusOn(
  Style look,
  Set<WidgetState> states,
  Style plain,
  List<Style> given,
  BaseLook base,
) {
  const focused = WidgetState.focused;
  final Style(:outline, :side) = plain.focused ?? const Style();
  final usual = _stack([plain, ...given], states.difference({focused})).look;
  if (outline != null && !_isGiven(given, focused, (style) => style.outline)) {
    final before = usual.outline;
    final isLike = before != null && _isLike(before, outline, base);
    return Style(
      outline: isLike
          ? outline.copyWith(width: max(outline.width, before.width + 2))
          : outline,
    );
  }
  if (side != null &&
      look.outline == usual.outline &&
      !_isGiven(given, focused, (style) => style.side)) {
    // On something of almost the same color, it needs another line beside it.
    final line = look.side!, fill = base.inside(look).page;
    if (BaseLook._contrast(line.color, fill) < 3) {
      final inner = BoxShadow(
        color: BaseLook.shadeOn(fill),
        spreadRadius: line.strokeInset + 2,
      );
      return Style(insetShadows: [inner, ...?look.insetShadows]);
    }
  }
  return const Style();
}

/// Whether the [line] for the focus has almost the color of the [usual] one. If
/// it takes its place, only a greater width shows the focus then.
bool _isLike(BorderSide usual, BorderSide line, BaseLook base) {
  final before = BaseLook.blend(usual.color, base.page), now = line.color;
  final changes = [now.r - before.r, now.g - before.g, now.b - before.b];
  return usual.style != BorderStyle.none &&
      changes.every((change) => change.abs() < 0.25);
}

/// How much space there is between the edges of something with this [look] and
/// what is in it.
EdgeInsets paddingOf(BuildContext context, Style look) =>
    (look.padding ?? EdgeInsets.zero).resolve(Directionality.of(context));

/// Only what the box with this [look] is drawn like, without any space in it or
/// around it.
Style withoutSpace(Style look) => Style(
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
);

/// The same [look] without what is around it: its margin, and its place in the
/// space that there is.
///
/// Both belong around everything that can be tapped. See `Place`, which can
/// also take care of the width. Then the rest [isWide], so it fills that. If
/// it is only a part of something with that width, it has none ([hasWidth]).
///
/// An alignment makes a box fill the space that it gets. If something else
/// takes care of it, the box doesn't have to be [isAligned]. And it only has a
/// height of its own if it [hasHeight].
Style lookInside(
  Style look, {
  bool isWide = false,
  bool hasWidth = true,
  bool hasHeight = true,
  bool isAligned = true,
}) => Style(
  width: isWide
      ? double.infinity
      : hasWidth
      ? look.width
      : null,
  height: hasHeight ? look.height : null,
  minWidth: isWide || !hasWidth ? null : look.minWidth,
  maxWidth: isWide || !hasWidth ? null : look.maxWidth,
  minHeight: hasHeight ? look.minHeight : null,
  maxHeight: hasHeight ? look.maxHeight : null,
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
