# Tag

## `StyledTag`

A word or two about something, such as "Draft" or "Paid".

```dart
StyledTag(label: 'Paid', tone: StyledTone.success)
```

Nobody can tap it. For something to turn on or to remove, there is a
`StyledChip`, and for a number a `StyledBadge`.

**`StyledTag(…)`**

- `required String label`: Its text. If it changes, the tag moves to its new size.
- `Widget? icon`: What is before the text.
- `StyledTone tone = StyledTone.neutral`: What it means. This gives it its color.
- `Style? style`: What it looks like, on top of `StyledThemeData.tag`.

See also [`StyledTone`](tone.md), [`StyledChip`](chip.md), [`StyledBadge`](badge.md).
