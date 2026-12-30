# Context menu

## `StyledContextMenu`

A menu for whatever is in it, such as a picture or a row of a list.

```dart
StyledContextMenu(
  items: [
    StyledMenuItem(label: 'Rename', onPressed: rename),
    StyledMenuItem(label: 'Share', onPressed: share),
  ],
  child: photo,
)
```

A right click or a long press opens it at that place. For the keyboard, it
is the menu key, or Shift and F10. If nothing in the `child` can have the
focus, all of it can, and then the enter key opens the menu, too.

Nobody can see that there is a menu. So everything in it should also be
somewhere else, for example in a `StyledMenuButton`.

**`StyledContextMenu(…)`**

- `required List<StyledMenuItem> items`: What is in the menu. Without items, there is none.
- `Style? style`: What the box around the `child` looks like. It is in the state `WidgetState.focused` while it has the focus itself, and in the state `WidgetState.selected` while the menu is open.
- `Style? menuStyle`: What the box around the items looks like, on top of `StyledThemeData.menu`. Its `Style.hidden` says how it opens.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.menuItem`.
- `String? semanticLabel`: What a screen reader calls the menu.
- `String? regionLabel`: What a screen reader calls the place that the menu is for, such as a row with several buttons. It stops there first, and can open the menu. Without it, that is what the texts in the `child` say. If there are only buttons in it, TalkBack goes to them right away and doesn't know about the menu. An iPhone has to stop there, and says the `semanticLabel`.
- `bool mergeSemantics = false`: Whether the `child` is only one thing for a screen reader, such as a row that somebody can tap. Then the menu belongs to that. If there are several buttons in the `child`, they would be lost.
- `required Widget child`: What the menu is for.

See also [`StyledMenuItem`](menu-button.md), [`StyledMenuButton`](menu-button.md).
