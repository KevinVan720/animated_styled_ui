# Work mark

## `StyledWorkMark`

Shows how something stands that somebody works on: it waits, goes on, needs
an answer, is paused, is done, or has failed.

```dart
StyledListTile(
  leading: StyledWorkMark(
    state: isSent ? RawWorkState.done : RawWorkState.working,
  ),
  title: const Text('Holiday.mov'),
)
```

It is as high as a line of text, and grows with the letters of the device.
So it also fits in a button, in a `WidgetSpan`, or as the icon of a
`StyledTimelineEntry`. Each state has a sign of its own, so nobody has to
know what the colors mean.

All of that is one box, which can have any `Style.shape`. While somebody
works, a part of its line runs around it:

```dart
style: const Style(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(6)),
  ),
  selected: Style(shape: CircleBorder()),
),
```

**`StyledWorkMark(…)`**

- `required RawWorkState state`: How it stands. If this changes, the mark turns into the next one.
- `String? semanticLabel`: What a screen reader says for it. Without this, it is the `state` in the language of the app, such as "Done". If a text beside it already says that, this can be empty.
- `Style? style`: What it looks like, on top of `StyledThemeData.workMark`.

See also [`StyledListTile`](list-tile.md), [`StyledTimelineEntry`](timeline.md), [`RawWorkState`](../raw.md#rawworkstate).
