# Badge

## `StyledBadge`

A number or a dot that says that there is something new.

```dart
StyledBadge(
  count: messages.length,
  semanticLabel: '${messages.length} new messages',
  child: const Icon(Icons.mail),
)
```

It is at the corner of its `child`. Without one, it is just there, for
example at the end of a row in a list.

**`StyledBadge(…)`**

- `int? count`: How many there are. Without this, it is only a dot. With 0, there is nothing to see. So `isOnline ? null : 0` is a dot that comes and goes.
- `int max = 99`: The largest number that it shows. For more than that, it is "99+".
- `StyledTone tone = StyledTone.error`: What it means. This gives it its color.
- `String? semanticLabel`: What a screen reader says for it. Otherwise, it says the number, and nothing for a dot. A button with a name of its own only says that. So a badge in there needs a place in the name of the button, such as "Mail, 3 new messages".
- `Style? style`: What it looks like, on top of `StyledThemeData.badge`. Its `Style.selfAlignment` says at which corner of the `child` it is, and its `Style.offset` moves it away from there.
- `Widget? child`: What it is about, such as an icon or an avatar.

See also [`StyledTone`](tone.md).
