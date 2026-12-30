# Split button

## `StyledSplitButton`

A button for what most people want, and beside it an arrow that opens a menu
with other ways to do that.

```dart
StyledSplitButton(
  onPressed: save,
  items: [
    StyledMenuItem(label: 'Save as…', onPressed: saveAs),
    StyledMenuItem(label: 'Save a copy', onPressed: saveCopy),
  ],
  child: const Text('Save'),
)
```

The tab key stops at both, and the arrow key that points down opens the menu
from each of them.

**`StyledSplitButton(…)`**

- `required VoidCallback? onPressed`: Called for a tap on the button, and for the enter key or the space bar. Without it, only the menu can be used.
- `required List<StyledMenuItem> items`: What is in the menu. Without items, only the button can be used.
- `RawPopoverPlacement placement = const RawPopoverPlacement(align: RawPopoverAlign.end)`: Where the menu opens, if there is enough space. Without this, that is below the button, and both end at the same place.
- `Style? style`: What both parts look like, on top of `StyledThemeData.button` or `StyledThemeData.secondaryButton`. Its width is that of both together. While the menu is open, the arrow is in the state `WidgetState.selected`.
- `Style? menuStyle`: What the box around the items looks like, on top of `StyledThemeData.menu`.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.menuItem`.
- `String? semanticLabel`: What a screen reader says instead of the texts in the button.
- `String? menuSemanticLabel`: What a screen reader calls the arrow and the menu. Without this, that is "More options" in the language of the app.
- `FocusNode? focusNode`: Lets you give the button the focus.
- `bool autofocus = false`: Whether the button has the focus at the start.
- `Widget? icon`: What is before the `child`.
- `required Widget child`: What is in the button, usually a `Text`.

**`StyledSplitButton.secondary(…)`**: Creates a button that looks like a `StyledButton.secondary`.

- `onPressed`, `items`, `placement`, `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `menuSemanticLabel`, `focusNode`, `autofocus`, `icon`, `child`: as in `StyledSplitButton`

See also [`StyledMenuItem`](menu-button.md), [`RawPopoverAlign`](../raw.md#rawpopoveralign), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement).
