# Swap

## `StyledSwap`

Something that turns into something else, such as the icon of a button, a
word in a sentence, or a whole card.

```dart
StyledSwap(
  value: isPlaying,
  builder: (context, isPlaying) =>
      Icon(isPlaying ? Icons.pause : Icons.play_arrow),
)
```

Its place gets as large as the new one, so nothing around it jumps. If it
changes back on the way, the first one comes back from where it is, with
everything that somebody has typed or opened in it. In the middle of a text,
in a `WidgetSpan`, a word looks like those around it.

The `Style.hidden` of the `style` says where the new one comes from. The old
one goes on to the other side:

```dart
// From the right, and out at the left.
style: const Style(hidden: Style(offsetFraction: Offset(1, 0))),
```

Only the new one can be read and used. If the old one had the focus, the
first button or field of the new one gets it. A screen reader doesn't say by
itself that something has changed. If somebody has to know that at once, put
a `Semantics` with a `liveRegion` around it.

**`StyledSwap(…)`**

- `required T value`: What it shows. Another one, by its `==`, is a change.
- `required Widget Function(BuildContext context, T value) builder`: Builds what belongs to a value. While something old goes away, this is also called for the old value.
- `AlignmentGeometry? alignment`: Where both are in the place while that gets larger or smaller. Without this, they stay where the old one has been.
- `Style? style`: What the box around each of them looks like, on top of `StyledThemeData.swap`. Its `Style.motion` is also how the place gets as large as the new one. If the old one is larger than the place on the way, it is cut off there, but not with a `Style.clipBehavior` of `Clip.none`. With any other one, nobody sees anything outside of the place.
