# Navigation drawer

## `StyledNavigationDrawer`

The main parts of an app, in a column along the side of a wide window.

```dart
StyledNavigationDrawer(
  header: const Logo(),
  sections: const [
    StyledNavigationSection(
      destinations: [
        StyledDestination(icon: Icon(inboxIcon), label: 'Inbox'),
        StyledDestination(icon: Icon(sentIcon), label: 'Sent'),
      ],
    ),
    StyledNavigationSection(
      title: 'Labels',
      destinations: [
        StyledDestination(icon: Icon(labelIcon), label: 'Family'),
      ],
    ),
  ],
  selectedIndex: index,
  onDestinationSelected: (index) => setState(() => this.index = index),
)
```

It is as high as the window, and its destinations scroll if there are too
many. If some come or go, the others make space for them.

Where there is less space, a `StyledNavigationRail` is better. A
`StyledAppShell` has the right one for every window.

**`StyledNavigationDrawer(…)`**

- `List<StyledDestination>? destinations`: The parts of the app.
- `List<StyledNavigationSection>? sections`: The parts of the app, in groups with a title.
- `required int selectedIndex`: Which one is open. The first one is 0, and all `sections` count.
- `required ValueChanged<int> onDestinationSelected`: Called when somebody chooses one, also if it is the same one again. Then you could scroll back to the top, for example.
- `Widget? header`: What stays above and below the destinations while they scroll, such as a logo or an account. Both are as wide as the destinations.
- `Widget? footer`: What stays above and below the destinations while they scroll, such as a logo or an account. Both are as wide as the destinations.
- `Style? style`: What the drawer looks like, on top of `StyledThemeData.navigationDrawer`.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.navigationItem`. The chosen one is in the state `WidgetState.selected`.
- `Style? indicatorStyle`: What moves behind the chosen item, on top of `StyledThemeData.navigationIndicator`.
- `Style? titleStyle`: What the titles of the `sections` look like, on top of `StyledThemeData.sectionHeader`.
- `String? semanticLabel`: What a screen reader calls all destinations.

## `StyledNavigationSection`

Some of the destinations in a `StyledNavigationDrawer` that belong together.

**`StyledNavigationSection(…)`**

- `String? title`: What they have in common. It is above them.
- `required List<StyledDestination> destinations`: The parts of the app.

See also [`StyledDestination`](navigation-bar.md), [`StyledNavigationRail`](navigation-bar.md), [`StyledAppShell`](app-shell.md).
