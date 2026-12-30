# Message bubble

## `StyledMessageBubble`

One message of a conversation.

```dart
StyledMessageBubble(
  text: 'See you at six',
  outgoing: true,
  time: message.sentAt,
  status: RawChatStatus.read,
)
```

Those of the person who uses the app are at the end, in the state
`WidgetState.selected`. So a style can have a color for both:

```dart
style: const Style(
  color: Color(0xFFE4E4E7),
  selected: Style(color: Color(0xFF2563EB)),
)
```

It already has some space below it. If one person writes several messages,
say with `position` that they belong together. For a whole list,
`RawChatMessage.runPositionsOf` finds that out.

A screen reader reads all of it as one sentence: who has written it, the
text, the time and the status.

**`StyledMessageBubble(…)`**

- `required String text`: What it says.
- `bool outgoing = false`: Whether the person who uses the app has written it.
- `RawChatRunPosition position = RawChatRunPosition.single`: Which place it has in a group of messages by the same person.
- `String? sender`: Who has written it, if somebody else has. The name is above the first message of a group.
- `DateTime? time`: When that was. It is below the last message of a group, written like the device of the person does it.
- `RawChatStatus? status`: How far an `outgoing` message has come. It is below the last message of a group, or below one that could not be sent.
- `VoidCallback? onRetry`: Called by a button that says "Try again" in the language of the app. It is there if the message could not be sent.
- `Style? style`: What the box around the text looks like, on top of `StyledThemeData.messageBubble`. If the message could not be sent, it is in the state `WidgetState.error`. The corners between two messages of a group are only a quarter as round.
- `Style? noteStyle`: What the name, the time and the status look like, on top of `StyledThemeData.messageNote`. They have the same states.
- `Widget? child`: What is in the box instead of the `text`, such as a picture. A screen reader only reads the text, so nothing in here can be a button.

See also [`RawChatMessage`](../raw.md#rawchatmessage), [`RawChatRunPosition`](../raw.md#rawchatrunposition), [`RawChatStatus`](../raw.md#rawchatstatus).
