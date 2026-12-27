import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'section.dart';

/// Lets somebody make a theme of their own, for the whole app.
class ThemePage extends StatelessWidget {
  const ThemePage({super.key, required this.theme, required this.onChanged});

  final StyledThemeData theme;
  final ValueChanged<StyledThemeData> onChanged;

  static const _colors = {
    'Red': Color(0xFFE11D48),
    'Orange': Color(0xFFEA580C),
    'Yellow': Color(0xFFFACC15),
    'Green': Color(0xFF16A34A),
    'Blue': Color(0xFF2563EB),
    'Violet': Color(0xFF9333EA),
  };
  static const _motions = <String, StyleMotion?>{
    'As it is': null,
    'Slow': StyleMotion.spring(duration: Duration(milliseconds: 700)),
    'Bouncy': StyleMotion.spring(
      duration: Duration(milliseconds: 450),
      bounce: 0.5,
    ),
    'None': StyleMotion.none,
  };

  void _change({
    Color? color,
    double? radius,
    StyleMotion? Function()? motion,
  }) {
    onChanged(
      StyledThemeData(
        accentColor: color ?? theme.accentColor,
        cornerRadius: radius ?? theme.cornerRadius,
        motion: motion == null ? theme.motion : motion(),
      ),
    );
  }

  String get _code {
    final color = theme.accentColor!.toARGB32().toRadixString(16).toUpperCase();
    final motion = switch (theme.motion) {
      null => '',
      StyleMotion.none => '\n    motion: StyleMotion.none,',
      SpringMotion(:final duration, :final bounce) =>
        '\n    motion: StyleMotion.spring('
            '\n      duration: Duration(milliseconds: '
            '${duration.inMilliseconds}),'
            '${bounce == 0 ? '' : '\n      bounce: $bounce,'}'
            '\n    ),',
      CurveMotion() => '',
    };
    return 'StyledTheme(\n'
        '  data: const StyledThemeData(\n'
        '    accentColor: Color(0x$color),\n'
        '    cornerRadius: ${theme.cornerRadius!.round()},$motion\n'
        '  ),\n'
        '  child: app,\n'
        ')';
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Section(
              'Color',
              children: [
                StyledRadioGroup.custom(
                  value: theme.accentColor,
                  onChanged: (color) => _change(color: color),
                  semanticLabel: 'Color',
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      for (final MapEntry(key: name, value: color)
                          in _colors.entries)
                        StyledRadio(
                          value: color,
                          semanticLabel: name,
                          // These styles go on top of those of the theme.
                          style: Style(
                            width: 40,
                            height: 40,
                            color: color,
                            side: BorderSide.none,
                            hovered: const Style(scale: 1.1),
                            selected: Style(
                              color: color,
                              side: BorderSide.none,
                            ),
                          ),
                          markStyle: Style(
                            width: 16,
                            height: 16,
                            color: color.computeLuminance() > 0.4
                                ? const Color(0xFF000000)
                                : const Color(0xFFFFFFFF),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Section(
              'Corners',
              children: [
                StyledSlider(
                  value: theme.cornerRadius!,
                  max: 24,
                  divisions: 24,
                  onChanged: (radius) => _change(radius: radius),
                  semanticLabel: 'Radius of the corners',
                ),
              ],
            ),
            Section(
              'How things move',
              children: [
                StyledSegmentedButton(
                  options: {for (final name in _motions.keys) name: Text(name)},
                  value: _motions.entries
                      .firstWhere((entry) => entry.value == theme.motion)
                      .key,
                  onChanged: (name) => _change(motion: () => _motions[name]),
                  semanticLabel: 'How things move',
                ),
              ],
            ),
            Section(
              'That is all',
              children: [
                const Text('The whole app looks like this now:'),
                StyledContainer(
                  style: Style(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    color: DefaultTextStyle.of(context).style.color!
                        .withValues(alpha: 0.06),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(theme.cornerRadius!),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'monospace',
                      fontFamilyFallback: ['Menlo', 'Courier'],
                      fontSize: 13,
                    ),
                  ),
                  child: Text(_code),
                ),
                StyledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _code));
                    showStyledToast(context: context, message: 'Copied.');
                  },
                  child: const Text('Copy the code'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
