# Navigation bar

## `StyledNavigationBar`

The main parts of an app, in a bar at the bottom of the screen.

```dart
StyledNavigationBar(
  destinations: const [
    StyledDestination(icon: Icon(homeIcon), label: 'Home'),
    StyledDestination(icon: Icon(searchIcon), label: 'Search'),
  ],
  selectedIndex: index,
  onDestinationSelected: (index) => setState(() => this.index = index),
)
```

Its color goes on below the system's own bar, but its items stay above it.
With a `Style.margin`, all of it floats above that.

Where there is more space, a `StyledNavigationRail` is better. A
`StyledAppShell` has the right one for every window.

**`StyledNavigationBar(…)`**

- `required List<StyledDestination> destinations`: The parts of the app.
- `required int selectedIndex`: Which one is open. The first one is 0.
- `required ValueChanged<int> onDestinationSelected`: Called when somebody chooses one, also if it is the same one again. Then you could scroll back to the top, for example.
- `Style? style`: What the bar looks like, on top of `StyledThemeData.navigationBar`.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.navigationItem`. The chosen one is in the state `WidgetState.selected`.
- `Style? indicatorStyle`: What moves behind the chosen item, on top of `StyledThemeData.navigationIndicator`. There is as much space for it as the item has. Its `Style.selfAlignment` says where it is in there, and its `Style.motion` how it moves.
- `String? semanticLabel`: What a screen reader calls the whole bar.

## `StyledDestination`

One of the main parts of an app, for a `StyledNavigationBar`, a
`StyledNavigationRail` or a `StyledAppShell`.

**`StyledDestination(…)`**

- `required Widget icon`: Its icon.
- `Widget? selectedIcon`: Another icon while it is open.
- `required String label`: Its name, which is also what a screen reader says.
- `Widget? badge`: What is new there, such as a `StyledBadge` with a number. It is at the corner of the `icon`, and in a drawer, at the end of the row.
- `String? semanticLabel`: What a screen reader says in place of the `label`, for example with the number of the `badge`.
- `bool enabled = true`: Whether somebody can open it.

## `StyledNavigationRail`

The main parts of an app, along the side of a wide window.

```dart
StyledNavigationRail(
  leading: const Logo(),
  destinations: const [
    StyledDestination(icon: Icon(homeIcon), label: 'Home'),
    StyledDestination(icon: Icon(searchIcon), label: 'Search'),
  ],
  selectedIndex: index,
  onDestinationSelected: (index) => setState(() => this.index = index),
)
```

**`StyledNavigationRail(…)`**

- `required List<StyledDestination> destinations`: The parts of the app.
- `required int selectedIndex`: Which one is open. The first one is 0.
- `required ValueChanged<int> onDestinationSelected`: Called when somebody chooses one, also if it is the same one again. Then you could scroll back to the top, for example.
- `Widget? leading`: What is above and below the items, such as a logo or a button.
- `Widget? trailing`: What is above and below the items, such as a logo or a button.
- `Style? style`: What the rail looks like, on top of `StyledThemeData.navigationRail`.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.navigationItem`. The chosen one is in the state `WidgetState.selected`.
- `Style? indicatorStyle`: What moves behind the chosen item, on top of `StyledThemeData.navigationIndicator`.
- `String? semanticLabel`: What a screen reader calls the whole rail.

See also [`StyledAppShell`](app-shell.md), [`StyledBadge`](badge.md).
