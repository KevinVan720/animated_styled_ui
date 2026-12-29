import 'package:animated_styled_ui/src/components/host.dart';
import 'package:animated_styled_ui/src/components/page_route.dart';
import 'package:animated_styled_ui/src/components/scroll_behavior.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawWidgetsLocalizations;

/// A whole app in one look.
///
/// ```dart
/// void main() => runApp(
///   const StyledApp(
///     title: 'Notes',
///     theme: StyledThemeData(accentColor: Color(0xFF4F46E5)),
///     home: NotesPage(),
///   ),
/// );
/// ```
///
/// It is a [WidgetsApp] with a [StyledHost] and with a [StyledPageRoute] for
/// each page. Everything that isn't explained here works as in that one. It
/// also knows the words that the components need, in 30 languages.
///
/// All components also work in a `MaterialApp`, in a `CupertinoApp` and in a
/// [WidgetsApp].
class StyledApp extends StatefulWidget {
  /// Creates an app with a [Navigator].
  const StyledApp({
    super.key,
    this.theme,
    this.darkTheme,
    this.brightness,
    this.navigatorKey,
    this.home,
    this.routes = const {},
    this.initialRoute,
    this.onGenerateRoute,
    this.onGenerateInitialRoutes,
    this.onUnknownRoute,
    this.navigatorObservers = const [],
    this.onNavigationNotification,
    this.builder,
    this.title,
    this.onGenerateTitle,
    this.color,
    this.locale,
    this.localizationsDelegates,
    this.localeListResolutionCallback,
    this.localeResolutionCallback,
    this.supportedLocales = const [Locale('en', 'US')],
    this.showPerformanceOverlay = false,
    this.showSemanticsDebugger = false,
    this.debugShowCheckedModeBanner = true,
    this.shortcuts,
    this.actions,
    this.restorationScopeId,
    this.scrollBehavior,
  }) : routeInformationProvider = null,
       routeInformationParser = null,
       routerDelegate = null,
       backButtonDispatcher = null,
       routerConfig = null;

  /// Creates an app with a [Router], such as the one of `go_router`. For its
  /// pages, there is a [StyledPage].
  const StyledApp.router({
    super.key,
    this.theme,
    this.darkTheme,
    this.brightness,
    this.routeInformationProvider,
    this.routeInformationParser,
    this.routerDelegate,
    this.backButtonDispatcher,
    this.routerConfig,
    this.onNavigationNotification,
    this.builder,
    this.title,
    this.onGenerateTitle,
    this.color,
    this.locale,
    this.localizationsDelegates,
    this.localeListResolutionCallback,
    this.localeResolutionCallback,
    this.supportedLocales = const [Locale('en', 'US')],
    this.showPerformanceOverlay = false,
    this.showSemanticsDebugger = false,
    this.debugShowCheckedModeBanner = true,
    this.shortcuts,
    this.actions,
    this.restorationScopeId,
    this.scrollBehavior,
  }) : assert(
         routerDelegate != null || routerConfig != null,
         'A StyledApp.router needs a routerConfig or a routerDelegate.',
       ),
       navigatorKey = null,
       home = null,
       routes = null,
       initialRoute = null,
       onGenerateRoute = null,
       onGenerateInitialRoutes = null,
       onUnknownRoute = null,
       navigatorObservers = null;

  /// What the app looks like. See [StyledHost.theme].
  final StyledThemeData? theme;

  /// What is different about it in the dark, on top of the [theme]. See
  /// [StyledHost.darkTheme].
  final StyledThemeData? darkTheme;

  /// Whether the app is light or dark. Without this, it is what somebody has
  /// chosen for their device.
  final Brightness? brightness;

  /// See [WidgetsApp.navigatorKey].
  final GlobalKey<NavigatorState>? navigatorKey;

  /// The first page. See [WidgetsApp.home].
  final Widget? home;

  /// The pages by their names. See [WidgetsApp.routes].
  final Map<String, WidgetBuilder>? routes;

  /// See [WidgetsApp.initialRoute].
  final String? initialRoute;

  /// See [WidgetsApp.onGenerateRoute].
  final RouteFactory? onGenerateRoute;

  /// See [WidgetsApp.onGenerateInitialRoutes].
  final InitialRouteListFactory? onGenerateInitialRoutes;

  /// See [WidgetsApp.onUnknownRoute].
  final RouteFactory? onUnknownRoute;

  /// See [WidgetsApp.navigatorObservers].
  final List<NavigatorObserver>? navigatorObservers;

  /// See [WidgetsApp.routeInformationProvider].
  final RouteInformationProvider? routeInformationProvider;

  /// See [WidgetsApp.routeInformationParser].
  final RouteInformationParser<Object>? routeInformationParser;

  /// See [WidgetsApp.routerDelegate].
  final RouterDelegate<Object>? routerDelegate;

  /// See [WidgetsApp.backButtonDispatcher].
  final BackButtonDispatcher? backButtonDispatcher;

  /// See [WidgetsApp.routerConfig].
  final RouterConfig<Object>? routerConfig;

  /// See [WidgetsApp.onNavigationNotification].
  final NotificationListenerCallback<NavigationNotification>?
  onNavigationNotification;

  /// Puts something around all pages. The theme is already there.
  final TransitionBuilder? builder;

  /// See [WidgetsApp.title].
  final String? title;

  /// See [WidgetsApp.onGenerateTitle].
  final GenerateAppTitle? onGenerateTitle;

