part of '../stint_styled.dart';

const _palettes = [
  // Each look has a color of its own.
  StintPalette('own', Color(0xFF4F46E5)),
  StintPalette('red', Color(0xFFE11D48)),
  StintPalette('orange', Color(0xFFEA580C)),
  StintPalette('green', Color(0xFF15803D)),
  StintPalette('blue', Color(0xFF2563EB)),
  StintPalette('violet', Color(0xFF9333EA)),
];

Look _lookOf(StintSettings settings) => Look.all.firstWhere(
  (look) => look.name.toLowerCase() == settings.preset,
  orElse: () => Look.all[1],
);

StyledThemeData _themeOf(
  StintSettings settings, {
  required bool isDark,
  Look? look,
}) {
  final palette = settings.palette;
  return (look ?? _lookOf(settings))
      .theme(
        isDark: isDark,
        color: palette == null || palette.id == 'own' ? null : palette.swatch,
      )
      .merge(
        StyledThemeData(density: settings.compact ? RawDensity.compact : null),
      );
}

/// Every look, each on a button that has that look already, and its color.
class _LookPicker extends StatelessWidget {
  const _LookPicker({required this.settings});

  final StintSettings settings;

  @override
  Widget build(BuildContext context) {
    final words = settings.words;
    final isDark = switch (settings.appearance) {
      Appearance.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      final appearance => appearance == Appearance.dark,
    };
    final current = _lookOf(settings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Semantics(
          container: true,
          label: words.look,
          explicitChildNodes: true,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final look in Look.all)
                StyledTheme(
                  data: _themeOf(settings, isDark: isDark, look: look),
                  inherit: false,
                  child: StyledToggle(
                    selected: look == current,
                    onChanged: (_) => settings.update(
                      () => settings.preset = look.name.toLowerCase(),
                    ),
                    child: Text(words.lookName(look)),
                  ),
                ),
            ],
          ),
        ),
        StyledRadioGroup.custom(
          value: settings.palette?.id,
          onChanged: (id) => settings.update(() => settings.accent = id),
          semanticLabel: words.color,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final palette in settings.palettes)
                _ColorRadio(
                  id: palette.id,
                  color: palette.id != 'own'
                      ? palette.swatch
                      : isDark
                      ? current.darkColor
                      : current.color,
                  name: words.colorName(palette),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ColorRadio extends StatelessWidget {
  const _ColorRadio({
    required this.id,
    required this.color,
    required this.name,
  });

  final String id, name;
  final Color color;

  @override
  Widget build(BuildContext context) => StyledTooltip(
    message: name,
    child: StyledRadio(
      value: id,
      semanticLabel: name,
      style: Style(
        width: 30,
        height: 30,
        color: color,
        side: BorderSide.none,
        hovered: const Style(scale: 1.1),
        selected: Style(color: color, side: BorderSide.none),
      ),
      markStyle: Style(
        width: 12,
        height: 12,
        color: color.computeLuminance() > 0.4
            ? const Color(0xFF000000)
            : const Color(0xFFFFFFFF),
      ),
    ),
  );
}

/// Changes the look from every page, at the side of a wide window.
class _LookButton extends StatelessWidget {
  const _LookButton({required this.settings});

  final StintSettings settings;

  @override
  Widget build(BuildContext context) => StyledPopover.plain(
    semanticLabel: settings.words.look,
    // Its icon and its words are right below those of the places.
    style: const Style(padding: EdgeInsets.symmetric(horizontal: 12)),
    popoverStyle: const Style(width: 300),
    builder: (context, close) => ListenableBuilder(
      listenable: settings,
      builder: (context, _) => _LookPicker(settings: settings),
    ),
    child: Row(
      spacing: 8,
      children: [
        const Icon(LucideIcons.paintbrush, size: 20),
        Flexible(child: Text(settings.words.lookName(_lookOf(settings)))),
      ],
    ),
  );
}
