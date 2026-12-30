# Tooltip

## `StyledTooltip`

Says what something is, for example a button with only an icon.

```dart
StyledTooltip(
  message: 'Undo',
  child: StyledButton(onPressed: undo, child: const Icon(undoIcon)),
)
```

It appears while a mouse is over it, after a long press, and for the focus
of the keyboard. A screen reader says it, too.

**`StyledTooltip(…)`**

- `required String message`: The text. If it is empty, nothing appears.
- `RawPopoverPlacement placement = RawTooltipPlacement.defaultPlacement`: Where the tooltip appears, if there is enough space.
- `Style? style`: What it looks like, on top of `StyledThemeData.tooltip`. Its `Style.hidden` says how it appears.
- `required Widget child`: What the message is about.

See also [`StyledButton`](button.md), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement).
