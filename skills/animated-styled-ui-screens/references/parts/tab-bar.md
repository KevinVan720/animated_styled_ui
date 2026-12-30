# Tab bar

## `StyledTabBar`

Tabs for the parts of a page, with a line that moves to the chosen one.

```dart
StyledTabBar(
  tabs: const [StyledTab(label: 'Posts'), StyledTab(label: 'Photos')],
  selectedIndex: index,
  onChanged: (index) => setState(() => this.index = index),
)
```

What is below the bar is up to you. For the main parts of an app, there is
the `StyledNavigationBar`.

**`StyledTabBar(…)`**

- `required List<StyledTab> tabs`: The tabs.
- `required int selectedIndex`: Which one is chosen. The first one is 0.
- `required ValueChanged<int> onChanged`: Called when somebody chooses one, also if it is the same one again. Then you could scroll back to the top, for example.
- `bool isScrollable = false`: Whether the tabs are only as wide as they have to be, and somebody can scroll if there are too many. Otherwise, they share the space.
- `Axis direction = Axis.horizontal`: Whether the tabs are beside or below each other.
- `Style? style`: What the box around the tabs looks like, on top of `StyledThemeData.tabBar`.
- `Style? tabStyle`: What each tab looks like, on top of `StyledThemeData.tab`. The chosen one is in the state `WidgetState.selected`.
- `Style? indicatorStyle`: What moves to the chosen tab, on top of `StyledThemeData.tabIndicator`. There is as much space for it as the tab has. Its `Style.selfAlignment` says where it is in there, and its `Style.motion` how it moves.
- `String? semanticLabel`: What a screen reader calls the whole bar.

## `StyledTab`

One tab of a `StyledTabBar`.

**`StyledTab(…)`**

- `required String label`: Its text, which is also what a screen reader says.
- `Widget? icon`: A widget before the `label`.
- `Widget? badge`: A widget after the `label`, such as a `StyledBadge` with a number.
- `Widget? child`: What is in the tab instead of the `icon`, the `label` and the `badge`.
- `String? semanticLabel`: What a screen reader says in place of the `label`, for example with the number of the `badge`.
- `bool enabled = true`: Whether it can be chosen.

See also [`StyledNavigationBar`](navigation-bar.md), [`StyledBadge`](badge.md).
