# App shell

## `StyledAppShell`

The frame of an app, with the ways to its main parts: a bar at the bottom of
a phone, a rail along the side of a wider window, and a drawer in a very
wide one.

```dart
StyledAppShell.branches(
  destinations: const [
    StyledDestination(icon: Icon(homeIcon), label: 'Home'),
    StyledDestination(icon: Icon(searchIcon), label: 'Search'),
  ],
  selectedIndex: index,
  onDestinationSelected: (index) => setState(() => this.index = index),
  branches: [
    (context) => const HomePage(),
    (context) => const SearchPage(),
  ],
)
```

What is open keeps its state while the window gets another size.

Each destination can say what is new there, with a `StyledDestination.badge`.
The `action` is a button for what people do most, or a menu with several
things to do, see `StyledShellAction.menu`.

They look like a `StyledNavigationBar`, a `StyledNavigationRail` and a
`StyledNavigationDrawer`, so a theme has their looks.

**`StyledAppShell(…)`**

- `required List<StyledDestination> destinations`: The parts of the app.
- `required int selectedIndex`: Which one is open. The first one is 0.
- `required ValueChanged<int> onDestinationSelected`: Called when somebody chooses one, also if it is the same one again. Then you could scroll back to the top, for example.
- `Widget? header`: What is at the top of the drawer, such as the name of the app. There is no space for it in a bar or a rail.
- `Widget? footer`: What is at the bottom of the drawer, such as an account.
- `StyledShellAction? action`: What somebody can do everywhere, such as write a message. It is a button at the end of the bar, at the top of the rail, or below the `header` of the drawer.
- `bool showNavigation = true`: Whether there is a bar on a phone. A page that needs the whole screen can do without it. A rail and a drawer are always there.
- `bool extendBody = false`: Whether what is open goes on behind the bar, because that floats or lets something through. The `MediaQuery` of a page says how much of it is covered: a list ends above that, and so does what is in a `SafeArea`.
- `double minWidthForRail = 600`: How wide a window has to be for a rail, and how wide for a drawer. With `double.infinity`, there is none.
- `double minWidthForDrawer = 1200`: How wide a window has to be for a rail, and how wide for a drawer. With `double.infinity`, there is none.
- `required Widget body`: What is open at the moment, usually a `StyledScaffold`. If several parts of the app have the same kind of page, each of these needs its own key.

**`StyledAppShell.branches(…)`**: Creates a frame in which each part of the app has its own `Navigator`.

So each one keeps its pages, and what somebody has done there. While
another page than the first one is open, there is no bar on a phone.
Choosing the same part again leads back to its first page.

- `required List<WidgetBuilder> branches`: The first page of each part of the app.
- `List<GlobalKey<NavigatorState>>? navigatorKeys`: The keys of their navigators, to open a page there from somewhere else.
- `RawBranchBackBehavior backBehavior = RawBranchBackBehavior.firstDestination`: Where the back button of a phone leads to from the first page of a part.
- `destinations`, `selectedIndex`, `onDestinationSelected`, `header`, `footer`, `action`, `showNavigation`, `extendBody`, `minWidthForRail`, `minWidthForDrawer`: as in `StyledAppShell`

## `StyledShellAction`

What somebody can do everywhere in an app, beside its main parts in a
`StyledAppShell`.

**`StyledShellAction(…)`**

- `required Widget icon`: Its icon.
- `required String label`: Its name. Where there is only space for the `icon`, it is in a tooltip.
- `required VoidCallback? onPressed`: Called when somebody wants to do it. Without this, it is disabled.
- `Style? style`: What the button looks like, on top of `StyledThemeData.button`.

**`StyledShellAction.menu(…)`**: Creates a menu with several things to do. The button turns into it.

- `required List<StyledMenuItem> items`: What is in the menu, if it has one.
- `Style? menuStyle`: What the menu looks like, on top of `StyledThemeData.menu`.
- `icon`, `label`, `style`: as in `StyledShellAction`

See also [`StyledDestination`](navigation-bar.md), [`StyledNavigationBar`](navigation-bar.md), [`StyledNavigationRail`](navigation-bar.md), [`StyledNavigationDrawer`](navigation-drawer.md), [`StyledScaffold`](scaffold.md), [`StyledMenuItem`](menu-button.md), [`RawBranchBackBehavior`](../raw.md#rawbranchbackbehavior).
