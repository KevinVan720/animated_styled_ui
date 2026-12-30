# Split view

## `StyledSplitView`

Two parts of a page with a handle between them, so somebody can give one of
them more space.

```dart
StyledSplitView(
  initialFraction: 0.3,
  minFirst: 200,
  minSecond: 320,
  first: const Projects(),
  second: const Tasks(),
)
```

It fills all of the space that there is. For three parts, put another one
into the first or the second.

The arrow keys move the handle, too. Enter makes the first part as small as
it can be, and then as large as it was.

**`StyledSplitView(…)`**

- `Axis axis = Axis.horizontal`: Whether both parts are beside each other, or below each other.
- `double initialFraction = 0.5`: How much of the space the `first` part has at the start, from 0 to 1.
- `ValueChanged<double>? onFractionChanged`: Called with the new fraction while somebody moves the handle.
- `double minFirst = 0`: How wide or high each part is at least.
- `double minSecond = 0`: How wide or high each part is at least.
- `Style? handleStyle`: What the handle looks like, on top of `StyledThemeData.splitHandle`. It is for two parts beside each other: its `Style.width` is how thick the handle is, also if one part is below the other.
- `String? semanticLabel`: What a screen reader calls the handle, instead of "Resize".
- `FocusNode? focusNode`: Lets you give the handle the focus.
- `bool autofocus = false`: Whether the handle has the focus at the start.
- `required Widget first`: The part at the start, or at the top.
- `required Widget second`: The part at the end, or at the bottom.
