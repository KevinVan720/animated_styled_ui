# Icon button

## `StyledIconButton`

A button with only an icon.

```dart
StyledIconButton(
  onPressed: search,
  semanticLabel: 'Search',
  icon: const StyledGlyph(RawGlyph.search),
)
```

Nobody has to guess what it does: its `semanticLabel` is also in a tooltip.

With `selected`, it stays on, such as a star for a favorite:

```dart
StyledIconButton(
  onPressed: () => setState(() => isFavorite = !isFavorite),
  selected: isFavorite,
  semanticLabel: 'Favorite',
  icon: const Icon(starIcon),
)
```

**`StyledIconButton(…)`**

- `required Widget icon`: The icon.
- `required String semanticLabel`: What a screen reader says, and what the tooltip shows.
- `required VoidCallback? onPressed`: Called for a tap, and for the enter key or the space bar. Without it, and without an `onLongPress`, the button is disabled.
- `VoidCallback? onLongPress`: Called if somebody holds the button for a while. Then a finger can't open the tooltip any more.
- `bool busy = false`: Whether it is still doing what somebody has pressed it for. Then a line runs around in the place of the `icon`, and nobody can press it again. See `StyledButton.busy`.
- `bool? selected`: Whether it is on. With null, it doesn't stay on.
- `bool showTooltip = true`: Whether the `semanticLabel` is in a tooltip.
- `RawPopoverPlacement tooltipPlacement = RawTooltipPlacement.defaultPlacement`: Where the tooltip appears, if there is enough space.
- `Style? style`: What it looks like, on top of `StyledThemeData.iconButton`. While it is on, it is in the state `WidgetState.selected`.
- `FocusNode? focusNode`: Lets you give the button the focus.
- `bool autofocus = false`: Whether the button has the focus at the start.

See also [`StyledGlyph`](glyphs.md), [`StyledButton`](button.md), [`RawGlyph`](../raw.md#rawglyph), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement).
