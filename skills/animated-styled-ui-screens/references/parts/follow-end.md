# Follow end

## `StyledFollowEnd`

A list that stays at its end while new rows come in there, such as a chat or
a log.

```dart
StyledFollowEnd(
  controller: controller,
  newCount: unread,
  onFollowingChanged: (isFollowing) => setState(() {
    this.isFollowing = isFollowing;
    unread = 0;
  }),
  child: ListView(controller: controller, children: messages),
)
```

As soon as somebody scrolls up, it stays where they are, whatever comes in.
Then there is a round button in front of it that goes back to the end. With
a `newCount`, it gets wider and says how many rows are new.

The button is never outside of the list, so it doesn't cover a field for
text below that. It also stays above the keyboard and the system's own bar.

**`StyledFollowEnd(…)`**

- `required ScrollController controller`: The controller of the list.
- `GlobalKey? keepInView`: The key of a row that has to stay on the screen, such as the last question of a chat. As soon as that is at the top, the list stands still. So somebody can read a long answer from its start. If this is a new one, the list goes there from wherever it is. So they always see what they have just sent.
- `AlignmentGeometry alignment = Alignment.bottomCenter`: Where the button is in front of the list.
- `int newCount = 0`: How many rows have come since somebody has scrolled up. The app has to count them.
- `String Function(int count)? newLabel`: The text for a `newCount`, such as "3 new messages". Without this, it is "3 new" in the language of the app.
- `ValueChanged<bool>? onFollowingChanged`: Called with false when somebody leaves the end of the list, and with true when they are back there.
- `String? semanticLabel`: What the button does, for its tooltip and for a screen reader. Without this, it is "Go to the newest" in the language of the app.
- `Style? style`: What the button looks like, on top of `StyledThemeData.followEnd`. Its `Style.margin` is how far it is from the edges, and its `Style.hidden` is how it comes and goes. Its `Style.motion` is also how the list gets to its end.
- `required Widget child`: The list, or anything else that scrolls up and down. The newest row has to be the last one.
