# App

## `StyledApp`

A whole app in one look.

```dart
void main() => runApp(
  const StyledApp(
    title: 'Notes',
    theme: StyledThemeData(accentColor: Color(0xFF4F46E5)),
    home: NotesPage(),
  ),
);
```

It is a `WidgetsApp` with a `StyledHost` and with a `StyledPageRoute` for
each page. Everything that isn't explained here works as in that one. It
also knows the words that the components need, in 30 languages.

All components also work in a `MaterialApp`, in a `CupertinoApp` and in a
`WidgetsApp`.

**`StyledApp(…)`**

- `StyledThemeData? theme`: What the app looks like. See `StyledHost.theme`.
- `StyledThemeData? darkTheme`: What is different about it in the dark, on top of the `theme`. See `StyledHost.darkTheme`.
- `Brightness? brightness`: Whether the app is light or dark. Without this, it is what somebody has chosen for their device.
- `GlobalKey<NavigatorState>? navigatorKey`: See `WidgetsApp.navigatorKey`.
- `Widget? home`: The first page. See `WidgetsApp.home`.
- `Map<String, WidgetBuilder>? routes = const {}`: The pages by their names. See `WidgetsApp.routes`.
- `String? initialRoute`: See `WidgetsApp.initialRoute`.
- `RouteFactory? onGenerateRoute`: See `WidgetsApp.onGenerateRoute`.
- `InitialRouteListFactory? onGenerateInitialRoutes`: See `WidgetsApp.onGenerateInitialRoutes`.
- `RouteFactory? onUnknownRoute`: See `WidgetsApp.onUnknownRoute`.
- `List<NavigatorObserver>? navigatorObservers = const []`: See `WidgetsApp.navigatorObservers`.
- `NotificationListenerCallback<NavigationNotification>? onNavigationNotification`: See `WidgetsApp.onNavigationNotification`.
- `TransitionBuilder? builder`: Puts something around all pages. The theme is already there.
- `String? title`: See `WidgetsApp.title`.
- `GenerateAppTitle? onGenerateTitle`: See `WidgetsApp.onGenerateTitle`.
- `Color? color`: The color of the app in the list of all open apps. Without one, it is the `StyledThemeData.accentColor`.
- `Locale? locale`: See `WidgetsApp.locale`.
- `Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates`: The words of the app, before those of the components. See `WidgetsApp.localizationsDelegates`.
- `LocaleListResolutionCallback? localeListResolutionCallback`: See `WidgetsApp.localeListResolutionCallback`.
- `LocaleResolutionCallback? localeResolutionCallback`: See `WidgetsApp.localeResolutionCallback`.
- `Iterable<Locale> supportedLocales = const [Locale('en', 'US')]`: The languages of the app. For all that the components know, use `RawWidgetsLocalizations.supportedLocales`.
- `bool showPerformanceOverlay = false`: See `WidgetsApp.showPerformanceOverlay`.
- `bool showSemanticsDebugger = false`: See `WidgetsApp.showSemanticsDebugger`.
- `bool debugShowCheckedModeBanner = true`: See `WidgetsApp.debugShowCheckedModeBanner`.
- `Map<ShortcutActivator, Intent>? shortcuts`: See `WidgetsApp.shortcuts`.
- `Map<Type, Action<Intent>>? actions`: See `WidgetsApp.actions`.
- `String? restorationScopeId`: See `WidgetsApp.restorationScopeId`.
- `ScrollBehavior? scrollBehavior`: How everything scrolls. Without it, that is a `StyledScrollBehavior`.

**`StyledApp.router(…)`**: Creates an app with a `Router`, such as the one of `go_router`. For its
pages, there is a `StyledPage`.

- `RouteInformationProvider? routeInformationProvider`: See `WidgetsApp.routeInformationProvider`.
- `RouteInformationParser<Object>? routeInformationParser`: See `WidgetsApp.routeInformationParser`.
- `RouterDelegate<Object>? routerDelegate`: See `WidgetsApp.routerDelegate`.
- `BackButtonDispatcher? backButtonDispatcher`: See `WidgetsApp.backButtonDispatcher`.
- `RouterConfig<Object>? routerConfig`: See `WidgetsApp.routerConfig`.
- `theme`, `darkTheme`, `brightness`, `onNavigationNotification`, `builder`, `title`, `onGenerateTitle`, `color`, `locale`, `localizationsDelegates`, `localeListResolutionCallback`, `localeResolutionCallback`, `supportedLocales`, `showPerformanceOverlay`, `showSemanticsDebugger`, `debugShowCheckedModeBanner`, `shortcuts`, `actions`, `restorationScopeId`, `scrollBehavior`: as in `StyledApp`

See also [`StyledHost`](host.md), [`StyledPageRoute`](page-route.md), [`StyledScrollBehavior`](scroll-behavior.md), [`RawWidgetsLocalizations`](../raw.md#rawwidgetslocalizations).
