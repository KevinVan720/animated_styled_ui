import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'components_page.dart';
import 'looks.dart';
import 'player_page.dart';
import 'sign_up_page.dart';
import 'theme_page.dart';

void main() => runApp(const ExampleApp());

/// This is not a `MaterialApp`, but everything also works in one.
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'animated_styled_ui',
    color: const Color(0xFF4F46E5),
    debugShowCheckedModeBanner: false,
    // What screen readers say about some components, in 30 languages.
    localizationsDelegates: RawWidgetsLocalizations.delegates,
    supportedLocales: RawWidgetsLocalizations.supportedLocales,
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _look = 'Indigo';
  int _page = 0;

  /// Null means that it is like the rest of the device.
  bool? _isDark;

  /// The look that somebody makes on the last page.
  StyledThemeData _own = const StyledThemeData(
    accentColor: Color(0xFFE11D48),
    cornerRadius: 20,
  );

  @override
  Widget build(BuildContext context) {
    final isDark =
        _isDark ?? MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final given = Look.all(isDark: isDark), plain = given.first;
    final looks = [
      ...given,
      Look('Yours', page: plain.page, text: plain.text, theme: _own),
    ];
    final look = looks.firstWhere((look) => look.name == _look);

    final pages = {
      const StyledTab('Components', icon: Icon(Icons.widgets_outlined)):
          const ComponentsPage(),
      const StyledTab('Sign up', icon: Icon(Icons.edit_outlined)):
          const SignUpPage(),
      const StyledTab('Player', icon: Icon(Icons.headphones_outlined)):
          const PlayerPage(),
      const StyledTab('Theme', icon: Icon(Icons.palette_outlined)): ThemePage(
        theme: _own,
        onChanged: (theme) => setState(() {
          _own = theme;
          _look = 'Yours';
        }),
      ),
    };

    final isWide = MediaQuery.widthOf(context) >= 720;
    final navigation = StyledNavigationBar(
      direction: isWide ? Axis.vertical : Axis.horizontal,
      items: pages.keys.toList(),
      index: _page,
      onChanged: (page) => setState(() => _page = page),
      semanticLabel: 'Pages',
    );
    final page = Stack(
      children: [
        for (final (index, page) in pages.values.indexed)
          Positioned.fill(
            // Every page stays as it was, but only one of them can be seen.
            child: StyledContainer(
              hidden: index != _page,
              startsHidden: false,
              style: const Style(
                hidden: Style(opacity: 0, offset: Offset(0, 16)),
              ),
              child: page,
            ),
          ),
      ],
    );

    return StyledContainer(
      style: Style(color: look.page),
      child: DefaultTextStyle(
        style: TextStyle(color: look.text, fontSize: 15, height: 1.35),
        child: IconTheme(
          data: IconThemeData(color: look.text, size: 20),
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: _LookBar(
                  looks: looks,
                  selected: look,
                  onSelected: (look) => setState(() => _look = look.name),
                  isDark: isDark,
                  onDarkChanged: (isDark) => setState(() => _isDark = isDark),
                ),
              ),
              Expanded(
                // Everything below gets its look from here.
                child: StyledTheme(
                  data: look.theme,
                  child: isWide
                      ? Row(
                          children: [
                            navigation,
                            Expanded(child: page),
                          ],
                        )
                      : Column(
                          children: [
                            Expanded(child: page),
                            navigation,
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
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

  final List<Look> looks;
  final Look selected;
  final ValueChanged<Look> onSelected;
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
              for (final look in looks)
                StyledTheme(
                  data: look.theme,
                  child: StyledToggle(
                    selected: look == selected,
                    onChanged: (_) => onSelected(look),
                    child: Text(look.name),
                  ),
                ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: StyledTheme(
          data: selected.theme,
          child: StyledSwitch(
            value: isDark,
            onChanged: onDarkChanged,
            semanticLabel: 'Dark',
          ),
        ),
      ),
    ],
  );
}
