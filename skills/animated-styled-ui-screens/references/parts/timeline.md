# Timeline

## `StyledTimeline`

What has happened, one after the other.

```dart
StyledTimeline(
  entries: const [
    StyledTimelineEntry(title: Text('Packed'), timeText: '10:00'),
    StyledTimelineEntry(
      title: Text('Delivered'),
      timeText: '14:20',
      tone: StyledTone.success,
      child: Text('It is in front of your door.'),
    ),
  ],
)
```

A new entry opens, and one that is gone closes. If they don't only come at
the end, give each of them a `StyledTimelineEntry.key`.

**`StyledTimeline(…)`**

- `Style? markStyle`: What the mark of each entry looks like, on top of `StyledThemeData.timelineMark`.
- `Style? lineStyle`: What the line from each mark to the next one looks like, on top of `StyledThemeData.timelineLine`.
- `Style? timeStyle`: What the times look like, on top of `StyledThemeData.timelineTime`.
- `required List<StyledTimelineEntry> entries`: What has happened.

## `StyledTimelineEntry`

One thing that has happened, in a `StyledTimeline`.

**`StyledTimelineEntry(…)`**

- `required Widget title`: What has happened, usually a `Text`.
- `String? timeText`: When that was, written in the way that people read it.
- `StyledTone tone = StyledTone.neutral`: What the entry is about. Its mark has the color of that.
- `Widget? icon`: What is in the mark, such as an `Icon`. Then the mark is larger. A `StyledWorkMark` is the mark itself, and only has its own look. It grows with the letters, and a screen reader says how that work stands.
- `Style? markStyle`: What only the mark of this entry looks like, on top of `StyledTimeline.markStyle`.
- `Widget? child`: What else there is to say, below the title and the time.

See also [`StyledTone`](tone.md), [`StyledWorkMark`](work-mark.md).