  /// The color of the app in the list of all open apps. Without one, it is the
  /// [StyledThemeData.accentColor].
  final Color? color;

  /// See [WidgetsApp.locale].
  final Locale? locale;

  /// The words of the app, before those of the components. See
  /// [WidgetsApp.localizationsDelegates].
  final Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates;

  /// See [WidgetsApp.localeListResolutionCallback].
  final LocaleListResolutionCallback? localeListResolutionCallback;

  /// See [WidgetsApp.localeResolutionCallback].
  final LocaleResolutionCallback? localeResolutionCallback;

  /// The languages of the app. For all that the components know, use
  /// [RawWidgetsLocalizations.supportedLocales].
  final Iterable<Locale> supportedLocales;

  /// See [WidgetsApp.showPerformanceOverlay].
  final bool showPerformanceOverlay;

  /// See [WidgetsApp.showSemanticsDebugger].
  final bool showSemanticsDebugger;

  /// See [WidgetsApp.debugShowCheckedModeBanner].
  final bool debugShowCheckedModeBanner;

  /// See [WidgetsApp.shortcuts].
  final Map<ShortcutActivator, Intent>? shortcuts;

  /// See [WidgetsApp.actions].
  final Map<Type, Action<Intent>>? actions;

  /// See [WidgetsApp.restorationScopeId].
  final String? restorationScopeId;

  /// How everything scrolls. Without it, that is a [StyledScrollBehavior].
  final ScrollBehavior? scrollBehavior;

  @override
  State<StyledApp> createState() => _StyledAppState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title, defaultValue: null))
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

class _StyledAppState extends State<StyledApp> with WidgetsBindingObserver {
  final _heroes = HeroController();

  @override
  void initState() {
    super.initState();
    // The pages below only do this later, so this hears it first.
    WidgetsBinding.instance.addObserver(this);
  }

  /// The back button of a phone can also open something, such as a question
  /// whether somebody really wants to leave. The last button has nothing to do
  /// with that.
  @override
  Future<bool> didPopRoute() {
    Opener.forget();
    return super.didPopRoute();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _heroes.dispose();
    super.dispose();
  }

  Widget _build(BuildContext context, Widget? pages) {
    Widget app = ScrollConfiguration(
      behavior: widget.scrollBehavior ?? const StyledScrollBehavior(),
      child: pages ?? const SizedBox.shrink(),
    );
    if (widget.builder case final builder?) {
      final inner = app;
      app = Builder(builder: (context) => builder(context, inner));
    }
    return StyledHost(
      theme: widget.theme,
      darkTheme: widget.darkTheme,
      brightness: widget.brightness,
      child: app,
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? widget.theme?.accentColor ?? BaseLook.black;
    final words = [
      ...?widget.localizationsDelegates,
      ...RawWidgetsLocalizations.delegates,
    ];
    final hasRouter =
        widget.routerDelegate != null || widget.routerConfig != null;
    return HeroControllerScope(
      controller: _heroes,
      child: hasRouter
          ? WidgetsApp.router(
              key: GlobalObjectKey(this),
              routeInformationProvider: widget.routeInformationProvider,
              routeInformationParser: widget.routeInformationParser,
              routerDelegate: widget.routerDelegate,
              routerConfig: widget.routerConfig,
              backButtonDispatcher: widget.backButtonDispatcher,
              onNavigationNotification: widget.onNavigationNotification,
              builder: _build,
              title: widget.title,
              onGenerateTitle: widget.onGenerateTitle,
              color: color,
              locale: widget.locale,
              localizationsDelegates: words,
              localeListResolutionCallback: widget.localeListResolutionCallback,
              localeResolutionCallback: widget.localeResolutionCallback,
              supportedLocales: widget.supportedLocales,
              showPerformanceOverlay: widget.showPerformanceOverlay,
              showSemanticsDebugger: widget.showSemanticsDebugger,
              debugShowCheckedModeBanner: widget.debugShowCheckedModeBanner,
              shortcuts: widget.shortcuts,
              actions: widget.actions,
              restorationScopeId: widget.restorationScopeId,
            )
          : WidgetsApp(
              key: GlobalObjectKey(this),
              navigatorKey: widget.navigatorKey,
              navigatorObservers: widget.navigatorObservers!,
              pageRouteBuilder: <T>(settings, builder) =>
                  StyledPageRoute<T>(settings: settings, builder: builder),
              home: widget.home,
              routes: widget.routes!,
              initialRoute: widget.initialRoute,
              onGenerateRoute: widget.onGenerateRoute,
              onGenerateInitialRoutes: widget.onGenerateInitialRoutes,
              onUnknownRoute: widget.onUnknownRoute,
              onNavigationNotification: widget.onNavigationNotification,
              builder: _build,
              title: widget.title,
              onGenerateTitle: widget.onGenerateTitle,
              color: color,
              locale: widget.locale,
              localizationsDelegates: words,
              localeListResolutionCallback: widget.localeListResolutionCallback,
              localeResolutionCallback: widget.localeResolutionCallback,
              supportedLocales: widget.supportedLocales,
              showPerformanceOverlay: widget.showPerformanceOverlay,
              showSemanticsDebugger: widget.showSemanticsDebugger,
              debugShowCheckedModeBanner: widget.debugShowCheckedModeBanner,
              shortcuts: widget.shortcuts,
              actions: widget.actions,
              restorationScopeId: widget.restorationScopeId,
            ),
    );
  }
}
