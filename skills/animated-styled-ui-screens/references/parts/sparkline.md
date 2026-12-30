# Sparkline

## `StyledSparkline`

A small line without any texts, to show how a number has changed. It is made
for a tile, a table or a list.

```dart
StyledSparkline(
  values: const [3, 5, 4, 6, 9, 8],
  semanticLabel: 'More visitors in the last six weeks',
)
```

It goes from the lowest to the highest number, and there is a dot at the
last one. It is 32 high and as wide as it can be. Where nothing limits that,
such as in a `Row`, it is 96 wide.

The `Style.color` or the `Style.gradient` is the one of the line, and the
width of the `Style.side`, 2, is how thick that is. Without a color, it has
the first one of `StyledThemeData.chartColors`. If the side has a color,
too, that is the one of the line, and the other one is only for the dot.

**`StyledSparkline(…)`**

- `required List<num?> values`: The numbers from the start to the end. Where there is none, this is null, and there is a gap. One like `0 / 0`, which isn't finite, is also missing.
- `bool isFilled = false`: Whether the area below the line has a little of its color. A `Style.gradient` fills only this area.
- `Style? style`: What it looks like. With a `Style.hidden`, the line grows when it appears.
- `String? semanticLabel`: What a screen reader says about it. Without this, it says nothing, because the same numbers are usually also somewhere else.
