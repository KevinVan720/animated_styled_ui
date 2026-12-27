import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'components_page.dart';
import 'looks/looks.dart';
import 'player_page.dart';
import 'shapes.dart';
import 'shapes_page.dart';
import 'sign_up_page.dart';
import 'theme_page.dart';

void main() => runApp(const ExampleApp());

/// This is not a `MaterialApp`, but everything also works in one.
class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  String _look = 'Bloom';

  /// Null means that it is like the rest of the device.
  Brightness? _brightness;

  /// The look that somebody makes on the last page.
  StyledThemeData _own = const StyledThemeData(
    accentColor: Color(0xFFE11D48),
    cornerRadius: 20,
  );

  /// The theme of every look, for a light or a dark page.
  Map<String, StyledThemeData> _looks({required bool isDark}) => {
    for (final look in Look.all) look.name: look.theme(isDark: isDark),
    'Yours': Look.all.first.theme(isDark: isDark).merge(_own),
  };

  // Everything moves to another theme by itself.
  @override
  Widget build(BuildContext context) => StyledApp(
    title: 'animated_styled_ui',
    color: const Color(0xFF4F46E5),
    debugShowCheckedModeBanner: false,
    theme: _looks(isDark: false)[_look],
    darkTheme: _looks(isDark: true)[_look],
    brightness: _brightness,
    // The words that a screen reader says are there in 30 languages.
    supportedLocales: RawWidgetsLocalizations.supportedLocales,
    home: HomePage(
      looks: _looks,
      look: _look,
      onLookChanged: (look) => setState(() => _look = look),
      onBrightnessChanged: (value) => setState(() => _brightness = value),
      own: _own,
      onOwnChanged: (theme) => setState(() {
        _own = theme;
        _look = 'Yours';
      }),
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.looks,
    required this.look,
    required this.onLookChanged,
    required this.onBrightnessChanged,
    required this.own,
    required this.onOwnChanged,
  });

  final Map<String, StyledThemeData> Function({required bool isDark}) looks;
  final String look;
  final ValueChanged<String> onLookChanged;
  final ValueChanged<Brightness> onBrightnessChanged;
  final StyledThemeData own;
  final ValueChanged<StyledThemeData> onOwnChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = StyledTheme.of(context).pageColor!.computeLuminance() < 0.3;
    final pages = {
      const StyledDestination(
        label: 'Shapes',
        icon: Icon(Icons.interests_outlined),
      ): const ShapesPage(),
      const StyledDestination(
        label: 'Components',
        icon: Icon(Icons.widgets_outlined),
      ): const ComponentsPage(),
      const StyledDestination(
        label: 'Sign up',
        icon: Icon(Icons.edit_outlined),
      ): const SignUpPage(),
      const StyledDestination(
        label: 'Player',
        icon: Icon(Icons.headphones_outlined),
      ): const PlayerPage(),
      const StyledDestination(
        label: 'Theme',
        icon: Icon(Icons.palette_outlined),
      ): ThemePage(
        theme: widget.own,
        onChanged: widget.onOwnChanged,
      ),
    };

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: _LookBar(
            looks: widget.looks(isDark: isDark),
            selected: widget.look,
            onSelected: widget.onLookChanged,
            isDark: isDark,
            onDarkChanged: (isDark) => widget.onBrightnessChanged(
              isDark ? Brightness.dark : Brightness.light,
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            // A bar on a phone, a rail in a wider window, and a drawer in a
            // very wide one.
            child: StyledAppShell(
              destinations: pages.keys.toList(),
              selectedIndex: _page,
              onDestinationSelected: (page) => setState(() => _page = page),
              body: IndexedStack(
                index: _page,
                children: [
                  for (final (index, page) in pages.values.indexed)
                    // What nobody sees doesn't have to move.
                    TickerMode(enabled: index == _page, child: page),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Buttons for all looks, each of which has that look already.
class _LookBar extends StatelessWidget {
  const _LookBar({
    required this.looks,
    required this.selected,
    required this.onSelected,
    required this.isDark,
    required this.onDarkChanged,
  });

  final Map<String, StyledThemeData> looks;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool isDark;
  final ValueChanged<bool> onDarkChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            spacing: 10,
            children: [
              for (final MapEntry(key: name, value: theme) in looks.entries)
                StyledTheme(
                  data: theme,
                  inherit: false,
                  child: StyledToggle(
                    selected: name == selected,
                    onChanged: (_) => onSelected(name),
                    child: Text(name),
                  ),
                ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: StyledSwitch(
          value: isDark,
          onChanged: onDarkChanged,
          semanticLabel: 'Dark',
          thumbStyle: Style(
            shape: sun(22),
            selected: Style(shape: moon),
          ),
        ),
      ),
    ],
  );
}
