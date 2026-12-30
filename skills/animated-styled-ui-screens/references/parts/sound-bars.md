# Sound bars

## `StyledSoundBars`

The bars of a voice message, which show how loud it is, and how much of it
somebody has heard.

```dart
StyledSoundBars(
  levels: message.levels,
  position: player.position,
  duration: message.duration,
  onSeek: player.seek,
)
```

It doesn't play or record anything. It is as wide as it can be, and has as
many bars as fit in there. Each of them can have any `Style.shape`, and
everything else that a box has. What has been heard is in the state
`WidgetState.selected`:

```dart
barStyle: const Style(
  width: 6,
  shape: RoundedRectangleBorder(),
  selected: Style(color: Colors.blue, shape: StadiumBorder()),
),
```

**`StyledSoundBars(…)`**

- `required List<double> levels`: How loud it is from the start to the end, from 0 to 1. If there are more of them than bars, each bar shows the loudest one of its part.
- `required Duration position`: How much of it somebody has heard.
- `required Duration duration`: How long all of it is.
- `ValueChanged<Duration>? onSeek`: Called with the new `position` if somebody taps on the bars, moves a finger over them, or uses the arrow keys. Without this, they only show something.
- `String? semanticLabel`: What a screen reader calls it. Without this, it is "Voice message" or "Recording" in the language of the app. It also says the `position`.
- `Style? style`: What the box around the bars looks like, on top of `StyledThemeData.soundBars`.
- `Style? barStyle`: What each bar looks like, on top of `StyledThemeData.soundBar`. Its `Style.margin` is the space between two of them. At a silent place, it is as high as its `Style.minHeight`, or as it is wide. A `Style.selfAlignment` can put all of them at the bottom, for example.

**`StyledSoundBars.recording(…)`**: Creates the bars of what is recorded right now. Ten times per second, there
is a new one for the `level` at that time, and all others move over.

If this turns into a message with its `levels`, the bars move to those.

- `double level`: How loud it is right now, from 0 to 1, while something is recorded.
- `semanticLabel`, `style`, `barStyle`: as in `StyledSoundBars`
