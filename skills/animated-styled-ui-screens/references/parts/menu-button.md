# Menu button

## `StyledMenuButton`

A button that opens a menu.

```dart
StyledMenuButton.icon(
  semanticLabel: 'More',
  items: [
    StyledMenuItem(label: 'Rename', onPressed: rename),
    StyledMenuItem(
      label: 'Delete',
      onPressed: delete,
      startsGroup: true,
      isDestructiveAction: true,
    ),
  ],
)
```

Any other widget can also open a menu, such as a picture of somebody:

```dart
StyledMenuButton.custom(
  semanticLabel: 'Account',
  items: items,
  buttonBuilder: (context, toggle, isOpen) =>
      GestureDetector(onTap: toggle, child: picture),
)
```

The menu opens beside its button. Or the button itself `morphs` into the
menu, as a `StyledMenuButton.floating` does.

**`StyledMenuButton(…)`**

- `required List<StyledMenuItem> items`: What is in the menu. Without items, the button is disabled.
- `RawPopoverPlacement placement = const RawPopoverPlacement()`: Where the menu opens, if there is enough space.
- `bool? morphs`: Whether the button itself turns into the menu, instead of having it beside it. If you leave it out, `StyledThemeData.popupsMorph` says that. The menu then starts with the shape, the color and the size of the button, and covers it. The `placement` says to which side it grows: one that is below the button keeps its top edge. A button of your own fades into the menu.
- `bool enabled = true`: Whether the menu can open.
- `Style? style`: What the button looks like, on top of `StyledThemeData.button`, `StyledThemeData.secondaryButton`, `StyledThemeData.plainButton`, `StyledThemeData.iconButton` or `StyledThemeData.floatingButton`. While the menu is open beside it, it is in the state `WidgetState.selected`.
- `Style? menuStyle`: What the box around the items looks like, on top of `StyledThemeData.menu`. Its `Style.hidden` says how it opens. With a `Style.maxHeight`, a long menu scrolls earlier.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.menuItem`.
- `String? semanticLabel`: What a screen reader calls the button and the menu. A button with only an icon needs this.
- `FocusNode? focusNode`: Lets you give the button the focus.
- `required Widget child`: What is in the button.

**`StyledMenuButton.secondary(…)`**: Creates a menu with a button that looks like a `StyledButton.secondary`.

- `items`, `placement`, `morphs`, `enabled`, `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `focusNode`, `child`: as in `StyledMenuButton`

**`StyledMenuButton.plain(…)`**: Creates a menu with a button that looks like a `StyledButton.plain`.

- `items`, `placement`, `morphs`, `enabled`, `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `focusNode`, `child`: as in `StyledMenuButton`

**`StyledMenuButton.icon(…)`**: Creates a menu with a button that looks like a `StyledIconButton`: three
dots, or another icon. The `semanticLabel` is also its tooltip.

- `required String semanticLabel`: What a screen reader calls the button and the menu. A button with only an icon needs this.
- `Widget icon = const StyledGlyph(RawGlyph.more)`: The icon of a `StyledMenuButton.floating`.
- `items`, `placement`, `morphs`, `enabled`, `style`, `menuStyle`, `itemStyle`, `focusNode`: as in `StyledMenuButton`

**`StyledMenuButton.floating(…)`**: Creates a menu with a button that looks like a `StyledButton.floating`,
for all the new things that somebody can add to a page.

The button turns into the menu:

```dart
StyledMenuButton.floating(
  icon: const Icon(plusIcon),
  semanticLabel: 'Add',
  items: [
    StyledMenuItem(label: 'New note', onPressed: addNote),
    StyledMenuItem(label: 'New photo', onPressed: addPhoto),
  ],
)
```

It is for the lower right corner of a page, so the menu grows upwards and
to the left. At another place, it needs another `placement`.

- `RawPopoverPlacement placement = const RawPopoverPlacement(side: RawPopoverSide.above, align: RawPopoverAlign.end)`: Where the menu opens, if there is enough space.
- `bool? morphs = true`: Whether the button itself turns into the menu, instead of having it beside it. If you leave it out, `StyledThemeData.popupsMorph` says that. The menu then starts with the shape, the color and the size of the button, and covers it. The `placement` says to which side it grows: one that is below the button keeps its top edge. A button of your own fades into the menu.
- `required Widget icon`: The icon of a `StyledMenuButton.floating`.
- `Widget? child`: What is in the button.
- `items`, `enabled`, `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `focusNode`: as in `StyledMenuButton`

**`StyledMenuButton.custom(…)`**: Creates a menu that anything can open.

- `required StyledPopupButtonBuilder buttonBuilder`: Builds something that opens the menu.
- `items`, `placement`, `morphs`, `enabled`, `menuStyle`, `itemStyle`, `semanticLabel`: as in `StyledMenuButton`

## `StyledMenuItem`

One item of a `StyledMenuButton` or of any other menu.

**`StyledMenuItem(…)`**

- `required String label`: Its text.
- `required VoidCallback? onPressed`: Called after the menu has closed. Without it, the item is disabled.
- `Widget? icon`: What is before the text.
- `MenuSerializableShortcut? shortcut`: The keys that do the same. This only shows them: the app has to listen to them, for example with a `CallbackShortcuts`.
- `Widget? trailing`: What is after the text.
- `bool selected = false`: Whether it is chosen, for a menu that sets something. Then it is in the state `WidgetState.selected`.
- `bool isDestructiveAction = false`: Whether it deletes something, or does something else that nobody can undo. Then it has the color of an error.
- `bool startsGroup = false`: Whether a line separates it from the item above.
- `Style? style`: What only this item looks like, on top of `StyledMenuButton.itemStyle`.

## `StyledPopupButtonBuilder`

Builds something that opens and closes a menu or a popover with `toggle`,
which is null if there is nothing to open.

`Widget Function(BuildContext context, VoidCallback? toggle, bool isOpen)`

See also [`RawGlyph`](../raw.md#rawglyph), [`RawPopoverAlign`](../raw.md#rawpopoveralign), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement), [`RawPopoverSide`](../raw.md#rawpopoverside).
