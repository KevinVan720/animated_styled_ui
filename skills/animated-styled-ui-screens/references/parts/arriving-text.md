# Arriving text

## `StyledArrivingText`

A text that is still being written, such as an answer of an AI, or what
somebody says.

Give it all of the text so far, again and again. The new words come in one
after another, and those that are there already stay where they are:

```dart
StyledArrivingText(answer, done: isComplete)
```

After the last word, there is a dot, as long as it isn't `done`. The last
word only comes when it is complete, so it never moves to another line.

The `Style.hidden` of the `style` is what words look like before they come:

```dart
// Each word is in a yellow box at first.
style: const Style(
  hidden: Style(opacity: 1, color: Color(0xFFFFE066)),
)
```

Words are only drawn. So there, just the opacity, the offsets, the scale, the
turns, the color of the text, and the colors, the shape, the border and the
shadows of the box behind it count.

A long text should be a list, with one of these for each paragraph. The last
one `isNew`. Then only that is laid out again for each new word.

Somebody can already read, select and copy what is there. A screen reader
doesn't say by itself that there is more.

**`StyledArrivingText(…)`**

- `String data`: All of the text so far.
- `required bool done`: Whether this is all of it.
- `bool isNew = false`: Whether the words also come in that it starts with. Otherwise, they are just there.
- `Style? style`: What the box around the text looks like, on top of `StyledThemeData.arrivingText`. Its `Style.motion` is also how each word comes, and its `Style.hidden` what a word looks like before that.
- `Style? cursorStyle`: What the dot after the last word looks like, on top of `StyledThemeData.arrivingCursor`. It can be as high as the line. Its `Style.margin` is how far it is from the word.

**`StyledArrivingText.rich(…)`**: Creates a text with links, different styles or small widgets in it.

```dart
StyledArrivingText.rich(
  TextSpan(children: [for (final part in parts) spanOf(part)]),
  done: isComplete,
)
```

A widget should not be higher than its line. Otherwise, the words beside it
move when it comes.

- `InlineSpan textSpan`: The same as a span.
- `done`, `isNew`, `style`, `cursorStyle`: as in `StyledArrivingText`
