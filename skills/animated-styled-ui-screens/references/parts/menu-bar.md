# Menu bar

## `StyledMenuBar`

All commands of an app in some menus beside each other, as on a computer.

```dart
StyledMenuBar(
  menus: [
    StyledMenu(
      label: 'File',
      items: [
        StyledMenuItem(label: 'New', onPressed: create),
        StyledMenuItem(label: 'Open…', onPressed: open),
      ],
    ),
    StyledMenu(label: 'Edit', items: editItems),
  ],
)
```

While one of them is open, a mouse over the name of another one opens that,
and so do the arrow keys. If there is too little space, the last ones are in
another line.

On a Mac, most apps have their menus at the top of the screen. For that,
there is Flutter's `PlatformMenuBar`.

**`StyledMenuBar(…)`**

- `required List<StyledMenu> menus`: The menus, in their order.
- `Style? style`: What the box around the names looks like, on top of `StyledThemeData.menuBar`.
- `Style? barItemStyle`: What each name looks like, on top of `StyledThemeData.menuBarItem`. While its menu is open, it is in the state `WidgetState.selected`.
- `Style? menuStyle`: What the box around the items of a menu looks like, on top of `StyledThemeData.menu`.
- `Style? itemStyle`: What each item of a menu looks like, on top of `StyledThemeData.menuItem`.
- `String? semanticLabel`: What a screen reader calls the bar. Without this, it is "Menu bar" in the language of the app.

## `StyledMenu`

One of the menus of a `StyledMenuBar`.

**`StyledMenu(…)`**

- `required String label`: Its name in the bar.
- `required List<StyledMenuItem> items`: What is in it. Without any, it is disabled.

See also [`StyledMenuItem`](menu-button.md).
