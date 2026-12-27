import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/tab_order.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Everything that is below the pages of an app: its theme, its color and the
/// style of its texts.
///
/// A `StyledApp` has one already. In any other app, it goes into the `builder`:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => StyledHost(
///     theme: const StyledThemeData(accentColor: Color(0xFF4F46E5)),
///     child: child!,
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// If the theme changes, or if it gets dark, everything moves to its new look.
class StyledHost extends StatelessWidget {
  /// Creates the surroundings of an app.
  const StyledHost({
    super.key,
    this.theme,
    this.darkTheme,
    this.brightness,
    required this.child,
  });

  /// What the app looks like.
  final StyledThemeData? theme;

  /// What is different about it in the dark. This goes on top of the [theme].
  ///
  /// Without colors for its pages, an app is black and white, and it turns dark
  /// by itself.
  final StyledThemeData? darkTheme;

  /// Whether the app is light or dark. Without this, it is what somebody has
  /// chosen for their device.
  final Brightness? brightness;

  /// The app.
  final Widget child;

  /// The theme in the light or in the dark, with a color for the pages and one
  /// for the texts.
  static StyledThemeData _themeIn(
    Brightness brightness,
    StyledThemeData? theme,
    StyledThemeData? darkTheme,
  ) {
    final isDark = brightness == Brightness.dark;
    final data = (theme ?? const StyledThemeData()).merge(
      isDark ? darkTheme : null,
    );
    final page = data.pageColor ?? (isDark ? darkPage : BaseLook.white);
    return data.merge(
      StyledThemeData(
        pageColor: page,
        textStyle: TextStyle(
          color:
              data.textStyle?.color ??
              (BaseLook.isLight(page) ? darkText : lightText),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _themeIn(
      brightness ?? MediaQuery.platformBrightnessOf(context),
      theme,
      darkTheme,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BaseLook.isLight(data.pageColor!)
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: StyledTheme(
        data: data,
        // The texts above the pages of a `MaterialApp` are red, as a warning.
        child: DefaultTextStyle(
          style: const TextStyle(fontSize: 14).merge(data.textStyle),
          child: Builder(
            builder: (context) {
              final look = pageLookOf(context);
              return Part(
                look: look,
                // Only a page that is opened comes from somewhere.
                appears: false,
                ground: BaseLook.of(context).inside(look).page,
                child: OnPage(
                  child: _Selection(
                    child: TabOrder(child: PressOnce(child: child)),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<StyledThemeData>(
          'theme',
          theme,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<StyledThemeData>(
          'darkTheme',
          darkTheme,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<Brightness>('brightness', brightness, defaultValue: null),
      );
  }
}

/// The color of the cursor and of selected texts, also in Flutter's own
/// widgets.
class _Selection extends StatelessWidget {
  const _Selection({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final line = BaseLook.of(context).accentLine;
    return DefaultSelectionStyle(
      cursorColor: line,
      selectionColor: line.withValues(alpha: 0.3),
      child: child,
    );
  }
}
