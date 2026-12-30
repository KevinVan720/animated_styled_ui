# Progress bar

## `StyledProgressBar`

Shows how much of something is done, or only that something is going on.

```dart
StyledProgressBar(
  value: received / total,
  semanticLabel: 'Download',
  fillStyle: const Style(color: Color(0xFF16A34A)),
)
```

It is as wide as it can be. With `Style.width`, you can limit that.

**`StyledProgressBar(…)`**

- `required double? value`: How much is done, from 0 to 1. If nobody knows, this is null, or a number like `0 / 0`.
- `Style? style`: What the track looks like, on top of `StyledThemeData.progressBar`. The fill moves to a new `value` as the `Style.motion` of the track says.
- `Style? fillStyle`: What the part looks like that is done, on top of `StyledThemeData.progressFill`. Without a `Style.height`, it is as high as the track.
- `String? semanticLabel`: What a screen reader calls it.
