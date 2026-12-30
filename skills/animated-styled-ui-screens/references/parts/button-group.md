# Button group

## `StyledButtonGroup`

A few buttons in one box, for actions that belong together.

```dart
StyledButtonGroup(
  semanticLabel: 'Zoom',
  items: [
    StyledButtonGroupItem(label: 'Out', onPressed: zoomOut),
    StyledButtonGroupItem(label: 'In', onPressed: zoomIn),
  ],
)
```

The tab key stops at the group, and the arrow keys go from one button to the
next. If there isn't enough space for all of them, the longest texts get
several lines.

For things that stay on or off, there is a `StyledToggleGroup`, and for more
than a few buttons a `StyledToolbar`.

**`StyledButtonGroup(…)`**

- `required List<StyledButtonGroupItem> items`: The buttons.
- `Axis direction = Axis.horizontal`: Whether the buttons are beside or below each other.
- `Style? style`: What the box around the buttons looks like, on top of `StyledThemeData.buttonGroup`. If it has a `Style.width`, the buttons share that.
- `Style? itemStyle`: What each button looks like, on top of `StyledThemeData.buttonGroupItem`.
- `Style? separatorStyle`: What the lines between the buttons look like, on top of `StyledThemeData.separator`. With a `Style.height` of 0, there are none. This is for a line between two buttons that are below each other. For one between two that are beside each other, it is turned.
- `String? semanticLabel`: What a screen reader calls the whole group.

## `StyledButtonGroupItem`

One button of a `StyledButtonGroup`.

**`StyledButtonGroupItem(…)`**

- `String? label`: Its text.
- `required VoidCallback? onPressed`: Called for a tap, and for the enter key or the space bar. Without it, the button is disabled.
- `Widget? icon`: What is before the text.
- `String? semanticLabel`: What a screen reader says instead of the `label`. For a button with only an icon, this is also in a tooltip.
- `Style? style`: What only this button looks like, on top of `StyledButtonGroup.itemStyle`.

See also [`StyledToggleGroup`](toggle-group.md), [`StyledToolbar`](toolbar.md).
