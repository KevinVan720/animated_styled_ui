import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/looks/looks.dart';
import 'package:animated_styled_ui_example/play_pause.dart';
import 'package:animated_styled_ui_example/shapes.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_core/studio.dart';
import 'package:ui_core/ui_core.dart';

part 'src/composer.dart';
part 'src/kit.dart';
part 'src/look_picker.dart';
part 'src/marks.dart';
part 'src/pages.dart';
part 'src/projects.dart';
part 'src/time.dart';
part 'src/today.dart';
part 'src/words.dart';
part 'src/workspace.dart';

/// Stint, a planner for a small team, in several looks that turn into one
/// another while it runs.
class StintStyled extends StatefulWidget {
  const StintStyled({
    super.key,
    this.launch = const StintLaunch(),
    this.repository,
  });

  /// Where it opens, and what it looks like then.
  final StintLaunch launch;

  /// What the team has done so far. Without one, it starts with an example.
  final StintRepository? repository;

  @override
  State<StintStyled> createState() => _StintStyledState();
}

class _StintStyledState extends State<StintStyled> {
  late final _model = StintController(
    widget.repository ?? widget.launch.createRepository(),
    launch: widget.launch,
    palettes: _palettes,
  )..refresh();

  final _workspace = GlobalKey<_WorkspaceState>();

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model.settings,
    builder: (context, _) {
      final settings = _model.settings;
      return StyledApp(
        title: 'Stint',
        debugShowCheckedModeBanner: false,
        // Everything moves to another theme by itself.
        theme: _themeOf(settings, isDark: false),
        darkTheme: _themeOf(settings, isDark: true),
        brightness: switch (settings.appearance) {
          Appearance.system => null,
          Appearance.light => Brightness.light,
          Appearance.dark => Brightness.dark,
        },
        locale: settings.language.locale,
        supportedLocales: StintLanguage.locales,
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          for (final isMac in [false, true]) ...{
            SingleActivator(
              LogicalKeyboardKey.keyK,
              meta: isMac,
              control: !isMac,
            ): VoidCallbackIntent(
              () => _workspace.currentState?.openSearch(),
            ),
            SingleActivator(
              LogicalKeyboardKey.keyS,
              meta: isMac,
              control: !isMac,
            ): VoidCallbackIntent(
              () => _workspace.currentState?.save(),
            ),
          },
        },
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Stint writes its times on the 24-hour clock.
            alwaysUse24HourFormat: true,
            textScaler: switch (settings.scale) {
              null => null,
              final scale => TextScaler.linear(scale),
            },
          ),
          child: StintTapTargets(
            settings: settings,
            // Every page and everything that opens over it is built from this.
            child: StudioScope(
              crew: _model.crew,
              host: _workspace,
              child: child!,
            ),
          ),
        ),
        home: _Workspace(key: _workspace, model: _model),
      );
    },
  );
}
