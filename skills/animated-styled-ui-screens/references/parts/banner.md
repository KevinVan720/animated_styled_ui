# Banner

## `StyledBanner`

A message in a page that stays there while it matters.

```dart
StyledBanner(
  isShown: isOffline,
  tone: StyledTone.warning,
  title: 'You are offline',
  message: 'Your changes are saved as soon as you are back.',
  actions: [
    StyledButton.secondary(onPressed: retry, child: const Text('Retry')),
  ],
)
```

It makes space for itself when it appears, so nothing around it jumps. With
`isShown`, it also goes away like that. A screen reader says at once what is
in it.

To say that something is done, use `showStyledToast`.

**`StyledBanner(…)`**

- `bool isShown = true`: Whether the message matters now. Otherwise, it takes no space. If somebody has closed it, it stays away until there is a new `title` or `message`, or until this is false and true again.
- `Widget? icon`: What is beside the texts, such as an `Icon`. Without this, it is the icon of the `tone`, if there is one for that.
- `StyledTone tone = StyledTone.neutral`: What the message means. It gives the box its color.
- `String? title`: What it is about, in a few words.
- `String? message`: More about that.
- `List<Widget> actions = const []`: What somebody can do about it, such as a `StyledButton`. This is beside the texts, or below them if there is too little space.
- `VoidCallback? onDismissed`: Called after somebody has closed the message with the button for that. Without this, there is no such button.
- `Style? style`: What the box looks like, on top of `StyledThemeData.banner`. Its `Style.hidden` says how it appears and goes away.
- `Style? titleStyle`: What the title looks like, on top of `StyledThemeData.bannerTitle`.

See also [`StyledTone`](tone.md), [`StyledButton`](button.md), [`showStyledToast`](toast.md).
