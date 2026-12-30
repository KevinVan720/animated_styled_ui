# Mentions

## `StyledMentions`

Lets somebody mention something in a text field, such as people after an
"@", or choose something to do after a "/".

```dart
final comment = RawMentionsController();

StyledMentions(
  triggers: [
    RawMentionTrigger(
      '@',
      label: 'People',
      options: [
        for (final person in team)
          RawMentionOption('@${person.name}', value: person),
      ],
    ),
  ],
  child: StyledTextField(
    labelText: 'Comment',
    maxLines: null,
    controller: comment,
  ),
)
```

After one of the signs, a list opens at that place in the text, and it gets
shorter while somebody types. What they choose is one piece of the text: the
cursor jumps over it, and one backspace takes all of it away.

The field needs a `RawMentionsController`. It knows all mentions in the text
and what they stand for, and with `RawMentionsController.startMention`, a
button beside the field can also open the list.

If only a server knows all options, give the `RawMentionTrigger` a `search`.
An option can also open another list, or do something at once, see
`RawMentionOption.list` and `RawMentionOption.action`.

**`StyledMentions(…)`**

- `required List<RawMentionTrigger> triggers`: The signs, and what there is to choose after each of them.
- `Color Function(RawMention mention)? colorOf`: The color of each mention in the text. It is the one of its words, as readable as they have to be, and there is a little of it behind them. Without this, it is the accent color of the theme.
- `Style? style`: What the box around the options looks like, on top of `StyledThemeData.menu`. It is 280 wide, and its `Style.hidden` says how it opens. With a `Style.maxHeight`, a long list scrolls earlier or later.
- `Style? titleStyle`: What the title above the options looks like, on top of `StyledThemeData.commandGroup`.
- `Style? itemStyle`: What each option looks like, on top of `StyledThemeData.menuItem`. The one that the enter key takes is in the state `WidgetState.focused`.
- `Style? mentionStyle`: What a mention looks like in the text, on top of `StyledThemeData.mention`. Its `Style.padding` is how far its box goes beyond the words, and doesn't move them.
- `required Widget child`: What the field is in.

See also [`StyledTextField`](text-field.md), [`RawMention`](../raw.md#rawmention), [`RawMentionOption`](../raw.md#rawmentionoption), [`RawMentionTrigger`](../raw.md#rawmentiontrigger), [`RawMentionsController`](../raw.md#rawmentionscontroller).
