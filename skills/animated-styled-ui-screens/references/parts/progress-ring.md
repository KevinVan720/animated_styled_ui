# Progress ring

## `StyledProgressRing`

Shows how much of something is done with a ring, or only that something is
going on.

```dart
StyledProgressRing(
  value: received / total,
  semanticLabel: 'Download',
  child: Text('${(100 * received / total).round()} %'),
)
```

The `Style.color` or the `Style.gradient` is the one of the ring, and the
width of its `Style.side` is how thick it is:

```dart
style: const Style(
  width: 80,
  height: 80,
  color: Color(0xFFDBEAFE),
  side: BorderSide(width: 8),
),
fillStyle: const Style(
  color: Color(0xFF2563EB),
  side: BorderSide(width: 8),
),
```

**`StyledProgressRing(…)`**

- `double? value`: How much is done, from 0 to 1. If nobody knows, this is null, or a number like `0 / 0`. Then a part of the ring turns around.
- `Style? style`: What the whole ring looks like, on top of `StyledThemeData.progressRing`. With another `Style.shape`, it doesn't have to be a circle.
- `Style? fillStyle`: What the part looks like that is done, on top of `StyledThemeData.progressRingFill`. Its `Style.motion` says how it gets to a new `value`.
- `String? semanticLabel`: What a screen reader calls it.
- `Widget? child`: What is in the middle of it, such as a number.
